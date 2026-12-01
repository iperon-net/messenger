import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
// Делегаты — как в app_material.dart: свои из material_ui / cupertino_ui и
// фреймворковые для виджетов из сторонних пакетов (пакет эмодзи → TabBar).
// ignore: deprecated_member_use
import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
// ignore: deprecated_member_use
import 'package:flutter_localizations/flutter_localizations.dart' as flutter_l10n show GlobalMaterialLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:messenger/components/actions_sheet_material.dart';
import 'package:messenger/components/chats/desktop_emoji_button.dart';
import 'package:messenger/components/chats/reaction_emoji_picker.dart';
import 'package:messenger/i18n/translations.g.dart';

// Лист выбора эмодзи-реакции (план 14-reactions-any-emoji): тап по эмодзи
// возвращает его и закрывает лист, выбранные подсвечены. На хосте тестов
// (macOS) открывается десктопный вариант — то же содержимое, что в bottom sheet
// Android и в листе iOS (emojiPickerView). Эмодзи без встроенной анимации:
// анимированная ячейка рисуется Lottie, а не текстом.
const _grinning = '😃';
const _kissing = '😗';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  setUp(() {
    // «Недавние» пакета — в SharedPreferences; без хранилища сетка не грузится.
    // То же, что SharedPreferences.setMockInitialValues({}), без зависимости от
    // пакета в тестах.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/shared_preferences'),
      (call) async => switch (call.method) {
        'getAll' => <String, Object>{},
        'setString' => true,
        _ => null,
      },
    );
  });

  Widget app(void Function(String emoji) onPicked, {Set<String> selected = const {}}) => TranslationProvider(
    child: MaterialApp(
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        // ignore: deprecated_member_use
        flutter_l10n.GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ru')],
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final emoji = await showReactionEmojiPicker(context, selected: selected);
              if (emoji != null) onPicked(emoji);
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );

  // Появление окошка и «пружинка» ячейки; Lottie в сетке крутится вечно —
  // pumpAndSettle не годится.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('тап по эмодзи возвращает его и закрывает лист', (tester) async {
    final picked = <String>[];
    await tester.pumpWidget(app(picked.add));
    await tester.tap(find.text('open'));
    await settle(tester);

    expect(find.byType(EmojiPickerPopup), findsOneWidget);
    // «Недавние» пусты — открыта первая группа, а не пустая страница.
    expect(find.text(_grinning), findsOneWidget);

    await tester.tap(find.text(_grinning));
    await settle(tester);
    expect(picked, [_grinning]);
    expect(find.byType(EmojiPickerPopup), findsNothing);
  });

  testWidgets('клик мимо закрывает лист без выбора', (tester) async {
    final picked = <String>[];
    await tester.pumpWidget(app(picked.add));
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(find.byType(EmojiPickerPopup), findsOneWidget);

    await tester.tapAt(const Offset(4, 4));
    await settle(tester);
    expect(picked, isEmpty);
    expect(find.byType(EmojiPickerPopup), findsNothing);
  });

  testWidgets('выбранная реакция подсвечена кружком', (tester) async {
    await tester.pumpWidget(app((_) {}, selected: {_grinning}));
    await tester.tap(find.text('open'));
    await settle(tester);

    bool inCircle(String emoji) =>
        tester.widgetList<DecoratedBox>(find.ancestor(of: find.text(emoji), matching: find.byType(DecoratedBox))).any((box) {
          final decoration = box.decoration;
          return decoration is BoxDecoration && decoration.shape == BoxShape.circle;
        });
    expect(inCircle(_grinning), isTrue);
    expect(inCircle(_kissing), isFalse);
  });

  testWidgets('десктоп: окошко у курсора', (tester) async {
    DesktopPointer.last = const Offset(200, 150);
    addTearDown(() => DesktopPointer.last = null);
    await tester.pumpWidget(app((_) {}));
    await tester.tap(find.text('open'));
    await settle(tester);

    final popup = find.byType(EmojiPickerPopup);
    expect(popup, findsOneWidget);
    expect(tester.getTopLeft(popup), const Offset(206, 150));
    expect(tester.getSize(popup).width, EmojiPickerPopup.width);
  });
}
