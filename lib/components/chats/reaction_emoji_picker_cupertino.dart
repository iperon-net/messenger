import 'package:cupertino_ui/cupertino_ui.dart';

import 'emoji_panel.dart';

/// Лист эмодзи-реакции (iOS): лист снизу с клавиатурой эмодзи панели ввода;
/// тап по эмодзи возвращает его и закрывает лист. Поиск поднимает клавиатуру —
/// лист встаёт над ней (результаты сеткой и поле поиска).
Future<String?> showReactionEmojiPickerCupertino(BuildContext context, {Set<String> selected = const {}, Widget? header}) {
  return showCupertinoModalPopup<String>(
    context: context,
    builder: (_) => _ReactionEmojiPickerCupertino(selected: selected, header: header),
  );
}

class _ReactionEmojiPickerCupertino extends StatelessWidget {
  final Set<String> selected;
  final Widget? header;

  const _ReactionEmojiPickerCupertino({required this.selected, this.header});

  @override
  Widget build(BuildContext context) {
    final style = EmojiPanelStyle(
      background: CupertinoColors.secondarySystemBackground.resolveFrom(context),
      icon: CupertinoColors.secondaryLabel.resolveFrom(context),
      accent: CupertinoTheme.of(context).primaryColor,
      text: CupertinoColors.label.resolveFrom(context),
      cupertino: true,
    );
    return Container(
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
      ),
      // Поиск: клавиатура открыта — лист над ней.
      child: AnimatedPadding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        child: SafeArea(
          top: false,
          // Без поиска — вся клавиатура (emojiSheetHeight), с поиском — только
          // результаты и поле: высота по содержимому.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ?header,
              emojiPickerView(
                context,
                style: style,
                height: emojiSheetHeight,
                selected: selected,
                onEmojiSelected: (emoji) => Navigator.of(context).pop(emoji),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
