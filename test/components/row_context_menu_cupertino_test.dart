import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show AppBar, MaterialApp, Scaffold;
import 'package:messenger/components/chats/row_context_menu_cupertino.dart';
import 'package:messenger/i18n/translations.g.dart';

/// Закрытия маршрутов навигатора: вслед за меню не должно закрыться что-то
/// ещё — и меню не закрывается дважды.
class _Pops extends NavigatorObserver {
  final routes = <Route<dynamic>>[];

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => routes.add(route);
}

/// Состояние тестового экрана: строка меню на месте, сколько раз запущено
/// действие пункта и что после него, пересборка.
class _State {
  bool withRow = true;
  int runs = 0;
  VoidCallback afterRun = () {};
  late VoidCallback rebuild;
}

/// Экран со строкой меню. [anchor] — меню через якорь; иначе —
/// `CupertinoContextMenu.builder` напрямую: так проверяется защита
/// `RowMenu.close` сама по себе, без автозакрытия.
class _Screen extends StatefulWidget {
  const _Screen(this.state, {this.anchor = true});

  final _State state;
  final bool anchor;

  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    state.rebuild = () => setState(() {});
    const child = Text('Строка');
    return Scaffold(
      appBar: AppBar(title: const Text('Экран')),
      body: ListView(
        children: [
          if (state.withRow)
            Builder(
              builder: (context) {
                final actions = [
                  RowMenu(context, place: 'list row', details: () => 'row=removed').action('Действие', CupertinoIcons.doc_on_doc, () {
                    state.runs++;
                    state.afterRun();
                  }),
                ];
                return widget.anchor
                    ? RowContextMenuCupertino(background: const Color(0xFFFFFFFF), actions: actions, child: child)
                    : CupertinoContextMenu.builder(enableHapticFeedback: true, actions: actions, builder: (context, animation) => child);
              },
            ),
        ],
      ),
    );
  }
}

Widget _app(Widget home, _Pops pops) => TranslationProvider(
  child: MaterialApp(navigatorObservers: [pops], home: home),
);

/// Ленивая лента, как в чате: строит только окно и ещё `cacheExtent`, строки —
/// по ключам (id сообщения), конец списка внизу.
class _Feed extends StatefulWidget {
  const _Feed(this.state);

  final _FeedState state;

  @override
  State<_Feed> createState() => _FeedStateState();
}

class _FeedState {
  static const rowHeight = 80.0;

  List<int> items = List.generate(30, (i) => i);
  int runs = 0;
  late VoidCallback rebuild;

  /// Пришли новые сообщения — под строкой с открытым меню.
  void receive(int count) {
    items = [...List.generate(count, (i) => 1000 + i), ...items];
    rebuild();
  }
}

class _FeedStateState extends State<_Feed> {
  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    state.rebuild = () => setState(() {});
    return Scaffold(
      appBar: AppBar(title: const Text('Экран')),
      body: ListView.builder(
        reverse: true,
        itemCount: state.items.length,
        itemBuilder: (context, index) => Builder(
          key: ValueKey(state.items[index]),
          builder: (context) => RowContextMenuCupertino(
            background: const Color(0xFFFFFFFF),
            actions: [RowMenu(context, place: 'feed row').action('Действие', CupertinoIcons.doc_on_doc, () => state.runs++)],
            child: const ColoredBox(
              color: Color(0xFFFFFFFF),
              child: SizedBox(height: _FeedState.rowHeight),
            ),
          ),
        ),
      ),
    );
  }
}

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

  // Меню открывается долгим нажатием — как на устройстве: «нажатие» начинается
  // по kPressTimeout, анимация нажатия (800 мс в cupertino_ui) должна доиграть
  // кадр за кадром, пока палец на экране.
  Future<void> openMenu(WidgetTester tester, Finder row) async {
    final press = await tester.startGesture(tester.getCenter(row));
    await tester.pump(kPressTimeout);
    await tester.pump(const Duration(milliseconds: 900));
    await press.up();
    await tester.pumpAndSettle();
    expect(find.text('Действие'), findsOneWidget);
  }

  /// Меню доигрывает закрытие и уходит из дерева.
  Future<void> expectMenuClosed(WidgetTester tester) async {
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Действие'), findsNothing);
  }

  /// Строка в списке (превью открытого меню показывает ту же подпись —
  /// отдельно от списка).
  Finder rowInList() => find.descendant(of: find.byType(ListView), matching: find.text('Строка'));

  void ios() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
  }

  testWidgets('лента выбросила строку под открытым меню: меню закрывается само', (tester) async {
    ios();
    final state = _FeedState();
    final pops = _Pops();
    await tester.pumpWidget(_app(_Feed(state), pops));
    await openMenu(tester, find.byKey(const ValueKey(3)));

    // Триггер из релиза: под строкой пришло больше экрана новых сообщений —
    // строка ушла за пределы кэша ленты.
    state.receive(10);
    await tester.pump();
    expect(find.byKey(const ValueKey(3)), findsNothing);

    await expectMenuClosed(tester);
    expect(find.text('Экран'), findsOneWidget);
    expect(pops.routes, hasLength(1));
    expect(state.runs, 0);
    expect(reported, isEmpty);
  });

  // Пункт «Удалить» закрывает меню и удаляет строку: строка уходит из дерева,
  // пока меню ещё закрывается, — вслед за ним не должен уйти экран.
  testWidgets('действие удаляет строку: вслед за меню экран не закрывается', (tester) async {
    ios();
    final state = _State();
    state.afterRun = () {
      state.withRow = false;
      state.rebuild();
    };
    final pops = _Pops();
    await tester.pumpWidget(_app(_Screen(state), pops));
    await openMenu(tester, find.text('Строка'));

    await tester.tap(find.text('Действие'));
    await expectMenuClosed(tester);
    expect(find.text('Экран'), findsOneWidget);
    expect(rowInList(), findsNothing);
    expect(pops.routes, hasLength(1));
    expect(state.runs, 1);
    expect(reported, isEmpty);
  });

  testWidgets('строка ушла, пока меню закрывается: экран остаётся', (tester) async {
    ios();
    final state = _State();
    final pops = _Pops();
    await tester.pumpWidget(_app(_Screen(state), pops));
    await openMenu(tester, find.text('Строка'));

    // Тап мимо меню — оно закрывается.
    await tester.tapAt(const Offset(40, 560));
    await tester.pump();
    expect(find.text('Действие'), findsOneWidget);

    state.withRow = false;
    state.rebuild();
    await expectMenuClosed(tester);
    expect(find.text('Экран'), findsOneWidget);
    expect(pops.routes, hasLength(1));
    expect(state.runs, 0);
    expect(reported, isEmpty);
  });

  testWidgets('строку убрали после закрытия меню: ничего не закрывается', (tester) async {
    ios();
    final state = _State();
    final pops = _Pops();
    await tester.pumpWidget(_app(_Screen(state), pops));
    await openMenu(tester, find.text('Строка'));
    await tester.tapAt(const Offset(40, 560));
    await expectMenuClosed(tester);

    state.withRow = false;
    state.rebuild();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Экран'), findsOneWidget);
    expect(rowInList(), findsNothing);
    expect(pops.routes, hasLength(1));
  });

  // Над меню — другой маршрут: `pop` снял бы его, меню убирается на месте.
  testWidgets('над меню открыт другой маршрут: снимается только меню', (tester) async {
    ios();
    final state = _State();
    final pops = _Pops();
    await tester.pumpWidget(_app(_Screen(state), pops));
    await openMenu(tester, find.text('Строка'));

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(
      navigator.push<void>(
        CupertinoPageRoute<void>(
          builder: (context) => const Scaffold(body: Center(child: Text('Диалог'))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Диалог'), findsOneWidget);

    state.withRow = false;
    state.rebuild();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Диалог'), findsOneWidget);
    expect(pops.routes, isEmpty);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('Экран'), findsOneWidget);
    expect(find.text('Действие'), findsNothing);
  });

  // Экран под меню ушёл из стека навигатора (переход по уведомлению): меню
  // закрывается вслед за ним, корень остаётся.
  testWidgets('экран с меню закрылся: меню закрывается, корень остаётся', (tester) async {
    ios();
    final state = _State();
    final pops = _Pops();
    await tester.pumpWidget(_app(const Scaffold(body: Text('Корень')), pops));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    final screen = CupertinoPageRoute<void>(builder: (context) => _Screen(state));
    unawaited(navigator.push<void>(screen));
    await tester.pumpAndSettle();
    await openMenu(tester, find.text('Строка'));

    navigator.removeRoute(screen);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Действие'), findsNothing);
    expect(find.text('Экран'), findsNothing);
    expect(find.text('Корень'), findsOneWidget);
    expect(pops.routes, hasLength(1));
    expect(state.runs, 0);
    expect(reported, isEmpty);
  });

  // Защита `RowMenu.close` — последний рубеж, на гонку нажатия с уходом строки:
  // меню без якоря, строка ушла при открытом меню.
  testWidgets('защита: строка ушла при открытом меню без якоря — пункт закрывает меню, действие не выполняется', (tester) async {
    ios();
    final state = _State();
    await tester.pumpWidget(_app(_Screen(state, anchor: false), _Pops()));
    await openMenu(tester, find.text('Строка'));

    // Сообщение удалили с другого устройства: строки в списке больше нет, меню
    // (маршрут корневого навигатора) ещё открыто.
    state.withRow = false;
    state.rebuild();
    await tester.pump();
    expect(rowInList(), findsNothing);
    expect(find.text('Действие'), findsOneWidget);

    await tester.tap(find.text('Действие'));
    await expectMenuClosed(tester);
    expect(find.text('Экран'), findsOneWidget);
    expect(state.runs, 0);
    expect(reported, ['context menu "list row": action "Действие" pressed after its context was unmounted; row=removed']);
  });

  testWidgets('строка на месте: меню закрывается, действие выполняется', (tester) async {
    ios();
    final state = _State();
    await tester.pumpWidget(_app(_Screen(state), _Pops()));
    await openMenu(tester, find.text('Строка'));

    await tester.tap(find.text('Действие'));
    await expectMenuClosed(tester);
    expect(find.text('Строка'), findsOneWidget);
    expect(state.runs, 1);
    expect(reported, isEmpty);
  });

  test('диагностика без инициализированного Firebase не бросает', () {
    // Firebase не инициализирован, Logger не зарегистрирован: журнал и
    // Crashlytics пропускаются.
    expect(() => defaultReport('reason', StackTrace.current), returnsNormally);
  });
}
