import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_capture_bridge.dart';
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';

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

  /// Событие моста — натив шлёт их сам.
  final _events = StreamController<SpeechBridgeEvent>.broadcast();
  void emit(SpeechBridgeEvent event) => _events.add(event);

  /// Бросает `start` / `cancel` (устройство не умеет, натив завис).
  Object? startError;
  Object? cancelError;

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

/// Событие доходит до движка (broadcast-поток отдаёт его позже).
Future<void> _delivered() => Future<void>.delayed(Duration.zero);

/// Дать перезапуску после конца фразы состояться (пауза повтора — до 20 мс).
Future<void> _restarted() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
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
}
