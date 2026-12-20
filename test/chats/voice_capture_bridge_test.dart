import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_capture_bridge.dart';
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:talker/talker.dart';

import 'fake_speech_api.dart';

/// Мост как на устройстве: вызовы записывает, события шлёт когда скажут.
class _Bridge implements VoiceCaptureBridge {
  final calls = <String>[];
  final opened = <String>[];
  final fed = <int>[];
  final started = <String>[];
  int cancels = 0;

  /// Флаг `restarting` каждой отмены: `true` — движок обещает новый запрос.
  final restarts = <bool>[];

  /// Конец звука ([VoiceCaptureBridge.endRecognition]): сколько раз объявлен.
  int ends = 0;

  /// Бросает `end` (натив завис).
  Object? endError;

  /// Финальный результат в ответ на конец звука, как у моста.
  String? endResult;

  /// Событие моста — натив шлёт их сам.
  final _events = StreamController<SpeechBridgeEvent>.broadcast();
  void emit(SpeechBridgeEvent event) => _events.add(event);

  /// Бросает `start` / `cancel` (устройство не умеет, натив завис).
  Object? startError;
  Object? cancelError;

  /// На устройстве это знает натив; в тестах мост всегда умеет.
  @override
  Future<bool> supported() async => true;

  @override
  Future<void> openFile(String path, {required int captureId, required int sampleRate, required int bitRate}) async {
    calls.add('openFile $path $sampleRate $bitRate');
    opened.add(path);
  }

  @override
  Future<String?> closeFile(int captureId) async {
    calls.add('closeFile');
    return '/tmp/iperon-bridge-test.m4a';
  }

  @override
  Future<void> startRecognition(String localeId) async {
    calls.add('start $localeId');
    if (startError != null) throw startError!;
    started.add(localeId);
    // Как натив: готовность — только событием.
    scheduleMicrotask(() => emit(const SpeechBridgeStatus('listening')));
  }

  @override
  Future<void> feed(Uint8List pcm) async => fed.add(pcm.length);

  @override
  Future<void> endRecognition() async {
    calls.add('end');
    ends++;
    if (endError != null) throw endError!;
    if (endResult != null) scheduleMicrotask(() => _say(this, endResult!, isFinal: true));
  }

  @override
  Future<void> cancelRecognition({bool restarting = false}) async {
    calls.add('cancel');
    cancels++;
    restarts.add(restarting);
    if (cancelError != null) throw cancelError!;
  }

  @override
  Stream<SpeechBridgeEvent> get events => _events.stream;
}

/// Разрешение и локали в приложении даёт плагин speech_to_text.
final _setup = FakeSpeechApi();

VoiceDictation _engine(
  _Bridge bridge, {
  List<DictationFailure>? failures,
  bool fed = true,
  Duration finalWait = const Duration(milliseconds: 200),
}) => VoiceDictation(
  api: VoiceDictation.bridgeApi(bridge, initialize: _setup.initialize, locales: _setup.locales),
  android: false,
  fed: fed,
  localesTimeout: const Duration(milliseconds: 40),
  startTimeout: const Duration(milliseconds: 200),
  startGrace: const Duration(milliseconds: 40),
  restartDelay: const Duration(milliseconds: 5),
  restartBackoff: const Duration(milliseconds: 20),
  maxEmptyRestarts: 3,
  finalDelay: const Duration(milliseconds: 5),
  finalWait: finalWait,
)..onFailure = failures?.add;

/// Движок Android на мосту (план 29, шаг 8): звук отдаёт запись, сессия
/// сегментная — финал фразы не перезапускает запрос.
VoiceDictation _segmented(_Bridge bridge, {List<DictationFailure>? failures}) => VoiceDictation(
  api: VoiceDictation.bridgeApi(bridge, initialize: _setup.initialize, locales: _setup.locales),
  android: true,
  fed: true,
  segmented: true,
  localesTimeout: const Duration(milliseconds: 40),
  startTimeout: const Duration(milliseconds: 200),
  startGrace: const Duration(milliseconds: 40),
  restartDelay: const Duration(milliseconds: 5),
  restartBackoff: const Duration(milliseconds: 20),
  maxEmptyRestarts: 3,
  finalDelay: const Duration(milliseconds: 5),
  finalWait: const Duration(milliseconds: 200),
)..onFailure = failures?.add;

void _say(_Bridge bridge, String words, {bool isFinal = false}) =>
    bridge.emit(SpeechBridgeResult(alternates: [SpeechBridgeWords(words, 0.9)], isFinal: isFinal));

/// Событие доходит до движка (broadcast-поток отдаёт его позже).
Future<void> _delivered() => Future<void>.delayed(Duration.zero);

/// Дать перезапуску после конца фразы состояться (пауза повтора — до 20 мс).
Future<void> _restarted() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  // Канал моста в группе «supported» подменяется: нужно связывание.
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final logger = Logger();

  setUpAll(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(logger);
  });

  tearDown(() => VoiceDictation.debugResetOwner());

  group('разбор события натива', () {
    test('статус, ошибка, результат — частичный и финальный', () {
      expect(
        SpeechBridgeEventCodec.parse({'event': 'status', 'value': 'listening'}),
        isA<SpeechBridgeStatus>().having((e) => e.value, 'value', 'listening'),
      );
      expect(
        SpeechBridgeEventCodec.parse({'event': 'error', 'message': 'error_no_match'}),
        isA<SpeechBridgeError>().having((e) => e.message, 'message', 'error_no_match'),
      );

      final partial = SpeechBridgeEventCodec.parse({
        'event': 'result',
        'final': false,
        'alternates': [
          {'words': 'При', 'confidence': 0.9},
        ],
      });
      expect(partial, isA<SpeechBridgeResult>().having((e) => e.isFinal, 'isFinal', isFalse));
      final result = partial as SpeechBridgeResult;
      expect(result.alternates.single.words, 'При');
      expect(result.alternates.single.confidence, 0.9);
    });

    test('диагностика моста — строка в журнал, не событие распознавания', () {
      final diagnostic = SpeechBridgeEventCodec.parse({
        'event': 'diagnostic',
        'text': 'session 1 start: Google Pixel 9, Android 16 (API 36)',
      });
      expect(
        diagnostic,
        isA<SpeechBridgeDiagnostic>().having((e) => e.text, 'text', 'session 1 start: Google Pixel 9, Android 16 (API 36)'),
      );
    });

    test('без уверенности — ноль, незнакомое событие — ошибка движку, не исключение', () {
      final result =
          SpeechBridgeEventCodec.parse({
                'event': 'result',
                'final': true,
                'alternates': [
                  {'words': 'Привет'},
                ],
              })
              as SpeechBridgeResult;
      expect(result.isFinal, isTrue);
      expect(result.alternates.single.confidence, 0);

      expect(SpeechBridgeEventCodec.parse({'event': 'what'}), isA<SpeechBridgeError>());
    });
  });

  group('движок над мостом', () {
    test('старт подтверждается событием, звук уходит в мост, финал фразы — перезапуск', () async {
      final bridge = _Bridge();
      final failures = <DictationFailure>[];
      final dictation = _engine(bridge, failures: failures);
      await dictation.prepare(languageCode: 'ru');
      expect(dictation.fed, isTrue);

      expect(await dictation.start(), isTrue);
      expect(bridge.started, ['ru-RU']);
      expect(dictation.listening, isTrue);

      await dictation.feed(Uint8List.fromList([1, 0, 2, 0]));
      expect(bridge.fed, [4]);

      bridge.emit(const SpeechBridgeResult(alternates: [SpeechBridgeWords('При', 0.9)], isFinal: false));
      await _delivered();
      expect(dictation.text, 'При');
      bridge.emit(const SpeechBridgeResult(alternates: [SpeechBridgeWords('Привет', 0.9)], isFinal: true));
      await _delivered();
      await _restarted();
      expect(dictation.text, 'Привет');
      expect(bridge.cancels, 1); // финал — старый запрос погашен…
      expect(bridge.started, ['ru-RU', 'ru-RU']); // …и начат новый

      expect(await dictation.finish(), 'Привет');
      expect(bridge.cancels, 2);
      expect(failures, isEmpty);
    });

    test('тишина и «не расслышал» — конец фразы: слушание продолжается, без «не удалось»', () async {
      final bridge = _Bridge();
      final failures = <DictationFailure>[];
      final dictation = _engine(bridge, failures: failures);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      for (final message in ['error_speech_timeout', 'error_no_match']) {
        bridge.emit(SpeechBridgeError(message));
        await _restarted();
        expect(dictation.listening, isTrue, reason: message);
      }
      expect(bridge.started, hasLength(3));
      expect(failures, isEmpty);

      await dictation.finish();
    });

    test('статус конца без ошибки — тоже перезапуск', () async {
      final bridge = _Bridge();
      final failures = <DictationFailure>[];
      final dictation = _engine(bridge, failures: failures);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      bridge.emit(const SpeechBridgeStatus('done'));
      await _restarted();
      expect(bridge.started, hasLength(2));
      expect(dictation.listening, isTrue);
      expect(failures, isEmpty);

      await dictation.finish();
    });

    test('сбой, который не лечится повтором, — «не удалось распознать речь»', () async {
      final bridge = _Bridge();
      final failures = <DictationFailure>[];
      final dictation = _engine(bridge, failures: failures);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      bridge.emit(const SpeechBridgeError('error_speech_recognizer_connection_invalidated'));
      await _restarted();
      expect(failures, [DictationFailure.notStarted]);
      expect(dictation.listening, isFalse);
      expect(dictation.ready, isTrue); // зона остаётся: следующая попытка может удаться

      await dictation.finish();
    });

    test('устройство не умеет on-device — фича скрыта до перезапуска', () async {
      final bridge = _Bridge()
        ..startError = PlatformException(code: 'on_device_not_supported', message: 'on device recognition is not supported on this device');
      final failures = <DictationFailure>[];
      final dictation = _engine(bridge, failures: failures);
      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isTrue); // узнаём только на старте

      expect(await dictation.start(), isFalse);
      expect(failures, [DictationFailure.unsupported]);
      expect(dictation.ready, isFalse);
    });

    test('отпускание: конец звука — последние слова успевают стать финальным результатом', () async {
      final bridge = _Bridge();
      final dictation = _engine(bridge);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      bridge.emit(const SpeechBridgeResult(alternates: [SpeechBridgeWords('При', 0.9)], isFinal: false));
      await _delivered();

      final finishing = dictation.finish();
      await _delivered();
      expect(bridge.ends, 1); // распознавателю сказали: звука больше не будет
      expect(dictation.listening, isTrue); // и финал ещё принимают

      bridge.emit(const SpeechBridgeResult(alternates: [SpeechBridgeWords('Привет', 0.9)], isFinal: true));
      expect(await finishing, 'Привет');
      expect(bridge.started, hasLength(1)); // финал при отпускании — не повод слушать дальше
      expect(bridge.restarts.last, isFalse); // и звук для нового запроса не копим
    });

    test('тишина в конце: финала нет — ждём недолго и возвращаем успевшее', () async {
      final bridge = _Bridge();
      final dictation = _engine(bridge, finalWait: const Duration(milliseconds: 40));
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      bridge.emit(const SpeechBridgeResult(alternates: [SpeechBridgeWords('При', 0.9)], isFinal: false));
      await _delivered();

      final watch = Stopwatch()..start();
      expect(await dictation.finish(), 'При');
      expect(bridge.ends, 1);
      expect(watch.elapsed, lessThan(const Duration(seconds: 2))); // не до таймаута отмены
      expect(bridge.started, hasLength(1));
    });

    test('конец звука не прошёл — сказанное всё равно возвращается', () async {
      final bridge = _Bridge()..endError = PlatformException(code: 'gone', message: 'native is gone');
      final dictation = _engine(bridge, finalWait: const Duration(milliseconds: 200));
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      bridge.emit(const SpeechBridgeResult(alternates: [SpeechBridgeWords('При', 0.9)], isFinal: false));
      await _delivered();

      final watch = Stopwatch()..start();
      expect(await dictation.finish(), 'При'); // без ожидания финала
      expect(watch.elapsed, lessThan(const Duration(milliseconds: 150)));
    });

    test('конец фразы: отмена обещает перезапуск — мост копит звук для нового запроса', () async {
      final bridge = _Bridge();
      final dictation = _engine(bridge);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      bridge.emit(const SpeechBridgeResult(alternates: [SpeechBridgeWords('Привет', 0.9)], isFinal: true));
      await _delivered();
      await _restarted();
      expect(bridge.restarts, [true]); // новый запрос заберёт накопленное

      await dictation.finish();
      expect(bridge.restarts.last, isFalse); // конец записи — накопленное выбрасывается
    });

    test('отмена не прошла — сказанное всё равно возвращается', () async {
      final bridge = _Bridge();
      final dictation = _engine(bridge);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      bridge.emit(const SpeechBridgeResult(alternates: [SpeechBridgeWords('Привет', 0.9)], isFinal: false));
      await _delivered();

      bridge.cancelError = PlatformException(code: 'hung', message: 'native is gone');
      expect(await dictation.finish(), 'Привет');
    });

    test('звук отдаётся только когда микрофон у записи; после dispose — никому', () async {
      final bridge = _Bridge();
      final plain = _engine(bridge, fed: false);
      await plain.feed(Uint8List(4));
      expect(bridge.fed, isEmpty);

      final dictation = _engine(bridge);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      await dictation.feed(Uint8List(6));
      expect(bridge.fed, [6]);

      await dictation.finish();
      dictation.dispose();
      await dictation.feed(Uint8List(8));
      expect(bridge.fed, [6]);
    });
  });

  group('мост Android: сессия сегментов', () {
    test('финал фразы не перезапускает запрос — слушание идёт дальше, новая фраза в новую ячейку', () async {
      final bridge = _Bridge();
      final failures = <DictationFailure>[];
      final dictation = _segmented(bridge, failures: failures);
      await dictation.prepare(languageCode: 'ru');
      expect(await dictation.start(), isTrue);

      _say(bridge, 'При');
      await _delivered();
      _say(bridge, 'Привет', isFinal: true);
      await _delivered();
      await _restarted();
      expect(dictation.text, 'Привет');
      expect(dictation.listening, isTrue); // сессия та же
      expect(bridge.started, ['ru-RU']);
      expect(bridge.cancels, 0);

      _say(bridge, 'как де');
      await _delivered();
      expect(dictation.text, 'Привет как де'); // не поверх готовой фразы
      _say(bridge, 'как дела', isFinal: true);
      await _delivered();
      expect(dictation.text, 'Привет как дела');
      expect(bridge.started, ['ru-RU']);

      expect(await dictation.finish(), 'Привет как дела');
      expect(failures, isEmpty);
    });

    test('пустой сегмент — тишина, не фраза: слушание продолжается', () async {
      final bridge = _Bridge();
      final dictation = _segmented(bridge);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      _say(bridge, 'Привет', isFinal: true);
      await _delivered();
      _say(bridge, '', isFinal: true);
      await _delivered();
      await _restarted();

      expect(dictation.text, 'Привет');
      expect(dictation.listening, isTrue);
      expect(bridge.started, ['ru-RU']);
      await dictation.finish();
    });

    test('конец сессии сам (статус конца) — запрос начнётся заново, звук до него копится', () async {
      final bridge = _Bridge();
      final failures = <DictationFailure>[];
      final dictation = _segmented(bridge, failures: failures);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      _say(bridge, 'Привет', isFinal: true);
      await _delivered();
      bridge.emit(const SpeechBridgeStatus('done'));
      await _delivered();
      await _restarted();

      // Сессии нет — гасить нечего: мост сам копит звук до нового запроса.
      expect(bridge.started, ['ru-RU', 'ru-RU']);
      expect(bridge.cancels, 0);
      expect(dictation.listening, isTrue);
      expect(dictation.text, 'Привет');
      expect(failures, isEmpty);

      expect(await dictation.finish(), 'Привет');
      expect(bridge.restarts, [false]); // конец записи — накопленное выбрасывается
    });

    test('тишина ошибкой — тоже перезапуск, без «не удалось»', () async {
      final bridge = _Bridge();
      final failures = <DictationFailure>[];
      final dictation = _segmented(bridge, failures: failures);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      bridge.emit(const SpeechBridgeError('error_speech_timeout'));
      await _delivered();
      await _restarted();

      expect(bridge.started, ['ru-RU', 'ru-RU']);
      expect(dictation.listening, isTrue);
      expect(failures, isEmpty);
      await dictation.finish();
    });
  });

  group('мост Android: распознаватель не читает звук записи', () {
    const unsupported = SpeechBridgeError('audio_source_unsupported');

    test('посреди записи — сбой объяснён, голосовое пишется, жест плана 28 возвращается', () async {
      final bridge = _Bridge();
      final failures = <DictationFailure>[];
      final dictation = _segmented(bridge, failures: failures);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      _say(bridge, 'При');
      await _delivered();

      bridge.emit(unsupported);
      await _delivered();
      expect(dictation.fed, isFalse);
      expect(dictation.segmented, isFalse);
      expect(dictation.listening, isFalse);
      expect(dictation.ready, isTrue); // не «устройство не умеет»: зона «Текст» снова есть
      expect(failures, [DictationFailure.notStarted]);

      // Отмену получил мост — пока он ещё был прослойкой движка.
      expect(bridge.cancels, 1);
      expect(bridge.restarts, [false]);

      // Запись ещё идёт, и её файл пишет мост: порции идут ему и без
      // распознавания — иначе голосовое обрезалось бы на месте отказа.
      await dictation.feed(Uint8List(4));
      expect(bridge.fed, [4]);

      // Сказанное не потеряно.
      expect(await dictation.finish(), 'При');
      // Запись кончилась: следующая (плагин и жест плана 28) звук записи никому не отдаёт.
      await dictation.feed(Uint8List(6));
      expect(bridge.fed, [4]);
    });

    test('на старте — не начал, сбой объяснён, дальше плагин', () async {
      final bridge = _Bridge()
        ..startError = PlatformException(code: 'audio_source_unsupported', message: 'recognizer does not read the recording audio');
      final failures = <DictationFailure>[];
      final dictation = _segmented(bridge, failures: failures);
      await dictation.prepare(languageCode: 'ru');

      expect(await dictation.start(), isFalse);
      expect(failures, [DictationFailure.notStarted]);
      expect(dictation.fed, isFalse);
      expect(dictation.ready, isTrue);

      // Запись с текстом уже идёт и файл её пишет мост: отказ распознавателя
      // голосовое не обрывает.
      await dictation.feed(Uint8List(4));
      expect(bridge.fed, [4]);
      expect(await dictation.finish(), '');
      await dictation.feed(Uint8List(4));
      expect(bridge.fed, [4]);
    });

    test('иной сбой на старте модель не меняет', () async {
      final bridge = _Bridge()..startError = PlatformException(code: 'busy', message: 'recognizer is busy');
      final failures = <DictationFailure>[];
      final dictation = _segmented(bridge, failures: failures);
      await dictation.prepare(languageCode: 'ru');

      expect(await dictation.start(), isFalse);
      expect(failures, [DictationFailure.notStarted]);
      expect(dictation.fed, isTrue);
      expect(dictation.ready, isTrue);
    });
  });

  group('диагностика моста Android', () {
    /// Движок на мосту, строки диагностики натива — в [diagnostics].
    VoiceDictation engine(_Bridge bridge, List<String> diagnostics) => VoiceDictation(
      api: VoiceDictation.bridgeApi(bridge, initialize: _setup.initialize, locales: _setup.locales, onDiagnostic: diagnostics.add),
      android: true,
      fed: true,
      segmented: true,
      localesTimeout: const Duration(milliseconds: 40),
      startTimeout: const Duration(milliseconds: 200),
      startGrace: const Duration(milliseconds: 40),
      restartDelay: const Duration(milliseconds: 5),
      restartBackoff: const Duration(milliseconds: 20),
      maxEmptyRestarts: 3,
      finalDelay: const Duration(milliseconds: 5),
      finalWait: const Duration(milliseconds: 200),
    );

    // Журнал один на файл: строки прошлых тестов не мешают подсчётам.
    setUp(logger.talker.history.clear);

    /// Строки журнала приложения, содержащие [part].
    Iterable<String> logged(String part) =>
        logger.talker.history.whereType<TalkerLog>().map((entry) => entry.displayMessage).where((message) => message.contains(part));

    test('строки натива — в журнал, слушание они не трогают', () async {
      final bridge = _Bridge();
      final diagnostics = <String>[];
      final failures = <DictationFailure>[];
      final dictation = engine(bridge, diagnostics)..onFailure = failures.add;
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      bridge.emit(const SpeechBridgeDiagnostic('session 1 start: Google Pixel 9'));
      bridge.emit(const SpeechBridgeDiagnostic('session 1: recognizer is reading the pipe'));
      await _delivered();
      expect(diagnostics, ['session 1 start: Google Pixel 9', 'session 1: recognizer is reading the pipe']);
      // Диагностика — не сбой и не конец: слушание идёт, текст принимается.
      expect(dictation.listening, isTrue);
      expect(failures, isEmpty);
      expect(bridge.cancels, 0);
      _say(bridge, 'Привет');
      await _delivered();
      expect(dictation.text, 'Привет');
      await dictation.finish();
    });

    test('без сборщика — в журнал приложения строкой «voice dictation: bridge …»', () async {
      final bridge = _Bridge();
      final dictation = _segmented(bridge);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      bridge.emit(const SpeechBridgeDiagnostic('session 1 over (cancelled): 3 s, reading not proven'));
      await _delivered();
      expect(logged('voice dictation: bridge session 1 over (cancelled): 3 s, reading not proven'), isNotEmpty);
      await dictation.finish();
    });

    test('журнал движка: первый черновик, фраза и молчание после конца звука', () async {
      final bridge = _Bridge();
      final dictation = _segmented(bridge);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      // До речи — ни одной строки о тексте.
      expect(logged('voice dictation: first draft'), isEmpty);

      _say(bridge, 'При');
      await _delivered();
      _say(bridge, 'При вет');
      await _delivered();
      expect(logged('voice dictation: first draft'), hasLength(1)); // один на запись

      _say(bridge, 'Привет как дела', isFinal: true);
      await _delivered();
      // Длина, не текст: журнал выгружают целиком.
      expect(logged('voice dictation: phrase, 15 chars'), hasLength(1));
      expect(logged('Привет как дела'), isEmpty);

      // Конец звука, а распознаватель молчит (ни финала, ни конца сессии).
      expect(await dictation.finish(), 'Привет как дела');
      expect(logged('voice dictation: no result after the end of audio within 200 ms'), hasLength(1));
    });

    test('финал после конца звука — строки о молчании нет', () async {
      final bridge = _Bridge();
      final dictation = _segmented(bridge);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      bridge.endResult = 'Последние слова';
      expect(await dictation.finish(), 'Последние слова');
      expect(logged('voice dictation: no result after the end of audio'), isEmpty);
    });
  });

  group('инициализация общего плагина', () {
    /// Прослойка над плагином с учитываемыми вызовами — как в приложении.
    SpeechApi api(FakeSpeechApi plugin, _Bridge bridge) =>
        VoiceDictation.bridgeApi(bridge, initialize: plugin.initialize, locales: plugin.locales, hasPermission: () => plugin.hasPermission);

    test('два чата открылись одновременно — плагин инициализируется один раз, готовы оба', () async {
      // Натив отвечает «только одна инициализация за раз» второй параллельной.
      final plugin = FakeSpeechApi()
        ..initializeGate = Completer<bool>()
        ..localesError = Exception('no locales');
      final bridge = _Bridge();
      final shared = api(plugin, bridge);
      final first = VoiceDictation(api: shared, android: false, localesTimeout: const Duration(milliseconds: 40));
      final second = VoiceDictation(api: shared, android: false, localesTimeout: const Duration(milliseconds: 40));

      final opened = [first.prepareIfPermitted(languageCode: 'ru'), second.prepareIfPermitted(languageCode: 'ru')];
      await _delivered();
      expect(plugin.initializeCalls, 1);
      plugin.initializeGate!.complete(true);
      await Future.wait(opened);

      expect(plugin.initializeCalls, 1);
      expect(first.ready, isTrue); // списка языков нет — локаль по умолчанию
      expect(second.ready, isTrue);
    });

    test('подготовка заранее над настоящей прослойкой: разрешений нет — плагин не трогаем', () async {
      final plugin = FakeSpeechApi()..permission = false;
      final dictation = VoiceDictation(api: api(plugin, _Bridge()), android: false);

      await dictation.prepareIfPermitted(languageCode: 'ru');
      expect(plugin.initializeCalls, 0);
      expect(dictation.ready, isFalse);
    });
  });

  group('умеет ли натив кормить распознаватель звуком записи', () {
    const bridge = MethodChannelVoiceCaptureBridge();

    tearDown(() => binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannelVoiceCaptureBridge.channel, null));

    test('спрашивает натив методом supported', () async {
      final calls = <MethodCall>[];
      binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannelVoiceCaptureBridge.channel, (call) async {
        calls.add(call);
        return call.method == 'supported' ? true : null;
      });

      expect(await bridge.supported(), isTrue);
      expect(calls.single.method, 'supported');
    });

    test('натив не ответил — как «не умеет»', () async {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannelVoiceCaptureBridge.channel, (call) async => null);

      expect(await bridge.supported(), isFalse);
    });
  });
}
