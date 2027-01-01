import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image/image.dart' as img;

import 'platform.dart';

// Сжатие картинки в JPEG — вместо прямых вызовов `flutter_image_compress`
// (план 39, шаг 10): у плагина нет Windows-реализации, там работает ветка на
// pure-Dart `image` в изоляте ([compressJpegInDart]), на остальных платформах —
// плагин, как раньше.

/// Файл [source] → JPEG-файл [target]. Путь к результату; `null` — картинка
/// не прочиталась ([target] тогда не создаётся).
///
/// Аргументы — как у плагина (`FlutterImageCompress.compressAndGetFile`):
/// - [minWidth] и [minHeight] — минимумы сторон результата: картинка
///   уменьшается пропорционально до самого малого размера, при котором обе
///   стороны ещё не меньше минимумов (одна получается ровно свой минимум), и
///   никогда не увеличивается — сторона меньше минимума так и остаётся;
/// - [quality] — качество JPEG, 1–100;
/// - [autoCorrectionAngle] — EXIF-ориентация запекается в пиксели.
///
/// EXIF (там GPS) в результат не попадает на любой платформе.
Future<String?> compressJpegFile(
  String source,
  String target, {
  required int minWidth,
  required int minHeight,
  required int quality,
  bool autoCorrectionAngle = true,
}) async {
  if (_inDart) {
    return Isolate.run<String?>(() async {
      final jpeg = compressJpegInDart(
        await File(source).readAsBytes(),
        minWidth: minWidth,
        minHeight: minHeight,
        quality: quality,
        autoCorrectionAngle: autoCorrectionAngle,
      );
      if (jpeg == null) return null;
      await File(target).writeAsBytes(jpeg, flush: true);
      return target;
    });
  }
  final file = await FlutterImageCompress.compressAndGetFile(
    source,
    target,
    minWidth: minWidth,
    minHeight: minHeight,
    quality: quality,
    autoCorrectionAngle: autoCorrectionAngle,
    keepExif: false,
  );
  return file?.path;
}

/// Картинка [bytes] → JPEG; аргументы — как у [compressJpegFile]. Не читается
/// — бросает исключение (`PlatformException` у плагина, [FormatException]
/// на Windows).
Future<Uint8List> compressJpeg(
  Uint8List bytes, {
  required int minWidth,
  required int minHeight,
  required int quality,
  bool autoCorrectionAngle = true,
}) {
  if (_inDart) {
    return Isolate.run<Uint8List>(() {
      final jpeg = compressJpegInDart(
        bytes,
        minWidth: minWidth,
        minHeight: minHeight,
        quality: quality,
        autoCorrectionAngle: autoCorrectionAngle,
      );
      if (jpeg == null) throw const FormatException('image is not decodable');
      return jpeg;
    });
  }
  return FlutterImageCompress.compressWithList(
    bytes,
    minWidth: minWidth,
    minHeight: minHeight,
    quality: quality,
    autoCorrectionAngle: autoCorrectionAngle,
    format: CompressFormat.jpeg,
  );
}

/// Windows-ветка: pure Dart, без плагинов и `dart:ui` — работает в изоляте и
/// на любой ОС (тесты). `null` — не картинка или формат, который `image` не
/// читает (HEIC).
///
/// Декодер JPEG в `image` сам запекает EXIF-ориентацию; [autoCorrectionAngle]
/// достаётся остальным форматам с тегом ориентации (PNG `eXIf`, TIFF).
/// Энкодер `image` пишет EXIF и ICC-профиль исходника как есть: EXIF очищаем
/// (там GPS), ICC оставляем — без профиля Display P3 показался бы выцветшим.
Uint8List? compressJpegInDart(
  Uint8List bytes, {
  required int minWidth,
  required int minHeight,
  required int quality,
  bool autoCorrectionAngle = true,
}) {
  // Только первый кадр: в JPEG всё равно идёт один, а анимированные WebP и
  // APNG декодировались бы (и пережимались) покадрово целиком.
  var image = img.decodeImage(bytes, frame: 0);
  if (image == null) return null;
  if (autoCorrectionAngle && image.exif.imageIfd.hasOrientation) image = img.bakeOrientation(image);
  image = _fit(image, minWidth, minHeight);
  image.exif = img.ExifData();
  return img.encodeJpg(image, quality: quality, chroma: img.JpegChroma.yuv420);
}

/// Уменьшает пропорционально (масштаб `max(minWidth / ширина, minHeight /
/// высота)`, не больше 1 — как у плагина): сторона, которая ограничивает,
/// получается ровно своего минимума; при равных минимумах ограничивает
/// короткая — длинная уменьшается в том же отношении.
/// Усреднение, а не линейная выборка: при сильном уменьшении не даёт муара.
img.Image _fit(img.Image image, int minWidth, int minHeight) {
  final byWidth = minWidth / image.width;
  final byHeight = minHeight / image.height;
  final scale = math.max(byWidth, byHeight);
  // Не увеличиваем; нулевой минимум ничего не ограничивает.
  if (scale >= 1.0 || scale <= 0) return image;
  final byW = byWidth >= byHeight;
  return img.copyResize(
    image,
    width: byW ? minWidth : math.max(1, (image.width * scale).round()),
    height: byW ? math.max(1, (image.height * scale).round()) : minHeight,
    interpolation: img.Interpolation.average,
  );
}

/// Windows-ветка (pure Dart) вместо плагина. Подмена в тестах: гейт зависит
/// от ОС хоста.
@visibleForTesting
bool? pureDartForTest;

bool get _inDart => pureDartForTest ?? AppPlatform.isWindows;
