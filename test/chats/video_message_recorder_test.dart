import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/screens/chats/video_message_recorder.dart';
import 'package:messenger/screens/chats/voice_recorder.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:permission_handler/permission_handler.dart';

import 'fake_video_capture.dart';
import 'fake_video_transcoder.dart';

// План 32 (видео-сообщения), шаг 6: запись видео-сообщения на фейках камеры
// и нативной части — жесты, клипы при смене камеры, сбои; режим кнопки и окно
// тапа в `VoiceRecorder`.

Future<void> _ms(int milliseconds) => Future<void>.delayed(Duration(milliseconds: milliseconds));

/// Значок кнопки в слоте (22): `find.byIcon` не знает `FaIcon`.
Finder _slotIcon(FaIconData icon) => find.byWidgetPredicate((w) => w is FaIcon && w.icon == icon.data && w.size == 22);

const _style = VoiceRecorderStyle(
  primary: Color(0xFF2C64F6),
  onPrimary: m.Colors.white,
  text: m.Colors.black,
  secondary: m.Colors.grey,
  danger: m.Colors.red,
  surface: m.Colors.white,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const record = MethodChannel('com.llfbandit.record/messages');
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  late FakeVideoTranscoder transcoder;

  /// Права по `Permission.value` (1 — дано, 0 — нет); тесты меняют.
  final granted = {Permission.microphone.value: 1, Permission.camera.value: 1};

  final sent = <VideoMessagePreview>[];
  final denied = <bool>[];
  var failed = 0;
  var sendFailed = 0;
  var clip = 0;

  setUp(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    FlutterImageCompressPlatform.instance = PassthroughCompress();
    final dir = await Directory.systemTemp.createTemp('vm_video_recorder');
    transcoder = FakeVideoTranscoder(messenger, dir);
    sent.clear();
    denied.clear();
    failed = 0;
    sendFailed = 0;
    clip = 0;
    granted[Permission.microphone.value] = 1;
    granted[Permission.camera.value] = 1;
    // Времени мало: порог и предел записи, окно тапа.
    VideoMessageRecorder.minDuration = const Duration(milliseconds: 150);
    VideoMessageRecorder.maxDuration = const Duration(seconds: 60);
    VideoMessageRecorder.debugPermissionsGranted = true;
    VideoMessageRecorder.debugReset();
    VideoMessageRecorder.debugNewPath = () async => '${dir.path}/clip_${clip++}.mp4';
    VoiceRecorder.tapWindow = const Duration(milliseconds: 20);
    VoiceRecorder.debugMicrophoneGranted = false;
    // Конструктор `VoiceRecorder` сам открывает канал плагина записи.
    messenger.setMockMethodCallHandler(record, (call) async => null);
    messenger.setMockMethodCallHandler(permissions, (call) async {
      switch (call.method) {
        case 'checkPermissionStatus':
          return granted[call.arguments] ?? 1;
        case 'requestPermissions':
          return {for (final id in (call.arguments as List).cast<int>()) id: granted[id] ?? 1};
      }
      return null;
    });
    await transcoder.install();
  });

  tearDown(() async {
    transcoder.uninstall();
    messenger.setMockMethodCallHandler(permissions, null);
    messenger.setMockMethodCallHandler(record, null);
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), null);
    FlutterImageCompressPlatform.instance = UnsupportedFlutterImageCompress();
    await getIt.reset();
    // Плагин записи освобождается асинхронно после dispose рекордера; его
    // сбой логируется — логгер должен ещё быть.
    getIt.registerSingleton<Logger>(Logger());
    await transcoder.dir.delete(recursive: true);
  });

  /// Пара рекордеров чата: голосовой с видеорежимом поверх фейковой камеры.
  Future<VoiceRecorder> pair(
    FakeVideoCapture capture, {
    bool Function()? videoAvailable,
    bool Function()? canSend,
    bool Function()? canStart,
    bool failSend = false,
    bool mirrorFrontCamera = true,
  }) async {
    final videoRecorder = VideoMessageRecorder(
      onSend: (preview) async {
        if (failSend) throw StateError('send');
        sent.add(preview);
      },
      onDenied: ({required permanently, required camera}) async => denied.add(camera),
      initialShape: () => models.VideoMessageShape.star,
      saveShape: (_) async {},
      canSend: canSend,
      canStart: canStart,
      onRecordFailed: () => failed++,
      onSendFailed: () => sendFailed++,
      capture: capture,
      mirrorFrontCamera: mirrorFrontCamera,
    );
    return VoiceRecorder(
      onSend: (_, _, _) async {},
      onDenied: (_) async {},
      onRecordFailed: () => failed++,
      video: videoRecorder,
      videoAvailable: videoAvailable,
      canStart: canStart,
    );
  }

  /// Закрыть чат: оба рекордера, и дать плагину записи освободиться, пока
  /// его канал ещё отвечает.
  Future<void> close(VoiceRecorder voice) async {
    voice.video!.dispose();
    voice.dispose();
    await _ms(20);
  }

  /// Короткий тап по микрофону: переключает микрофон ↔ камера.
  Future<void> tap(VoiceRecorder voice) async {
    final press = voice.press();
    await voice.release();
    await press;
  }

  /// Видеорежим и палец на кнопке: пишет. Возвращённое — дождаться конца
  /// нажатия (отпускания, отправки).
  Future<Future<void> Function()> recording(VoiceRecorder voice) async {
    if (!voice.videoMode) await tap(voice);
    final press = voice.press();
    await _ms(60);
    expect(voice.video!.state, VideoRecordState.recording);
    Future<void> done() => press;
    return done;
  }

  /// Ждёт [condition] (остановка клипа и подготовка файла асинхронны).
  Future<void> until(bool Function() condition) async {
    for (var i = 0; i < 200 && !condition(); i++) {
      await _ms(10);
    }
    expect(condition(), isTrue, reason: 'условие не наступило');
  }

  group('режим кнопки и окно тапа', () {
    test('тап переключает микрофон ↔ камеру туда и обратно, ничего не записывая', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      await tap(voice);
      expect(voice.videoMode, isTrue);
      await tap(voice);
      expect(voice.videoMode, isFalse);
      expect(capture.clips, isEmpty);
      expect(denied, isEmpty, reason: 'права на тап не спрашиваются');
      expect(voice.video!.state, VideoRecordState.idle);
      await close(voice);
    });

    test('удержание в видеорежиме пишет видео, отпущенный палец отправляет', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      expect(capture.settings.single.front, isTrue);
      expect(capture.settings.single.mute, isFalse);
      expect(voice.state, VoiceRecordState.idle, reason: 'голосовое не пишется');
      await _ms(200);
      await voice.release();
      await done();
      expect(sent, hasLength(1));
      expect(sent.single.shape, models.VideoMessageShape.star, reason: 'форма сообщения — выбранная на устройстве');
      final args = transcoder.compressArgs;
      expect(args['path'], capture.clips.single);
      expect(args['mirror'], isTrue, reason: 'фронтальная камера');
      expect(args['mute'], isFalse);
      // Отправляется перекодированный файл, а не запись камеры.
      expect(sent.single.video.path, args['out']);
      expect(sent.single.video.thumbPath, isNotEmpty);
      expect(voice.video!.state, VideoRecordState.idle);
      expect(voice.videoMode, isTrue, reason: 'режим после записи не сбрасывается');
      await close(voice);
    });

    test('флаг выключен: окно тапа нет, тап не переключает — удержание пишет голосовое', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture, videoAvailable: () => false);
      VoiceRecorder.debugMicrophoneGranted = true;
      final press = voice.press();
      await voice.release();
      await press;
      expect(voice.videoMode, isFalse);
      expect(capture.clips, isEmpty);
      // Нажатие пошло путём голосового (в тесте он падает на нативной части
      // десктопа — здесь нет базы устройства): сбой — его, не видео.
      expect(failed, 1);
      expect(voice.video!.state, VideoRecordState.idle);
      await close(voice);
    });

    test('флаг выключили, пока выбран видеорежим: кнопка снова микрофон, идущая запись не рвётся', () async {
      final capture = FakeVideoCapture();
      var on = true;
      final voice = await pair(capture, videoAvailable: () => on);
      await tap(voice);
      expect(voice.videoMode, isTrue);
      on = false;
      expect(voice.videoMode, isFalse);

      on = true;
      await tap(voice);
      final done = await recording(voice);
      on = false;
      expect(voice.video!.state, VideoRecordState.recording);
      await _ms(200);
      await voice.release();
      await done();
      expect(sent, hasLength(1));
      await close(voice);
    });

    test('второй палец на кнопке не стартует вторую запись', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      await tap(voice);
      final first = voice.press();
      await voice.press(); // в окне тапа
      await _ms(60);
      await voice.press(); // пока камера пишет
      await _ms(200);
      await voice.release();
      await first;
      expect(capture.clips, hasLength(1));
      expect(sent, hasLength(1));
      await close(voice);
    });

    test('отпущен, пока камера запускалась, — запись слишком короткая, отбрасывается', () async {
      final capture = FakeVideoCapture()..startGate = Completer();
      final voice = await pair(capture);
      await tap(voice);
      final press = voice.press();
      await _ms(60);
      expect(voice.video!.state, VideoRecordState.starting);
      await voice.release();
      capture.startGate!.complete();
      await press;
      expect(sent, isEmpty);
      expect(voice.video!.holdHint, isTrue);
      expect(voice.video!.state, VideoRecordState.idle);
      await close(voice);
    });

    test('новичку нельзя — ни тап, ни запись', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture, canStart: () => false);
      await tap(voice);
      expect(voice.videoMode, isFalse);
      final press = voice.press();
      await _ms(60);
      await voice.release();
      await press;
      expect(capture.clips, isEmpty);
      await close(voice);
    });
  });

  group('жесты', () {
    test('влево — отмена: экран закрывается сразу, клип стирается, камера закрыта', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      voice.move(const Offset(-60, 0));
      voice.move(const Offset(-60, 0));
      expect(voice.video!.state, VideoRecordState.idle);
      await done();
      await voice.release(); // отпускание вслед за свайпом — не отправка
      expect(sent, isEmpty);
      expect(capture.releases, greaterThanOrEqualTo(1));
      await until(() => !File(capture.clips.single).existsSync());
      await close(voice);
    });

    test('вверх — блокировка: отпущенный палец не отправляет, тап по кругу отправляет', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      voice.move(const Offset(0, -80));
      expect(voice.video!.state, VideoRecordState.locked);
      await _ms(200);
      await voice.release();
      await done();
      expect(voice.video!.state, VideoRecordState.locked, reason: 'на «замке» пишет без пальца');
      expect(sent, isEmpty);
      await voice.send();
      expect(sent, hasLength(1));
      expect(voice.video!.state, VideoRecordState.idle);
      await close(voice);
    });

    test('авто-стоп на пределе длительности: с пальцем — отправляет, на «замке» — заготовка', () async {
      VideoMessageRecorder.maxDuration = const Duration(milliseconds: 250);
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      // Палец на кнопке: запись останавливается сама и уходит.
      await until(() => sent.length == 1);
      expect(voice.video!.state, VideoRecordState.idle);
      await voice.release(); // палец подняли после авто-стопа
      await done();
      expect(sent, hasLength(1));

      final again = voice.press();
      await _ms(60);
      voice.move(const Offset(0, -80));
      await until(() => voice.video!.state == VideoRecordState.preview);
      expect(sent, hasLength(1));
      await again;
      await voice.release();
      expect(sent, hasLength(1));
      await voice.video!.sendPreview();
      expect(sent, hasLength(2));
      await close(voice);
    });

    test('короче порога — отбрасывается с подсказкой', () async {
      VideoMessageRecorder.minDuration = const Duration(milliseconds: 300);
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      await _ms(120);
      await voice.release();
      await done();
      expect(sent, isEmpty);
      expect(failed, 0, reason: 'короткий тап — не сбой');
      expect(voice.video!.holdHint, isTrue);
      expect(voice.video!.state, VideoRecordState.idle);
      await close(voice);
    });
  });

  group('клипы при смене камеры и звука', () {
    test('смена камеры режет запись: второй клип с другой камерой, склейка при подготовке', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      await _ms(120);
      await voice.video!.flipCamera();
      expect(capture.settings.map((s) => s.front), [true, false]);
      expect(voice.video!.state, VideoRecordState.recording);
      await _ms(120);
      await voice.release();
      await done();
      final args = transcoder.compressArgs;
      expect(args['path'], capture.clips[0]);
      expect(args['join'], [capture.clips[1]]);
      expect(args['mirror'], isFalse, reason: 'запись со сменой камеры уходит неотражённой');
      expect(voice.video!.front, isFalse);
      await close(voice);
    });

    test('звук: остаётся, если хоть один клип с ним; без звука — только если все', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      await _ms(120);
      await voice.video!.toggleMute();
      expect(capture.settings.map((s) => s.mute), [false, true]);
      await _ms(120);
      await voice.release();
      await done();
      expect(transcoder.compressArgs['mute'], isFalse);

      // Запись без звука, смена камеры — все клипы без звука.
      final again = voice.press();
      await _ms(120);
      expect(capture.settings.last.mute, isTrue, reason: 'выключенный звук помнится до следующей записи');
      await voice.video!.flipCamera();
      await _ms(120);
      await voice.release();
      await again;
      expect(transcoder.compressArgs['mute'], isTrue);
      await close(voice);
    });

    test('следующий клип не начался — записанное остаётся заготовкой, не сбоем', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      await _ms(200);
      capture.failStart = true;
      await voice.video!.flipCamera();
      expect(voice.video!.state, VideoRecordState.preview);
      expect(failed, 0);
      expect(sent, isEmpty);
      expect(voice.video!.preview!.video.path, transcoder.compressArgs['out']);
      await done();
      await voice.release();
      await close(voice);
    });

    test('клип перед переключением не остановился — записанное остаётся заготовкой, не отправляется', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      await _ms(120);
      await voice.video!.flipCamera();
      await _ms(120);
      capture.loseOnStop = true;
      await voice.video!.flipCamera();
      // Второй клип потерян, первый цел: запись неполная — заготовка, камера закрыта.
      expect(voice.video!.state, VideoRecordState.preview);
      expect(capture.opened, isFalse);
      expect(capture.settings, hasLength(2), reason: 'новый клип после потери не начинался');
      expect(sent, isEmpty);
      expect(failed, 0);
      expect(transcoder.compressArgs['path'], capture.clips[0]);
      await done();
      await voice.release();
      await close(voice);
    });

    test('последний клип не остановился при отпускании — заготовка, а не отправка недописанного', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      await _ms(120);
      await voice.video!.flipCamera();
      await _ms(120);
      capture.loseOnStop = true;
      await voice.release();
      await done();
      expect(voice.video!.state, VideoRecordState.preview);
      expect(sent, isEmpty);
      expect(failed, 0);
      expect(transcoder.compressArgs['join'], isNull);
      // Заготовку можно отправить вручную.
      await voice.video!.sendPreview();
      expect(sent, hasLength(1));
      await close(voice);
    });

    test('после отправки подготовленные файлы стираются — сообщение держит свою копию', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      await _ms(120);
      await voice.release();
      await done();
      // Стирание файла — асинхронное.
      await _ms(30);
      final video = sent.single.video;
      expect(File(video.path).existsSync(), isFalse);
      expect(video.thumbPath.isNotEmpty, isTrue);
      expect(File(video.thumbPath).existsSync(), isFalse);
      expect(voice.video!.preview, isNull);
      await close(voice);
    });

    test('отмена, пока камера запускалась, — запись не начинается, камера закрыта', () async {
      final capture = FakeVideoCapture()..startGate = Completer();
      final voice = await pair(capture);
      await tap(voice);
      final press = voice.press();
      await _ms(60);
      expect(voice.video!.state, VideoRecordState.starting);
      await voice.video!.cancel();
      capture.startGate!.complete();
      await press;
      expect(voice.video!.state, VideoRecordState.idle);
      expect(voice.video!.active, isFalse);
      expect(capture.opened, isFalse, reason: 'камера закрыта');
      expect(sent, isEmpty);
      expect(failed, 0);
      await close(voice);
    });

    test('свернули приложение, пока камера запускалась, — запись не начинается и не ручается', () async {
      final capture = FakeVideoCapture()..startGate = Completer();
      final voice = await pair(capture);
      await tap(voice);
      final press = voice.press();
      await _ms(60);
      expect(voice.video!.state, VideoRecordState.starting);
      voice.video!.didChangeAppLifecycleState(AppLifecycleState.paused);
      capture.startGate!.complete();
      await press;
      expect(voice.video!.state, VideoRecordState.idle);
      expect(voice.video!.holdHint, isFalse, reason: 'подсказка «удерживайте» тут ни при чём');
      expect(capture.opened, isFalse, reason: 'камера закрыта');
      expect(sent, isEmpty);
      expect(failed, 0);
      await close(voice);
    });
  });

  group('сбои и завершение', () {
    test('камера не открылась — сбой записи, кнопка снова свободна', () async {
      final capture = FakeVideoCapture()..failStart = true;
      final voice = await pair(capture);
      await tap(voice);
      await voice.press();
      expect(failed, 1);
      expect(voice.video!.state, VideoRecordState.idle);
      expect(capture.releases, 1);
      capture.failStart = false;
      final done = await recording(voice);
      await _ms(200);
      await voice.release();
      await done();
      expect(sent, hasLength(1));
      await close(voice);
    });

    test('запись оборвалась (свернули приложение) — записанное остаётся заготовкой', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      await _ms(200);
      voice.video!.didChangeAppLifecycleState(AppLifecycleState.paused);
      await until(() => voice.video!.state == VideoRecordState.preview);
      expect(sent, isEmpty);
      expect(failed, 0);
      expect(voice.video!.preview!.video.path, transcoder.compressArgs['out']);
      await done();
      await voice.release();

      // Тап при показанной заготовке переключает режим, заготовка остаётся.
      await tap(voice);
      expect(voice.videoMode, isFalse);
      expect(voice.video!.state, VideoRecordState.preview);

      // Новая запись заменяет заготовку: её файл стирается.
      final old = voice.video!.preview!.video.path;
      await tap(voice);
      final again = voice.press();
      await _ms(60);
      expect(File(old).existsSync(), isFalse);
      await voice.video!.cancel();
      await again;
      await close(voice);
    });

    test('stop не вернул файл — «не записалось»', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      capture.loseOnStop = true;
      await _ms(200);
      await voice.release();
      await done();
      expect(failed, 1);
      expect(sent, isEmpty);
      expect(voice.video!.state, VideoRecordState.idle);
      await close(voice);
    });

    test('отмена во время подготовки файла — ничего не отправляется и не ручается', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      await _ms(200);
      transcoder.compressGate = Completer();
      final releasing = voice.release();
      await until(() => transcoder.compressing);
      expect(voice.video!.state, VideoRecordState.preparing);
      await voice.video!.cancel();
      transcoder.compressGate!.complete();
      await done();
      await releasing;
      expect(sent, isEmpty);
      expect(failed, 0);
      expect(voice.video!.state, VideoRecordState.idle);
      await close(voice);
    });

    test('отправить сейчас нельзя — заготовка; отправка кнопкой, когда можно', () async {
      final capture = FakeVideoCapture();
      var canSend = false;
      final voice = await pair(capture, canSend: () => canSend);
      final done = await recording(voice);
      await _ms(200);
      await voice.release();
      await done();
      expect(voice.video!.state, VideoRecordState.preview);
      expect(sent, isEmpty);
      await voice.video!.sendPreview();
      expect(sent, isEmpty);
      canSend = true;
      await voice.video!.sendPreview();
      expect(sent, hasLength(1));
      expect(voice.video!.state, VideoRecordState.idle);
      await close(voice);
    });

    test('отправка сорвалась — заготовка остаётся, чат узнаёт', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture, failSend: true);
      final done = await recording(voice);
      await _ms(200);
      await voice.release();
      await done();
      expect(sendFailed, 1);
      expect(voice.video!.state, VideoRecordState.preview);
      expect(File(voice.video!.preview!.video.path).existsSync(), isTrue);
      await voice.video!.discardPreview();
      expect(voice.video!.state, VideoRecordState.idle);
      await close(voice);
    });

    test('нет права на камеру — onDenied(camera), запись не начинается', () async {
      granted[Permission.camera.value] = 0;
      VideoMessageRecorder.debugPermissionsGranted = false;
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      await tap(voice);
      await voice.press();
      expect(denied, [true]);
      expect(capture.clips, isEmpty);
      expect(voice.video!.state, VideoRecordState.idle);
      await close(voice);
    });

    test('нет права на микрофон — onDenied без камеры', () async {
      granted[Permission.microphone.value] = 0;
      VideoMessageRecorder.debugPermissionsGranted = false;
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      await tap(voice);
      await voice.press();
      expect(denied, [false]);
      expect(capture.clips, isEmpty);
      await close(voice);
    });

    test('dispose во время записи освобождает камеру и стирает клипы', () async {
      final capture = FakeVideoCapture();
      final voice = await pair(capture);
      final done = await recording(voice);
      final clipPath = capture.clips.single;
      voice.video!.dispose();
      voice.dispose();
      await done();
      await until(() => capture.releases >= 1 && !File(clipPath).existsSync());
      expect(capture.opened, isFalse);
      expect(sent, isEmpty);
    });
  });

  testWidgets('значок кнопки: тап меняет микрофон на камеру и обратно', (tester) async {
    final capture = FakeVideoCapture();
    final voice = await pair(capture);
    await tester.pumpWidget(
      m.MaterialApp(
        home: m.Scaffold(
          body: m.Overlay(
            initialEntries: [
              m.OverlayEntry(
                builder: (_) => Align(
                  alignment: Alignment.bottomRight,
                  child: SizedBox(
                    width: 44,
                    height: 34,
                    child: VoiceRecordButton(recorder: voice, style: _style),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // Кадр + post-frame, в котором OverlayPortal.show().
    await tester.pump();
    await tester.pump();
    expect(_slotIcon(FontAwesomeIcons.microphone), findsOneWidget);

    await tester.tap(find.byType(VoiceRecordButton));
    await tester.pump(const Duration(milliseconds: 30));
    await tester.pumpAndSettle();
    expect(voice.videoMode, isTrue);
    expect(_slotIcon(FontAwesomeIcons.video), findsOneWidget);
    expect(_slotIcon(FontAwesomeIcons.microphone), findsNothing);
    expect(capture.clips, isEmpty);

    await tester.tap(find.byType(VoiceRecordButton));
    await tester.pump(const Duration(milliseconds: 30));
    await tester.pumpAndSettle();
    expect(voice.videoMode, isFalse);
    expect(_slotIcon(FontAwesomeIcons.microphone), findsOneWidget);
    voice.video!.dispose();
    voice.dispose();
  });
}
