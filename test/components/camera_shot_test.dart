import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:messenger/components/camera/camera.dart' show mirrorJpeg, writeMirroredShot;

// Отзеркаливание снимка фронтальной камеры: снимок = превью
// (план 11-front-camera-mirror.md). `takePictureMatchingPreview` требует
// платформенных каналов — проверяются чистые `mirrorJpeg` и
// `writeMirroredShot`; обёртка проверяется на устройствах.
//
// Цветные полосы — шириной 16 px: JPEG (4:2:0) субдискретизирует хрому
// блоками 16×16, более узкие полосы смазывались бы цветами соседей.
void main() {
  const red = (255, 0, 0);
  const green = (0, 255, 0);
  const blue = (0, 0, 255);
  const yellow = (255, 255, 0);

  /// JPEG из вертикальных полос шириной 16 px в порядке [colors]
  /// (размер 64×16 — по одному блоку 16×16 на полосу).
  Uint8List stripesJpeg(List<(int, int, int)> colors) {
    final image = img.Image(width: 16 * colors.length, height: 16);
    for (var s = 0; s < colors.length; s++) {
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          image.setPixelRgba(16 * s + x, y, colors[s].$1, colors[s].$2, colors[s].$3, 255);
        }
      }
    }
    return img.encodeJpg(image, quality: 100);
  }

  /// JPEG из горизонтальных полос высотой 16 px (размер 16×64).
  Uint8List rowsJpeg(List<(int, int, int)> colors) {
    final image = img.Image(width: 16, height: 16 * colors.length);
    for (var s = 0; s < colors.length; s++) {
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          image.setPixelRgba(x, 16 * s + y, colors[s].$1, colors[s].$2, colors[s].$3, 255);
        }
      }
    }
    return img.encodeJpg(image, quality: 100);
  }

  /// Каналы пикселя [image] в точке ([x], [y]) — с допуском на потери JPEG.
  void expectPixel(img.Image image, int x, int y, int r, int g, int b) {
    final pixel = image.getPixel(x, y);
    void channel(num actual, int expected, String name) {
      expect(actual, closeTo(expected, 10), reason: 'pixel($x, $y).$name');
    }

    channel(pixel.r, r, 'r');
    channel(pixel.g, g, 'g');
    channel(pixel.b, b, 'b');
  }

  /// Полосы в декодированном кадре: центр каждой — на 16*s + 8 по
  /// изменённой оси; [reversed] — порядок полос обратный исходному.
  void expectStripe(img.Image image, List<(int, int, int)> colors, {required bool vertical, required bool reversed}) {
    for (var s = 0; s < colors.length; s++) {
      final color = reversed ? colors[colors.length - 1 - s] : colors[s];
      final x = vertical ? 8 : 16 * s + 8;
      final y = vertical ? 16 * s + 8 : 8;
      expectPixel(image, x, y, color.$1, color.$2, color.$3);
    }
  }

  test('mirrorJpeg отзеркаливает кадр по горизонтали', () {
    const colors = [red, green, blue, yellow];
    final mirrored = mirrorJpeg(stripesJpeg(colors));
    expect(mirrored, isNotNull);

    final decoded = img.decodeImage(mirrored!)!;
    expect(decoded.width, 64);
    expect(decoded.height, 16);
    expectStripe(decoded, colors, vertical: false, reversed: true);
  });

  test('EXIF-ориентация запекается в пиксели, тег снимается', () {
    // Ориентация 6 = «повернуть на 90° по часовой»: горизонтальные полосы
    // становятся вертикальными в обратном порядке (поворот), затем
    // отзеркаливание возвращает исходный порядок — проверяет оба шага.
    const colors = [red, green, blue, yellow];
    final image = img.decodeImage(rowsJpeg(colors))!;
    image.exif.imageIfd.orientation = 6;
    final bytes = img.encodeJpg(image, quality: 100);

    final decoded = img.decodeImage(mirrorJpeg(bytes)!)!;
    expect(decoded.exif.imageIfd.orientation, isNull);
    expect(decoded.width, 64);
    expect(decoded.height, 16);
    expectStripe(decoded, colors, vertical: false, reversed: false);
  });

  test('mirrorJpeg: не декодируется — null', () {
    expect(mirrorJpeg(Uint8List.fromList([1, 2, 3, 4, 5])), isNull);
  });

  test('writeMirroredShot пишет копию рядом, исходник не тронут', () async {
    final dir = await Directory.systemTemp.createTemp('camera_shot');
    addTearDown(() => dir.delete(recursive: true));
    const colors = [red, green, blue, yellow];
    final source = File('${dir.path}${Platform.pathSeparator}CAP_1.jpg')..writeAsBytesSync(stripesJpeg(colors));

    final mirroredPath = await writeMirroredShot(source.path);
    expect(mirroredPath, endsWith('-mirror.jpg'));
    expect(File(mirroredPath!).existsSync(), isTrue);
    expectStripe(img.decodeImage(await File(mirroredPath).readAsBytes())!, colors, vertical: false, reversed: true);
    // Исходник не менялся.
    expectStripe(img.decodeImage(await source.readAsBytes())!, colors, vertical: false, reversed: false);
  });

  test('writeMirroredShot: не декодируется — null и файла нет', () async {
    final dir = await Directory.systemTemp.createTemp('camera_shot');
    addTearDown(() => dir.delete(recursive: true));
    final source = File('${dir.path}${Platform.pathSeparator}CAP_2.jpg')..writeAsBytesSync(Uint8List.fromList([1, 2, 3, 4, 5]));

    expect(await writeMirroredShot(source.path), isNull);
    expect(dir.listSync().where((e) => e.path.endsWith('-mirror.jpg')), isEmpty);
  });
}
