import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:messenger/chats/media_files.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/screens/chats/chat_common.dart';
import 'package:path/path.dart' as p;

void main() {
  late Translations t;

  setUpAll(() async {
    t = await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  late Directory dir;

  setUp(() async {
    getIt.registerSingleton<Logger>(Logger());
    dir = await Directory.systemTemp.createTemp('media_files_test');
    // Плагина буфера в тестах нет: без мока вызов канала висит бесконечно.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('pasteboard'),
      (call) async => throw MissingPluginException('нет реализации в тестах'),
    );
  });

  tearDown(() async {
    getIt.reset();
    await dir.delete(recursive: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('pasteboard'), null);
  });

  Future<String> file(String name) async {
    final file = File(p.join(dir.path, name));
    await file.writeAsString(name);
    return file.path;
  }

  test('setKeyboardPaste: вне iOS канал files не дёргается', () async {
    // Тесты идут на macOS: перехват вставки есть только в iOS-раннере, и без
    // гейта каждый фокус поля ввода писал в лог MissingPluginException.
    expect(Platform.isIOS, isFalse);
    const channel = MethodChannel('net.iperon.messenger/files');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await MediaFiles.setKeyboardPaste(true);
    await MediaFiles.setKeyboardPaste(false);

    expect(calls, isEmpty);
  });

  test('фото + файл: порядок, типы и настоящее имя файла', () async {
    final photo = await file('paste_1.jpg');
    final document = await file('paste_2.bin');
    final pasted = await MediaFiles.parsePasted([
      {'path': photo, 'video': false, 'file': false, 'name': ''},
      {'path': document, 'video': false, 'file': true, 'name': 'Отчёт.pdf'},
    ]);
    expect(pasted, hasLength(2));
    expect(pasted[0].path, photo);
    expect(pasted[0].file, isFalse);
    // Имя из буфера стало именем файла, старого `paste_…` больше нет.
    expect(pasted[1].file, isTrue);
    expect(p.basename(pasted[1].path), 'Отчёт.pdf');
    expect(File(document).existsSync(), isFalse);
    // В черновиках — фото и файл (файл как есть, без сжатия).
    final kinds = [for (final f in pasted) attachmentDraft(f.path, asFile: f.file).kind];
    expect(kinds, [models.MessageKind.photo, models.MessageKind.file]);
  });

  test('только файл: имя из буфера становится именем файла', () async {
    final document = await file('paste_0.bin');
    final pasted = await MediaFiles.parsePasted([
      {'path': document, 'video': false, 'file': true, 'name': 'Инструкция.pdf'},
    ]);
    expect(pasted.single.file, isTrue);
    expect(pasted.single.video, isFalse);
    expect(p.basename(pasted.single.path), 'Инструкция.pdf');
    expect(attachmentDraft(pasted.single.path, asFile: pasted.single.file).kind, models.MessageKind.file);
  });

  test('два фото + видео: исходный порядок, видео помечено', () async {
    final first = await file('paste_0.jpg');
    final second = await file('paste_1.png');
    final video = await file('paste_2.mp4');
    final pasted = await MediaFiles.parsePasted([
      {'path': first, 'video': false, 'file': false, 'name': ''},
      {'path': second, 'video': false, 'file': false, 'name': ''},
      {'path': video, 'video': true, 'file': false, 'name': ''},
    ]);
    expect([for (final f in pasted) f.path], [first, second, video]);
    expect([for (final f in pasted) f.video], [false, false, true]);
    final kinds = [for (final f in pasted) attachmentDraft(f.path, asFile: f.file).kind];
    expect(kinds, [models.MessageKind.photo, models.MessageKind.photo, models.MessageKind.video]);
  });

  test('два файла с одним именем — второму «имя (1).ext»', () async {
    final first = await file('paste_0.bin');
    final second = await file('paste_1.bin');
    final pasted = await MediaFiles.parsePasted([
      {'path': first, 'video': false, 'file': true, 'name': 'a.pdf'},
      {'path': second, 'video': false, 'file': true, 'name': 'a.pdf'},
    ]);
    expect(p.basename(pasted[0].path), 'a.pdf');
    expect(p.basename(pasted[1].path), 'a (1).pdf');
  });

  test('запрещённые символы в имени из буфера заменяются', () async {
    final document = await file('paste_0.bin');
    final pasted = await MediaFiles.parsePasted([
      {'path': document, 'video': false, 'file': true, 'name': 'a/b:c.pdf'},
    ]);
    expect(p.basename(pasted.single.path), 'b_c.pdf');
  });

  testWidgets('пустой буфер — тост pasteFailed', (tester) async {
    // На хосте тестов вставка идёт по десктопной ветке: плагина буфера нет,
    // вставлять нечего — тот же путь «пусто», что и с пустым ответом канала.
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(onPressed: () => pasteClipboardMedia(context), child: const Text('paste')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('paste'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(t.screenChat.pasteFailed), findsOneWidget);
  });
}
