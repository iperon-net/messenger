import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/platform.dart';
import 'package:messenger/screens/home/calls_material.dart';
import 'package:messenger/screens/home/calls_tab_menu.dart';

// Вкладка «Звонки» там, где звонков нет (Windows до шагов 19–20 плана 39):
// вместо журнала — заглушка, без поиска, без запросов разрешений (CallsCubit не
// нужен) и без меню долгого тапа, которым очищалась бы невидимая история.
// Гейт подменяется: хост тестов — macOS, где звонки есть.

void main() {
  Future<void> pump(WidgetTester tester, Widget home) => tester.pumpWidget(TranslationProvider(child: m.MaterialApp(home: home)));

  setUpAll(() async {
    await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  setUp(() => AppPlatform.hasCallsForTest = false);

  tearDown(() => AppPlatform.hasCallsForTest = null);

  testWidgets('заглушка вместо журнала, CallsCubit не требуется', (tester) async {
    await pump(tester, const CallsMaterial());
    await tester.pump();

    expect(find.text('Звонки появятся в следующем обновлении'), findsOneWidget);
    expect(find.text('Звонки'), findsOneWidget);
    expect(find.byType(m.ListView), findsNothing);
    expect(find.byType(m.TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('долгий тап по вкладке ничего не очищает: слоя меню нет', (tester) async {
    await pump(tester, const SizedBox.expand(child: CallsTabMenu()));
    // Слой без распознавателя жестов не попадает в hit-тест — отсюда
    // warnIfMissed: false; жест ушёл бы панели вкладок.
    await tester.longPress(find.byType(CallsTabMenu), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Очистить историю звонков'), findsNothing);
  });

  testWidgets('со звонками меню вкладки на месте', (tester) async {
    AppPlatform.hasCallsForTest = true;
    await pump(tester, const SizedBox.expand(child: CallsTabMenu()));
    await tester.longPress(find.byType(CallsTabMenu));
    await tester.pumpAndSettle();

    expect(find.text('Очистить историю звонков'), findsOneWidget);
    Navigator.of(find.text('Очистить историю звонков').evaluate().first).pop();
    await tester.pumpAndSettle();
  });
}
