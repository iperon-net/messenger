import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../chats/media_files.dart';
import '../../chats/message_formatting.dart';
import '../../desktop.dart';
import '../../i18n/translations.g.dart';
import '../../models.dart' as models;
import 'chat_common.dart';
import 'compose_controller.dart';

/// Меню форматирования по выделению в поле ввода (как в Telegram): к обычным
/// «Вырезать / Скопировать / Вставить» добавляется «Форматирование», оно открывает
/// второе меню — вертикальный список со значками ([_FormatList]): жирный,
/// курсив, подчёркнутый, зачёркнутый, спойлер, моноширинный, блок кода,
/// ссылка, упомянуть (в группе), цитата, сворачиваемая цитата, обычный; у
/// уже стоящих — галочка, повторный выбор снимает только этот формат. Формат
/// виден в поле сразу ([ComposeController]), без ярлыков в тексте.
///
/// Подключение: `contextMenuBuilder: menu.builder` у `CupertinoTextField` /
/// `TextField` с тем же [input]; горячие клавиши (⌘/Ctrl + B, I, U, K) —
/// [shortcuts] вокруг поля.
class ComposeFormatMenu {
  final ComposeController input;

  /// Участники чата для «Упомянуть» (пусто — пункта нет: личный чат, канал).
  final List<models.ChatMember> Function()? members;

  /// «Вставить», когда в буфере обмена фото / видео (`null` — только текст):
  /// получает контекст поля ввода. Есть ли они там — [ClipboardMedia],
  /// проверяется, когда поле получает фокус ([focus]).
  final void Function(BuildContext context)? onPasteMedia;
  final FocusNode? focus;

  ComposeFormatMenu(this.input, {this.members, this.onPasteMedia, this.focus}) {
    input.addListener(_onChange);
    focus?.addListener(_onFocus);
    if (onPasteMedia != null) unawaited(ClipboardMedia.instance.refresh());
  }

  void _onFocus() {
    if (onPasteMedia == null) return;
    final active = focus?.hasFocus ?? false;
    if (active) {
      // Поле чата активно для вставки с клавиатуры iOS (подсказка «Вставить из
      // …», ⌘V с фото или файлом): включаем перехват и маршрут события — общему
      // с «Вставить» пути. Контекст — под провайдером чата (focus.context).
      unawaited(MediaFiles.setKeyboardPaste(true));
      unawaited(ClipboardMedia.instance.refresh());
      final context = focus?.context;
      _pasteTarget = context == null ? null : (pasted) => sendKeyboardPaste(context, pasted, input: input);
      MediaFiles.keyboardPasteTarget = _pasteTarget;
    } else {
      // Снимаем только своё: если фокус сразу перешёл в поле другого чата
      // (планшет, две панели), его «включил» приходит тем же пакетом —
      // активным остаётся тот, кто включил последним.
      if (_pasteTarget != null && identical(MediaFiles.keyboardPasteTarget, _pasteTarget)) {
        unawaited(MediaFiles.setKeyboardPaste(false));
        MediaFiles.keyboardPasteTarget = null;
      }
      _pasteTarget = null;
    }
  }

  List<models.ChatMember> get _members => [
    for (final m in members?.call() ?? const <models.ChatMember>[])
      if (!m.isSelf) m,
  ];

  /// Горячие клавиши форматирования выделенного текста (iPad / внешняя
  /// клавиатура): ⌘ (на Android — Ctrl) + B — жирный, I — курсив, U —
  /// подчёркнутый, K — ссылка.
  Widget shortcuts(BuildContext context, {required Widget child}) {
    const keys = [
      (LogicalKeyboardKey.keyB, ComposeFormat.bold),
      (LogicalKeyboardKey.keyI, ComposeFormat.italic),
      (LogicalKeyboardKey.keyU, ComposeFormat.underline),
      (LogicalKeyboardKey.keyK, ComposeFormat.link),
    ];
    return CallbackShortcuts(
      bindings: {
        for (final (key, format) in keys) ...{
          SingleActivator(key, meta: true): () => _apply(context, null, format),
          SingleActivator(key, control: true): () => _apply(context, null, format),
        },
      },
      child: child,
    );
  }

  /// Открыто второе меню (форматы) для выделения [_selection].
  bool _formats = false;
  TextSelection? _selection;

  /// Цель вставки этого меню — та, что сейчас в MediaFiles
  /// ([MediaFiles.keyboardPasteTarget]); по идентичности снимаем только своё.
  KeyboardPasteTarget? _pasteTarget;

  void dispose() {
    input.removeListener(_onChange);
    focus?.removeListener(_onFocus);
    if (_pasteTarget != null && identical(MediaFiles.keyboardPasteTarget, _pasteTarget)) {
      unawaited(MediaFiles.setKeyboardPaste(false));
      MediaFiles.keyboardPasteTarget = null;
    }
    _pasteTarget = null;
  }

  // Выделение сменилось — снова обычное меню.
  void _onChange() {
    if (_formats && input.selection != _selection) _formats = false;
  }

  Widget builder(BuildContext context, EditableTextState editable) {
    // macOS — системное меню, как у NSTextView (сам Flutter ничего не рисует);
    // билдер зовётся и при перестройке — меню одно на показ.
    if (Platform.isMacOS) {
      if (!_native) {
        _native = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_showNative(context, editable)));
      }
      return const SizedBox.shrink();
    }
    final selection = input.selection;
    if (_formats && selection.isValid && !selection.isCollapsed) {
      return _FormatList(
        anchors: editable.contextMenuAnchors,
        active: input.activeFormats,
        mention: _members.isNotEmpty,
        onSelected: (format) => _apply(context, editable, format),
      );
    }
    if (onPasteMedia == null) return _toolbar(context, editable);
    // Буфер мог смениться (скопировали в этом же приложении, iOS не сообщает) —
    // проверяем при каждом открытии меню, «Вставить» появится, как узнаем.
    unawaited(ClipboardMedia.instance.refresh());
    return ValueListenableBuilder<bool>(valueListenable: ClipboardMedia.instance, builder: (context, _, _) => _toolbar(context, editable));
  }

  Widget _toolbar(BuildContext context, EditableTextState editable) {
    final items = _items(context, editable);
    return Platform.isIOS
        ? c.CupertinoAdaptiveTextSelectionToolbar.buttonItems(anchors: editable.contextMenuAnchors, buttonItems: items)
        : m.AdaptiveTextSelectionToolbar.buttonItems(anchors: editable.contextMenuAnchors, buttonItems: items);
  }

  List<ContextMenuButtonItem> _items(BuildContext context, EditableTextState editable) {
    final selection = input.selection;
    // Только Cut / Copy / Paste — подписи всегда по-английски (короткие,
    // меню влезает без стрелки), за ними «Форматирование» на языке
    // приложения. Системные «Найти», «Поделиться», «Выбрать всё» и т. п. не
    // показываем.
    const labels = {ContextMenuButtonType.cut: 'Cut', ContextMenuButtonType.copy: 'Copy', ContextMenuButtonType.paste: 'Paste'};
    final pasteMedia = onPasteMedia;
    // Фото / видео в буфере — «Вставить» отправляет их (как в Telegram), а не
    // текст, который может лежать рядом.
    final media = pasteMedia != null && ClipboardMedia.instance.value;
    final items = [
      for (final item in editable.contextMenuButtonItems)
        if (labels[item.type] case final label? when !(media && item.type == ContextMenuButtonType.paste)) item.copyWith(label: label),
      if (media)
        ContextMenuButtonItem(
          type: ContextMenuButtonType.paste,
          label: 'Paste',
          onPressed: () {
            // Контекст самого поля (под провайдером чата): [context] меню живёт
            // в оверлее и пропадает вместе с ним.
            final field = editable.context;
            editable.hideToolbar();
            pasteMedia(field);
          },
        ),
    ];
    if (!selection.isValid || selection.isCollapsed) return items;
    final format = ContextMenuButtonItem(
      label: context.t.screenChat.format,
      onPressed: () {
        _formats = true;
        _selection = selection;
        // Перестроить меню — уже списком форматов.
        editable.hideToolbar(false);
        editable.showToolbar();
      },
    );
    return [...items, format];
  }

  /// Показано системное меню macOS ([_showNative]).
  bool _native = false;

  Future<void> _showNative(BuildContext context, EditableTextState editable) async {
    // Диалоги ссылки / упоминания — от поля: меню живёт в оверлее.
    final field = editable.context;
    try {
      final t = context.t.screenChat;
      final selection = input.selection;
      final hasSelection = selection.isValid && !selection.isCollapsed;
      final selected = hasSelection ? selection.textInside(input.text) : '';
      final buttons = {for (final item in editable.contextMenuButtonItems) item.type: item};
      final pasteMedia = onPasteMedia;
      if (pasteMedia != null) await ClipboardMedia.instance.refresh();
      final media = pasteMedia != null && ClipboardMedia.instance.value;
      final active = input.activeFormats;
      final mention = _members.isNotEmpty;
      final formats = <(ComposeFormat, String, String, String)>[
        (ComposeFormat.bold, t.formatBold, 'bold', 'b'),
        (ComposeFormat.italic, t.formatItalic, 'italic', 'i'),
        (ComposeFormat.underline, t.formatUnderline, 'underline', 'u'),
        (ComposeFormat.strike, t.formatStrike, 'strikethrough', ''),
        (ComposeFormat.spoiler, t.formatSpoiler, 'eye.slash', ''),
        (ComposeFormat.code, t.formatCode, 'chevron.left.forwardslash.chevron.right', ''),
        (ComposeFormat.pre, t.formatPre, 'curlybraces', ''),
        (ComposeFormat.link, t.formatLink, 'link', 'k'),
        if (mention) (ComposeFormat.mention, t.formatMention, 'at', ''),
        (ComposeFormat.quote, t.formatQuote, 'quote.opening', ''),
        (ComposeFormat.quoteExpandable, t.formatQuoteExpandable, 'text.quote', ''),
        (ComposeFormat.plain, t.formatPlain, 'textformat', ''),
      ];
      final choice = await Desktop.showTextMenu(
        items: [
          DesktopMenuItem('cut', t.textMenu.cut, icon: 'scissors', enabled: buttons.containsKey(ContextMenuButtonType.cut)),
          DesktopMenuItem('copy', t.textMenu.copy, icon: 'doc.on.doc', enabled: buttons.containsKey(ContextMenuButtonType.copy)),
          DesktopMenuItem(
            'paste',
            t.textMenu.paste,
            icon: 'doc.on.clipboard',
            enabled: media || buttons.containsKey(ContextMenuButtonType.paste),
          ),
          if (hasSelection) ...[
            const DesktopMenuItem.separator(),
            DesktopMenuItem(
              '',
              t.format,
              icon: 'bold.italic.underline',
              children: [
                for (final (format, title, icon, key) in formats)
                  DesktopMenuItem('format:${format.name}', title, icon: icon, key: key, checked: active.contains(format)),
              ],
            ),
          ],
        ],
        extra: [
          if (hasSelection)
            DesktopMenuItem(
              '',
              t.textMenu.transformations,
              icon: 'textformat.size',
              children: [
                DesktopMenuItem('upper', t.textMenu.upper),
                DesktopMenuItem('lower', t.textMenu.lower),
                DesktopMenuItem('capitalize', t.textMenu.capitalize),
              ],
            ),
        ],
        selected: selected,
        text: input.text,
        selection: selection,
      );
      editable.hideToolbar();
      if (choice == null || !field.mounted) return;
      if (choice.replace case final replace?) return _replaceSelection(selection, replace);
      if (choice.select case final select?) {
        input.selection = select;
        return;
      }
      switch (choice.id) {
        case 'cut':
          buttons[ContextMenuButtonType.cut]?.onPressed?.call();
        case 'copy':
          buttons[ContextMenuButtonType.copy]?.onPressed?.call();
        case 'paste':
          if (media) {
            pasteMedia(field);
          } else {
            buttons[ContextMenuButtonType.paste]?.onPressed?.call();
          }
        case 'upper':
          _replaceSelection(selection, selected.toUpperCase());
        case 'lower':
          _replaceSelection(selection, selected.toLowerCase());
        case 'capitalize':
          _replaceSelection(
            selection,
            selected.replaceAllMapped(
              RegExp(r'[\p{L}\p{N}]+', unicode: true),
              (m) => '${m[0]!.substring(0, 1).toUpperCase()}${m[0]!.substring(1).toLowerCase()}',
            ),
          );
        case final id? when id.startsWith('format:'):
          final format = ComposeFormat.values.byName(id.substring('format:'.length));
          await _apply(field, editable, format);
      }
    } finally {
      _native = false;
    }
  }

  /// Заменить выделенное [selection] на [text] (оно же остаётся выделенным).
  void _replaceSelection(TextSelection selection, String text) {
    if (!selection.isValid || selection.end > input.text.length) return;
    input.value = TextEditingValue(
      text: input.text.replaceRange(selection.start, selection.end, text),
      selection: TextSelection(baseOffset: selection.start, extentOffset: selection.start + text.length),
    );
  }

  /// Применить [format] к выделению (из меню — [editable], с клавиатуры —
  /// `null`). Ссылка / упоминание, которых ещё нет, спрашивают адрес /
  /// человека; уже стоящие — снимаются.
  Future<void> _apply(BuildContext context, EditableTextState? editable, ComposeFormat format) async {
    _formats = false;
    final selection = input.selection;
    if (!selection.isValid || selection.isCollapsed) return;
    editable?.hideToolbar();
    final text = input.text;
    final adding = !input.activeFormats.contains(format);
    var url = '';
    var userID = '';
    if (format == ComposeFormat.link && adding) {
      url = await _askUrl(context) ?? '';
      if (url.isEmpty) return;
    }
    if (format == ComposeFormat.mention && adding) {
      final members = _members;
      if (members.isEmpty || !context.mounted) return;
      userID = (await _pickMember(context, members))?.id ?? '';
      if (userID.isEmpty) return;
    }
    // Пока спрашивали, текст могли поменять — применяем к прежнему выделению.
    if (input.text != text) return;
    input.selection = selection;
    input.applyFormat(format, url: url, userID: userID);
  }

  /// «Упомянуть»: выбор участника чата (iOS — лист снизу, Android — шторка).
  Future<models.ChatMember?> _pickMember(BuildContext context, List<models.ChatMember> members) {
    final t = context.t.screenChat;
    final height = MediaQuery.sizeOf(context).height * 0.6;
    if (Platform.isIOS) {
      return c.showCupertinoModalPopup<models.ChatMember>(
        context: context,
        builder: (sheetContext) {
          final label = c.CupertinoColors.label.resolveFrom(sheetContext);
          final secondary = c.CupertinoColors.secondaryLabel.resolveFrom(sheetContext);
          return Container(
            height: height,
            decoration: BoxDecoration(
              color: c.CupertinoColors.systemBackground.resolveFrom(sheetContext),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      t.mentionPickTitle,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: label),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final member in members)
                          c.CupertinoListTile(
                            title: Text(member.name),
                            subtitle: member.username.isEmpty ? null : Text('@${member.username}', style: TextStyle(color: secondary)),
                            onTap: () => Navigator.of(sheetContext).pop(member),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }
    return m.showModalBottomSheet<models.ChatMember>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SizedBox(
        height: height,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(t.mentionPickTitle, style: m.Theme.of(sheetContext).textTheme.titleMedium),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final member in members)
                    m.ListTile(
                      title: Text(member.name),
                      subtitle: member.username.isEmpty ? null : Text('@${member.username}'),
                      onTap: () => Navigator.of(sheetContext).pop(member),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Адрес ссылки; поле заполнено ссылкой из буфера обмена, если она там есть.
  Future<String?> _askUrl(BuildContext context) async {
    final clipboard = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim() ?? '';
    if (!context.mounted) return null;
    final field = TextEditingController(text: normalizeLinkUrl(clipboard) == null ? '' : clipboard);
    final t = context.t;
    try {
      final String? raw;
      if (Platform.isIOS) {
        raw = await c.showCupertinoDialog<String>(
          context: context,
          builder: (dialogContext) => c.CupertinoAlertDialog(
            title: Text(t.screenChat.linkTitle),
            content: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: c.CupertinoTextField(
                controller: field,
                autofocus: true,
                placeholder: 'https://',
                keyboardType: TextInputType.url,
                autocorrect: false,
                onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
              ),
            ),
            actions: [
              c.CupertinoDialogAction(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(t.common.cancel)),
              c.CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () => Navigator.of(dialogContext).pop(field.text),
                child: Text(t.screenChat.linkAdd),
              ),
            ],
          ),
        );
      } else {
        raw = await m.showDialog<String>(
          context: context,
          builder: (dialogContext) => m.AlertDialog(
            title: Text(t.screenChat.linkTitle),
            content: m.TextField(
              controller: field,
              autofocus: true,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: const m.InputDecoration(hintText: 'https://'),
              onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
            ),
            actions: [
              m.TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(t.common.cancel)),
              m.TextButton(onPressed: () => Navigator.of(dialogContext).pop(field.text), child: Text(t.screenChat.linkAdd)),
            ],
          ),
        );
      }
      return raw == null ? null : normalizeLinkUrl(raw);
    } finally {
      field.dispose();
    }
  }
}

/// Адрес для ссылки `[текст](url)`: без схемы — `https://`; `null`, если это
/// не похоже на адрес (пробелы, скобки ломают ярлык).
String? normalizeLinkUrl(String raw) {
  final value = raw.trim();
  if (value.isEmpty || value.contains(RegExp(r'[\s()]'))) return null;
  final url = RegExp(r'^https?://', caseSensitive: false).hasMatch(value) ? value : 'https://$value';
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.host.contains('.')) return null;
  return url;
}

/// Второе меню — вертикальный список форматов со значками (как контекстные
/// меню iOS / Material) над выделением, а если сверху не помещается — под ним.
class _FormatList extends StatelessWidget {
  final TextSelectionToolbarAnchors anchors;
  final ValueChanged<ComposeFormat> onSelected;

  /// Уже стоящие на выделении — с галочкой.
  final Set<ComposeFormat> active;

  /// Есть «Упомянуть» (в чате есть участники).
  final bool mention;

  const _FormatList({required this.anchors, required this.onSelected, required this.active, required this.mention});

  static const _rowHeight = 44.0;
  static const _width = 220.0;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenChat;
    final mono = Platform.isIOS ? 'Menlo' : 'monospace';
    final rows = <(ComposeFormat, String, FaIconData, TextStyle)>[
      (ComposeFormat.bold, t.formatBold, FontAwesomeIcons.bold, const TextStyle(fontWeight: FontWeight.w700)),
      (ComposeFormat.italic, t.formatItalic, FontAwesomeIcons.italic, const TextStyle(fontStyle: FontStyle.italic)),
      (ComposeFormat.underline, t.formatUnderline, FontAwesomeIcons.underline, const TextStyle(decoration: TextDecoration.underline)),
      (ComposeFormat.strike, t.formatStrike, FontAwesomeIcons.strikethrough, const TextStyle(decoration: TextDecoration.lineThrough)),
      (ComposeFormat.spoiler, t.formatSpoiler, FontAwesomeIcons.eyeSlash, const TextStyle()),
      (ComposeFormat.code, t.formatCode, FontAwesomeIcons.code, TextStyle(fontFamily: mono)),
      (ComposeFormat.pre, t.formatPre, FontAwesomeIcons.fileCode, TextStyle(fontFamily: mono)),
      (ComposeFormat.link, t.formatLink, FontAwesomeIcons.link, const TextStyle()),
      if (mention) (ComposeFormat.mention, t.formatMention, FontAwesomeIcons.at, const TextStyle()),
      (ComposeFormat.quote, t.formatQuote, FontAwesomeIcons.quoteLeft, const TextStyle()),
      (ComposeFormat.quoteExpandable, t.formatQuoteExpandable, FontAwesomeIcons.angleDown, const TextStyle()),
      (ComposeFormat.plain, t.formatPlain, FontAwesomeIcons.textSlash, const TextStyle()),
    ];
    final height = rows.length * _rowHeight;
    final padding = MediaQuery.paddingOf(context);
    final screen = MediaQuery.sizeOf(context).height;
    // Над выделением, если помещается; иначе — где места больше, с прокруткой
    // (пунктов много, а над полем ввода у открытой клавиатуры места мало).
    final spaceAbove = anchors.primaryAnchor.dy - _gap - padding.top;
    final below = anchors.secondaryAnchor ?? anchors.primaryAnchor;
    final spaceBelow = screen - MediaQuery.viewInsetsOf(context).bottom - padding.bottom - below.dy - _gap;
    final above = spaceAbove >= height || spaceAbove >= spaceBelow;
    final anchor = above ? anchors.primaryAnchor : below;
    final maxHeight = math.max(_rowHeight * 3, above ? spaceAbove : spaceBelow);
    return CustomSingleChildLayout(
      delegate: _FormatListLayout(anchor: anchor, above: above, padding: padding),
      child: SizedBox(
        width: _width,
        height: math.min(height, maxHeight),
        child: Platform.isIOS ? _cupertino(context, rows) : _material(context, rows),
      ),
    );
  }

  Widget _cupertino(BuildContext context, List<(ComposeFormat, String, FaIconData, TextStyle)> rows) {
    final label = c.CupertinoColors.label.resolveFrom(context);
    final separator = c.CupertinoColors.separator.resolveFrom(context);
    final dark = c.CupertinoTheme.brightnessOf(context) == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 6))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: ColoredBox(
            color: dark ? const Color(0xE6252525) : const Color(0xE6F9F9F9),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (index, (format, text, icon, style)) in rows.indexed)
                    _row(
                      format,
                      divider: index > 0 ? separator : null,
                      // Галочка слева у стоящих, значок справа — как в контекстных меню iOS.
                      children: [
                        SizedBox(width: 22, child: active.contains(format) ? FaIcon(FontAwesomeIcons.check, size: 13, color: label) : null),
                        Expanded(
                          child: Text(text, style: style.copyWith(fontSize: 17, color: label)),
                        ),
                        FaIcon(icon, size: 16, color: label),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _material(BuildContext context, List<(ComposeFormat, String, FaIconData, TextStyle)> rows) {
    final scheme = m.Theme.of(context).colorScheme;
    return m.Material(
      color: scheme.surfaceContainer,
      elevation: 3,
      shadowColor: const Color(0x66000000),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (format, text, icon, style) in rows)
                m.InkWell(
                  onTap: () => onSelected(format),
                  child: SizedBox(
                    height: _rowHeight - 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          SizedBox(width: 24, child: FaIcon(icon, size: 16, color: scheme.onSurfaceVariant)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(text, style: style.copyWith(fontSize: 15, color: scheme.onSurface)),
                          ),
                          // Галочка у уже стоящих.
                          if (active.contains(format)) m.Icon(m.Icons.check, size: 18, color: scheme.primary),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(ComposeFormat format, {Color? divider, required List<Widget> children}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onSelected(format),
      child: Container(
        height: _rowHeight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: divider == null
            ? null
            : BoxDecoration(
                border: Border(top: BorderSide(color: divider, width: 0.5)),
              ),
        child: Row(children: children),
      ),
    );
  }
}

/// Список по центру выделения по горизонтали (в пределах экрана), над
/// [anchor] или под ним.
class _FormatListLayout extends SingleChildLayoutDelegate {
  final Offset anchor;
  final bool above;
  final EdgeInsets padding;

  const _FormatListLayout({required this.anchor, required this.above, required this.padding});

  static const _margin = 8.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    final x = (anchor.dx - child.width / 2).clamp(_margin, math.max(_margin, size.width - child.width - _margin)).toDouble();
    final y = above ? anchor.dy - _FormatList._gap - child.height : anchor.dy + _FormatList._gap;
    return Offset(x, y.clamp(padding.top, math.max(padding.top, size.height - child.height)).toDouble());
  }

  @override
  bool shouldRelayout(_FormatListLayout old) => anchor != old.anchor || above != old.above || padding != old.padding;
}
