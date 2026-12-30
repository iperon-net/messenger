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

  // Раскладка: хвост резервирует ту же ширину, что и прежний невидимый
  // TextSpan, при любом масштабе системного шрифта — плашка времени не
  // наползает на текст и строка не переносится раньше (double scaling
  // ребёнка WidgetSpan при увеличенном шрифте здесь бы проявился).
  testWidgets('хвост резервирует ту же ширину, что и невидимый TextSpan, на любом масштабе шрифта', (tester) async {
    // Мелкий шрифт времени — как metaStyle в пузыре.
    const timeStyle = TextStyle(fontSize: 12, height: 1.3, color: Color(0x00000000));
    Widget paragraph(InlineSpan tail) => Text.rich(TextSpan(text: 'для партнеров.', style: style, children: [tail]));
    Future<double> measure(Widget child) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(alignment: Alignment.topLeft, child: child),
          ),
        ),
      );
      return tester.renderObject<RenderBox>(find.byType(RichText).first).size.width;
    }

    for (final scale in [1.0, 0.85, 1.3, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      // Прежний вариант: невидимый TextSpan (масштабируется сам параграф).
      final oldWidth = await measure(paragraph(const TextSpan(text: trailing, style: timeStyle)));
      // Новый: MessageText с хвостом-placeholder'ом.
      final newWidth = await measure(
        const MessageText(text: 'для партнеров.', entities: [], style: style, colors: colors, trailing: trailing, trailingStyle: timeStyle),
      );
      // Допуск в пиксель: кернинг на стыке видимого текста и хвоста в новом
      // варианте отсутствует (хвост — своя строка шейпинга), в старом был.
      expect(newWidth, closeTo(oldWidth, 1.0), reason: 'scale=$scale');
    }
  });
}
