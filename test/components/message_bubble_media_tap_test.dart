import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Material, MaterialApp;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:messenger/components/chats/message_bubble.dart';
import 'package:messenger/components/chats/message_text.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/models.dart' as models;

/// Тап по медиа на десктопе: у сообщения с текстом (фото с подписью) просмотр
/// открывается — медиа не глушится обёрткой выделения текста.
void main() {
  setUpAll(() async {
    await AppLocale.ru.build();
  });

  const colors = MessageTextColors(
    text: Color(0xFF000000),
    link: Color(0xFF007AFF),
    codeBackground: Color(0x11000000),
    spoiler: Color(0x33000000),
    quote: Color(0x99000000),
  );
  const style = MessageBubbleStyle(
    incoming: Color(0xFFFFFFFF),
    outgoing: Color(0xFF007AFF),
    incomingText: colors,
    outgoingText: colors,
    incomingMeta: Color(0x99000000),
    outgoingMeta: Color(0xCCFFFFFF),
    pill: Color(0x22000000),
    pillText: Color(0xFF000000),
    textStyle: TextStyle(fontSize: 16),
  );

  models.Message photo(String text) =>
      models.Message(id: 'm1', chatID: 'c1', kind: models.MessageKind.photo, text: text, date: DateTime(2026, 12, 29, 16, 55));

  final placeholderIcon = find.byWidgetPredicate((w) => w is FaIcon && w.icon?.codePoint == FontAwesomeIcons.image.codePoint);

  Future<void> pump(WidgetTester tester, models.Message m, ValueChanged<int> onMediaTap) => tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        home: Material(
          child: Center(
            child: MessageBubble(message: m, style: style, tail: true, showSender: false, onLongPress: () {}, onMediaTap: onMediaTap),
          ),
        ),
      ),
    ),
  );

  testWidgets('фото с подписью — тап открывает просмотр', (tester) async {
    var tapped = -1;
    await pump(tester, photo('Поздравляю с Новым годом'), (index) => tapped = index);
    await tester.tap(placeholderIcon);
    expect(tapped, 0);
  });

  testWidgets('фото без подписи — тап открывает просмотр', (tester) async {
    var tapped = -1;
    await pump(tester, photo(''), (index) => tapped = index);
    await tester.tap(placeholderIcon);
    expect(tapped, 0);
  });
}
