import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text_platform_interface/speech_to_text_platform_interface.dart';

/// Плагин `speech_to_text` на Android с офлайн-распознавателем Google —
/// как он вёл себя на эмуляторе (API 36), с настоящим движком и настоящей
/// прослойкой над плагином. Повторяет автомат Kotlin-стороны: `cancel`
/// работает только из флага плагина «слушаю», старт поверх живой сессии
/// получает `error_client`, а таймер-сирота после `onEndOfSpeech` отмечает
/// «не слушаю», хотя сессия жива (распознаватель шлёт onEndOfSpeech дважды,
/// плагин держит таймер только второго).
class _AndroidPlugin extends SpeechToTextPlatform {
  /// Флаг `listening` плагина: по нему решают `cancel` и `startListening`.
  bool pluginListening = false;

  /// Сессии распознавателя с открытым микрофоном — плагин может о них не знать.
  int liveSessions = 0;
  int starts = 0;

  /// Язык последнего старта — как его получил плагин.
  String? lastLocale;

  /// Запросы списка языков; [localesHang] — плагин не отвечает вовсе (сбой
  /// `checkRecognitionSupport` он глотает).
  int localeRequests = 0;
  bool localesHang = false;

  /// Состояние между тестами. Обработчики не трогаем: синглтон плагина
  /// регистрирует их на платформе один раз, при первой инициализации.
  void reset() {
    pluginListening = false;
    liveSessions = 0;
    starts = 0;
    lastLocale = null;
    localeRequests = 0;
    localesHang = false;
  }

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<bool> initialize({debugLogging = false, List<SpeechConfigOption>? options}) async => true;

  @override
  Future<List<dynamic>> locales() async {
    localeRequests++;
    if (localesHang) return Completer<List<dynamic>>().future;
    return ['ru_RU:Русский'];
  }

  @override
  Future<bool> listen({
    String? localeId,
    partialResults = true,
    onDevice = false,
    int listenMode = 0,
    sampleRate = 0,
    SpeechListenOptions? options,
  }) async {
    if (pluginListening) return false; // isListening() → success(false)
    starts++;
    lastLocale = localeId;
    pluginListening = true; // notifyListening(true)
    onStatus?.call(SpeechToText.listeningStatus);
    if (liveSessions > 0) {
      // Прошлая сессия жива: распознаватель отклоняет старт.
      scheduleMicrotask(() => fail('error_client'));
    } else {
      liveSessions++;
    }
    return true;
  }

  @override
  Future<void> cancel() async {
    if (!pluginListening) return; // isNotListening() → «некого отменять»
    liveSessions = 0; // speechRecognizer.cancel()
    _pluginStoppedListening();
  }

  /// `onError` распознавателя: плагин гасит свой флаг (статусы конца),
  /// затем шлёт ошибку. Саму сессию не трогает.
  void fail(String message) {
    if (pluginListening) _pluginStoppedListening();
    onError?.call(jsonEncode({'errorMsg': message, 'permanent': true}));
  }

  /// Таймер-сирота: плагин решил, что слушать некому, а сессия жива.
  void fakeEnd() {
    if (!pluginListening) return; // notifyListening: состояния совпали
    pluginListening = false;
    _pluginStoppedListening();
  }

  /// Сессия кончилась тишиной: ошибка конца фразы.
  void endWithSilence() {
    liveSessions = 0;
    fail('error_speech_timeout');
  }

  /// Частичный результат живой сессии.
  void partial(String text) => _result(text, 0);

  /// Финальный результат: сессия распознавателя закончена, флаг плагина
  /// остаётся «слушаю» (onResults его не трогает).
  void finalResult(String text) {
    liveSessions = 0;
    _result(text, 2);
  }

  void _pluginStoppedListening() {
    pluginListening = false;
    onStatus?.call(SpeechToText.notListeningStatus);
    onStatus?.call('doneNoResult');
  }

  void _result(String text, int resultType) => onTextRecognition?.call(
    jsonEncode({
      'alternates': [
        {'recognizedWords': text, 'confidence': 0.9},
      ],
      'resultType': resultType,
    }),
  );
}

/// Движок с короткими таймаутами над настоящей прослойкой плагина.
/// Без [api] — как в приложении: прослойку движок выбирает сам.
VoiceDictation _engine(SpeechApi? api, {void Function(DictationFailure)? onFailure}) => VoiceDictation(
  api: api,
  android: true,
  localesTimeout: const Duration(milliseconds: 40),
  startTimeout: const Duration(milliseconds: 40),
  startGrace: const Duration(milliseconds: 40),
  restartDelay: const Duration(milliseconds: 5),
  restartBackoff: const Duration(milliseconds: 20),
  finalDelay: const Duration(milliseconds: 5),
)..onFailure = onFailure;

/// Дать перезапуску после конца фразы состояться (пауза повтора — до 20 мс).
Future<void> _restarted() => Future<void>.delayed(const Duration(milliseconds: 40));

/// Время, за которое ложный конец запроса успел бы перезапустить слушание.
Future<void> _noRestart() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  final plugin = _AndroidPlugin();
  // Плагин — синглтон: прослойка тоже одна на все тесты, каждый движок
  // перехватывает её обработчики своим start.
  late SpeechApi api;

  setUpAll(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    SpeechToTextPlatform.instance = plugin;
    api = VoiceDictation.platformApi(android: true);
  });

  setUp(plugin.reset);

  tearDown(() async {
    // Диктовки тестов никто не dispose-ит: плагин остался бы за прошлой.
    VoiceDictation.debugResetOwner();
  });

  test('тишина на эмуляторе: конец запроса, таймер-сирота, снова тишина — без «не удалось распознать речь»', () async {
    final failures = <DictationFailure>[];
    final dictation = _engine(api, onFailure: failures.add);
    await dictation.prepare(languageCode: 'ru');
    expect(await dictation.start(), isTrue);
    expect(plugin.liveSessions, 1);

    for (var i = 0; i < 3; i++) {
      plugin.endWithSilence();
      await _restarted();
      expect(plugin.liveSessions, 1); // повтор слушает

      plugin.fakeEnd();
      await _noRestart();
      expect(plugin.starts, i + 2); // а повтора на живой сессии нет
      expect(dictation.listening, isTrue);
    }
    expect(failures, isEmpty);

    // Палец отпущен, пока плагин считает, что слушать некому: микрофон закрыт.
    expect(await dictation.finish(), '');
    expect(plugin.liveSessions, 0);
    expect(plugin.pluginListening, isFalse);
    expect(plugin.starts, 5); // старт, три повтора и пара принудительной отмены
  });

  test('речь: финал, повтор, таймер-сирота поверх нового запроса — текст растёт, ничего не теряется', () async {
    final failures = <DictationFailure>[];
    final dictation = _engine(api, onFailure: failures.add);
    await dictation.prepare(languageCode: 'ru');
    await dictation.start();

    plugin.partial('При');
    plugin.finalResult('Привет');
    await _restarted();
    expect(plugin.starts, 2);
    expect(plugin.liveSessions, 1);
    expect(dictation.text, 'Привет');

    plugin.fakeEnd();
    await _noRestart();
    expect(plugin.starts, 2);
    expect(dictation.listening, isTrue);

    plugin.partial('как де');
    plugin.finalResult('как дела');
    await _restarted();
    expect(dictation.text, 'Привет как дела');
    // Флаг плагина после сироты — «не слушаю»: финал гасится принудительной парой.
    expect(plugin.starts, 4);
    expect(plugin.liveSessions, 1);
    expect(plugin.pluginListening, isTrue);
    expect(failures, isEmpty);

    expect(await dictation.finish(), 'Привет как дела');
    expect(plugin.liveSessions, 0);
  });

  test('«занято» на старте: прошлую сессию плагин не погасил — гасим принудительно и слушаем дальше', () async {
    plugin.liveSessions = 1; // «зомби»: микрофон открыт, плагин об этом не знает
    final failures = <DictationFailure>[];
    final dictation = _engine(api, onFailure: failures.add);
    await dictation.prepare(languageCode: 'ru');
    expect(await dictation.start(), isTrue); // плагин подтвердил, распознаватель ответил error_client
    await _restarted();

    expect(failures, isEmpty);
    expect(plugin.liveSessions, 1);
    expect(plugin.pluginListening, isTrue);
    expect(plugin.starts, 3); // отклонённый старт, пара принудительной отмены, повтор
    expect(dictation.listening, isTrue);

    await dictation.finish();
    expect(plugin.liveSessions, 0);
  });

  test('принудительная отмена не выдаёт себя за слушание', () async {
    final statuses = <String>[];
    api.attach(onStatus: statuses.add);
    await api.start(localeId: 'ru_RU', onResult: (_) {});
    plugin.fakeEnd();
    statuses.clear();

    await api.cancel();

    expect(statuses, isEmpty);
    expect(plugin.liveSessions, 0);
  });

  test('второй чат: плагин уже инициализирован обработчиками первого — второй движок тоже его слышит', () async {
    // 0.0.714: прослойка плагина заводилась на каждый чат, а плагин — синглтон
    // и регистрирует обработчики только при первой инициализации. Во втором
    // открытом чате диктовка не видела «listening» и через две секунды
    // отвечала «Не удалось распознать речь».
    final first = _engine(null);
    await first.prepare(languageCode: 'ru');
    first.dispose();

    final failures = <DictationFailure>[];
    final second = _engine(null, onFailure: failures.add);
    await second.prepare(languageCode: 'ru');
    expect(await second.start(), isTrue);
    expect(second.listening, isTrue);

    plugin.partial('При');
    expect(second.text, 'При');

    expect(await second.finish(), 'При');
    expect(failures, isEmpty);
    expect(plugin.liveSessions, 0);
  });

  group('Android: звук записи — распознавателю (план 29, шаг 8)', () {
    const codec = StandardMethodCodec();
    const methods = 'net.iperon.messenger/voice_speech';
    const events = 'net.iperon.messenger/voice_speech/events';
    final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    final calls = <MethodCall>[];

    /// Ответ натива на `supported`: умеет / не умеет / не отвечает.
    var supportedAnswer = true;
    Object? supportedFailure;

    setUpAll(() {
      // Натив моста: методы записывает, событиями отвечает тест.
      messenger.setMockMessageHandler(methods, (ByteData? message) async {
        final call = codec.decodeMethodCall(message);
        calls.add(call);
        if (call.method == 'supported') {
          if (supportedFailure != null) return codec.encodeErrorEnvelope(code: 'gone', message: '$supportedFailure');
          return codec.encodeSuccessEnvelope(supportedAnswer);
        }
        return codec.encodeSuccessEnvelope(call.method == 'start' ? true : null);
      });
      messenger.setMockMessageHandler(events, (ByteData? message) async => codec.encodeSuccessEnvelope(null));
    });

    setUp(() {
      calls.clear();
      supportedAnswer = true;
      supportedFailure = null;
    });

    /// Событие натива — движку.
    void event(Map<String, Object?> event) =>
        ServicesBinding.instance.channelBuffers.push(events, codec.encodeSuccessEnvelope(event), (ByteData? _) {});

    int count(String method) => calls.where((call) => call.method == method).length;

    /// Как в приложении: прослойку движок выбирает сам, проверку моста — тоже.
    VoiceDictation engine({List<DictationFailure>? failures}) => VoiceDictation(
      android: true,
      localesTimeout: const Duration(milliseconds: 40),
      startTimeout: const Duration(milliseconds: 200),
      startGrace: const Duration(milliseconds: 40),
      restartDelay: const Duration(milliseconds: 5),
      restartBackoff: const Duration(milliseconds: 20),
      maxEmptyRestarts: 3,
      finalDelay: const Duration(milliseconds: 5),
      finalWait: const Duration(milliseconds: 200),
    )..onFailure = failures?.add;

    test('мост умеет — после подготовки запись с текстом: запросы идут в мост, список языков у плагина не спрашиваем', () async {
      final failures = <DictationFailure>[];
      final dictation = engine(failures: failures);
      expect(dictation.fed, isFalse);

      await dictation.prepare(languageCode: 'ru');
      expect(count('supported'), 1);
      // Список не нужен: язык по умолчанию, подтверждает его сама сессия. И
      // опасен: временный распознаватель плагина после сессии моста убивает
      // следующие.
      expect(plugin.localeRequests, 0);
      expect(dictation.fed, isTrue);
      expect(dictation.segmented, isTrue);
      expect(dictation.ready, isTrue);
      expect(plugin.starts, 0);

      final started = dictation.start();
      await Future<void>.delayed(Duration.zero);
      expect(calls.last.method, 'start');
      expect(calls.last.arguments, {'localeId': 'ru-RU'});
      event({'event': 'status', 'value': 'listening'});
      expect(await started, isTrue);

      await dictation.feed(Uint8List(4));
      expect(calls.last.method, 'feed');
      expect((calls.last.arguments as Map)['pcm'], hasLength(4));

      event({
        'event': 'result',
        'final': false,
        'alternates': [
          {'words': 'При', 'confidence': 0.9},
        ],
      });
      await _restarted();
      expect(dictation.text, 'При');
      event({
        'event': 'result',
        'final': true,
        'alternates': [
          {'words': 'Привет', 'confidence': 0.9},
        ],
      });
      await _restarted();
      expect(dictation.text, 'Привет');
      // Сегментная сессия: финал фразы — не перезапуск.
      expect(count('start'), 1);
      expect(count('cancel'), 0);
      expect(dictation.listening, isTrue);

      expect(await dictation.finish(), 'Привет');
      expect(count('end'), 1);
      expect(count('cancel'), 1);
      expect(failures, isEmpty);

      // После сессии моста — тем более не спрашиваем.
      await dictation.prepare(languageCode: 'ru');
      expect(plugin.localeRequests, 0);
      dictation.dispose();
    });

    test('мост не умеет — остаёмся с плагином и жестом плана 28', () async {
      supportedAnswer = false;
      final failures = <DictationFailure>[];
      final dictation = engine(failures: failures);
      await dictation.prepare(languageCode: 'ru');

      expect(dictation.fed, isFalse);
      expect(dictation.segmented, isFalse);
      expect(dictation.ready, isTrue);
      expect(plugin.localeRequests, 1); // плагину нужна локаль из его списка
      expect(await dictation.start(), isTrue);
      expect(plugin.starts, 1); // слушает плагин
      expect(plugin.lastLocale, 'ru_RU');
      expect(count('start'), 0);
      expect(await dictation.finish(), '');
      expect(failures, isEmpty);
    });

    test('плагин не отвечает на список языков — без моста не готово (0.0.716), мосту список и не нужен', () async {
      plugin.localesHang = true;
      final failures = <DictationFailure>[];
      final dictation = engine(failures: failures);

      // Без моста (Android ниже 13) списком не пренебрегаем: поздний ответ
      // плагина убил бы уже идущую сессию. Текста нет — как было.
      supportedAnswer = false;
      await dictation.prepare(languageCode: 'ru');
      expect(plugin.localeRequests, 1);
      expect(dictation.ready, isFalse);

      supportedAnswer = true;
      await dictation.prepare(languageCode: 'ru');
      expect(dictation.fed, isTrue);
      expect(dictation.ready, isTrue);
      expect(plugin.localeRequests, 1); // нового запроса не было
      final started = dictation.start();
      await Future<void>.delayed(Duration.zero);
      expect(calls.last.arguments, {'localeId': 'ru-RU'});
      event({'event': 'status', 'value': 'listening'});
      expect(await started, isTrue);
      expect(await dictation.finish(), '');
      expect(failures, isEmpty);
      dictation.dispose();
    });

    test('отказ моста запоминается на процесс: другой чат без моста — список языков не спрашивает, язык по умолчанию', () async {
      final first = engine();
      await first.prepare(languageCode: 'ru');
      expect(first.fed, isTrue);
      final started = first.start();
      await Future<void>.delayed(Duration.zero);
      event({'event': 'error', 'message': 'audio_source_unsupported'});
      expect(await started, isFalse);
      expect(first.fed, isFalse);
      await first.finish();
      first.dispose();

      // Натив запомнил отказ: новый чат сразу с плагином — список языков после
      // сессии моста вредит распознавателю, а язык по умолчанию есть.
      supportedAnswer = false;
      final second = engine();
      await second.prepare(languageCode: 'ru');
      expect(second.fed, isFalse);
      expect(plugin.localeRequests, 0);
      expect(second.ready, isTrue);
      expect(await second.start(), isTrue);
      expect(plugin.lastLocale, 'ru-RU');
      expect(await second.finish(), '');
      second.dispose();
    });

    test('мост не ответил — как «не умеет», подготовка не сорвана; в следующий раз проверится снова', () async {
      supportedFailure = StateError('native is gone');
      final dictation = engine();
      await dictation.prepare(languageCode: 'ru');
      expect(dictation.fed, isFalse);
      expect(dictation.ready, isTrue);
      expect(plugin.localeRequests, 1); // пока без моста — язык из списка плагина

      supportedFailure = null;
      await dictation.prepare(languageCode: 'ru');
      expect(count('supported'), 2);
      expect(dictation.fed, isTrue);
      await dictation.prepare(languageCode: 'ru'); // список больше не нужен
      expect(plugin.localeRequests, 1);
      dictation.dispose();
    });
  });
}
