import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/screens/chats/chat_common.dart';

void main() {
  // Лента впервые построена, когда её маршрут уже под непрозрачным (экран
  // открыт поверх): страница строится (maintainState у маршрутов), но не
  // раскладывается — у позиции прокрутки нет размеров вьюпорта и содержимого,
  // их чтение падает (null check в release — docs/plans/16-crashlytics-fixes.md).
  late ScrollController scroll;
  late GlobalKey firstRow;
  late ValueNotifier<bool> withList;
  late OverlayEntry cover;

  Future<void> pumpFeed(WidgetTester tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Overlay(
          initialEntries: [
            OverlayEntry(
              maintainState: true,
              builder: (_) => ValueListenableBuilder(
                valueListenable: withList,
                builder: (_, value, _) {
                  if (!value) return const Text('Загрузка');
                  return CustomScrollView(
                    controller: scroll,
                    slivers: [
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => SizedBox(key: index == 0 ? firstRow : null, height: 100, child: Text('Строка $index')),
                          childCount: 200,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            cover,
          ],
        ),
      ),
    );
  }

  setUp(() {
    scroll = ScrollController();
    firstRow = GlobalKey();
    withList = ValueNotifier(false);
    cover = OverlayEntry(opaque: true, builder: (_) => const SizedBox.expand());
  });

  tearDown(() {
    scroll.dispose();
    withList.dispose();
  });

  List<models.Message> messages() => [
    for (var i = 0; i < 5; i++) models.Message(id: '$i', chatID: 'chat', text: 'Сообщение $i', date: DateTime(2026, 12, 7, 12, i)),
  ];

  testWidgets('лента построена под непрозрачным маршрутом: scrollToMessage и jumpToBottom не бросают', (tester) async {
    await pumpFeed(tester);
    // Лента появилась в дереве, когда маршрут уже был закрыт другим экраном.
    withList.value = true;
    await tester.pump();
    expect(scroll.hasClients, isTrue);
    expect(scroll.position.hasViewportDimension, isFalse);
    expect(scroll.position.hasContentDimensions, isFalse);

    final tracker = ChatScrollTracker(scroll, (_) => GlobalKey());
    addTearDown(tracker.dispose);
    await scrollToMessage(scroll, firstRow);
    await tracker.jumpToBottom();
    expect(tester.takeException(), isNull);

    // Экран поверх закрыли — лента разложена, прокрутка работает.
    cover.remove();
    await tester.pump();
    expect(scroll.position.hasViewportDimension, isTrue);

    scroll.jumpTo(4000);
    await tester.pump();
    // Анимация к низу идёт кадрами — качаем кадры, пока не доедет.
    final toBottom = tracker.jumpToBottom();
    await tester.pumpAndSettle();
    await toBottom;
    expect(scroll.offset, 0);

    await scrollToMessage(scroll, firstRow, duration: Duration.zero);
    expect(tester.takeException(), isNull);
  });

  testWidgets('лента построена под непрозрачным маршрутом: трекер не читает геометрию ленты', (tester) async {
    await pumpFeed(tester);
    withList.value = true;
    await tester.pump();
    expect(scroll.position.hasViewportDimension, isFalse);

    final tracker = ChatScrollTracker(scroll, (_) => GlobalKey(), toLatest: () async {});
    addTearDown(tracker.dispose);
    // Разделитель непрочитанных — после кадра прокрутка к нему.
    tracker.update(messages(), '2');
    await tester.pump();
    await tracker.down();
    expect(tester.takeException(), isNull);

    cover.remove();
    await tester.pump();
    tracker.update(messages(), '2');
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
