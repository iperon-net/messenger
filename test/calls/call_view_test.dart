import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/components/calls/call_view.dart';
import 'package:messenger/cubit/call/call_state.dart';
import 'package:messenger/i18n/translations.g.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  // Пояснение активного звонка, когда кого-то не слышно (план 26): приоритет —
  // наше переподключение → его переподключение → мы на другой линии → он на
  // другой линии.
  test('пояснение звонка идёт по приоритету', () {
    const state = CallState();
    expect(CallNotice.of(state), isNull);
    expect(CallNotice.of(state.copyWith(remoteOnHold: true)), CallNotice.remoteOnHold);
    expect(CallNotice.of(state.copyWith(localOnHold: true)), CallNotice.localOnHold);
    // Наша линия важнее: это пользователь может исправить сам.
    expect(CallNotice.of(state.copyWith(localOnHold: true, remoteOnHold: true)), CallNotice.localOnHold);
    expect(CallNotice.of(state.copyWith(localOnHold: true, remoteReconnecting: true)), CallNotice.remoteReconnecting);
    expect(CallNotice.of(state.copyWith(localOnHold: true, reconnecting: true)), CallNotice.reconnecting);
  });

  testWidgets('пояснение «на другой линии» называет того, кого не слышно', (tester) async {
    final texts = <CallNotice, String>{};
    await tester.pumpWidget(
      TranslationProvider(
        child: Builder(
          builder: (context) {
            for (final notice in CallNotice.values) {
              texts[notice] = notice.text(context);
            }
            return const SizedBox();
          },
        ),
      ),
    );

    expect(texts[CallNotice.localOnHold], 'Вы на другой линии — собеседник вас не слышит');
    expect(texts[CallNotice.remoteOnHold], 'Собеседник на другой линии');
  });

  // Видеозвонок: пояснение идёт плашкой над кнопками. Оно длиннее «микрофон
  // выключен» — на узком экране с крупным шрифтом переносится, а не обрезается.
  testWidgets('плашка состояния связи переносит длинное пояснение', (tester) async {
    Widget pill({required double maxWidth, required double scale}) => TranslationProvider(
      child: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: const RemoteMicPill(notice: CallNotice.localOnHold),
            ),
          ),
        ),
      ),
    );
    final text = find.text('Вы на другой линии — собеседник вас не слышит');

    // Широкий экран, обычный шрифт — одной строкой, по ширине текста.
    await tester.pumpWidget(pill(maxWidth: 600, scale: 1));
    expect(tester.takeException(), isNull);
    final wide = tester.getSize(text);
    expect(wide.height, lessThan(40));

    // Узкий экран и крупный шрифт: текст переносится, плашка не вылезает за край.
    await tester.pumpWidget(pill(maxWidth: 180, scale: 2));
    expect(tester.takeException(), isNull);
    final narrow = tester.getSize(text);
    expect(narrow.height, greaterThan(wide.height * 3));
    expect(tester.getSize(find.byType(RemoteMicPill)).width, lessThanOrEqualTo(180));
  });

  // Шаг 14: плавающий элемент сцены гаснет вместе с панелью (тап возвращает) —
  // без прослушиваемого нотификатора рисуется как раньше.
  testWidgets('плавающий элемент сцены гаснет и возвращается вместе с панелью', (tester) async {
    final visible = ValueNotifier<bool>(true);
    Widget float({ValueListenable<bool>? listener}) => Directionality(
      textDirection: TextDirection.ltr,
      child: StageFloat(visible: listener, child: const Text('плитка')),
    );
    double opacity() => tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;
    bool ignoring() => tester.widget<IgnorePointer>(find.byType(IgnorePointer)).ignoring;

    // Без нотификатора — как раньше: обычное содержимое, без обёрток.
    await tester.pumpWidget(float());
    expect(find.byType(AnimatedOpacity), findsNothing);
    expect(find.text('плитка'), findsOneWidget);

    await tester.pumpWidget(float(listener: visible));
    expect(opacity(), 1);
    expect(ignoring(), isFalse);

    // Панель скрылась — элемент растворился и не ловит жесты (тап уходит к
    // слою показа панели).
    visible.value = false;
    await tester.pumpAndSettle();
    expect(opacity(), 0);
    expect(ignoring(), isTrue);

    // Тап по экрану вернул панель — элемент вернулся вместе с ней.
    visible.value = true;
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    expect(ignoring(), isFalse);

    visible.dispose();
  });

  // Ревью шага 14: с панелью гаснет только статус демонстрации — переподключение
  // и удержание остаются видимыми всегда.
  test('плашка гаснет с панелью только как статус демонстрации', () {
    expect(stagePillFades(null), isTrue);
    expect(stagePillFades(CallNotice.localScreenShare), isTrue);
    expect(stagePillFades(CallNotice.peerScreenShare), isTrue);
    expect(stagePillFades(CallNotice.reconnecting), isFalse);
    expect(stagePillFades(CallNotice.remoteReconnecting), isFalse);
    expect(stagePillFades(CallNotice.localOnHold), isFalse);
    expect(stagePillFades(CallNotice.remoteOnHold), isFalse);
  });
}
