import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/chats/voice_player.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/screens/chats/voice_recorder.dart';

import 'fake_capture.dart';

/// Распознаватель стартует вслед за захватом — дождаться подтверждения.
Future<void> _started() => Future<void>.delayed(const Duration(milliseconds: 60));

/// Асинхронная отмена/отпускание завершились.
Future<void> _settled() => Future<void>.delayed(const Duration(milliseconds: 60));

/// Плеер, который не может остановиться (движок воспроизведения сорвался).
class _BrokenPlayer extends VoicePlayer {
  @override
  Future<void> stop() async => throw StateError('player is gone');
}

/// Плеер, который останавливается не сразу (подготовка нажатия висит на нём).
class _SlowPlayer extends VoicePlayer {
  _SlowPlayer(this.gate);

  final Completer<void> gate;

  @override
  Future<void> stop() async => gate.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  setUp(fakeVoiceRecorderNative);

  tearDown(() async {
    VoiceDictation.debugResetOwner();
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  group('переключатель в настройках (план 31)', () {
    test('выключена — при открытии чата движок не готовится, нажатие готовит его', () async {
      final (recorder, _, api, dictation) = await transcribingRig(prepared: false, dictationEnabled: () => false);
      recorder.prepareDictation();
      await _settled();
      expect(api.permissionCalls, 0);
      expect(api.initializeCalls, 0);
      expect(dictation.ready, isFalse);

      // Нажатие — тоже не готовит: запись классическая, отпущенное — отправляется.
      await recorder.press();
      await _started();
      expect(api.initializeCalls, 0);
      expect(recorder.transcribing, isFalse);
    });

    test('выключена — нажатие идёт классическим путём: захват с текстом не трогают', () async {
      // Хост теста — десктоп: классическая ветка ищет микрофон в настройках
      // (`DeviceRepositories` здесь не зарегистрирован) и оканчивается сбоем
      // записи — сам сбой и доказывает, что ветка классическая, а не захвата.
      var failed = false;
      final (recorder, capture, api, _) = await transcribingRig(onRecordFailed: () => failed = true, dictationEnabled: () => false);
      addTearDown(recorder.dispose);
      expect(recorder.dictation!.ready, isTrue); // без переключателя нажатие было бы с текстом

      await recorder.press();
      expect(recorder.transcribing, isFalse);
      expect(capture.calls, isEmpty);
      expect(api.startedLocaleIds, isEmpty);
      expect(failed, isTrue);
    });
  });

  group('запись с текстом', () {
    test('нажатие: захват потоком, звук уходит распознавателю, цели «Текст» нет', () async {
      final (recorder, capture, api, _) = await transcribingRig();

      await recorder.press();
      expect(capture.calls, ['start']);
      expect(capture.path, '/tmp/iperon-voice-test.m4a');
      expect(recorder.state, VoiceRecordState.recording);
      expect(recorder.transcribing, isTrue);
      expect(recorder.active, isTrue);
      await _started();
      expect(api.startedLocaleIds, ['ru-RU']);
      expect(recorder.dictation!.listening, isTrue);

      capture.chunk(2048);
      await Future<void>.delayed(Duration.zero);
      expect(api.fedBytes, 2048);

      // Диагональ к бывшей цели «Текст», но ниже замка, — просто движение:
      // жеста с текстом нет.
      recorder.move(const Offset(-50, -30));
      expect(recorder.dictating, isFalse);
      expect(recorder.state, VoiceRecordState.recording);

      // Вверх — «замок», как без диктовки.
      recorder.move(const Offset(0, -50));
      expect(recorder.state, VoiceRecordState.locked);
    });

    test('чат открыли с данными разрешениями — распознаватель готов заранее: первое нажатие уже с текстом', () async {
      final (recorder, capture, api, dictation) = await transcribingRig(prepared: false);
      expect(dictation.ready, isFalse); // движок ещё не готовился

      recorder.prepareDictation(); // initState чата
      await _settled();
      expect(api.permissionCalls, 1);
      expect(api.initializeCalls, 1);
      expect(dictation.ready, isTrue);

      await recorder.press();
      await _started();
      expect(capture.calls, ['start']);
      expect(recorder.transcribing, isTrue); // не классическая запись
      api.deliver('Привет', finalResult: true);
      await Future<void>.delayed(Duration.zero);
      await recorder.release();

      expect(recorder.transcript, 'Привет');
    });

    test('разрешений нет — при открытии ничего не спрашивает; появились (через чат открыли заново) — готовит', () async {
      final (recorder, _, api, dictation) = await transcribingRig(prepared: false);
      api.permission = false;
      recorder.prepareDictation();
      await _settled();
      expect(api.permissionCalls, 1);
      expect(api.initializeCalls, 0);
      expect(api.localesCalls, 0);
      expect(dictation.ready, isFalse);

      // Разрешения дал, нажав микрофон (та подготовка — не наша забота).
      api.permission = true;
      recorder.prepareDictation();
      await _settled();
      expect(api.permissionCalls, 2);
      expect(api.initializeCalls, 1);
      expect(dictation.ready, isTrue);
    });

    test('отпускание: превью вместо отправки, текст — финальный', () async {
      String? sent;
      final (recorder, capture, api, dictation) = await transcribingRig(onSend: (path, _, _) async => sent = path);
      await recorder.press();
      await _started();

      api.deliver('При');
      // Пусть придёт громкость — из неё волна превью.
      await Future<void>.delayed(const Duration(milliseconds: 120));
      api.deliver('Привет', finalResult: true);
      await Future<void>.delayed(Duration.zero);
      await recorder.release();

      expect(sent, isNull); // отпускание больше не отправляет
      expect(capture.calls, ['start', 'stop']);
      expect(recorder.state, VoiceRecordState.preview);
      expect(recorder.preview!.path, capture.stopPath);
      expect(recorder.preview!.seconds, 1);
      expect(recorder.preview!.waveform, isNotEmpty);
      expect(recorder.transcript, 'Привет'); // движок после finish чистит свой текст
      expect(dictation.listening, isFalse);
      expect(recorder.active, isFalse); // «записывает аудио…» собеседнику не шлём
      expect(recorder.transcribing, isTrue); // превью ещё живёт

      await recorder.discardPreview();
      expect(recorder.preview, isNull);
      expect(recorder.state, VoiceRecordState.idle);
      expect(recorder.transcribing, isFalse);
    });

    test('«замок»: тап по кругу — превью, а не отправка', () async {
      String? sent;
      final (recorder, capture, _, _) = await transcribingRig(onSend: (path, _, _) async => sent = path);
      await recorder.press();
      await _started();
      recorder.move(const Offset(0, -80));
      expect(recorder.state, VoiceRecordState.locked);

      await recorder.send(); // тап по кругу
      expect(sent, isNull);
      expect(capture.calls, ['start', 'stop']);
      expect(recorder.state, VoiceRecordState.preview);
    });

    test('слишком короткая — подсказка «Удерживайте», превью нет', () async {
      final (recorder, capture, _, _) = await transcribingRig();
      VoiceRecorder.minDuration = const Duration(hours: 1);
      try {
        await recorder.press();
        await _started();

        await recorder.release();
      } finally {
        VoiceRecorder.minDuration = Duration.zero;
      }
      expect(capture.calls, ['start', 'stop']);
      expect(recorder.state, VoiceRecordState.idle);
      expect(recorder.preview, isNull);
      expect(recorder.holdHint, isTrue);
      expect(recorder.transcribing, isFalse);
    });

    test('влево — отмена: и голосовое, и текст; файл стёрт', () async {
      final (recorder, capture, api, _) = await transcribingRig();
      await recorder.press();
      await _started();
      api.deliver('Секрет');
      await Future<void>.delayed(Duration.zero);

      recorder.move(const Offset(-120, 0));
      await _settled();
      expect(capture.calls, ['start', 'cancel']); // cancel у захвата стирает файл
      expect(recorder.state, VoiceRecordState.idle);
      expect(recorder.preview, isNull);
      expect(recorder.transcribing, isFalse);
      expect(recorder.dictation!.listening, isFalse);
    });

    test('«Отмена» на «замке» — то же', () async {
      final (recorder, capture, _, _) = await transcribingRig();
      await recorder.press();
      await _started();
      recorder.move(const Offset(0, -80));

      await recorder.cancel();
      expect(capture.calls, ['start', 'cancel']);
      expect(recorder.state, VoiceRecordState.idle);
    });

    test('превью можно отправить голосовым; новая запись стирает старое превью', () async {
      String? sent;
      var sentSeconds = 0;
      final (recorder, capture, _, _) = await transcribingRig(
        onSend: (path, seconds, _) async {
          sent = path;
          sentSeconds = seconds;
        },
      );
      await recorder.press();
      await _started();
      await recorder.release();
      expect(recorder.state, VoiceRecordState.preview);

      await recorder.sendPreview();
      expect(sent, capture.stopPath);
      expect(sentSeconds, 1);
      expect(recorder.preview, isNull);
      expect(recorder.state, VoiceRecordState.idle);
      expect(capture.calls, ['start', 'stop']);

      // Новое превью, затем снова нажали микрофон: старое превью и его файл
      // не нужны (файл уже закрыт — хватит стереть, захват не трогают).
      await recorder.press();
      await _started();
      await recorder.release();
      expect(recorder.state, VoiceRecordState.preview);
      await recorder.press();
      expect(capture.calls, ['start', 'stop', 'start', 'stop', 'start']);
      expect(recorder.preview, isNull);
      expect(recorder.state, VoiceRecordState.recording);
    });
  });

  group('сбои', () {
    test('захват не стартовал — «не записалось», файл закрыт', () async {
      Object? failed;
      final (recorder, capture, _, _) = await transcribingRig(onRecordFailed: () => failed = true);
      capture.startError = StateError('no input');
      await recorder.press();
      expect(failed, isTrue);
      expect(capture.calls, ['start', 'cancel']);
      expect(recorder.state, VoiceRecordState.idle);
      expect(recorder.transcribing, isFalse);
      expect(recorder.active, isFalse);
    });

    test('захват завис на старте — рекордер заменён, файл забыт', () async {
      Object? failed;
      final (recorder, capture, _, _) = await transcribingRig(onRecordFailed: () => failed = true);
      capture.startGate = Completer<void>();
      await recorder.press();
      expect(failed, isTrue);
      expect(capture.calls, ['start', 'abandon']);
      expect(recorder.state, VoiceRecordState.idle);
    });

    test('запись не остановилась — «не записалось», без превью', () async {
      Object? failed;
      final (recorder, capture, _, _) = await transcribingRig(onRecordFailed: () => failed = true);
      capture.stopPath = null;
      await recorder.press();
      await _started();
      await recorder.release();
      expect(failed, isTrue);
      expect(recorder.preview, isNull);
      expect(recorder.state, VoiceRecordState.idle);
    });

    test('распознаватель не стартовал — тост, голосовое пишется и остаётся превью без текста', () async {
      final failures = <DictationFailure>[];
      final (recorder, capture, api, _) = await transcribingRig(onDictationFailed: failures.add);
      api.confirmStart = false;
      await recorder.press();
      await _started();
      expect(failures, [DictationFailure.notStarted]);
      expect(recorder.state, VoiceRecordState.recording); // запись жива

      await recorder.release();
      expect(capture.calls, ['start', 'stop']);
      expect(recorder.state, VoiceRecordState.preview);
      expect(recorder.transcript, '');
    });

    test('распознаватель сорвался посреди записи — тост, запись жива', () async {
      final failures = <DictationFailure>[];
      final (recorder, _, api, _) = await transcribingRig(onDictationFailed: failures.add);
      await recorder.press();
      await _started();

      api.fail(message: 'error_speech_recognizer_connection_invalidated');
      await _started();
      expect(failures, [DictationFailure.notStarted]);
      expect(recorder.state, VoiceRecordState.recording);
      expect(recorder.dictation!.listening, isFalse);

      await recorder.release();
      expect(recorder.state, VoiceRecordState.preview);
    });

    test('сбой в подготовке нажатия (плеер не остановился) — «не записалось», микрофон не заблокирован', () async {
      var failed = 0;
      final (recorder, capture, _, _) = await transcribingRig(onRecordFailed: () => failed++);
      addTearDown(recorder.dispose);
      final player = VoicePlayer.instance;
      VoicePlayer.instance = _BrokenPlayer();
      addTearDown(() => VoicePlayer.instance = player);

      await recorder.press();
      expect(failed, 1);
      expect(capture.calls, isEmpty);
      expect(recorder.state, VoiceRecordState.idle);

      VoicePlayer.instance = player;
      await recorder.press(); // блокировка снята — запись начинается
      expect(failed, 1);
      expect(capture.calls, ['start']);
      expect(recorder.state, VoiceRecordState.recording);
      await recorder.cancel();
    });

    test('сбой запроса права на микрофон — «не записалось», а не молчок', () async {
      var failed = 0;
      // Системный запрос права сорвался (в тесте системы нет — «отказано», и
      // объяснение отказа тоже бросает).
      final (recorder, capture, _, _) = await transcribingRig(
        onRecordFailed: () => failed++,
        onDenied: (_) async => throw StateError('permission dialog is gone'),
      );
      addTearDown(recorder.dispose);
      VoiceRecorder.debugMicrophoneGranted = false;
      addTearDown(() => VoiceRecorder.debugMicrophoneGranted = true);

      await recorder.press();
      expect(failed, 1);
      expect(capture.calls, isEmpty);
      expect(recorder.state, VoiceRecordState.idle);

      VoiceRecorder.debugMicrophoneGranted = true;
      await recorder.press(); // следующее нажатие — как обычно
      expect(failed, 1);
      expect(recorder.state, VoiceRecordState.recording);
      await recorder.cancel();
    });

    // Десктоп (Windows): доступ к микрофону отозвали в «Параметрах» уже после
    // проверки перед записью — плагин записи падает на старте. Канал desktop
    // на каждый mediaAccess отвечает по счёту: 1 — granted, дальше — [later]
    // (или [onCheck] — по номеру запроса).
    Future<(VoiceRecorder, FakeCapture)> revokedRig(
      String later, {
      Future<void> Function(bool permanently)? onDenied,
      void Function()? onRecordFailed,
      FutureOr<String?> Function(int check)? onCheck,
      bool autoDispose = true,
    }) async {
      var checks = 0;
      const desktop = MethodChannel('net.iperon.messenger/desktop');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(desktop, (call) async {
        if (call.method == 'mediaAccess') {
          final check = ++checks;
          return onCheck != null ? onCheck(check) : (check == 1 ? 'granted' : later);
        }
        return null;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(desktop, null));
      // Классическая запись (на Windows диктовки нет): хост теста — десктоп,
      // ветка без DeviceRepositories оканчивается сбоем старта.
      final rig = await transcribingRig(onDenied: onDenied ?? (_) async {}, onRecordFailed: onRecordFailed, dictationEnabled: () => false);
      if (autoDispose) addTearDown(rig.$1.dispose);
      VoiceRecorder.debugMicrophoneGranted = false;
      addTearDown(() => VoiceRecorder.debugMicrophoneGranted = true);
      return (rig.$1, rig.$2);
    }

    // Проверка после сбоя старта висит, пока тест не ответит: запрос 2 —
    // проверка первого нажатия, 3 и 4 — второе нажатие (право и проверка).
    FutureOr<String?> hangingCheck(int check, Completer<void> asked, Completer<String?> answer) {
      if (check == 2) {
        asked.complete();
        return answer.future;
      }
      return 'granted';
    }

    test('старт сорвался, а система уже не даёт микрофон — диалог доступа, а не «не записалось»', () async {
      var failed = 0;
      var denied = 0;
      final (recorder, capture) = await revokedRig('denied', onDenied: (_) async => denied++, onRecordFailed: () => failed++);

      await recorder.press();
      expect(denied, 1);
      expect(failed, 0);
      expect(capture.calls, isEmpty);
      expect(recorder.state, VoiceRecordState.idle);
    });

    test('старт сорвался, микрофон доступен — «не записалось»', () async {
      var failed = 0;
      var denied = 0;
      final (recorder, capture) = await revokedRig('granted', onDenied: (_) async => denied++, onRecordFailed: () => failed++);

      await recorder.press();
      expect(failed, 1);
      expect(denied, 0);
      expect(capture.calls, isEmpty);
      expect(recorder.state, VoiceRecordState.idle);
    });

    test('старт сорвался, микрофон отозван, диалог не показался — всё равно «не записалось»', () async {
      var failed = 0;
      final (recorder, _) = await revokedRig(
        'denied',
        onDenied: (_) async => throw StateError('permission dialog is gone'),
        onRecordFailed: () => failed++,
      );

      await recorder.press();
      expect(failed, 1);
    });

    test('пока проверяли микрофон, нажали снова — ответ прошлого нажатия ничего не показывает', () async {
      var failed = 0;
      var denied = 0;
      final asked = Completer<void>();
      final answer = Completer<String?>();
      final (recorder, _) = await revokedRig(
        'granted',
        onCheck: (check) => hangingCheck(check, asked, answer),
        onDenied: (_) async => denied++,
        onRecordFailed: () => failed++,
      );

      final first = recorder.press();
      await asked.future;
      // Блокировка нажатия снята — второе нажатие дошло до своего ответа
      // («не записалось»: микрофон доступен, старт на хосте теста срывается).
      await recorder.press();
      expect(failed, 1);
      expect(denied, 0);

      // Проверка первого нажатия ответила «отозван» — уже не про текущую запись.
      answer.complete('denied');
      await first;
      expect(denied, 0);
      expect(failed, 1);
    });

    test('чат закрыли, пока проверяли микрофон, — ни диалога, ни «не записалось»', () async {
      var failed = 0;
      var denied = 0;
      final asked = Completer<void>();
      final answer = Completer<String?>();
      final (recorder, _) = await revokedRig(
        'denied',
        onCheck: (check) => hangingCheck(check, asked, answer),
        onDenied: (_) async => denied++,
        onRecordFailed: () => failed++,
        autoDispose: false,
      );

      final press = recorder.press();
      await asked.future;
      recorder.dispose();
      answer.complete('denied');
      await press;
      expect(denied, 0);
      expect(failed, 0);
    });
  });

  group('конец записи', () {
    test('dispose во время записи — захват отменён', () async {
      final (recorder, capture, _, _) = await transcribingRig();
      await recorder.press();
      await _started();

      recorder.dispose();
      await _settled();
      expect(capture.calls, ['start', 'cancel']);
    });

    test('dispose с превью — без отмены захвата (запись уже закончена)', () async {
      final (recorder, capture, _, _) = await transcribingRig();
      await recorder.press();
      await _started();
      await recorder.release();

      recorder.dispose();
      await _settled();
      expect(capture.calls, ['start', 'stop']);
    });
  });

  group('остановка, обрыв и отправка превью', () {
    test('повторный тап по кругу и «Отмена» во время остановки — мимо: одна остановка, одно превью', () async {
      Object? failed;
      final (recorder, capture, _, _) = await transcribingRig(onRecordFailed: () => failed = true);
      addTearDown(recorder.dispose);
      await recorder.press();
      await _started();
      recorder.move(const Offset(0, -80));
      capture.stopGate = Completer<void>();

      final first = recorder.send();
      await Future<void>.delayed(Duration.zero);
      await recorder.send(); // второй тап по кругу
      await recorder.cancel(); // «Отмена» на «замке»
      await recorder.release();
      expect(capture.calls, ['start', 'stop']);
      expect(recorder.state, VoiceRecordState.locked); // запись на экране, пока натив останавливает

      capture.stopGate!.complete();
      await first;
      expect(failed, isNull);
      expect(recorder.state, VoiceRecordState.preview);
      expect(recorder.preview, isNotNull);
    });

    test('свайп влево и сразу отпустить — превью нет: отмена не уступает отпусканию', () async {
      final (recorder, capture, _, _) = await transcribingRig();
      addTearDown(recorder.dispose);
      await recorder.press();
      await _started();

      recorder.move(const Offset(-120, 0)); // отмена (асинхронная: гасит распознаватель)
      await recorder.release(); // палец отпущен сразу же
      await _settled();
      expect(capture.calls, ['start', 'cancel']);
      expect(recorder.preview, isNull);
      expect(recorder.state, VoiceRecordState.idle);
    });

    test('двумя пальцами — одна запись: параллельные нажатия не стартуют два захвата', () async {
      final (recorder, capture, _, _) = await transcribingRig();
      addTearDown(recorder.dispose);

      final first = recorder.press();
      final second = recorder.press(); // второй палец тем же кадром
      await Future.wait([first, second]);
      expect(capture.calls, ['start']);
      await recorder.cancel();
    });

    test('порция звука не дошла до моста — в голосовом дыра: «не записалось»', () async {
      Object? failed;
      final (recorder, capture, api, _) = await transcribingRig(onRecordFailed: () => failed = true);
      await recorder.press();
      await _started();

      api.feedError = PlatformException(code: 'channel', message: 'native is gone');
      capture.chunk(2048);
      await _settled();
      expect(failed, isTrue);
      expect(capture.calls, ['start', 'cancel']);
      expect(recorder.state, VoiceRecordState.idle);
      expect(recorder.preview, isNull);
    });

    test('жест отменила система во время запуска — начавшуюся запись сразу выбрасываем', () async {
      final (recorder, capture, _, _) = await transcribingRig();
      addTearDown(recorder.dispose);
      capture.startGate = Completer<void>();
      final pressing = recorder.press();
      await Future<void>.delayed(Duration.zero);

      await recorder.cancel(); // onPointerCancel: записи на экране ещё нет
      expect(recorder.state, VoiceRecordState.idle);

      capture.startGate!.complete();
      await pressing;
      await _settled();
      expect(capture.calls, ['start', 'cancel']);
      expect(recorder.state, VoiceRecordState.idle);
      expect(recorder.holdHint, isFalse); // не короткий тап — отмену не объясняют
    });

    test('новая запись ждёт всю отмену — и гашение распознавателя, и освобождение захвата', () async {
      final (recorder, capture, api, _) = await transcribingRig();
      addTearDown(recorder.dispose);
      await recorder.press();
      await _started();
      api.cancelGate = Completer<void>();
      final cancelling = recorder.cancel();
      await Future<void>.delayed(Duration.zero);
      expect(recorder.state, VoiceRecordState.idle);

      final pressing = recorder.press(); // сразу новая запись
      await Future<void>.delayed(Duration.zero);
      expect(capture.calls, ['start']); // отмену не закончили — не стартует

      api.cancelGate!.complete();
      await cancelling;
      await pressing;
      expect(capture.calls, ['start', 'cancel', 'start']); // старт — после отмены
      await recorder.cancel();
    });

    test('после таймаута старта нажатие заблокировано до конца уборки', () async {
      var failed = 0;
      final (recorder, capture, _, _) = await transcribingRig(onRecordFailed: () => failed++);
      addTearDown(recorder.dispose);
      capture.startGate = Completer<void>();
      capture.abandonGate = Completer<void>();
      final first = recorder.press(); // натив не отвечает — таймаут (200 мс)
      await Future<void>.delayed(const Duration(milliseconds: 260));
      expect(capture.calls, ['start', 'abandon']); // уборка началась и висит

      final second = recorder.press(); // повторное нажатие во время уборки
      await Future<void>.delayed(Duration.zero);
      expect(capture.calls, ['start', 'abandon']); // не стартовало на рекордере, которого заменят

      capture.abandonGate!.complete();
      await first;
      await second;
      expect(failed, 1);
      expect(capture.calls, ['start', 'abandon']);

      capture.startGate!.complete();
      capture.startGate = null;
      capture.abandonGate = null;
      await recorder.press(); // теперь можно
      expect(capture.calls, ['start', 'abandon', 'start']);
      await recorder.cancel();
    });

    test('последняя порция не дошла до моста уже после отпускания — превью нет, «не записалось»', () async {
      Object? failed;
      final (recorder, capture, api, _) = await transcribingRig(onRecordFailed: () => failed = true);
      addTearDown(recorder.dispose);
      await recorder.press();
      await _started();
      api
        ..feedGate = Completer<void>()
        ..feedError = PlatformException(code: 'channel', message: 'native is gone');
      capture.chunk(2048); // порция летит к мосту…
      final finishing = recorder.release(); // …а палец уже отпущен
      await Future<void>.delayed(Duration.zero);
      api.feedGate!.complete(); // …и не дошла

      await finishing;
      expect(failed, isTrue);
      expect(recorder.preview, isNull);
      expect(recorder.state, VoiceRecordState.idle);
    });

    test('порция прошлой записи сорвалась уже при новой — новую не трогает', () async {
      Object? failed;
      final (recorder, capture, api, _) = await transcribingRig(onRecordFailed: () => failed = true);
      addTearDown(recorder.dispose);
      await recorder.press();
      await _started();
      api.feedGate = Completer<void>();
      capture.chunk(2048); // порция первой записи летит к мосту…
      recorder.move(const Offset(-120, 0)); // …а запись отменили
      await _settled();

      await recorder.press(); // новая запись
      await _started();
      api
        ..feedError = PlatformException(code: 'channel', message: 'native is gone')
        ..feedGate!.complete(); // порция прошлой не дошла — уже при новой
      await _settled();
      expect(failed, isNull);
      expect(recorder.state, VoiceRecordState.recording);

      api
        ..feedError = null
        ..feedGate = null;
      await recorder.release();
      expect(recorder.state, VoiceRecordState.preview);
    });

    test('порция не долетела за отведённое время — превью нет, «не записалось»', () async {
      Object? failed;
      final (recorder, capture, api, _) = await transcribingRig(onRecordFailed: () => failed = true);
      addTearDown(recorder.dispose);
      await recorder.press();
      await _started();
      api.feedGate = Completer<void>(); // натив с порцией не отвечает
      capture.chunk(2048);

      await recorder.release();
      expect(failed, isTrue);
      expect(recorder.preview, isNull);
      expect(recorder.state, VoiceRecordState.idle);
    });

    test('захват не отменяется — плагин не поддался: рекордер заменяют', () async {
      final (recorder, capture, _, _) = await transcribingRig();
      addTearDown(recorder.dispose);
      var created = 0;
      // Конструктор AudioRecorder открывает канал: новый экземпляр — новый «create».
      const record = MethodChannel('com.llfbandit.record/messages');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(record, (call) async {
        if (call.method == 'create') created++;
        return switch (call.method) {
          'isRecording' => true,
          'getAmplitude' => {'current': -20.0, 'max': -10.0},
          _ => null,
        };
      });
      await recorder.press();
      await _started();
      created = 0; // плагин заводит рекордер лениво — считаем только замену
      capture.cancelResult = false;

      await recorder.cancel();
      expect(created, 1); // микрофон мог остаться занят — рекордер новый
      expect(recorder.state, VoiceRecordState.idle);
    });

    test('чат закрыли, пока запись останавливалась — файл стёрт, без превью и без «не записалось»', () async {
      Object? failed;
      final (recorder, capture, _, _) = await transcribingRig(onRecordFailed: () => failed = true);
      capture.stopPath = '/tmp/iperon-late-preview-test.m4a';
      File(capture.stopPath!).writeAsStringSync('voice');
      await recorder.press();
      await _started();
      capture.stopGate = Completer<void>();
      final finishing = recorder.release();
      await Future<void>.delayed(Duration.zero);

      recorder.dispose();
      capture.stopGate!.complete();
      await finishing;
      await _settled();
      expect(failed, isNull);
      expect(recorder.state, VoiceRecordState.idle);
      expect(recorder.preview, isNull);
      expect(File(capture.stopPath!).existsSync(), isFalse);
    });

    test('захват завис на остановке — «не записалось», захват брошен', () async {
      Object? failed;
      final (recorder, capture, _, _) = await transcribingRig(onRecordFailed: () => failed = true);
      addTearDown(recorder.dispose);
      capture.stopGate = Completer<void>();
      await recorder.press();
      await _started();

      await recorder.release();
      expect(failed, isTrue);
      expect(capture.calls, ['start', 'stop', 'abandon']);
      expect(recorder.state, VoiceRecordState.idle);
      expect(recorder.preview, isNull);
    });

    test('поток звука оборвался сам — «не записалось», захват отменён', () async {
      Object? failed;
      final (recorder, capture, _, _) = await transcribingRig(onRecordFailed: () => failed = true);
      await recorder.press();
      await _started();

      capture.lose();
      await _settled();
      expect(failed, isTrue);
      expect(capture.calls, ['start', 'cancel']);
      expect(recorder.state, VoiceRecordState.idle);
      expect(recorder.transcribing, isFalse);
      expect(recorder.dictation!.listening, isFalse);
    });

    test('поток кончился во время нашей остановки — не потеря', () async {
      Object? failed;
      final (recorder, capture, _, _) = await transcribingRig(onRecordFailed: () => failed = true);
      capture.stopGate = Completer<void>();
      await recorder.press();
      await _started();
      final finishing = recorder.release();
      await Future<void>.delayed(Duration.zero);

      capture.lose(); // плагин закрыл поток, отвечая на наш stop
      capture.stopGate!.complete();
      await finishing;
      expect(failed, isNull);
      expect(recorder.state, VoiceRecordState.preview);
    });

    test('цель «Текст» не появляется и в классической записи: распознавателю звук отдаёт запись', () async {
      final (recorder, capture, _, _) = await transcribingRig();
      // Первое нажатие после запуска: распознаватель ещё готовился — запись
      // классическая, а готов он уже к жесту.
      expect(recorder.dictation!.ready, isTrue);

      recorder.state = VoiceRecordState.recording; // натив записи не трогаем
      recorder.move(const Offset(-70, -95)); // диагональ к бывшей цели «Текст»
      expect(recorder.dictating, isFalse);
      expect(recorder.state, VoiceRecordState.locked); // как без диктовки: вверх — «замок»
      expect(capture.calls, isEmpty);
      recorder.state = VoiceRecordState.idle;
    });

    test('отправка превью сорвалась — объяснено, превью остаётся: можно повторить', () async {
      var attempts = 0;
      var explained = 0;
      final (recorder, capture, _, _) = await transcribingRig(
        onSend: (_, _, _) async {
          if (++attempts == 1) throw StateError('chat is closed');
        },
        onSendFailed: () => explained++,
      );
      addTearDown(recorder.dispose);
      await recorder.press();
      await _started();
      await recorder.release();

      await recorder.sendPreview();
      expect(attempts, 1);
      expect(explained, 1); // молчать нельзя: пользователь считает, что ушло
      expect(recorder.preview, isNotNull);
      expect(recorder.state, VoiceRecordState.preview);

      await recorder.sendPreview();
      expect(attempts, 2);
      expect(explained, 1);
      expect(recorder.preview, isNull);
      expect(recorder.state, VoiceRecordState.idle);
    });

    test('отправка недоступна (slow mode) — молча, превью остаётся', () async {
      var attempts = 0;
      var canSend = false;
      final (recorder, _, _, _) = await transcribingRig(onSend: (_, _, _) async => attempts++, canSend: () => canSend);
      addTearDown(recorder.dispose);
      await recorder.press();
      await _started();
      await recorder.release();

      await recorder.sendPreview();
      expect(attempts, 0);
      expect(recorder.preview, isNotNull);

      canSend = true;
      await recorder.sendPreview();
      expect(attempts, 1);
      expect(recorder.preview, isNull);
    });

    test('отправить превью, пока идёт подготовка нажатия, нельзя: отправка не закончится поверх новой записи', () async {
      final gate = Completer<void>();
      var sent = 0;
      final (recorder, capture, _, _) = await transcribingRig(onSend: (_, _, _) async => sent++);
      addTearDown(recorder.dispose);
      await recorder.press();
      await _started();
      await recorder.release(); // превью
      final player = VoicePlayer.instance;
      VoicePlayer.instance = _SlowPlayer(gate); // подготовка нажатия висит на остановке плеера
      addTearDown(() => VoicePlayer.instance = player);

      final pressing = recorder.press();
      await Future<void>.delayed(Duration.zero);
      await recorder.sendPreview(); // …и сразу «отправить»
      expect(sent, 0);

      gate.complete();
      await pressing;
      expect(sent, 0);
      expect(recorder.preview, isNull); // старое превью сменила новая запись
      expect(capture.calls, ['start', 'stop', 'start']);
      expect(recorder.state, VoiceRecordState.recording);
      await recorder.cancel();
    });

    test('об отправке превью сообщается один раз — и только когда сообщение в очереди', () async {
      var sent = 0;
      var allowed = false;
      final (recorder, _, _, _) = await transcribingRig(
        onSend: (_, _, _) async {
          if (!allowed) throw StateError('offline');
        },
        onPreviewSent: () => sent++,
      );
      addTearDown(recorder.dispose);
      await recorder.press();
      await _started();
      await recorder.release();

      await recorder.sendPreview(); // не ушло — превью остаётся
      expect(sent, 0);
      expect(recorder.preview, isNotNull);
      allowed = true;
      await recorder.sendPreview();
      expect(sent, 1);
      expect(recorder.preview, isNull);
    });

    test('превью удалено корзиной — об отправке не сообщается', () async {
      var sent = 0;
      final (recorder, _, _, _) = await transcribingRig(onPreviewSent: () => sent++);
      addTearDown(recorder.dispose);
      await recorder.press();
      await _started();
      await recorder.release();

      await recorder.discardPreview();
      expect(sent, 0);
    });

    test('пока превью отправляется — удалить его и записать новое нельзя', () async {
      final gate = Completer<void>();
      final (recorder, capture, _, _) = await transcribingRig(onSend: (_, _, _) => gate.future);
      addTearDown(recorder.dispose);
      await recorder.press();
      await _started();
      await recorder.release();

      final sending = recorder.sendPreview();
      await Future<void>.delayed(Duration.zero);
      await recorder.press(); // новая запись
      await recorder.discardPreview();
      expect(capture.calls, ['start', 'stop']);
      expect(recorder.preview, isNotNull);

      gate.complete();
      await sending;
      expect(recorder.preview, isNull);
      await recorder.press(); // теперь можно
      expect(capture.calls, ['start', 'stop', 'start']);
      await recorder.cancel();
    });

    test('закрытие чата останавливает проигрывание превью', () async {
      final (recorder, _, _, _) = await transcribingRig();
      await recorder.press();
      await _started();
      await recorder.release();
      VoicePlayer.instance.currentID = recorder.preview!.id; // играет

      recorder.dispose();
      expect(VoicePlayer.instance.currentID, isNull);
    });
  });

  group('без отдачи звука (Android)', () {
    test('нажатие идёт классическим путём: захват потоком не трогают', () async {
      final (recorder, capture, _, _) = await transcribingRig(fed: false);
      await recorder.press();
      expect(capture.calls, isEmpty);
      expect(recorder.transcribing, isFalse);
      expect(recorder.dictation!.fed, isFalse);
    });

    // Плагин записи сохраняет классическое голосовое по stop (натив записи в
    // тесте не пишет — путь известен заранее).
    const classicPath = '/tmp/iperon-classic-preview-test.m4a';

    void answerClassicStop() {
      const record = MethodChannel('com.llfbandit.record/messages');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        record,
        (call) async => call.method == 'stop' ? classicPath : null,
      );
    }

    test('классическую запись отправить нельзя (slow mode) — остаётся превью, а не пропадает', () async {
      var canSend = false;
      var sent = 0;
      final (recorder, _, _, _) = await transcribingRig(fed: false, onSend: (_, _, _) async => sent++, canSend: () => canSend);
      addTearDown(recorder.dispose);
      recorder
        ..debugMarkVoiceRunning()
        ..state = VoiceRecordState.recording;
      answerClassicStop();

      await recorder.send(); // отпустили палец
      expect(sent, 0);
      expect(recorder.preview?.path, classicPath);
      expect(recorder.state, VoiceRecordState.preview);
      expect(recorder.transcribing, isFalse);

      canSend = true;
      await recorder.sendPreview();
      expect(sent, 1);
      expect(recorder.preview, isNull);
    });

    test('классическую запись отправить не вышло — остаётся превью: можно повторить', () async {
      var attempts = 0;
      var explained = 0;
      final (recorder, _, _, _) = await transcribingRig(
        fed: false,
        onSend: (_, _, _) async {
          if (++attempts == 1) throw StateError('offline');
        },
        onSendFailed: () => explained++,
      );
      addTearDown(recorder.dispose);
      recorder
        ..debugMarkVoiceRunning()
        ..state = VoiceRecordState.recording;
      answerClassicStop();

      await recorder.send();
      expect(attempts, 1);
      expect(explained, 1); // пользователь считает, что ушло
      expect(recorder.preview?.path, classicPath);
      expect(recorder.state, VoiceRecordState.preview);

      await recorder.sendPreview();
      expect(attempts, 2);
      expect(explained, 1);
      expect(recorder.preview, isNull);
    });

    test('чат закрыли, пока классическая запись останавливалась, — файл стёрт, превью нет', () async {
      File(classicPath).writeAsStringSync('voice');
      final (recorder, _, _, _) = await transcribingRig(fed: false, canSend: () => false);
      recorder
        ..debugMarkVoiceRunning()
        ..state = VoiceRecordState.recording;
      final stopGate = Completer<void>();
      const record = MethodChannel('com.llfbandit.record/messages');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(record, (call) async {
        if (call.method == 'stop') {
          await stopGate.future;
          return classicPath;
        }
        return null;
      });

      final sending = recorder.send();
      await Future<void>.delayed(Duration.zero);
      recorder.dispose();
      stopGate.complete();
      await sending;
      await _settled();
      expect(recorder.preview, isNull);
      expect(File(classicPath).existsSync(), isFalse);
    });

    test('закрытие чата стирает файл оставшегося классического превью', () async {
      File(classicPath).writeAsStringSync('voice');
      final (recorder, _, _, _) = await transcribingRig(fed: false, canSend: () => false);
      recorder
        ..debugMarkVoiceRunning()
        ..state = VoiceRecordState.recording;
      answerClassicStop();

      await recorder.send();
      expect(recorder.preview?.path, classicPath);

      recorder.dispose();
      await _settled();
      expect(File(classicPath).existsSync(), isFalse);
    });
  });
}
