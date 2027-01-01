import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:messenger/chats/media_prepare.dart';
import 'package:messenger/di.dart';
import 'package:messenger/image_compress.dart';
import 'package:messenger/logger.dart';

// Сжатие в JPEG (план 39, шаг 10): у flutter_image_compress нет
// Windows-реализации, там работает ветка на pure-Dart `image` в изоляте.
// Сама ветка и диспетчер проверяются на любой ОС — через подмену гейта.

/// Левая половина красная, правая — синяя.
img.Image halves(int width, int height) {
  final image = img.Image(width: width, height: height);
  for (final pixel in image) {
    final red = pixel.x < width ~/ 2;
    pixel.setRgba(red ? 255 : 0, 0, red ? 0 : 255, 255);
  }
  return image;
}

/// Зерно: качество сжатия заметно по размеру.
img.Image noise(int width, int height) {
  final image = img.Image(width: width, height: height);
  var seed = 12345;
  for (final pixel in image) {
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    final v = (seed >> 16) & 0xFF;
    pixel.setRgba(v, 255 - v, (v * 7) & 0xFF, 255);
  }
  return image;
}

/// Размер декодированного JPEG.
(int, int) sizeOf(Uint8List jpeg) {
  final decoded = img.decodeJpg(jpeg)!;
  return (decoded.width, decoded.height);
}

/// Плагин в тестах не зарегистрирован: запоминает аргументы, отдаёт как есть.
class _RecordingCompress extends UnsupportedFlutterImageCompress {
  (int, int, int, bool)? args;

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
  }) async {
    args = (minWidth, minHeight, quality, autoCorrectionAngle);
    return image;
  }
}

Matcher close(int value) => closeTo(value, 24);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Сжать [image] без уменьшения ([min] — минимум сторон; по умолчанию
  /// короткая сторона, масштаб 1): минимумы у плагина — нижняя граница
  /// сторон, с 1×1 он сжал бы картинку до пикселя.
  Uint8List compress(img.Image image, {int? minWidth, int? minHeight, int quality = 90, bool autoCorrectionAngle = true}) {
    final side = math.min(image.width, image.height);
    final jpeg = compressJpegInDart(
      img.encodePng(image),
      minWidth: minWidth ?? side,
      minHeight: minHeight ?? side,
      quality: quality,
      autoCorrectionAngle: autoCorrectionAngle,
    );
    expect(jpeg, isNotNull);
    return jpeg!;
  }

  group('Windows-ветка: ориентация', () {
    // Куда попадает красная (левая) половина исходника после запекания
    // ориентации по EXIF: 5 — транспонирование, 6 — поворот на 90° по часовой,
    // 7 — отражение по побочной диагонали, 8 — поворот на 90° против часовой.
    const where = [(1, 'left'), (2, 'right'), (3, 'right'), (4, 'left'), (5, 'top'), (6, 'top'), (7, 'bottom'), (8, 'bottom')];

    for (final (orientation, place) in where) {
      test('EXIF $orientation: красная половина — $place', () {
        final png = halves(64, 32)..exif.imageIfd.orientation = orientation;
        // Декодер PNG ориентацию не запекает — запекает ветка.
        expect(img.decodePng(img.encodePng(png))!.exif.imageIfd.orientation, orientation);

        final out = img.decodeJpg(compress(png, quality: 100))!;
        bool red(int x, int y) {
          final pixel = out.getPixel(x, y);
          return pixel.r > 200 && pixel.b < 60;
        }

        if (orientation >= 5) {
          expect((out.width, out.height), (32, 64));
          expect(red(16, 16), place == 'top');
          expect(red(16, 48), place == 'bottom');
        } else {
          expect((out.width, out.height), (64, 32));
          expect(red(16, 16), place == 'left');
          expect(red(48, 16), place == 'right');
        }
      });
    }

    test('JPEG с EXIF: ориентация запечена, EXIF с GPS удалён', () {
      final jpeg = halves(64, 32);
      jpeg.exif.imageIfd.orientation = 6;
      jpeg.exif.gpsIfd.gpsLatitude = 55.7558;
      jpeg.exif.gpsIfd.gpsLatitudeRef = 'N';
      final source = img.encodeJpg(jpeg, quality: 100);
      // Декодер JPEG запекает ориентацию сам, остальной EXIF остаётся.
      final fixture = img.decodeJpg(source)!;
      expect((fixture.width, fixture.height), (32, 64));
      expect(fixture.exif.gpsIfd.gpsLatitude, 55.7558);

      final out = img.decodeJpg(compressJpegInDart(source, minWidth: 32, minHeight: 32, quality: 95)!)!;
      expect((out.width, out.height), (32, 64));
      expect(out.getPixel(16, 8).r, close(255));
      expect(out.getPixel(16, 56).b, close(255));
      expect(out.exif.isEmpty, isTrue);
      expect(out.exif.gpsIfd.gpsLatitude, isNull);
    });

    test('autoCorrectionAngle = false: тег ориентации не применяется', () {
      final png = halves(64, 32)..exif.imageIfd.orientation = 6;
      final out = img.decodeJpg(compress(png, quality: 90, autoCorrectionAngle: false))!;
      expect((out.width, out.height), (64, 32));
    });

    test('анимированный APNG: в JPEG идёт первый кадр', () {
      final anim = img.Image(width: 16, height: 16);
      for (final pixel in anim) {
        pixel.setRgb(255, 0, 0);
      }
      final second = img.Image(width: 16, height: 16);
      for (final pixel in second) {
        pixel.setRgb(0, 0, 255);
      }
      anim.addFrame(second);

      final out = img.decodeJpg(compressJpegInDart(img.encodePng(anim, singleFrame: false), minWidth: 16, minHeight: 16, quality: 95)!)!;

      expect((out.width, out.height), (16, 16));
      expect(out.getPixel(8, 8).r, close(255));
      expect(out.getPixel(8, 8).b, close(0));
    });

    test('ICC-профиль исходника остаётся', () {
      final profile = Uint8List.fromList(List.generate(64, (i) => i));
      final png = halves(8, 8)..iccProfile = img.IccProfile('test', img.IccProfileCompression.none, profile);

      // Имя профиля в JPEG — служебное (`ICC_PROFILE` из APP2), важны байты.
      final out = img.decodeJpg(compress(png, minWidth: 4, minHeight: 4))!;
      expect(out.iccProfile?.data, profile);
    });
  });

  group('Windows-ветка: размеры', () {
    test('равные минимумы: короткая сторона ровно минимум, длинная — под неё', () {
      expect(sizeOf(compress(halves(640, 480), minWidth: 160, minHeight: 160)), (213, 160));
      expect(sizeOf(compress(halves(480, 640), minWidth: 160, minHeight: 160)), (160, 213));
    });

    test('разные минимумы: ограничивающая сторона ровно своя', () {
      expect(sizeOf(compress(halves(400, 300), minWidth: 200, minHeight: 100)), (200, 150));
      expect(sizeOf(compress(halves(400, 300), minWidth: 100, minHeight: 200)), (267, 200));
    });

    test('не увеличивается', () {
      expect(sizeOf(compress(halves(400, 300), minWidth: 4000, minHeight: 3000)), (400, 300));
      expect(sizeOf(compress(halves(50, 40), minWidth: 100, minHeight: 100)), (50, 40));
    });

    test('одна сторона меньше минимума — не увеличивается, остаётся как есть', () {
      expect(sizeOf(compress(halves(4000, 40), minWidth: 100, minHeight: 100)), (4000, 40));
    });
  });

  group('Windows-ветка: качество', () {
    test('результат — JPEG, качество задаёт размер', () {
      final grain = noise(200, 200);
      final q100 = compress(grain, quality: 100);
      final q82 = compress(grain, quality: 82);
      final q50 = compress(grain, quality: 50);

      expect(q82.sublist(0, 2), [0xFF, 0xD8]);
      expect(q82.sublist(q82.length - 2), [0xFF, 0xD9]);
      expect(sizeOf(q82), (200, 200));
      expect(q100.length, greaterThan(q82.length));
      expect(q82.length, greaterThan(q50.length));
    });

    test('прозрачное заливается белым (круглый кроп аватара)', () {
      // Как у `image` по умолчанию: JPEG без альфы, прозрачные места — белые.
      final circle = img.Image(width: 64, height: 64, numChannels: 4);
      for (final pixel in circle) {
        final dx = pixel.x - 31.5;
        final dy = pixel.y - 31.5;
        pixel.setRgba(0, 0, 255, dx * dx + dy * dy < 30 * 30 ? 255 : 0);
      }

      final out = img.decodeJpg(compress(circle))!;
      final corner = out.getPixel(0, 0);
      expect(corner.r, close(255));
      expect(corner.g, close(255));
      expect(corner.b, close(255));
      expect(out.getPixel(32, 32).b, close(255));
      expect(out.hasAlpha, isFalse);
    });

    test('пиксели сохраняются', () {
      final out = img.decodeJpg(compress(halves(64, 32)))!;
      expect(out.getPixel(8, 16).r, close(255));
      expect(out.getPixel(56, 16).b, close(255));
    });
  });

  test('Windows-ветка: не картинка (мусор, HEIC) — null', () {
    expect(compressJpegInDart(Uint8List.fromList([1, 2, 3]), minWidth: 1, minHeight: 1, quality: 80), isNull);
    // ftyp heic — `image` его не читает.
    final heic = Uint8List.fromList([0, 0, 0, 0x18, ...'ftypheic'.codeUnits, 0, 0, 0, 0]);
    expect(compressJpegInDart(heic, minWidth: 1, minHeight: 1, quality: 80), isNull);
  });

  group('диспетчер', () {
    tearDown(() => pureDartForTest = null);

    test('Windows: файл сжимается в изоляте, не картинка — null без файла', () async {
      pureDartForTest = true;
      final dir = await Directory.systemTemp.createTemp('jpeg');
      addTearDown(() => dir.delete(recursive: true));
      final source = File('${dir.path}/source.png')..writeAsBytesSync(img.encodePng(halves(400, 300)));
      final target = '${dir.path}/out.jpg';

      expect(await compressJpegFile(source.path, target, minWidth: 200, minHeight: 200, quality: 82), target);
      expect(sizeOf(File(target).readAsBytesSync()), (267, 200));

      source.writeAsBytesSync([1, 2, 3]);
      final none = '${dir.path}/none.jpg';
      expect(await compressJpegFile(source.path, none, minWidth: 1, minHeight: 1, quality: 82), isNull);
      expect(File(none).existsSync(), isFalse);
    });

    test('Windows: не картинка в compressJpeg — FormatException', () async {
      pureDartForTest = true;
      await expectLater(
        compressJpeg(Uint8List.fromList([1, 2, 3]), minWidth: 1, minHeight: 1, quality: 82),
        throwsA(isA<FormatException>()),
      );
    });

    test('вне Windows аргументы уходят плагину, результат — его', () async {
      pureDartForTest = false;
      final plugin = _RecordingCompress();
      FlutterImageCompressPlatform.instance = plugin;
      addTearDown(() => FlutterImageCompressPlatform.instance = UnsupportedFlutterImageCompress());
      final bytes = Uint8List.fromList([9, 9, 9]);

      final result = await compressJpeg(bytes, minWidth: 320, minHeight: 240, quality: 70, autoCorrectionAngle: false);

      expect(identical(result, bytes), isTrue);
      expect(plugin.args, (320, 240, 70, false));
    });
  });

  group('prepareChatPhoto на Windows-ветке', () {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late Directory dir;

    setUp(() async {
      getIt.registerSingleton<Logger>(Logger());
      pureDartForTest = true;
      dir = await Directory.systemTemp.createTemp('jpeg_photo');
      messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    });

    tearDown(() async {
      messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), null);
      pureDartForTest = null;
      getIt.reset();
      await dir.delete(recursive: true);
    });

    test('фото с EXIF-поворотом: размеры повёрнутые, миниатюра и thumbhash на месте', () async {
      // Сохранено альбомным 640×320, снято портретно.
      final jpeg = halves(640, 320)..exif.imageIfd.orientation = 6;
      jpeg.exif.gpsIfd.gpsLatitude = 55.7558;
      final source = File('${dir.path}/photo.jpg')..writeAsBytesSync(img.encodeJpg(jpeg, quality: 95));

      final photo = (await prepareChatPhoto(source.path))!;

      expect((photo.width, photo.height), (320, 640));
      final sent = img.decodeJpg(await File(photo.path).readAsBytes())!;
      expect(sent.exif.isEmpty, isTrue);
      expect(photo.size, await File(photo.path).length());
      // Миниатюра: длинная сторона ровно 320, верхняя половина красная.
      final thumb = img.decodeJpg(await File(photo.thumbPath).readAsBytes())!;
      expect((thumb.width, thumb.height), (160, 320));
      expect(thumb.getPixel(80, 80).r, close(255));
      expect(photo.thumbhash, isNotEmpty);
    });

    test('не сжалось — null, отправляется оригинал', () async {
      final source = File('${dir.path}/photo.jpg')..writeAsBytesSync([1, 2, 3]);
      expect(await prepareChatPhoto(source.path), isNull);
    });
  });
}
