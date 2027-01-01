import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/video_prepare.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/platform.dart';
import 'package:messenger/screens/chats/chat_common.dart';

import 'fake_video_transcoder.dart';

// План 39, шаг 15: подготовка видео не молчит. Видео, ушедшее без сжатия
// (на Windows нет декодера HEVC, сжатие сорвалось или недоступно),
// возвращается исходником со своими размерами и причиной — пользователь
// узнаёт явно; с правками из редактора такое видео не уходит без правок.
// Нативный канал на фейке.

/// Настоящий кадр 16×16 (красный) — ThumbHash из него считается.
Future<Uint8List> _redPng() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(const ui.Rect.fromLTWH(0, 0, 16, 16), ui.Paint()..color = const ui.Color(0xFFFF0000));
  final image = await recorder.endRecording().toImage(16, 16);
  try {
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// Ответ `info`; `null` — файл не читается (PlatformException 'read').
Map<String, Object?>? info;

/// Сбой `compress` кодом ошибки; `null` — сжимает, 'missing' — нативной части
/// сжатия нет (MissingPluginException).
String? compressError;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const video = MethodChannel('net.iperon.messenger/video');
  late Directory dir;
  late File source;
  late List<MethodCall> calls;

  Map<String, Object?> compressArgs(MethodCall call) => Map<String, Object?>.from(call.arguments as Map);

  setUp(() async {
    getIt.registerSingleton<Logger>(Logger());
    FlutterImageCompressPlatform.instance = PassthroughCompress();
    dir = await Directory.systemTemp.createTemp('v_prepare');
    source = File('${dir.path}/clip.mp4')..writeAsBytesSync(List.filled(64, 7));
    calls = [];
    // Большое HEVC: сжимать нужно.
    info = {'width': 1920, 'height': 1080, 'durationMs': 8000, 'bitrate': 6000000, 'fps': 30, 'codec': 'hevc'};
    compressError = null;
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    messenger.setMockMethodCallHandler(video, (call) async {
      calls.add(call);
      final args = Map<String, Object?>.from(call.arguments as Map);
      switch (call.method) {
        case 'info':
          final response = info;
          if (response == null) throw PlatformException(code: 'read', message: '0xC00D36C4');
          final thumb = args['thumb'] as String?;
          if (thumb != null && response['thumbError'] == null) {
            await File(thumb).writeAsBytes(await _redPng());
            return {...response, 'thumb': thumb};
          }
          return response;
        case 'compress':
          final error = compressError;
          if (error == 'missing') throw MissingPluginException();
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
    AppPlatform.hasHevcVideoEncoderForTest = null;
    getIt.reset();
    await dir.delete(recursive: true);
  });

  group('prepareChatVideo — без сжатия не молчит', () {
    test('видео не читалось — null', () async {
      info = null;
      expect(await prepareChatVideo(source.path), isNull);
    });

    test('нет декодера HEVC, сжать нечем — исходник со причиной decoder', () async {
      // Как отвечает Windows без «Расширений видео HEVC»: свойства есть,
      // превью нет, сжатие невозможно.
      info = {...info!, 'thumbError': 'decoder'};
      compressError = 'unsupported';
      AppPlatform.hasHevcVideoEncoderForTest = false;
      final video = (await prepareChatVideo(source.path))!;
      expect(video.path, source.path);
      expect(video.notice, ChatVideoNotice.decoder);
      expect(video.codec, 'hevc');
      expect(video.width, 1920);
      expect(video.height, 1080);
      expect(video.duration, 8);
      expect(video.size, 64);
      expect(video.thumbPath, '');
      expect(video.thumbhash, '');
      // Попытка сжать была — одна, сразу H.264.
      final compress = calls.where((c) => c.method == 'compress').toList();
      expect(compress, hasLength(1));
      expect(compressArgs(compress.single)['codec'], 'h264');
    });

    test('сжатие сорвалось — исходник со своими размерами, превью и причиной compress', () async {
      info = {...info!, 'codec': 'h264'};
      compressError = 'compress';
      AppPlatform.hasHevcVideoEncoderForTest = false;
      final video = (await prepareChatVideo(source.path))!;
      expect(video.path, source.path);
      expect(video.notice, ChatVideoNotice.compress);
      expect(video.width, 1920);
      expect(video.height, 1080);
      expect(video.duration, 8);
      expect(video.thumbPath, isNotEmpty);
      expect(video.thumbhash, isNotEmpty);
      expect(await File(video.thumbPath).exists(), isTrue);
    });

    test('нативного сжатия на платформе нет — тоже compress, а не «не читается»', () async {
      compressError = 'missing';
      AppPlatform.hasHevcVideoEncoderForTest = false;
      final video = (await prepareChatVideo(source.path))!;
      expect(video.path, source.path);
      expect(video.notice, ChatVideoNotice.compress);
    });

    test('небольшое HEVC без декодера: сжимать не нужно, а причина та же — превью нет', () async {
      info = {'width': 640, 'height': 360, 'durationMs': 8000, 'bitrate': 800000, 'fps': 30, 'codec': 'hevc', 'thumbError': 'decoder'};
      compressError = 'unsupported';
      AppPlatform.hasHevcVideoEncoderForTest = false;
      final video = (await prepareChatVideo(source.path))!;
      expect(video.path, source.path);
      expect(video.notice, ChatVideoNotice.decoder);
      expect(calls.where((c) => c.method == 'compress'), isEmpty);
    });

    test('всё сжалось — без причины', () async {
      AppPlatform.hasHevcVideoEncoderForTest = false;
      final video = (await prepareChatVideo(source.path))!;
      expect(video.path, isNot(source.path));
      expect(video.notice, isNull);
    });

    test('отмена — ChatVideoCancelled, без причины', () async {
      compressError = 'cancelled';
      AppPlatform.hasHevcVideoEncoderForTest = false;
      await expectLater(prepareChatVideo(source.path), throwsA(isA<ChatVideoCancelled>()));
    });

    test('гейт HEVC: где его не кодируют — сразу H.264, иначе HEVC с откатом', () async {
      AppPlatform.hasHevcVideoEncoderForTest = false;
      await prepareChatVideo(source.path);
      expect([for (final c in calls.where((c) => c.method == 'compress')) compressArgs(c)['codec']], ['h264']);

      calls.clear();
      AppPlatform.hasHevcVideoEncoderForTest = true;
      compressError = 'unsupported';
      await prepareChatVideo(source.path);
      expect([for (final c in calls.where((c) => c.method == 'compress')) compressArgs(c)['codec']], ['hevc', 'h264']);
    });
  });

  group('attachmentMedia — правки не выбрасываются молча', () {
    const prepared = PreparedVideo(
      path: 'out.mp4',
      width: 1280,
      height: 720,
      duration: 8,
      size: 16,
      thumbPath: 'thumb.jpg',
      thumbhash: 'abc',
    );
    final edited = AttachmentDraft('clip.mp4', models.MessageKind.video)..edit = const ChatVideoEdit(mute: true);
    final coverOnly = AttachmentDraft('clip.mp4', models.MessageKind.video)..edit = const ChatVideoEdit(coverMs: 500);
    final plain = AttachmentDraft('clip.mp4', models.MessageKind.video);

    test('не читалось без правок — исходник, как раньше', () {
      final media = attachmentMedia(plain, null, spoiler: false)!;
      expect(media.localPath, 'clip.mp4');
      expect(media.width, 0);
    });

    test('не читалось с правками — не отправляется', () {
      expect(attachmentMedia(edited, null, spoiler: false), isNull);
    });

    test('ушло без сжатия с правками — не отправляется', () {
      expect(
        attachmentMedia(
          edited,
          const PreparedVideo(
            path: 'clip.mp4',
            width: 1,
            height: 1,
            duration: 1,
            size: 1,
            thumbPath: '',
            thumbhash: '',
            notice: ChatVideoNotice.decoder,
          ),
          spoiler: false,
        ),
        isNull,
      );
    });

    test('ушло без сжатия, правки только обложка — исходник с размерами', () {
      final media = attachmentMedia(coverOnly, prepared, spoiler: true)!;
      expect(media.localPath, 'out.mp4');
      expect(media.width, 1280);
      expect(media.thumbPath, 'thumb.jpg');
      expect(media.spoiler, isTrue);
    });

    test('подготовилось с правками — сжатое', () {
      final media = attachmentMedia(edited, prepared, spoiler: false)!;
      expect(media.localPath, 'out.mp4');
      expect(media.duration, 8);
    });
  });

  test('имя кодека в сообщении', () {
    expect(codecName('hevc'), 'HEVC');
    expect(codecName('h264'), 'H.264');
    expect(codecName('x'), 'X');
  });
}
