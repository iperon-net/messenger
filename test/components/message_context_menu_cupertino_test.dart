import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/screens/chats/message_context_menu_cupertino.dart';

// Меню сообщения (iOS) по фазам: удержание (копия пузыря в overlay), переход
// маршрута, открытое меню, закрытие и повторное нажатие. Сообщение выше окна
// ленты на удержании закрывало весь экран вместе с навбаром и зоной
// статус-бара, а превью в переходе растягивалось на тот же прямоугольник.
// Экран 320×568, безопасные зоны 30/30, навбар 0…74 (статус-бар 30 + панель 44).
const _screen = Size(320, 568);
const _safeTop = 30.0;
const _safeBottom = 538.0;
const _barBottom = 74.0;

void main() {
  testWidgets('превью и действия помещаются при большом тексте', (tester) async {
    // Меню открывается по-настоящему: палец держат до конца нажатия (100 + 800 мс).
    final menu = await _Menu.pump(tester, height: 1500, top: -600, actions: 4, textScaler: const TextScaler.linear(1.6));
    final press = await menu.hold();
    final frames = await menu.frames();
    await press.up();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(FittedBox), findsNothing);
    final actions = menu.actionRects;
    expect(actions, hasLength(4));
    for (final rect in actions) {
      expect(rect.top, greaterThanOrEqualTo(_safeTop));
      expect(rect.bottom, lessThanOrEqualTo(_safeBottom));
    }
    final preview = menu.previewRect;
    expect(preview.top, greaterThanOrEqualTo(_safeTop));
    expect(preview.bottom, lessThanOrEqualTo(actions.first.top));
    // И в переходе превью остаётся в безопасной зоне.
    expect(frames, isNotEmpty);
    for (final rect in frames) {
      expect(rect.top, greaterThanOrEqualTo(_safeTop), reason: 'превью $rect выше безопасной зоны');
      expect(rect.bottom, lessThanOrEqualTo(_safeBottom), reason: 'превью $rect ниже безопасной зоны');
    }
  });

  testWidgets('сообщение выше окна ленты: на удержании копия не выходит из окна', (tester) async {
    final menu = await _Menu.pump(tester, height: 900, top: -300);
    final feed = tester.getRect(menu.feed);

    final press = await menu.hold();

    expect(menu.bubbles, findsNWidgets(2));
    // Как у обычного сообщения: копия подрастает вокруг центра пузыря (у
    // высокого — не больше чем на 2%), оставаясь его копией.
    final copy = tester.getRect(menu.copy);
    expect(copy.width, greaterThan(feed.width));
    expect(copy.width, lessThanOrEqualTo(feed.width * 1.02 + 0.01));
    expect(copy.center.dx, closeTo(feed.center.dx, 0.01));
    expect(copy.center.dy, closeTo(feed.center.dy, 0.01));
    // Над окном ленты (навбар, зона статус-бара) копии нет — обрезка действует и на касания.
    expect(menu.hits(menu.copy, const Offset(100, 50)), isFalse);
    expect(menu.hits(menu.copy, const Offset(100, _barBottom + 1)), isTrue);
    expect(menu.hits(menu.copy, const Offset(100, 300)), isTrue);
    expect(find.byType(CupertinoContextMenuAction), findsNothing);

    await press.up();
    await tester.pumpAndSettle();
  });

  testWidgets('сообщение выше окна ленты: превью в переходе сразу на месте открытого меню', (tester) async {
    final menu = await _Menu.pump(tester, height: 900, top: -300);

    final press = await menu.hold();
    final frames = await menu.frames();
    await press.up();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // До фикса превью стартовало прямоугольником копии (верх −309, высота 918)
    // и на отскоке кривой сжималось почти в ноль.
    expect(frames.length, greaterThan(10));
    final settled = menu.previewRect;
    for (final rect in frames) {
      expect(rect.top, greaterThanOrEqualTo(_safeTop), reason: 'превью $rect выше безопасной зоны');
      expect(rect.bottom, lessThanOrEqualTo(_safeBottom), reason: 'превью $rect ниже безопасной зоны');
      expect(rect, settled, reason: 'превью смещается в переходе');
    }
    expect(menu.actionRects, hasLength(3));
    for (final rect in menu.actionRects) {
      expect(rect.top, greaterThanOrEqualTo(_safeTop));
      expect(rect.bottom, lessThanOrEqualTo(_safeBottom));
    }
    expect(settled.bottom, lessThanOrEqualTo(menu.actionRects.first.top));
  });

  testWidgets('сообщение выше окна ленты: при закрытии превью не растягивается на пузырь', (tester) async {
    final menu = await _Menu.pump(tester, height: 900, top: -300);
    final press = await menu.hold();
    await menu.frames();
    await press.up();
    await tester.pumpAndSettle();
    final settled = menu.previewRect;

    // Тап мимо превью и действий — закрыть меню.
    await tester.tapAt(const Offset(300, 300));
    final frames = await menu.frames(count: 25);

    expect(tester.takeException(), isNull);
    expect(frames, isNotEmpty);
    for (final rect in frames) {
      expect(rect, settled, reason: 'превью смещается при закрытии');
    }
    expect(menu.bubbles, findsNWidgets(1));
    expect(tester.getRect(menu.feed), const Rect.fromLTWH(0, -300, 250, 900));

    // После закрытия ленту прокрутили и нажали снова: замеры — заново, обрезка
    // считается уже от нового положения пузыря.
    menu.scroll.jumpTo(menu.scroll.offset - 300);
    await tester.pump();
    expect(tester.getRect(menu.feed), rectMoreOrLessEquals(const Rect.fromLTWH(0, 0, 250, 900)));
    final again = await menu.hold();
    expect(tester.getRect(menu.copy).center.dx, closeTo(125, 0.01));
    expect(menu.hits(menu.copy, const Offset(100, 50)), isFalse);
    expect(menu.hits(menu.copy, const Offset(100, _barBottom + 1)), isTrue);

    // Отпустили, не дождавшись меню (обычный тап) — на место.
    await again.up();
    await tester.pumpAndSettle();
  });

  testWidgets('обычное сообщение на удержании приподнимается с масштабом', (tester) async {
    final menu = await _Menu.pump(tester, height: 80, top: 200);
    final feed = tester.getRect(menu.feed);

    final press = await menu.hold(at: const Offset(100, 240));

    final copy = tester.getRect(menu.copy);
    expect(menu.bubbles, findsNWidgets(2));
    expect(copy.width, greaterThan(feed.width));
    expect(copy.center.dx, closeTo(feed.center.dx, 0.01));
    expect(menu.hits(menu.copy, const Offset(100, 240)), isTrue);

    // Меню открывается: обычный пузырь пакет сам ведёт от копии к превью.
    final frames = await menu.frames();
    await press.up();
    await tester.pumpAndSettle();

    expect(frames, isNotEmpty);
    expect(frames.first.height, greaterThan(frames.last.height));
    expect(menu.actionRects, hasLength(3));
  });

  testWidgets('сообщение у навбара: копия приподнимается, но на навбар не заходит', (tester) async {
    final menu = await _Menu.pump(tester, height: 200, top: 20);

    final press = await menu.hold(at: const Offset(100, 150));

    final copy = tester.getRect(menu.copy);
    // Прямоугольник копии вырос и накрыл навбар — но копия обрезана окном ленты.
    expect(copy.width, greaterThan(250));
    expect(copy.top, lessThan(_barBottom));
    expect(menu.hits(menu.copy, const Offset(100, 50)), isFalse);
    expect(menu.hits(menu.copy, const Offset(100, 150)), isTrue);
    // Пузырь в ленте на касании скрыт — отвечает копия.
    expect(menu.hits(menu.feed, const Offset(100, 150)), isFalse);

    await press.up();
    await tester.pumpAndSettle();
  });
}

/// Лента с одним сообщением под навбаром: экран 320×568, безопасные зоны
/// 30/30, навбар 0…74 полупрозрачный — лента, как в чате, начинается под ним
/// (`SafeArea`), окно ленты — 74…568.
class _Menu {
  _Menu(this.tester, this.scroll);

  final WidgetTester tester;

  final ScrollController scroll;

  static const text = 'Сообщение';
  static const _bubble = ValueKey('bubble');

  /// Пузырь [height] высотой, верх на [top] (может быть за пределами экрана).
  static Future<_Menu> pump(
    WidgetTester tester, {
    required double height,
    required double top,
    int actions = 3,
    TextScaler textScaler = TextScaler.noScaling,
  }) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await tester.binding.setSurfaceSize(_screen);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    const above = 400.0;
    final message = Container(
      key: _bubble,
      width: 250,
      height: height,
      color: const Color(0xFF2C2C2E),
      padding: const EdgeInsets.all(8),
      child: const Text(text),
    );
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: _screen, padding: const EdgeInsets.fromLTRB(0, _safeTop, 0, 30), textScaler: textScaler),
        child: CupertinoApp(
          home: CupertinoPageScaffold(
            navigationBar: const CupertinoNavigationBar(middle: Text('Чат')),
            child: SafeArea(
              bottom: false,
              child: ListView(
                controller: scroll,
                padding: EdgeInsets.zero,
                children: [
                  const SizedBox(height: above),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: MessageContextMenuCupertino(
                          actions: [
                            for (var i = 0; i < actions; i++) CupertinoContextMenuAction(onPressed: () {}, child: Text('Действие $i')),
                          ],
                          bubble: message,
                          preview: (_) => message,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 800),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    scroll.jumpTo(_barBottom + above - top);
    await tester.pump();
    return _Menu(tester, scroll);
  }

  /// Пузырь и его копии: в ленте первая, в overlay (нажатие) или превью меню —
  /// последняя.
  Finder get bubbles => find.byKey(_bubble);

  Finder get feed => bubbles.first;

  Finder get copy => bubbles.last;

  /// Последний пузырь, когда он есть (в кадрах вне экрана и на удержании
  /// превью ещё нет).
  Element? get _last => bubbles.evaluate().lastOrNull;

  /// Прокрутка превью меню — ближайший предпоследний `SingleChildScrollView`
  /// над последней копией пузыря (в открытом меню; не лист действий).
  Finder? get _preview {
    final last = _last;
    if (last == null) return null;
    final found = find.ancestor(
      of: find.byElementPredicate((element) => identical(element, last)),
      matching: find.byType(SingleChildScrollView),
    );
    return found.evaluate().isEmpty ? null : found.first;
  }

  Rect get previewRect => tester.getRect(_preview!);

  List<Rect> get actionRects => [for (final element in find.byType(CupertinoContextMenuAction).evaluate()) _rectOf(element)];

  /// Палец на экране: касание (панель поднимает копию через 100 мс) + 300 мс
  /// анимации нажатия. Точка — на видимой части пузыря, по умолчанию середина
  /// окна ленты.
  Future<TestGesture> hold({Offset at = const Offset(100, 300)}) async {
    final press = await tester.startGesture(at);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));
    return press;
  }

  /// Дальнейшие кадры по 16 мс до открытого меню: прямоугольник превью в
  /// каждом кадре, где оно на экране (кадровый прогон пакета вне экрана
  /// пропускается).
  Future<List<Rect>> frames({int count = 60}) async {
    final rects = <Rect>[];
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final preview = _preview;
      if (preview != null) rects.add(tester.getRect(preview));
    }
    return rects;
  }

  /// Попадает ли касание в [bubble] (по его тексту): обрезка копии действует
  /// и на касания.
  bool hits(Finder bubble, Offset point) {
    final paragraph = tester.renderObject<RenderParagraph>(find.descendant(of: bubble, matching: find.text(text)));
    return tester.hitTestOnBinding(point).path.any((entry) => entry.target == paragraph);
  }

  static Rect _rectOf(Element element) {
    final box = element.renderObject! as RenderBox;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}
