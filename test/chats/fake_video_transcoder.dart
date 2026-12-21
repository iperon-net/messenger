import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';

/// Плагин сжатия картинок в тестах не зарегистрирован: обложку отдаёт как есть.
class PassthroughCompress extends UnsupportedFlutterImageCompress {
  @override
  Future<Uint8List> compressWithList(
    Uint8List image, {
    int minWidth = 1920,
    int minHeight = 1080,
    int quality = 95,
    int rotate = 0,
    int inSampleSize = 1,
    bool autoCorrectionAngle = true,
    CompressFormat format = CompressFormat.jpeg,
    bool keepExif = false,
  }) async => image;
}

/// Однотонный PNG [width]×[height] — кадр, который нативная часть отдаёт
/// обложкой видео.
Future<Uint8List> solidPng(int width, int height, ui.Color color) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()), ui.Paint()..color = color);
  final image = await recorder.endRecording().toImage(width, height);
  try {
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// Нативная часть подготовки видео (`VideoCompressor`) на фейке канала
/// `net.iperon.messenger/video`: `info` читает запись как 480×640 и отдаёт
/// одноцветную обложку по запрошенному пути, `compress` пишет файл результата.
/// [compressGate] держит сжатие, пока тест не отпустит; отмену (`cancel`)
/// сжатие узнаёт и отвечает ошибкой `cancelled`, как нативная часть.
class FakeVideoTranscoder {
  static const channel = MethodChannel('net.iperon.messenger/video');

  final TestDefaultBinaryMessenger messenger;
  final Directory dir;

  /// Вызовы в нативную часть, по порядку.
  final calls = <MethodCall>[];

  Completer<void>? compressGate;

  FakeVideoTranscoder(this.messenger, this.dir);

  Future<void> install() async {
    final thumbPng = await solidPng(60, 80, const Color(0xFF00FF00));
    // `path_provider`: каталог результата и обложки.
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      final args = Map<String, Object?>.from(call.arguments as Map);
      switch (call.method) {
        case 'info':
          // Сжатый файл — уже квадрат; исходнику отдаём обложку.
          final thumb = args['thumb'] as String?;
          if (thumb != null) await File(thumb).writeAsBytes(thumbPng);
          return {'width': 480, 'height': 640, 'durationMs': 1200, 'bitrate': 6000000, 'fps': 30, 'thumb': thumb ?? ''};
        case 'compress':
          final gate = compressGate;
          if (gate != null) await gate.future;
          // Нативная часть узнаёт об отмене только так.
          if (calls.any((c) => c.method == 'cancel')) throw PlatformException(code: 'cancelled');
          await File(args['out'] as String).writeAsBytes(List.filled(16, 1));
          return args['out'];
      }
      return null;
    });
  }

  void uninstall() {
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), null);
  }

  /// Аргументы последнего сжатия.
  Map<String, Object?> get compressArgs => Map<String, Object?>.from(calls.lastWhere((c) => c.method == 'compress').arguments as Map);

  bool get compressing => calls.any((c) => c.method == 'compress');
}
