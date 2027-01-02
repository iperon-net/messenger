import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/media_files.dart';

// Копии вложений в «Загрузках» на десктопе (ревью плана 39): копия для
// «Открыть» переиспользуется, только если это тот же файл, а новая копия
// занимает имя созданием файла — одновременные сохранения не пишут в один.

void main() {
  late Directory dir;

  setUp(() async => dir = await Directory.systemTemp.createTemp('iperon_downloads'));

  tearDown(() => dir.delete(recursive: true));

  Future<File> write(String name, List<int> content) async => File('${dir.path}/$name').writeAsBytes(content, flush: true);

  List<int> bytes(int seed) => List.generate(4096, (i) => (seed + i * 7) & 0xFF);

  group('тот же файл', () {
    test('одинаковое содержимое — тот же, иначе нет', () async {
      final source = await write('a.bin', bytes(1));
      expect(await MediaFiles.sameContentForTest(source, await write('b.bin', bytes(1))), isTrue);
      expect(await MediaFiles.sameContentForTest(source, await write('c.bin', bytes(2))), isFalse);
      // Другая длина — тоже не тот же, даже с общим началом.
      expect(await MediaFiles.sameContentForTest(source, await write('d.bin', [...bytes(1), 0])), isFalse);
      // Файла в загрузках нет.
      expect(await MediaFiles.sameContentForTest(source, File('${dir.path}/missing.bin')), isFalse);
    });

    test('длинный файл: различие в хвосте замечается, в середине — нет', () async {
      final long = List.filled(9 * 1024 * 1024, 1);
      final source = await write('long-a.bin', long);
      // Начало одно и то же, различие в последнем байте (метаданные в конце
      // файла) — не тот же файл, копия не переиспользуется.
      final other = [...long];
      other[other.length - 1] = 2;
      expect(await MediaFiles.sameContentForTest(source, await write('long-b.bin', other)), isFalse);
      // Между сравниваемым началом и хвостом — по-прежнему не читается ради
      // «Открыть».
      final middle = [...long];
      middle[8 * 1024 * 1024 + 512 * 1024] = 3;
      expect(await MediaFiles.sameContentForTest(source, await write('long-c.bin', middle)), isTrue);
      // Файл длиннее начала ненамного: хвост перекрывает начало, различие в
      // первом сравнённом байте за ним всё равно замечается.
      final short = List.filled(8 * 1024 * 1024 + 1024, 1);
      final shortOther = [...short];
      shortOther[short.length - 1] = 4;
      expect(await MediaFiles.sameContentForTest(await write('short-a.bin', short), await write('short-b.bin', shortOther)), isFalse);
    });
  });

  group('уникальное имя', () {
    late Directory src;

    setUp(() async => src = await Directory('${dir.path}/src').create());

    test('занятое имя — «имя (1).ext»', () async {
      final source = await File('${src.path}/cache.bin').writeAsBytes(bytes(3));
      // В «загрузках» уже лежат photo.jpg и photo (1).jpg.
      await File('${dir.path}/photo.jpg').writeAsBytes(const [9]);
      await File('${dir.path}/photo (1).jpg').writeAsBytes(const [9]);

      final first = await MediaFiles.copyUniqueForTest(MediaFile(source.path, name: 'photo.jpg'), dir);
      // Имя вложения пустое — как у источника в кэше.
      final plain = await MediaFiles.copyUniqueForTest(MediaFile(source.path), dir);

      expect(first, '${dir.path}/photo (2).jpg');
      expect(await File(first).readAsBytes(), bytes(3));
      expect(plain, '${dir.path}/cache.bin');
    });

    test('два одновременных сохранения — два файла', () async {
      final a = await File('${src.path}/a.bin').writeAsBytes(bytes(10));
      final b = await File('${src.path}/b.bin').writeAsBytes(bytes(20));

      final paths = await Future.wait([
        MediaFiles.copyUniqueForTest(MediaFile(a.path, name: 'same.bin'), dir),
        MediaFiles.copyUniqueForTest(MediaFile(b.path, name: 'same.bin'), dir),
      ]);

      expect(paths.toSet().length, 2);
      expect({for (final path in paths) await File(path).readAsBytes()}, {bytes(10), bytes(20)});
    });

    test('не дописалась — недоделанной копии не остаётся', () async {
      final missing = MediaFile('${src.path}/no-such-file.bin', name: 'broken.bin');

      await expectLater(MediaFiles.copyUniqueForTest(missing, dir), throwsA(isA<FileSystemException>()));
      expect(await dir.list().where((entry) => entry is File).toList(), isEmpty);
    });
  });
}
