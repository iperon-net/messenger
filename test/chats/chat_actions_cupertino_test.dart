import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/screens/chats/chat_actions_cupertino.dart';

void main() {
  setUpAll(() async {
    await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  // Строка (сообщение) с кнопкой, открывающей подтверждение удаления её
  // сообщений; [withRow] — строка ещё в списке.
  Widget host({required bool withRow, required models.Chat chat, required int count}) => TranslationProvider(
    child: CupertinoApp(
      home: Builder(
        builder: (context) => Column(
          children: [
            if (withRow)
              Builder(
                builder: (rowContext) =>
                    CupertinoButton(onPressed: () => askDeleteMessageCupertino(rowContext, chat, count), child: const Text('Открыть')),
              ),
          ],
        ),
      ),
    ),
  );

  final chat = models.Chat(id: 'chat', type: models.ChatType.group, title: 'Группа');

  testWidgets('строку убрали, диалог перестроился: «Отмена» на месте, без исключения', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    addTearDown(() => tester.view.viewInsets = FakeViewPadding.zero);
    await tester.pumpWidget(host(withRow: true, chat: chat, count: 2));
    await tester.tap(find.text('Открыть'));
    await tester.pumpAndSettle();
    expect(find.text('Удалить'), findsOneWidget);

    // Сообщение удалили с другого устройства — строки, открывшей диалог, больше
    // нет; сам диалог (маршрут навигатора) остаётся.
    await tester.pumpWidget(host(withRow: false, chat: chat, count: 2));
    await tester.pump();
    expect(find.text('Открыть'), findsNothing);

    // Диалог перестраивается: появилась клавиатура (insets), изменилась
    // ориентация или локаль, открылся и закрылся маршрут поверх.
    tester.view.viewInsets = const FakeViewPadding(bottom: 48);
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Отмена'), findsOneWidget);

    // Диалог живой: отмена закрывает его.
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Удалить'), findsNothing);
  });
}
