import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:messenger/calls.dart';
import 'package:messenger/components/calls/call_more_menu.dart';
import 'package:messenger/components/calls/call_view.dart' show CallNotice, screenSharerName;
import 'package:messenger/cubit/call/call_state.dart';
import 'package:messenger/i18n/translations.g.dart';

// Меню «Ещё» на телефоне и пояснения демонстрации экрана (план 27, шаги 6–7).

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Translations t;

  setUpAll(() async {
    t = await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  const active = CallState(callStatus: CallStatus.active);
  const white = Color(0xFFFFFFFF);
  const grey = Color(0xFFE3E3E8);
  const red = Color(0xFFFF3B30);

  group('состав меню «Ещё»', () {
    List<CallMoreAction> actions(CallState state, {bool share = true, bool groups = false}) =>
        callMoreActions(state, screenShareEnabled: share, groupCallsEnabled: groups);

    test('без пунктов кнопки «…» нет: флаги выключены или звонок не активен', () {
      expect(actions(active, share: false), isEmpty);
      expect(actions(const CallState()), isEmpty);
      expect(actions(const CallState(callStatus: CallStatus.outgoing), groups: true), isEmpty);
      expect(actions(const CallState(callStatus: CallStatus.ended), groups: true), isEmpty);
    });

    test('по флагам: демонстрация и «Позвать ещё»', () {
      expect(actions(active, share: false, groups: true), [CallMoreAction.invite]);
      expect(actions(active, groups: true), [CallMoreAction.shareScreen, CallMoreAction.invite]);
    });

    test('пункт демонстрации проходит три состояния: запустить → отменить → прекратить', () {
      expect(actions(active).single, CallMoreAction.shareScreen);
      expect(actions(active.copyWith(screenSharePending: true)).single, CallMoreAction.cancelScreenShare);
      expect(actions(active.copyWith(localScreenShare: true)).single, CallMoreAction.stopScreenShare);

      final control = screenShareControl(active, t);
      expect(control.label, 'Поделиться экраном');
      expect(control.icon, HugeIcons.strokeRoundedScreenShare);
      expect(screenShareControl(active.copyWith(screenSharePending: true), t).label, 'Отменить');
      final stop = screenShareControl(active.copyWith(localScreenShare: true), t);
      expect(stop.label, 'Прекратить демонстрацию');
      expect(stop.icon, HugeIcons.strokeRoundedScreenShareOff);
    });

    test('в переподключении демонстрацию не начинают, но идущую и ожидание прекращают', () {
      const reconnecting = CallState(callStatus: CallStatus.active, reconnecting: true);
      expect(actions(reconnecting, groups: true), [CallMoreAction.invite]);
      expect(actions(reconnecting.copyWith(localScreenShare: true)).single, CallMoreAction.stopScreenShare);
      expect(actions(reconnecting.copyWith(screenSharePending: true)).single, CallMoreAction.cancelScreenShare);
    });

    test('флаг выключили во время показа или ожидания — прекратить всё ещё можно', () {
      expect(actions(active.copyWith(localScreenShare: true), share: false), [CallMoreAction.stopScreenShare]);
      expect(actions(active.copyWith(screenSharePending: true), share: false), [CallMoreAction.cancelScreenShare]);
    });
  });

  group('пояснение демонстрации', () {
    test('мы показываем экран — после удержаний, чужая демонстрация — после нашей', () {
      expect(CallNotice.of(active.copyWith(localScreenShare: true)), CallNotice.localScreenShare);
      expect(CallNotice.of(active.copyWith(screenShareUserID: [2])), CallNotice.peerScreenShare);
      expect(CallNotice.of(active.copyWith(localScreenShare: true, screenShareUserID: [2])), CallNotice.localScreenShare);
      // Удержание важнее: его пользователь может снять сам.
      expect(CallNotice.of(active.copyWith(localScreenShare: true, remoteOnHold: true)), CallNotice.remoteOnHold);
      expect(CallNotice.of(active.copyWith(screenShareUserID: [2], localOnHold: true)), CallNotice.localOnHold);
    });

    testWidgets('тексты: своя демонстрация, чужая — с именем, без имени — нейтральная', (tester) async {
      final texts = <String>[];
      await tester.pumpWidget(
        TranslationProvider(
          child: Builder(
            builder: (context) {
              texts.add(CallNotice.localScreenShare.text(context));
              texts.add(CallNotice.peerScreenShare.text(context, peerName: 'Надя'));
              texts.add(CallNotice.peerScreenShare.text(context));
              return const SizedBox();
            },
          ),
        ),
      );

      expect(texts, ['Вы демонстрируете экран', 'Надя демонстрирует экран', 'Демонстрация экрана']);
    });

    test('чьё имя в подписи сцены: в 1-на-1 — собеседник, в группе — показывающий участник', () {
      expect(screenSharerName(const CallState(displayName: 'Надя Иванова')), 'Надя Иванова');
      const group = CallState(
        participants: [
          CallParticipantView(userID: [1], name: 'Борис'),
          CallParticipantView(userID: [2], name: 'Вера', screenSharing: true),
        ],
      );
      expect(screenSharerName(group.copyWith(screenShareUserID: [2])), 'Вера');
      // Показывающий ещё не в списке — как в 1-на-1.
      expect(screenSharerName(group), '');
    });
  });

  group('кнопка «…»', () {
    late CallMoreAction? picked;

    Future<void> open(WidgetTester tester, {required bool cupertino, bool active = false}) async {
      Widget menu = CallMoreMenu(
        actions: const [CallMoreAction.shareScreen, CallMoreAction.invite],
        active: active,
        backgroundColor: grey,
        activeColor: red,
        iconColor: white,
        cupertino: cupertino,
        onAction: (action) => picked = action,
      );
      await tester.pumpWidget(
        TranslationProvider(
          child: cupertino ? c.CupertinoApp(home: menu) : m.MaterialApp(home: m.Scaffold(body: menu)),
        ),
      );
    }

    setUp(() {
      picked = null;
    });

    testWidgets('Android: нижний лист с пунктами, выбор закрывает лист', (tester) async {
      await open(tester, cupertino: false);
      expect(find.text('Поделиться экраном'), findsNothing);

      await tester.tap(find.byType(CallMoreButton));
      await tester.pumpAndSettle();
      expect(find.text('Поделиться экраном'), findsOneWidget);
      expect(find.text('Добавить участника'), findsOneWidget);

      await tester.tap(find.text('Добавить участника'));
      await tester.pumpAndSettle();
      expect(find.text('Поделиться экраном'), findsNothing);
      expect(picked, CallMoreAction.invite);
    });

    testWidgets('iOS: меню у кнопки, пункт запускает действие', (tester) async {
      await open(tester, cupertino: true);
      await tester.tap(find.byType(CallMoreButton));
      await tester.pumpAndSettle();
      expect(find.text('Поделиться экраном'), findsOneWidget);

      await tester.tap(find.text('Поделиться экраном'));
      await tester.pumpAndSettle();
      expect(picked, CallMoreAction.shareScreen);
    });

    testWidgets('пока демонстрация идёт, кнопка подсвечена', (tester) async {
      Color color() =>
          (tester.widget<Container>(find.descendant(of: find.byType(CallMoreButton), matching: find.byType(Container))).decoration
                  as BoxDecoration)
              .color!;

      await open(tester, cupertino: false);
      expect(color(), grey);

      await open(tester, cupertino: false, active: true);
      expect(color(), red);
      expect(tester.widget<CallMoreButton>(find.byType(CallMoreButton)).label, 'Ещё');
    });
  });
}
