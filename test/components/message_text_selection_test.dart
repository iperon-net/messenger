import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show cupertinoTextSelectionHandleControls;
import 'package:messenger/components/chats/message_text.dart';
import 'package:messenger/models.dart' as models;
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

// Невидимый хвост под время ([MessageText.trailing]) резервирует ширину
// последней строки, но не является частью выделяемого текста: иначе концевой
// маркер выделения уходит за видимый текст (в невидимый хвост под плашкой
// времени) и его трудно поставить на конец слова, а «Копировать» добавляет к
// фрагменту невидимые пробелы и время.

const colors = MessageTextColors(
  text: Color(0xFF000000),
  link: Color(0xFF007AFF),
  codeBackground: Color(0x11000000),
  spoiler: Color(0x33000000),
  quote: Color(0x99000000),
);

const style = TextStyle(fontSize: 16, height: 1.3, color: Color(0xFF000000));

const text = 'для партнеров.';
const trailing = '  12:26      ';
const codeText = 'код';
const blockText = 'сообщение\n$codeText';

/// Селектабл с текстом [child]; скопированные тексты (Clipboard.setData)
/// собираются в [copied], тулбар после selectAll — кнопка-«Копировать».
Future<(SelectionListenerNotifier, GlobalKey<SelectableRegionState>)> pumpSelectable(
  WidgetTester tester,
  Widget child,
  List<String> copied,
) async {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text'] as String);
    return null;
  });
  final notifier = SelectionListenerNotifier();
  final region = GlobalKey<SelectableRegionState>();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SelectableRegion(
          key: region,
          selectionControls: cupertinoTextSelectionHandleControls,
          contextMenuBuilder: (context, region) {
            final copy = region.contextMenuButtonItems.firstWhere((item) => item.type == ContextMenuButtonType.copy);
            return GestureDetector(
              onTap: copy.onPressed,
              child: const Text('COPY', key: Key('copy')),
            );
          },
          child: SelectionListener(selectionNotifier: notifier, child: child),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (notifier, region);
}

void main() {
  testWidgets('selectAll: выделение останавливается на конце видимого текста, хвост не входит', (tester) async {
    final (notifier, region) = await pumpSelectable(
      tester,
      const MessageText(text: text, entities: [], style: style, colors: colors, trailing: trailing, trailingStyle: style),
      [],
    );
    region.currentState!.selectAll(SelectionChangedCause.toolbar);
    await tester.pumpAndSettle();
    final range = notifier.selection.range;
    expect(range, isNotNull);
    // До исправления range захватывал и хвост: text.length + trailing.length.
    expect(range!.endOffset, text.length);
  });

  testWidgets('копирование выделения: без невидимого хвоста (пробелов и времени)', (tester) async {
    final copied = <String>[];
    final (_, region) = await pumpSelectable(
      tester,
      const MessageText(text: text, entities: [], style: style, colors: colors, trailing: trailing, trailingStyle: style),
      copied,
    );
    region.currentState!.selectAll(SelectionChangedCause.toolbar);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('copy')));
    await tester.pumpAndSettle();
    expect(copied, [text]);
  });

  testWidgets('блок кода в конце: хвост под блоком тоже не выделяется и не копируется', (tester) async {
    final copied = <String>[];
    final (_, region) = await pumpSelectable(
      tester,
      // Хвост уходит в отдельный Text под блоком (см. _MessageBlocks).
      const MessageText(
        text: blockText,
        entities: [models.MessageEntity(type: models.MessageEntityType.pre, offset: 10, length: codeText.length)],
        style: style,
        colors: colors,
        trailing: trailing,
        trailingStyle: style,
      ),
      copied,
    );
    region.currentState!.selectAll(SelectionChangedCause.toolbar);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('copy')));
    await tester.pumpAndSettle();
    // Абзацы склеиваются без разделителя (особенность SelectableRegion) —
    // важно лишь, что копия ровно видимый текст, без хвоста.
    expect(copied, hasLength(1));
    expect(copied.single, 'сообщение$codeText');
  });

  // Раскладка: хвост-WidgetSpan резервирует ровно те же ширину и высоту, что и
  // прежний невидимый TextSpan — плашка времени остаётся на своём месте.
  testWidgets('хвост резервирует ту же ширину, что и обычный невидимый TextSpan', (tester) async {
    Widget paragraph(InlineSpan tail) => Text.rich(TextSpan(text: 'для партнеров.', style: style, children: [tail]));
    const transparent = TextStyle(fontSize: 16, height: 1.3, color: Color(0x00000000));
    Future<double> measure(Widget child) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(alignment: Alignment.topLeft, child: child),
          ),
        ),
      );
      final box = tester.renderObject<RenderBox>(find.byType(RichText).first);
      return box.size.width;
    }

    // Старый вариант: невидимый TextSpan.
    final oldWidth = await measure(paragraph(const TextSpan(text: trailing, style: transparent)));
    // Новый: WidgetSpan с невидимым текстом.
    final newWidth = await measure(
      paragraph(
        const WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: SelectionContainer.disabled(child: Text(trailing, style: transparent)),
        ),
      ),
    );
    expect(newWidth, oldWidth);
  });
}
