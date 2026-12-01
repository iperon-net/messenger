import 'dart:io';

import 'package:flutter/widgets.dart';

import 'reaction_emoji_picker_cupertino.dart';
import 'reaction_emoji_picker_material.dart';

export 'reaction_emoji_picker_cupertino.dart';
export 'reaction_emoji_picker_material.dart';

/// Лист выбора эмодзи-реакции (план 14-reactions-any-emoji): та же клавиатура
/// эмодзи, что в панели ввода, — группы, поиск, «недавние». Тап по эмодзи
/// возвращает его и закрывает лист; [selected] подсвечены, как в полосе
/// реакций меню сообщения. [header] — подпись над клавиатурой (быстрая
/// реакция). iOS — лист снизу, Android — bottom sheet, десктоп — окошко у
/// курсора.
Future<String?> showReactionEmojiPicker(BuildContext context, {Set<String> selected = const {}, Widget? header}) => Platform.isIOS
    ? showReactionEmojiPickerCupertino(context, selected: selected, header: header)
    : showReactionEmojiPickerMaterial(context, selected: selected, header: header);
