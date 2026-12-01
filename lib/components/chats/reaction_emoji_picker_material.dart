import 'package:material_ui/material_ui.dart';

import '../../platform.dart';
import '../actions_sheet_material.dart';
import 'desktop_emoji_button.dart';
import 'emoji_panel.dart';

/// Лист эмодзи-реакции (Android): bottom sheet с клавиатурой эмодзи; тап по
/// эмодзи возвращает его и закрывает лист. Поиск поднимает клавиатуру — лист
/// встаёт над ним. Десктоп — окошко у курсора (как меню сообщения), Esc и клик
/// мимо закрывают.
Future<String?> showReactionEmojiPickerMaterial(BuildContext context, {Set<String> selected = const {}, Widget? header}) {
  if (!AppPlatform.isDesktop) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _ReactionEmojiPickerMaterial(selected: selected, header: header),
    );
  }
  final style = _style(context);
  Widget popup(BuildContext popupContext) =>
      EmojiPickerPopup(style: style, selected: selected, header: header, onEmojiSelected: (emoji) => Navigator.of(popupContext).pop(emoji));
  final at = DesktopPointer.last;
  // Без позиции курсора (не из мыши) — по центру окна.
  if (at == null) {
    return showDialog<String>(
      context: context,
      builder: (popupContext) => Center(child: popup(popupContext)),
    );
  }
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 140),
    pageBuilder: (popupContext, _, _) => CustomSingleChildLayout(delegate: PointerLayout(at), child: popup(popupContext)),
    transitionBuilder: (_, animation, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      child: child,
    ),
  );
}

/// Цвета клавиатуры эмодзи по теме Material — как в панели ввода.
EmojiPanelStyle _style(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return EmojiPanelStyle(
    background: scheme.surfaceContainerLow,
    icon: scheme.onSurfaceVariant,
    accent: scheme.primary,
    text: scheme.onSurface,
    cupertino: false,
  );
}

class _ReactionEmojiPickerMaterial extends StatelessWidget {
  final Set<String> selected;
  final Widget? header;

  const _ReactionEmojiPickerMaterial({required this.selected, this.header});

  @override
  Widget build(BuildContext context) {
    final style = _style(context);
    return Padding(
      // Поиск: клавиатура открыта — лист над ней.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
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
    );
  }
}
