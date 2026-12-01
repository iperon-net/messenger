import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:messenger/components/chats/message_bubble.dart';

// Полоса реакций в меню сообщения (план 14-reactions-any-emoji): «+» (лист
// любого эмодзи) — только с onMore и закреплён у правого края: полоса
// прокручивается, а «+» всегда на месте.
void main() {
  const label = 'Ещё реакции';

  Widget picker({VoidCallback? onMore}) => MaterialApp(
    home: Scaffold(
      body: Center(
        // Уже полосы: четыре эмодзи по 48 не влезают. В меню iOS полоса стоит
        // внутри IntrinsicHeight — здесь так же.
        child: IntrinsicHeight(
          child: SizedBox(
            width: 160,
            child: ReactionPicker(
              emojis: const ['👍', '❤️', '🔥', '😂'],
              selectedBackground: Colors.grey,
              onSelected: (_) {},
              onMore: onMore,
              moreLabel: onMore == null ? null : label,
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('без onMore — только полоса', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(picker());
    expect(find.text('👍'), findsOneWidget);
    expect(find.bySemanticsLabel(label), findsNothing);
    semantics.dispose();
  });

  testWidgets('с onMore «+» закреплён у правого края и нажимается', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(picker(onMore: () => taps++));

    final more = find.bySemanticsLabel(label);
    final pickerRect = tester.getRect(find.byType(ReactionPicker));
    expect(more, findsOneWidget);
    // Четвёртый эмодзи за краем полосы, «+» — в пределах, у правого края.
    expect(tester.getRect(find.text('😂')).left, greaterThan(tester.getRect(more).left));
    expect(tester.getRect(more).right, pickerRect.right - 8);

    await tester.tap(more);
    expect(taps, 1);
    semantics.dispose();
  });
}
