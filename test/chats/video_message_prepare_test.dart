import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/video_prepare.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';

import 'fake_video_transcoder.dart';

// План 32 (видео-сообщения), шаг 5: подготовка записи камеры — центральный
// квадрат, отражение фронталки, параметры сжатия; нативный канал на фейке.

/// Кадр 60×80 (как запись 480×640): левая половина красная, правая синяя.
Future<Uint8List> _halfRedHalfBluePng() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(const ui.Rect.fromLTWH(0, 0, 30, 80), ui.Paint()..color = const ui.Color(0xFFFF0000));
  canvas.drawRect(const ui.Rect.fromLTWH(30, 0, 30, 80), ui.Paint()..color = const ui.Color(0xFF0000FF));
  final image = await recorder.endRecording().toImage(60, 80);
  try {
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

Future<({int width, int height, ui.Color left})> _leftPixel(File file) async {
  final codec = await ui.instantiateImageCodec(await file.readAsBytes());
  final image = (await codec.getNextFrame()).image;
  try {
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
    final i = (image.height ~/ 2 * image.width + 4) * 4;
    return (width: image.width, height: image.height, left: ui.Color.fromARGB(255, bytes[i], bytes[i + 1], bytes[i + 2]));
  } finally {
    image.dispose();
    codec.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const video = MethodChannel('net.iperon.messenger/video');
  late Directory dir;
  late File source;
  late List<MethodCall> calls;

  /// Что `info` отвечает для записи (`null` — запись не читается).
  Map<String, Object?>? recording;

  /// Код ошибки, которой отвечает `compress` (`null` — сжимает).
  String? compressError;

  setUp(() async {
    getIt.registerSingleton<Logger>(Logger());
    FlutterImageCompressPlatform.instance = PassthroughCompress();
    dir = await Directory.systemTemp.createTemp('vm_prepare');
    source = File('${dir.path}/recording.mp4')..writeAsBytesSync(List.filled(64, 7));
    calls = [];
    recording = {'width': 480, 'height': 640, 'durationMs': 4200, 'bitrate': 6000000, 'fps': 30};
    compressError = null;
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    messenger.setMockMethodCallHandler(video, (call) async {
      calls.add(call);
      final args = Map<String, Object?>.from(call.arguments as Map);
      switch (call.method) {
        case 'info':
          // Сжатый файл — уже квадрат.
          if (args['path'] != source.path) {
            return {'width': 480, 'height': 480, 'durationMs': recording!['durationMs'], 'bitrate': 1100000, 'fps': 30};
          }
          final info = recording;
          if (info == null) return null;
          final thumb = args['thumb'] as String?;
          if (thumb == null) {
            return info;
          }
          await File(thumb).writeAsBytes(await _halfRedHalfBluePng());
          return {...info, 'thumb': thumb};
        case 'compress':
          final error = compressError;
          if (error != null) throw PlatformException(code: error);
          final out = args['out'] as String;
          await File(out).writeAsBytes(List.filled(16, 1));
          return out;
      }
      return null;
    });
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(video, null);
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), null);
    FlutterImageCompressPlatform.instance = UnsupportedFlutterImageCompress();
    getIt.reset();
    await dir.delete(recursive: true);
  });

  Map<String, Object?> compressArgs() => Map<String, Object?>.from(calls.singleWhere((c) => c.method == 'compress').arguments as Map);

  group('доли кадрирования', () {
    test('книжная запись — центральная полоса по высоте', () {
      final crop = videoMessageCrop(480, 640);
      expect(crop.left, closeTo(0, 1e-9));
      expect(crop.top, closeTo(0.125, 1e-9));
      expect(crop.width, closeTo(1, 1e-9));
      expect(crop.height, closeTo(0.75, 1e-9));
      // Стороны вырезанного квадрата равны.
      expect(640 * crop.height, closeTo(480 * crop.width, 1e-6));
    });

    test('альбомная запись — центральная полоса по ширине', () {
      final crop = videoMessageCrop(640, 480);
      expect(crop.left, closeTo(0.125, 1e-9));
      expect(crop.top, closeTo(0, 1e-9));
      expect(crop.width, closeTo(0.75, 1e-9));
      expect(crop.height, closeTo(1, 1e-9));
      // Как пишет плагин на Android (720×480): по шестой с каждой стороны.
      final android = videoMessageCrop(720, 480);
      expect(android.left, closeTo(1 / 6, 1e-9));
      expect(android.width, closeTo(2 / 3, 1e-9));
      expect(android.height, 1);
    });

    test('квадрат и непрочитанные размеры — весь кадр', () {
      expect(videoMessageCrop(480, 480), const Rect.fromLTWH(0, 0, 1, 1));
      expect(videoMessageCrop(0, 640), const Rect.fromLTWH(0, 0, 1, 1));
      expect(videoMessageCrop(480, 0), const Rect.fromLTWH(0, 0, 1, 1));
    });
  });

  group('prepareVideoMessage', () {
    test('книжная запись с фронталки: центральный квадрат, зеркально, со звуком', () async {
      final prepared = await prepareVideoMessage([source.path], mirror: true);
      expect(prepared, isNotNull);
      final args = compressArgs();
      expect(args['path'], source.path);
      expect(args['crop'], [0, 0.125, 1, 0.75]);
      expect(args['rotation'], 0);
      expect(args['mirror'], isTrue);
      expect(args['mute'], isFalse);
      expect(args['startMs'], 0);
      expect(args['endMs'], 0);
      expect(args['codec'], 'hevc');
      expect(args['bitrate'], 1100000);
      expect(args['maxFps'], 30);
      // Квадрат записи уже 480 — не уменьшаем.
      expect(args['shortSide'], 0);
      // Отправляется перекодированный файл с размерами результата.
      expect(prepared!.path, args['out']);
      expect(prepared.width, 480);
      expect(prepared.height, 480);
      expect(prepared.duration, 5, reason: 'секунды округляются вверх');
      expect(prepared.size, 16);
      expect(prepared.thumbPath, isNotEmpty);
      expect(prepared.thumbhash, isNotEmpty);
      // Обложка — тот же квадрат и тоже зеркальная: слева оказывается правая
      // (синяя) половина кадра.
      final thumb = await _leftPixel(File(prepared.thumbPath));
      expect(thumb.width, 60);
      expect(thumb.height, 60);
      expect(thumb.left, const ui.Color(0xFF0000FF));
    });

    test('задняя камера: без отражения, обложка не зеркальна, без звука по запросу', () async {
      final prepared = await prepareVideoMessage([source.path], mute: true);
      expect(compressArgs()['mirror'], isFalse);
      expect(compressArgs()['mute'], isTrue);
      final thumb = await _leftPixel(File(prepared!.thumbPath));
      expect(thumb.left, const ui.Color(0xFFFF0000));
    });

    test('крупная альбомная запись: квадрат по ширине и уменьшение до 480', () async {
      recording = {'width': 1920, 'height': 1440, 'durationMs': 900, 'bitrate': 20000000, 'fps': 60};
      final prepared = await prepareVideoMessage([source.path]);
      final args = compressArgs();
      expect(args['crop'], [0.125, 0, 0.75, 1]);
      expect(args['shortSide'], 480);
      expect(args['bitrate'], 1100000);
      expect(prepared!.duration, 1);
    });

    test('битрейт записи ниже целевого — не поднимается', () async {
      recording = {...recording!, 'bitrate': 800000};
      await prepareVideoMessage([source.path]);
      expect(compressArgs()['bitrate'], 800000);
    });

    test('нет аппаратного HEVC — повтор в H.264 с его битрейтом', () async {
      messenger.setMockMethodCallHandler(video, (call) async {
        calls.add(call);
        final args = Map<String, Object?>.from(call.arguments as Map);
        if (call.method == 'compress' && args['codec'] == 'hevc') {
          throw PlatformException(code: 'unsupported');
        }
        if (call.method == 'compress') {
          await File(args['out'] as String).writeAsBytes(List.filled(16, 1));
          return args['out'];
        }
        return recording;
      });
      final prepared = await prepareVideoMessage([source.path], mirror: true);
      final compressions = calls.where((c) => c.method == 'compress').map((c) => Map<String, Object?>.from(c.arguments as Map)).toList();
      expect(compressions, hasLength(2));
      expect(compressions.map((a) => a['codec']), ['hevc', 'h264']);
      expect(compressions.map((a) => a['bitrate']), [1100000, 1600000]);
      expect(compressions[1]['mirror'], isTrue, reason: 'повтор с теми же правками кадра');
      expect(compressions[1]['crop'], compressions[0]['crop']);
      expect(prepared, isNotNull);
    });

    test('отмена — ChatVideoCancelled', () async {
      compressError = 'cancelled';
      await expectLater(prepareVideoMessage([source.path]), throwsA(isA<ChatVideoCancelled>()));
    });

    test('иная ошибка нативной части — null', () async {
      compressError = 'compress';
      expect(await prepareVideoMessage([source.path]), isNull);
    });

    test('запись не читается — null, без сжатия', () async {
      recording = null;
      expect(await prepareVideoMessage([source.path]), isNull);
      expect(calls.where((c) => c.method == 'compress'), isEmpty);
    });

    test('один клип — без join', () async {
      await prepareVideoMessage([source.path]);
      expect(compressArgs().containsKey('join'), isFalse);
    });

    test('несколько клипов (смена камеры): склеиваются, кадрирование и отражение общие', () async {
      final second = File('${dir.path}/clip2.mp4')..writeAsBytesSync(List.filled(8, 1));
      final third = File('${dir.path}/clip3.mp4')..writeAsBytesSync(List.filled(8, 1));
      final prepared = await prepareVideoMessage([source.path, second.path, third.path], mirror: true);
      final args = compressArgs();
      expect(args['path'], source.path);
      expect(args['join'], [second.path, third.path]);
      expect(args['crop'], [0, 0.125, 1, 0.75]);
      expect(args['mirror'], isTrue);
      expect(prepared, isNotNull);
    });

    test('нет клипов — null, нативная часть не тронута', () async {
      expect(await prepareVideoMessage([]), isNull);
      expect(calls, isEmpty);
    });

    test('прогресс нативной части доходит до onProgress', () async {
      final job = ChatVideoJob();
      final progress = <double>[];
      messenger.setMockMethodCallHandler(video, (call) async {
        calls.add(call);
        final args = Map<String, Object?>.from(call.arguments as Map);
        if (call.method != 'compress') return recording;
        ServicesBinding.instance.channelBuffers.push(
          video.name,
          const StandardMethodCodec().encodeMethodCall(MethodCall('progress', {'id': job.id, 'progress': 0.4})),
          (ByteData? _) {},
        );
        for (var i = 0; i < 50 && progress.isEmpty; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        await File(args['out'] as String).writeAsBytes(List.filled(16, 1));
        return args['out'];
      });
      await prepareVideoMessage([source.path], job: job, onProgress: progress.add);
      expect(progress, [0.4, 1.0]);
    });
  });
}
