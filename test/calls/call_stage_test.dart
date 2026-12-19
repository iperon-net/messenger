import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/components/calls/call_stage.dart';
import 'package:messenger/components/calls/call_view.dart' show CallNotice, screenSharerName;
import 'package:messenger/cubit/call/call_state.dart';
import 'package:messenger/i18n/translations.g.dart';

// Сцена демонстрации экрана (план 27): раскладка звонка 1-на-1 и полоса сцены
// в групповом звонке.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  // Типовая раскладка: обе камеры включены, вне мини-окна.
  ({bool stage, bool mainOn, bool swapped, bool peerTile}) layout({
    bool screen = false,
    bool isVideoCall = true,
    bool swappedRequested = false,
    bool localOn = true,
    bool remoteOn = true,
    bool pip = false,
  }) => callStageLayout(
    screen: screen,
    isVideoCall: isVideoCall,
    swappedRequested: swappedRequested,
    localOn: localOn,
    remoteOn: remoteOn,
    pip: pip,
  );

  group('раскладка 1-на-1', () {
    test('без демонстрации — как раньше: собеседник на главном экране, свап работает', () {
      expect(layout(), (stage: false, mainOn: true, swapped: false, peerTile: false));
      expect(layout(swappedRequested: true), (stage: false, mainOn: true, swapped: true, peerTile: false));
      expect(layout(remoteOn: false), (stage: false, mainOn: false, swapped: false, peerTile: false));
    });

    test('пока показывают экран, он занимает главный экран, а камера собеседника — плитку', () {
      expect(layout(screen: true), (stage: true, mainOn: true, swapped: false, peerTile: true));
      // Свап не действует, пока главный экран занят демонстрацией.
      expect(layout(screen: true, swappedRequested: true), (stage: true, mainOn: true, swapped: false, peerTile: true));
      // Камера собеседника выключена — плитки нет, сцена остаётся.
      expect(layout(screen: true, remoteOn: false), (stage: true, mainOn: true, swapped: false, peerTile: false));
      // В системном мини-окне — только демонстрация.
      expect(layout(screen: true, pip: true), (stage: true, mainOn: true, swapped: false, peerTile: false));
      // Стадия ещё не видеозвонок (например, «соединение») — сцену не рисуем.
      expect(layout(screen: true, isVideoCall: false), (stage: false, mainOn: true, swapped: false, peerTile: false));
    });

    test('плитка камеры собеседника: на десктопе — по верхнему краю сцены, на телефоне — под шапкой', () {
      final base = stageTileTop(desktop: true, safeTop: 44, twoNameLines: true, notice: false);
      expect(base, stageTopOffset(notice: false));
      // Строка пояснения в шапке — сцена и плитка ниже неё.
      expect(stageTileTop(desktop: true, safeTop: 44, twoNameLines: false, notice: true), base + 26);

      final oneLine = stageTileTop(desktop: false, safeTop: 44, twoNameLines: false, notice: false);
      expect(oneLine, 44 + 128);
      // Двухстрочное имя — как мини-окно своей камеры; пояснение — ещё строка.
      expect(stageTileTop(desktop: false, safeTop: 44, twoNameLines: true, notice: false), oneLine + 30);
      expect(stageTileTop(desktop: false, safeTop: 44, twoNameLines: false, notice: true), oneLine + 24);
    });
  });

  group('автоскрытие панели и плавающих элементов (шаг 14)', () {
    bool hides({bool desktop = false, bool stage = false, bool mainOn = true, bool active = true, bool pip = false}) =>
        overlayAutoHides(desktop: desktop, stage: stage, mainOn: mainOn, active: active, pip: pip);

    test('телефон — как раньше: активное видео с картинкой, вне системного PiP', () {
      expect(hides(), isTrue);
      // Аудио/дозвон — панель постоянна; в системном мини-окне плавающих нет.
      expect(hides(mainOn: false), isFalse);
      expect(hides(active: false), isFalse);
      expect(hides(pip: true), isFalse);
    });

    test('десктоп — только пока главный экран занимает демонстрация', () {
      expect(hides(desktop: true, stage: true), isTrue);
      // Вне демонстрации панель и плитки постоянны — видео их не перекрывает.
      expect(hides(desktop: true, stage: false), isFalse);
    });
  });

  group('подпись сцены', () {
    // Полоса сцены во всю ширину «телефона»: [sharing] даёт подпись по снимку.
    Future<void> pumpStage(WidgetTester tester, CallState sharing) async {
      await tester.pumpWidget(
        TranslationProvider(
          child: Builder(
            builder: (context) => Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: SizedBox(
                  width: 375,
                  child: GroupStage(
                    video: const ColoredBox(color: Color(0xFF123456)),
                    caption: CallNotice.peerScreenShare.text(context, peerName: screenSharerName(sharing)),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('в группе — полоса над плитками с подписью, кто показывает', (tester) async {
      await pumpStage(
        tester,
        const CallState(
          participants: [
            CallParticipantView(userID: [2], name: 'Вера', screenSharing: true),
          ],
          screenShareUserID: [2],
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Вера демонстрирует экран'), findsOneWidget);
      // Полоса высотой 112 (плюс отступ) — видеоряд 16:9 внутри, по центру.
      expect(tester.getSize(find.byType(GroupStage)).height, GroupStage.height + 8);
      expect(tester.getSize(find.byType(AspectRatio)).width, closeTo(GroupStage.height * 16 / 9, 0.5));
    });

    testWidgets('имени пока нет — нейтральная подпись', (tester) async {
      await pumpStage(tester, const CallState(screenShareUserID: [2]));
      expect(find.text('Демонстрация экрана'), findsOneWidget);
    });
  });
}
