import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/components/transition_gate.dart';

/// Высота обложки и порог — как у экрана информации сообщества
/// (`CommunityCover.height - 44`).
const _threshold = 230.0 - 44;

/// Журнал применённых значений ворот.
class _Log {
  final values = <bool>[];
}

/// Страница с обложкой: панели навигации нет, пока обложка не уехала.
/// Смена панели идёт через [TransitionGate].
class _CoverPage extends StatefulWidget {
  const _CoverPage({required this.log, this.content = 200, super.key});

  final _Log log;

  /// Высота содержимого до поля поиска: короткая страница прокручивается
  /// только при открытой клавиатуре.
  final double content;

  @override
  State<_CoverPage> createState() => _CoverPageState();
}

class _CoverPageState extends State<_CoverPage> {
  final scroll = ScrollController();

  /// Панель над обложкой — панели нет.
  bool _overCover = true;
  late final TransitionGate<bool> gate = TransitionGate<bool>(
    initial: true,
    apply: (value) {
      widget.log.values.add(value);
      if (mounted) setState(() => _overCover = value);
    },
  );

  @override
  void initState() {
    super.initState();
    scroll.addListener(() => gate.set(scroll.offset < _threshold));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    gate.bind(context);
  }

  @override
  void dispose() {
    scroll.dispose();
    gate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: _overCover ? null : const CupertinoNavigationBar(middle: Text('Cover'), previousPageTitle: ''),
      child: SafeArea(
        bottom: false,
        top: false,
        child: CustomScrollView(
          controller: scroll,
          slivers: [
            SliverList.list(
              children: [
                SizedBox(height: widget.content),
                const CupertinoTextField(placeholder: 'search'),
                for (var i = 0; i < 3; i++) SizedBox(height: 52, child: Text('member $i')),
                const SizedBox(height: 32),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlainPage extends StatelessWidget {
  const _PlainPage(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(middle: Text(title), previousPageTitle: ''),
      child: const SizedBox.expand(),
    );
  }
}

void main() {
  testWidgets('вне перехода значение применяется сразу и по одному разу', (tester) async {
    final log = _Log();
    final key = GlobalKey<_CoverPageState>();
    await tester.pumpWidget(
      CupertinoApp(
        home: _CoverPage(key: key, log: log),
      ),
    );
    await tester.pump();
    expect(find.text('Cover'), findsNothing);

    key.currentState!.gate.set(false);
    await tester.pump();
    expect(log.values, [false]);
    expect(find.text('Cover'), findsOneWidget);

    key.currentState!.gate.set(false);
    await tester.pump();
    expect(log.values, [false]);
  });

  testWidgets('свой push: смена отложена до конца перехода', (tester) async {
    final log = _Log();
    final key = GlobalKey<_CoverPageState>();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(CupertinoApp(navigatorKey: navigator, home: const _PlainPage('root')));
    navigator.currentState!.push(
      CupertinoPageRoute<void>(
        builder: (_) => _CoverPage(key: key, log: log),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    key.currentState!.gate.set(false);
    expect(log.values, isEmpty);
    await tester.pump(const Duration(milliseconds: 200));
    expect(log.values, isEmpty);

    await tester.pumpAndSettle();
    expect(log.values, [false]);
    expect(find.text('Cover'), findsOneWidget);
  });

  testWidgets('переход страницы над экраном: смена отложена', (tester) async {
    final log = _Log();
    final key = GlobalKey<_CoverPageState>();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: _CoverPage(key: key, log: log),
      ),
    );
    await tester.pump();

    navigator.currentState!.push(CupertinoPageRoute<void>(builder: (_) => const _PlainPage('profile')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    key.currentState!.gate.set(false);
    expect(log.values, isEmpty);
    await tester.pump(const Duration(milliseconds: 200));
    expect(log.values, isEmpty);

    await tester.pumpAndSettle();
    expect(log.values, [false]);
  });

  testWidgets('жест «назад»: смена отложена до конца жеста', (tester) async {
    final log = _Log();
    final key = GlobalKey<_CoverPageState>();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: _CoverPage(key: key, log: log),
      ),
    );
    await tester.pump();

    navigator.currentState!.didStartUserGesture();
    key.currentState!.gate.set(false);
    expect(log.values, isEmpty);
    await tester.pump();
    expect(log.values, isEmpty);

    navigator.currentState!.didStopUserGesture();
    await tester.pump();
    expect(log.values, [false]);
  });

  testWidgets('удаление экрана отменяет отложенное', (tester) async {
    final log = _Log();
    final key = GlobalKey<_CoverPageState>();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: _CoverPage(key: key, log: log),
      ),
    );
    await tester.pump();

    navigator.currentState!.didStartUserGesture();
    key.currentState!.gate.set(false);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(log.values, isEmpty);
    expect(tester.takeException(), isNull);
  });

  // Схема пробника плана 24 (воспроизводил краш с тем же стеком, что в
  // Crashlytics: nav_bar.dart 2628 ← 2774 ← 2706).
  testWidgets('обложка: уход клавиатуры во время перехода не роняет общий навбар', (tester) async {
    tester.view.physicalSize = const Size(390 * 3.0, 844 * 3.0);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = const FakeViewPadding(top: 59 * 3.0, bottom: 34 * 3.0);
    addTearDown(tester.view.reset);

    final errors = <FlutterErrorDetails>[];
    final oldOnError = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = oldOnError);

    final log = _Log();
    final key = GlobalKey<_CoverPageState>();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: _CoverPage(key: key, log: log, content: 620),
      ),
    );
    await tester.pump();

    // Клавиатура открыта — вьюпорт короче; прокрутили к результатам, панель появилась.
    tester.view.viewInsets = const FakeViewPadding(bottom: 336 * 3.0);
    tester.view.padding = const FakeViewPadding(top: 59 * 3.0, bottom: 0);
    await tester.pump();
    key.currentState!.scroll.jumpTo(230);
    await tester.pump();
    expect(log.values, [false]);
    expect(find.text('Cover'), findsOneWidget);

    // Открыли участника; клавиатура уходит 16 кадров — нижний safe-area инсет
    // по правилу движка (34 − inset: Home-индикатор).
    navigator.currentState!.push(CupertinoPageRoute<void>(builder: (_) => const _PlainPage('profile')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    for (var i = 1; i <= 16; i++) {
      final inset = 336 * 3.0 * (1 - i / 16);
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      tester.view.padding = FakeViewPadding(top: 59 * 3.0, bottom: inset < 34 * 3.0 ? 34 * 3.0 - inset : 0);
      await tester.pump(const Duration(milliseconds: 16));
    }
    FlutterError.onError = oldOnError;
    expect(errors, isEmpty);

    // Диапазон прокрутки схлопнулся, но панель ушла только после перехода.
    expect(key.currentState!.scroll.offset, lessThan(_threshold));
    await tester.pumpAndSettle();
    expect(log.values, [false, true]);

    // Вернулись: над обложкой панели нет, после обложки — есть.
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('Cover'), findsNothing);
    key.currentState!.scroll.jumpTo(300);
    await tester.pump();
    expect(find.text('Cover'), findsOneWidget);
  });
}
