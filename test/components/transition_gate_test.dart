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
  const _CoverPage({required this.log, super.key});

  final _Log log;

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
                const SizedBox(height: 200),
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
}
