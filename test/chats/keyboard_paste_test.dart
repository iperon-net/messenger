import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/media_files.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/screens/chats/compose_controller.dart';
import 'package:messenger/screens/chats/compose_format_menu.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

void main() {
  setUpAll(() async {
    await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  final calls = <MethodCall>[];
  late Directory dir;

  setUp(() async {
    getIt.registerSingleton<Logger>(Logger());
    // Перехват вставки — только iOS; сценарий фокуса прогоняется на macOS.
    MediaFiles.keyboardPasteSupportedForTest = true;
    dir = await Directory.systemTemp.createTemp('keyboard_paste_test');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    // Канал files: записываем вызовы (перехват включается/выключается).
    messenger.setMockMethodCallHandler(const MethodChannel('net.iperon.messenger/files'), (call) async {
      calls.add(call);
      return null;
    });
    // Временный каталог для файлов вставки (path_provider в тестах молчит).
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    // Плагин десктопного буфера в тестах отсутствует — без мока вызов висит.
    messenger.setMockMethodCallHandler(
      const MethodChannel('pasteboard'),
      (call) async => throw MissingPluginException('нет реализации в тестах'),
    );
  });

  tearDown(() async {
    calls.clear();
    MediaFiles.keyboardPasteTarget = null;
    MediaFiles.keyboardPasteSupportedForTest = null;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('net.iperon.messenger/files'), null);
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), null);
    messenger.setMockMethodCallHandler(const MethodChannel('pasteboard'), null);
    getIt.reset();
    await dir.delete(recursive: true);
  });

  Widget host(ComposeController input, FocusNode focus) => TranslationProvider(
    child: MaterialApp(
      home: Scaffold(
        body: TextField(controller: input, focusNode: focus),
      ),
    ),
  );

  testWidgets('фокус поля чата — перехват включён и цель установлена, потеря — выключены', (tester) async {
    final input = ComposeController();
    final focus = FocusNode();
    final menu = ComposeFormatMenu(input, onPasteMedia: (_) {}, focus: focus);
    addTearDown(menu.dispose);
    await tester.pumpWidget(host(input, focus));

    focus.requestFocus();
    await tester.pump();
    final on = calls.lastWhere((call) => call.method == 'setKeyboardPaste');
    expect(on.arguments['dir'], isNotNull);
    expect(MediaFiles.keyboardPasteTarget, isNotNull);

    focus.unfocus();
    await tester.pump();
    expect(calls.last.method, 'setKeyboardPaste');
    expect(calls.last.arguments['dir'], isNull);
    expect(MediaFiles.keyboardPasteTarget, isNull);
  });

  testWidgets('dispose снимает перехват и цель', (tester) async {
    final input = ComposeController();
    final focus = FocusNode();
    final menu = ComposeFormatMenu(input, onPasteMedia: (_) {}, focus: focus);
    await tester.pumpWidget(host(input, focus));
    focus.requestFocus();
    await tester.pump();
    expect(calls.last.arguments['dir'], isNotNull);

    menu.dispose();
    await tester.pump();
    expect(calls.last.method, 'setKeyboardPaste');
    expect(calls.last.arguments['dir'], isNull);
    expect(MediaFiles.keyboardPasteTarget, isNull);
  });

  test('событие keyboardPaste — файлы уходят в цель, без цели — игнор', () async {
    final photo = File(p.join(dir.path, 'paste_0.jpg'))..writeAsStringSync('photo');
    final document = File(p.join(dir.path, 'paste_1.bin'))..writeAsStringSync('doc');
    final received = <PastedFile>[];
    MediaFiles.keyboardPasteTarget = (pasted) async => received.addAll(pasted);
    await MediaFiles.keyboardPaste([
      {'path': photo.path, 'video': false, 'file': false, 'name': ''},
      {'path': document.path, 'video': false, 'file': true, 'name': 'doc.pdf'},
    ]);
    expect(received, hasLength(2));
    expect(received[0].file, isFalse);
    expect(received[1].file, isTrue);
    // Имя из буфера наведено на файле.
    expect(p.basename(received[1].path), 'doc.pdf');
    expect(File(received[1].path).existsSync(), isTrue);

    // Цели нет — событие игнорируется без исключения.
    MediaFiles.keyboardPasteTarget = null;
    await MediaFiles.keyboardPaste([
      {'path': photo.path, 'video': false, 'file': false, 'name': ''},
    ]);
  });
}
