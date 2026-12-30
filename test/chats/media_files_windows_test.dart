import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:messenger/chats/media_files.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';

// Файлы на Windows (план 39, шаг 8): правила Windows в safeName действуют на
// любой ОС — имя файла не должно меняться между платформами отправителя и
// получателя; картинка из буфера Windows приходит BMP и перекодируется в PNG.

void main() {
  setUp(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  tearDown(getIt.reset);

  group('safeName', () {
    test('каталог и запрещённые символы уходят, как и раньше', () {
      expect(MediaFiles.safeName('../dir/photo:1?.jpg'), 'photo_1_.jpg');
      expect(MediaFiles.safeName('  report.pdf  '), 'report.pdf');
      expect(MediaFiles.safeName('a<b>c|d"e.dll'), 'a_b_c_d_e.dll');
    });

    test('точки и пробелы в конце отбрасываются — их снимает и сама Windows', () {
      expect(MediaFiles.safeName('photo.jpg.  '), 'photo.jpg');
      expect(MediaFiles.safeName('Заявление...'), 'Заявление');
      expect(MediaFiles.safeName('...'), '');
      expect(MediaFiles.safeName('.hidden'), '.hidden');
    });

    test('имена устройств Windows получают приставку', () {
      for (final reserved in ['CON', 'nul.txt', 'COM1.log', 'LPT9.png', 'aux .mp3', 'Prn', 'conin\$', 'LPT¹.dat']) {
        expect(MediaFiles.safeName(reserved), startsWith('_'), reason: reserved);
      }
      expect(MediaFiles.safeName('CON'), '_CON');
      expect(MediaFiles.safeName('nul.txt'), '_nul.txt');
    });

    test('похожие имена не задеваются', () {
      expect(MediaFiles.safeName('console.txt'), 'console.txt');
      expect(MediaFiles.safeName('CONSOLE'), 'CONSOLE');
      expect(MediaFiles.safeName('COM10.txt'), 'COM10.txt');
      expect(MediaFiles.safeName('COM0.txt'), 'COM0.txt');
      expect(MediaFiles.safeName('concert.mp3'), 'concert.mp3');
    });
  });

  group('картинка из буфера обмена', () {
    test('BMP перекодируется в PNG с теми же пикселями', () async {
      final image = img.Image(width: 3, height: 2);
      image.setPixelRgb(0, 0, 255, 0, 0);
      image.setPixelRgb(2, 1, 0, 255, 0);

      final result = await MediaFiles.clipboardImage(img.encodeBmp(image));

      expect(result.mimeType, 'image/png');
      expect(result.bytes.take(4), [0x89, 0x50, 0x4E, 0x47]);
      final decoded = img.decodePng(result.bytes)!;
      expect((decoded.width, decoded.height), (3, 2));
      expect((decoded.getPixel(0, 0).r, decoded.getPixel(0, 0).g, decoded.getPixel(0, 0).b), (255, 0, 0));
      expect((decoded.getPixel(2, 1).r, decoded.getPixel(2, 1).g, decoded.getPixel(2, 1).b), (0, 255, 0));
    });

    test('снимок экрана с нулевой альфой остаётся непрозрачным', () async {
      final image = img.Image(width: 2, height: 2, numChannels: 4);
      image.setPixelRgba(0, 0, 10, 20, 30, 0);
      image.setPixelRgba(1, 1, 200, 100, 50, 0);

      final decoded = img.decodePng((await MediaFiles.clipboardImage(img.encodeBmp(image))).bytes)!;

      expect(decoded.hasAlpha, isFalse);
      final pixel = decoded.getPixel(0, 0);
      expect((pixel.r, pixel.g, pixel.b), (10, 20, 30));
    });

    test('не BMP проходит как есть', () async {
      final png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);

      final result = await MediaFiles.clipboardImage(png);

      expect(identical(result.bytes, png), isTrue);
      expect(result.mimeType, 'image/png');
    });

    test('битый BMP — как есть, но с честным типом', () async {
      final broken = Uint8List.fromList([0x42, 0x4D, 1, 2, 3]);

      final result = await MediaFiles.clipboardImage(broken);

      expect(identical(result.bytes, broken), isTrue);
      expect(result.mimeType, 'image/bmp');
    });
  });
}
