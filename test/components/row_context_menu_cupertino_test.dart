import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;
import 'package:messenger/components/chats/row_context_menu_cupertino.dart';
import 'package:messenger/i18n/translations.g.dart';

void main() {
  setUpAll(() async {
    await AppLocale.ru.build();
  });

  // Диагностика срабатывания защиты (по умолчанию — журнал и non-fatal в
  // Crashlytics) — сюда.
  final defaultReport = RowMenuDiagnostics.report;
  final reported = <String>[];
  setUp(() {
    reported.clear();
    RowMenuDiagnostics.report = (reason, _) => reported.add(reason);
  });
  tearDown(() => RowMenuDiagnostics.report = defaultReport);

  Widget host({required bool withRow, required VoidCallback run}) => TranslationProvider(
    child: MaterialApp(
      home: Scaffold(
        body: ListView(
          children: [
            if (withRow)
              Builder(
                builder: (context) => RowContextMenuCupertino(
                  background: const Color(0xFFFFFFFF),
                  actions: [
                    RowMenu(context, place: 'list row', details: () => 'row=removed').action('Действие', CupertinoIcons.doc_on_doc, run),
                  ],
                  child: const Text('Строка'),
                ),
              ),
          ],
        ),
      ),
    ),
  );

  // Меню открывается долгим нажатием — как на устройстве: «нажатие» начинается
  // по kPressTimeout, анимация нажатия (800 мс в cupertino_ui) должна доиграть
  // кадр за кадром, пока палец на экране.
  Future<void> openMenu(WidgetTester tester) async {
    final press = await tester.startGesture(tester.getCenter(find.text('Строка')));
    await tester.pump(kPressTimeout);
    await tester.pump(const Duration(milliseconds: 900));
    await press.up();
    await tester.pumpAndSettle();
    expect(find.text('Действие'), findsOneWidget);
  }

  testWidgets('строку убрали при открытом меню: меню закрывается, действие не выполняется', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    var runs = 0;
    await tester.pumpWidget(host(withRow: true, run: () => runs++));
    await openMenu(tester);

    // Сообщение удалили с другого устройства: строки в списке больше нет, меню
    // (маршрут корневого навигатора) ещё открыто.
    await tester.pumpWidget(host(withRow: false, run: () => runs++));
    await tester.pump();
    expect(find.byType(RowContextMenuCupertino), findsNothing);
    expect(find.text('Действие'), findsOneWidget);

    await tester.tap(find.text('Действие'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Действие'), findsNothing);
    expect(runs, 0);
    expect(reported, ['context menu "list row": action "Действие" pressed after its context was unmounted; row=removed']);
  });

  testWidgets('строка на месте: меню закрывается, действие выполняется', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    var runs = 0;
    await tester.pumpWidget(host(withRow: true, run: () => runs++));
    await openMenu(tester);

    await tester.tap(find.text('Действие'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Действие'), findsNothing);
    expect(find.byType(RowContextMenuCupertino), findsOneWidget);
    expect(runs, 1);
    expect(reported, isEmpty);
  });

  test('диагностика без инициализированного Firebase не бросает', () {
    // Firebase не инициализирован, Logger не зарегистрирован: журнал и
    // Crashlytics пропускаются.
    expect(() => defaultReport('reason', StackTrace.current), returnsNormally);
  });
}
