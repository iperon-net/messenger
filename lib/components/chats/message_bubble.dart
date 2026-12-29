import 'dart:async';
import 'dart:io' show File, Platform;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_boring_avatars/flutter_boring_avatars.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as c show CupertinoActivityIndicator;
import 'package:material_ui/material_ui.dart' as mi show Icons, SelectionArea, CircularProgressIndicator;
import 'package:url_launcher/url_launcher.dart';

import '../../platform.dart';
import '../../chats/chats_mapping.dart' show idBytes;
import '../../chats/video_message_player.dart';
import '../../chats/video_message_shape.dart';
import '../../chats/voice_player.dart';
import '../../extensions.dart';
import '../../i18n/translations.g.dart';
import '../../models.dart' as models;
import '../../split_layout.dart';
import '../actions_sheet_material.dart' show DesktopPointer;
import '../dust_effect.dart';
import '../emoji_status.dart';
import '../user_avatar.dart';
import 'chat_avatar.dart' show chatImage;
import 'chat_toast.dart';
import 'media_actions.dart' show chatFileRevealLabel;
import 'media_viewer.dart';
import 'message_double_tap.dart';
import 'message_text.dart';
import 'spoiler_dust.dart';
import 'swipe_to_reply.dart';
import 'voice_rate.dart';
import '../../chats/animated_emoji.dart';
import '../../chats/big_emoji.dart';

/// Значок «не отправлено» ([models.MessageStatus.failed]) — красный, как в
/// iOS-системных ошибках.
const failedStatusColor = Color(0xFFFF3B30);

/// Пузырь для превью меню сообщения с предельной шириной [maxWidth], без
/// жестов. [selectableText] — обёртка текста, которую оставляют живой (iOS:
/// выделить фрагмент и «Цитировать»), остальное пузыря жесты не получает.
typedef MessageBubblePreview = Widget Function(double maxWidth, {Widget Function(Widget text)? selectableText});

/// Платформенное оформление окна чата (см. `chat_cupertino.dart` /
/// `chat_material.dart`).
class MessageBubbleStyle {
  final Color incoming;
  final Color outgoing;
  final MessageTextColors incomingText;
  final MessageTextColors outgoingText;
  final Color incomingMeta;
  final Color outgoingMeta;

  /// Значок в кружке цвета ссылки во входящих (файл, голосовое, опрос): белый
  /// на тёмном акценте, тёмный — на светлом акценте тёмной темы.
  final Color incomingOnLink;

  /// Плашки дат и сервисных сообщений.
  final Color pill;
  final Color pillText;
  final TextStyle textStyle;

  const MessageBubbleStyle({
    required this.incoming,
    required this.outgoing,
    required this.incomingText,
    required this.outgoingText,
    required this.incomingMeta,
    required this.outgoingMeta,
    this.incomingOnLink = const Color(0xFFFFFFFF),
    required this.pill,
    required this.pillText,
    required this.textStyle,
  });
}

/// Цвет имени автора в группе — стабильный по имени (как в Telegram).
Color senderColor(String name) {
  const palette = [
    Color(0xFFE17076),
    Color(0xFFF5A623),
    Color(0xFF7BC862),
    Color(0xFF6EC9CB),
    Color(0xFF65AADD),
    Color(0xFFA695E7),
    Color(0xFFEE7AAE),
  ];
  return palette[name.hashCode.abs() % palette.length];
}

/// Лента сообщений: снизу новые, разделители дней, подряд идущие сообщения
/// одного автора группируются (хвост — у последнего, имя — у первого, аватар
/// в группе — у последнего).
class ChatMessagesView extends StatelessWidget {
  final List<models.Message> messages;
  final models.ChatType chatType;
  final MessageBubbleStyle style;
  final ValueChanged<models.Message> onLongPress;

  /// Тап по фото/видео ([index] — элемент альбома).
  final void Function(models.Message message, int index)? onMediaTap;
  final EdgeInsets padding;
  final ScrollController? controller;
  final VoidCallback? onDrag;

  /// Поиск по чату: подсветка вхождений [highlight], у [focusedID] (текущее
  /// найденное) — ярче.
  final String highlight;
  final String? focusedID;

  /// Ключ строки сообщения — чтобы прокрутить к нему (поиск).
  final GlobalKey Function(String messageID)? keyFor;

  /// Крестик на прогрессе загрузки вложений.
  final ValueChanged<models.Message>? onCancelUpload;

  /// Десктоп: «Показать в Finder» под скачанным файлом; `null` — без ссылки.
  final ValueChanged<models.Message>? onFileReveal;

  /// Тап по реакции под сообщением; двойной тап по пузырю — быстрая реакция.
  final void Function(models.Message message, String emoji)? onReaction;

  /// Долгое нажатие на реакцию под сообщением — «кто поставил» (группа).
  final void Function(models.Message message, String emoji)? onReactionLongPress;
  final ValueChanged<models.Message>? onDoubleTap;

  /// Свайп сообщения влево — ответить; `null` — нельзя (канал, поиск).
  final ValueChanged<models.Message>? onReply;

  /// Тап по цитате ответа — перейти к исходному сообщению.
  final ValueChanged<models.Message>? onReplyTap;

  /// Тап по «Переслано от …» — к автору оригинала (или «аккаунт скрыт»).
  final ValueChanged<models.Message>? onForwardTap;

  /// Тап по аватару канала — страница информации о нём.
  final VoidCallback? onChannelAvatarTap;

  /// Тап по строке сообщения вне режима выделения (экран «Закреплённые»).
  final ValueChanged<models.Message>? onTap;

  /// Тап по сервисному «закрепил «…»» — id закреплённого сообщения.
  final ValueChanged<String>? onPinnedServiceTap;

  /// Ответ на запрос снять защиту содержимого (`true` — разрешить): кнопки у
  /// плашки «… просит разрешить копирование», пока запрос живой.
  final void Function(models.Message request, bool accept)? onNoForwardsAnswer;

  /// Закреплённые чата — текст для «закрепил «…»», когда закреплённое старше
  /// загруженной ленты.
  final List<models.Message> pinned;

  /// Над этим сообщением — разделитель «Непрочитанные сообщения» (ключ строки —
  /// `keyFor(unreadDividerID)`).
  final String? unreadFromID;

  /// Подсветка строки (переход по цитате) — гаснет плавно, когда `null`.
  final String? flashID;

  /// Фрагмент, подсвеченный в тексте [flashID] (переход по цитате ответа).
  final (int, int)? flashRange;

  /// Режим выделения: отмеченные [selectedIDs], тап по строке — [onSelect].
  final bool selecting;
  final List<String> selectedIDs;

  /// Рассыпаются в пыль после удаления: пустое место их высоты, потом оно
  /// плавно схлопывается ([_Vanishing]).
  final List<String> vanishingIDs;
  final ValueChanged<models.Message>? onSelect;
  final Color selectionColor;

  /// Галочка в отмеченном кружке (поверх [selectionColor]).
  final Color selectionCheckColor;

  /// Id строки-разделителя для [keyFor].
  static const unreadDividerID = '__unread__';

  /// Обёртка пузыря контекстным меню (см. [MessageBubble.menuWrapper]).
  final Widget Function(models.Message message, Widget bubble, MessageBubblePreview preview)? menuWrapper;

  /// Канал с комментариями: строка «N комментариев» под постом, тап — ветка.
  final ValueChanged<models.Message>? onCommentsTap;

  /// Посты (id), комментарии к которым закрыты — в строке замок.
  final List<String> commentsClosedIDs;

  /// Голос в опросе ([options] — индексы вариантов) и список «кто за что».
  final void Function(models.Message message, List<int> options)? onPollVote;
  final ValueChanged<models.Message>? onPollVoters;

  /// Тап по звонку — перезвонить.
  final ValueChanged<models.Message>? onCallTap;

  /// Кнопки внизу пузыря сообщения (уведомления «Iperon»); пусто — без них.
  final List<(String, VoidCallback)> Function(models.Message message)? actionsFor;

  /// Наше сообщение с непрочитанными реакциями (или упоминание нас)
  /// оказалось на экране (строка построена — лента ленивая) или получило
  /// флаг, уже будучи на экране.
  final ValueChanged<models.Message>? onReactionsShown;

  /// Десктоп: изменился диапазон выделенного текста сообщения.
  final ValueChanged<(models.Message, (int, int)?)>? onTextSelection;

  /// Группа: подпись справа от имени отправителя по его userID (звание /
  /// «владелец» / «админ», см. `senderBadges`) — из кэша участников.
  final Map<String, String> senderBadges;

  const ChatMessagesView({
    super.key,
    required this.messages,
    required this.chatType,
    required this.style,
    required this.onLongPress,
    this.onMediaTap,
    this.padding = EdgeInsets.zero,
    this.controller,
    this.onDrag,
    this.highlight = '',
    this.focusedID,
    this.keyFor,
    this.onCancelUpload,
    this.onFileReveal,
    this.onReaction,
    this.onReactionLongPress,
    this.onDoubleTap,
    this.onReply,
    this.onReplyTap,
    this.onForwardTap,
    this.onChannelAvatarTap,
    this.onTap,
    this.onPinnedServiceTap,
    this.onNoForwardsAnswer,
    this.pinned = const [],
    this.unreadFromID,
    this.flashID,
    this.flashRange,
    this.selecting = false,
    this.selectedIDs = const [],
    this.vanishingIDs = const [],
    this.onSelect,
    this.selectionColor = const Color(0xFF007AFF),
    this.selectionCheckColor = const Color(0xFFFFFFFF),
    this.menuWrapper,
    this.onCommentsTap,
    this.commentsClosedIDs = const [],
    this.onPollVote,
    this.onPollVoters,
    this.onCallTap,
    this.actionsFor,
    this.onReactionsShown,
    this.onTextSelection,
    this.senderBadges = const {},
  });

  static bool _sameDay(DateTime a, DateTime b) {
    final x = a.toLocal();
    final y = b.toLocal();
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }

  static bool _grouped(models.Message a, models.Message b) =>
      !a.service &&
      !b.service &&
      a.outgoing == b.outgoing &&
      a.senderName == b.senderName &&
      _sameDay(a.date, b.date) &&
      b.date.difference(a.date).abs() < const Duration(minutes: 5);

  /// Строка удалённого, по которой сейчас летит пыль, — пустым местом (см.
  /// [_Vanishing]).
  Widget _vanishable(String id, Widget row) => vanishingIDs.contains(id) ? _Vanishing(key: ValueKey('vanish:$id'), child: row) : row;

  /// Служебная плашка в не-личном чате: меню удаления и «пыль» как у
  /// пузырей; личный — как раньше (звонки, автоудаление, защита). Плашка
  /// приходит БЕЗ ключа строки (ключ на обёртке) — её копия в decoy-меню
  /// и в превью маршрута не конфликтует с `GlobalKey` строки.
  Widget servicePill(models.Message message, Widget pill) {
    if (chatType == models.ChatType.private) return pill;
    Widget row = pill;
    if (menuWrapper != null) {
      // iOS: decoy-контекстное меню, как у пузырей (реплика без ключа).
      row = menuWrapper!(message, row, (maxWidth, {selectableText}) => pill);
      return IgnorePointer(ignoring: selecting, child: row);
    }
    return IgnorePointer(
      ignoring: selecting,
      child: Listener(
        // Десктоп: правый клик по плашке — как по пузырю (меню у курсора).
        onPointerDown: AppPlatform.isDesktop
            ? (event) {
                if (event.kind != PointerDeviceKind.mouse || event.buttons != kSecondaryMouseButton) return;
                DesktopPointer.last = event.position;
                onLongPress(message);
              }
            : null,
        child: GestureDetector(behavior: HitTestBehavior.opaque, onLongPress: () => onLongPress(message), child: row),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final group = chatType == models.ChatType.group || chatType == models.ChatType.community;
    // Список перевёрнут (reverse): индекс 0 — самое новое внизу.
    final items = <Widget>[];
    for (var i = messages.length - 1; i >= 0; i--) {
      final m = messages[i];
      final older = i > 0 ? messages[i - 1] : null;
      final newer = i + 1 < messages.length ? messages[i + 1] : null;
      final groupedWithOlder = older != null && _grouped(older, m);
      final groupedWithNewer = newer != null && _grouped(m, newer);

      if (m.service && m.pinnedMessageID.isNotEmpty) {
        final pinnedID = m.pinnedMessageID;
        items.add(
          _vanishable(
            m.id,
            // Ключ строки — на обёртке: сама плашка без ключа, её копия
            // уходит в контекстное меню без конфликта GlobalKey.
            KeyedSubtree(
              key: keyFor?.call(m.id),
              child: servicePill(
                m,
                _Pill(
                  text: pinnedServiceText(
                    context.t,
                    m,
                    messages.where((x) => x.id == pinnedID).firstOrNull ?? pinned.where((x) => x.id == pinnedID).firstOrNull,
                  ),
                  style: style,
                  onTap: onPinnedServiceTap == null ? null : () => onPinnedServiceTap!(pinnedID),
                ),
              ),
            ),
          ),
        );
      } else if (m.service && (m.noForwardsChange != null || m.noForwardsRequest)) {
        final answer = onNoForwardsAnswer;
        items.add(
          _Pill(
            key: keyFor?.call(m.id),
            text: chatNoForwardsServiceText(
              context.t,
              change: m.noForwardsChange,
              prev: m.noForwardsPrev,
              refusal: m.noForwardsRequestID.isNotEmpty,
              outgoing: m.outgoing,
              name: m.senderName,
            ),
            style: style,
            actions: answer != null && m.noForwardsRequest && noForwardsRequestPending(m, messages)
                ? [(context.t.chatNoForwards.refuse, () => answer(m, false)), (context.t.chatNoForwards.accept, () => answer(m, true))]
                : const [],
          ),
        );
      } else if (m.service && m.ttlChange != null) {
        items.add(
          _Pill(
            key: keyFor?.call(m.id),
            text: chatTTLServiceText(context.t, period: m.ttlChange!, outgoing: m.outgoing, name: m.senderName),
            style: style,
          ),
        );
      } else if (m.service) {
        items.add(
          _vanishable(
            m.id,
            KeyedSubtree(
              key: keyFor?.call(m.id),
              child: servicePill(m, _Pill(text: m.text, style: style)),
            ),
          ),
        );
      } else {
        items.add(
          _vanishable(
            m.id,
            Padding(
              key: keyFor?.call(m.id),
              padding: EdgeInsets.only(top: groupedWithOlder ? 5 : 8),
              // Режим выделения: тап по строке отмечает, слева — кружок, жесты
              // пузыря (меню, медиа, реакции) выключены. Дерево одно и то же в
              // обоих режимах — пузыри не пересоздаются.
              child: _ReactionsShown(
                message: m,
                onShown: onReactionsShown,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: selecting ? (onSelect == null ? null : () => onSelect!(m)) : (onTap == null ? null : () => onTap!(m)),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: selecting ? 150 : 400),
                    color: selecting && selectedIDs.contains(m.id)
                        ? selectionColor.withValues(alpha: 0.18)
                        : style.outgoing.withValues(alpha: m.id == flashID ? 0.25 : 0),
                    child: Stack(
                      children: [
                        AnimatedPadding(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          padding: EdgeInsets.only(left: selecting ? 38 : 0),
                          child: IgnorePointer(
                            ignoring: selecting,
                            // Снимок для «пыли» при удалении — пузырь без
                            // подсветки выделения и кружка.
                            child: DustSource(
                              // Двойной тап — и мимо пузыря, по всей строке.
                              child: MessageDoubleTap(
                                messageID: m.id,
                                onDoubleTap: onDoubleTap == null ? null : () => onDoubleTap!(m),
                                behavior: HitTestBehavior.translucent,
                                child: SwipeToReply(
                                  onReply: onReply == null ? null : () => onReply!(m),
                                  background: style.pill,
                                  iconColor: style.pillText,
                                  child: MessageBubble(
                                    key: ValueKey(m.id),
                                    message: m,
                                    style: style,
                                    tail: !groupedWithNewer,
                                    showSender: group && !m.outgoing && !groupedWithOlder,
                                    senderBadge: senderBadges[m.senderUserID] ?? '',
                                    avatar: (group && !m.outgoing) || chatType == models.ChatType.channel
                                        ? (groupedWithNewer
                                              ? const SizedBox(width: 34)
                                              : _SenderAvatar(
                                                  // Без автора (шапка ветки — пост канала) — плейсхолдер по источнику.
                                                  name: m.senderName.isNotEmpty ? m.senderName : (m.forward?.name ?? ''),
                                                  userID: m.senderUserID,
                                                  path: m.senderAvatarPath,
                                                  onChannelTap: chatType == models.ChatType.channel ? onChannelAvatarTap : null,
                                                ))
                                        : null,
                                    onLongPress: () => onLongPress(m),
                                    onMediaTap: onMediaTap == null ? null : (index) => onMediaTap!(m, index),
                                    highlight: highlight,
                                    focused: m.id == focusedID,
                                    mark: m.id == flashID ? flashRange : null,
                                    onCancelUpload: onCancelUpload == null ? null : () => onCancelUpload!(m),
                                    onFileReveal: onFileReveal == null ? null : () => onFileReveal!(m),
                                    onReaction: onReaction == null ? null : (emoji) => onReaction!(m, emoji),
                                    onReactionLongPress: onReactionLongPress == null ? null : (emoji) => onReactionLongPress!(m, emoji),
                                    onDoubleTap: onDoubleTap == null ? null : () => onDoubleTap!(m),
                                    onReplyTap: onReplyTap == null ? null : () => onReplyTap!(m),
                                    onForwardTap: onForwardTap == null ? null : () => onForwardTap!(m),
                                    menuWrapper: menuWrapper == null ? null : (bubble, preview) => menuWrapper!(m, bubble, preview),
                                    onCommentsTap: onCommentsTap == null ? null : () => onCommentsTap!(m),
                                    commentsClosed: commentsClosedIDs.contains(m.id),
                                    onPollVote: onPollVote == null ? null : (options) => onPollVote!(m, options),
                                    onPollVoters: onPollVoters == null ? null : () => onPollVoters!(m),
                                    onCallTap: onCallTap == null ? null : () => onCallTap!(m),
                                    onTextSelection: onTextSelection == null ? null : (range) => onTextSelection!((m, range)),
                                    actions: actionsFor?.call(m) ?? const [],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          top: 0,
                          bottom: 0,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 200),
                              opacity: selecting ? 1 : 0,
                              child: Center(
                                child: _SelectCheck(
                                  selected: selectedIDs.contains(m.id),
                                  color: selectionColor,
                                  checkColor: selectionCheckColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
      if (m.id == unreadFromID) {
        items.add(_UnreadDivider(key: keyFor?.call(unreadDividerID), style: style));
      }
      if (older == null || !_sameDay(older.date, m.date)) {
        items.add(_Pill(text: m.date.chatDayFormat(context.t), style: style));
      }
    }

    // Видео-сообщения: список перестроился — пузыри могли сдвинуться, пересчитать, что играет.
    VideoMessagePlayer.instance.update();
    return NotificationListener<ScrollEndNotification>(
      // Прокрутка закончилась — беззвучно играет ближайшее к центру.
      onNotification: (_) {
        VideoMessagePlayer.instance.update();
        return false;
      },
      child: NotificationListener<ScrollStartNotification>(
        onNotification: (notification) {
          if (notification.dragDetails != null) onDrag?.call();
          return false;
        },
        child: ListView.builder(
          controller: controller,
          reverse: true,
          padding: padding,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: items.length,
          itemBuilder: (context, index) => items[index],
        ),
      ),
    );
  }
}

class _SenderAvatar extends StatelessWidget {
  final String name;

  /// hex userID автора (группа на сервере) — его фото; пусто — плейсхолдер
  /// по имени (демо).
  final String userID;

  /// Аватар файлом (канал у поста в шапке ветки).
  final String path;
  final VoidCallback? onChannelTap;

  const _SenderAvatar({required this.name, this.userID = '', this.path = '', this.onChannelTap});

  @override
  Widget build(BuildContext context) {
    final id = userID.isEmpty ? null : idBytes(userID);
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChannelTap ?? (id == null || id.isEmpty ? null : () => context.push(profileRoute(context, userID))),
        child: SizedBox(
          width: 30,
          height: 30,
          child: path.isNotEmpty
              ? ClipOval(child: chatImage(path, width: 30, height: 30, fit: BoxFit.cover, cacheWidth: 90))
              : id != null && id.isNotEmpty
              ? UserAvatar(userID: id, placeholderName: userID, size: 30)
              : BoringAvatar(name: name, type: BoringAvatarType.beam, shape: const CircleBorder()),
        ),
      ),
    );
  }
}

/// Плашка по центру: дата или сервисное сообщение.
/// Кружок выделения слева от сообщения: пустой с белой обводкой (виден на
/// обоях) или залитый с галочкой.
class _SelectCheck extends StatelessWidget {
  final bool selected;
  final Color color;
  final Color checkColor;

  const _SelectCheck({required this.selected, required this.color, required this.checkColor});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? color : const Color(0x33000000),
        border: Border.all(color: const Color(0xFFFFFFFF), width: 1.5),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 3)],
      ),
      child: selected ? FaIcon(FontAwesomeIcons.check, size: 11, color: checkColor) : null,
    );
  }
}

/// «Непрочитанные сообщения» — полоса во всю ширину над первым непрочитанным.
class _UnreadDivider extends StatelessWidget {
  final MessageBubbleStyle style;

  const _UnreadDivider({super.key, required this.style});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(vertical: 4),
      color: style.pill,
      alignment: Alignment.center,
      child: Text(
        context.t.screenChat.unreadMessages,
        style: style.textStyle.copyWith(fontSize: 13, fontWeight: FontWeight.w600, color: style.pillText),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final MessageBubbleStyle style;
  final VoidCallback? onTap;

  /// Кнопки под текстом (запрос снять защиту: «Отклонить» / «Разрешить»).
  final List<(String, VoidCallback)> actions;

  const _Pill({super.key, required this.text, required this.style, this.onTap, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final label = style.textStyle.copyWith(fontSize: 13, fontWeight: FontWeight.w500, color: style.pillText);
    final pill = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(color: style.pill, borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            child: actions.isEmpty
                ? Text(text, textAlign: TextAlign.center, style: label)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(text, textAlign: TextAlign.center, style: label),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final (title, onPressed) in actions)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: onPressed,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                child: Text(title, style: label.copyWith(fontWeight: FontWeight.w700)),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
    if (onTap == null) return pill;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: pill);
  }
}

/// Плашка даты / сервисного сообщения — та же, что между сообщениями ленты,
/// для переписки вне чата (карточка обращения).
class ChatPill extends StatelessWidget {
  const ChatPill({super.key, required this.text, required this.style});

  final String text;
  final MessageBubbleStyle style;

  @override
  Widget build(BuildContext context) => _Pill(text: text, style: style);
}

/// Сервисное «Вы закрепили «…»» / «Анна закрепил(а) «…»» для [service];
/// [pinned] — закреплённое (текст — как сейчас, после правок); нет его —
/// «закрепил(а) сообщение».
String pinnedServiceText(Translations t, models.Message service, models.Message? pinned) {
  final tc = t.screenChat;
  var snippet = '';
  if (pinned != null) {
    snippet = pinned.text.isNotEmpty
        ? pinned.text
        : pinned.kind == models.MessageKind.file
        ? pinned.fileName
        : messageKindLabel(t, pinned.kind);
    snippet = snippet.replaceAll('\n', ' ');
    if (snippet.length > 30) snippet = '${snippet.substring(0, 30).trimRight()}…';
  }
  if (service.outgoing) return snippet.isEmpty ? tc.pinnedServiceYouMessage : tc.pinnedServiceYou(text: snippet);
  return snippet.isEmpty ? tc.pinnedServiceMessage(name: service.senderName) : tc.pinnedService(name: service.senderName, text: snippet);
}

/// Служебное о защите содержимого: [change] — защита после («запретил /
/// разрешил»; `null` — это запрос «просит разрешить»), [prev] — до; ответ на
/// запрос ([refusal]) без изменения — «отклонил запрос».
String chatNoForwardsServiceText(
  Translations t, {
  required bool? change,
  required bool prev,
  required bool refusal,
  required bool outgoing,
  required String name,
}) {
  final tc = t.chatNoForwards;
  if (change == null) return outgoing ? tc.requestYou : tc.request(name: name);
  if (refusal && change == prev) return outgoing ? tc.serviceYouRefused : tc.serviceRefused(name: name);
  if (change) return outgoing ? tc.serviceYouOn : tc.serviceOn(name: name);
  return outgoing ? tc.serviceYouOff : tc.serviceOff(name: name);
}

/// Запрос снять защиту [request] ещё ждёт ответа: не мой, не старше суток и
/// в ленте нет ответа на него.
bool noForwardsRequestPending(models.Message request, List<models.Message> messages) =>
    !request.outgoing &&
    DateTime.now().difference(request.date) < const Duration(days: 1) &&
    !messages.any((m) => m.noForwardsRequestID == request.id);

/// Сутки — шаг таймера автоудаления (как в Telegram: кратно суткам).
const chatTTLDay = 24 * 60 * 60;

/// Срок автоудаления словами: «1 день» / «2 недели» / «3 месяца» (месяц —
/// 31 день) / «1 год»; 0 — «Выключено».
String chatTTLLabel(Translations t, int period) {
  final tc = t.chatTtl;
  if (period <= 0) return tc.off;
  final days = period ~/ chatTTLDay;
  if (days % 365 == 0) return tc.years(n: days ~/ 365);
  if (days % 31 == 0) return tc.months(n: days ~/ 31);
  if (days % 7 == 0) return tc.weeks(n: days ~/ 7);
  return tc.days(n: days);
}

/// Служебное «Вы включили автоудаление сообщений: 1 неделя» / «Анна
/// выключила автоудаление сообщений»; [name] — кто изменил (не я).
String chatTTLServiceText(Translations t, {required int period, required bool outgoing, required String name}) {
  final tc = t.chatTtl;
  if (outgoing) return period > 0 ? tc.serviceYou(period: chatTTLLabel(t, period)) : tc.serviceYouOff;
  return period > 0 ? tc.service(name: name, period: chatTTLLabel(t, period)) : tc.serviceOff(name: name);
}

/// Маленькое превью фото/видео сообщения [message] (плашка закреплённого);
/// `null` — не медиа. Под спойлером — размыто.
Widget? messageMediaThumb(models.Message message, {double size = 36}) {
  final item = message.media.firstOrNull;
  final kind = item?.kind ?? message.kind;
  if (kind != models.MessageKind.photo && kind != models.MessageKind.video) return null;
  final video = kind == models.MessageKind.video;
  final cache = (size * 3).round();
  final photoPath = (item?.localPath ?? '').isNotEmpty ? item!.localPath : message.localPath;
  Widget child = video && (item?.thumbPath ?? '').isNotEmpty
      ? ChatMediaImage(path: item!.thumbPath, thumbhash: item.thumbhash, cacheWidth: cache)
      : !video && photoPath.isNotEmpty
      ? ChatMediaImage(path: photoPath, thumbhash: item?.thumbhash ?? '', cacheWidth: cache)
      : chatMediaPlaceholder('${message.id}-0', video: video, iconSize: size * 0.4, thumbhash: item?.thumbhash ?? '');
  if (item?.spoiler ?? false) {
    child = ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6), child: child);
  }
  return ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: SizedBox(width: size, height: size, child: child),
  );
}

/// Пузырь сообщения: имя автора (группа), цитата ответа, медиа/файл/голосовое,
/// текст с разметкой и время с галочками в правом нижнем углу.
class MessageBubble extends StatelessWidget {
  final models.Message message;
  final MessageBubbleStyle style;

  /// Последнее в группе подряд идущих — острый угол у края.
  final bool tail;
  final bool showSender;

  /// Подпись справа от имени отправителя (группа): звание / «владелец» /
  /// «админ», см. `senderBadge`; пусто — нет.
  final String senderBadge;

  /// Колонка аватара слева (входящие в группе); `null` — без неё.
  final Widget? avatar;
  final VoidCallback onLongPress;

  /// Тап по фото/видео ([index] — элемент альбома).
  final ValueChanged<int>? onMediaTap;

  /// Поиск по чату: подсвечиваемая строка; [focused] — текущее найденное.
  final String highlight;
  final bool focused;

  /// Подсвеченный фрагмент текста (переход по цитате ответа).
  final (int, int)? mark;

  /// Крестик на прогрессе загрузки вложений.
  final VoidCallback? onCancelUpload;

  /// Десктоп: «Показать в Finder» под скачанным файлом.
  final VoidCallback? onFileReveal;

  /// Тап по реакции под сообщением (поставить/снять свою).
  final ValueChanged<String>? onReaction;

  /// Долгое нажатие на реакцию — «кто поставил».
  final ValueChanged<String>? onReactionLongPress;

  /// Двойной тап по пузырю — быстрая реакция.
  final VoidCallback? onDoubleTap;

  /// Тап по цитате ответа.
  final VoidCallback? onReplyTap;

  /// Тап по «Переслано от …».
  final VoidCallback? onForwardTap;

  /// Обёртка пузыря контекстным меню (iOS — `CupertinoContextMenu`): [bubble] —
  /// пузырь в ленте, [preview] — он же для превью меню, без жестов, с заданной
  /// предельной шириной. С обёрткой [onLongPress] не используется.
  final Widget Function(Widget bubble, MessageBubblePreview preview)? menuWrapper;

  /// Пост канала с комментариями: строка «N комментариев» внизу пузыря.
  final VoidCallback? onCommentsTap;

  /// Комментарии к посту закрыты: замок, без комментариев — «Комментарии
  /// закрыты» (ветку всё равно можно открыть и почитать).
  final bool commentsClosed;

  /// Опрос: проголосовать за варианты (индексы); `null` — голосовать нельзя.
  final ValueChanged<List<int>>? onPollVote;

  /// Открытый опрос: «N голосов» — кто за что.
  final VoidCallback? onPollVoters;

  /// Тап по звонку ([models.MessageKind.call]) — перезвонить.
  final VoidCallback? onCallTap;

  /// Десктоп: диапазон выделения в координатах исходного текста сообщения.
  final ValueChanged<(int, int)?>? onTextSelection;

  /// Кнопки внизу пузыря (уведомление «Iperon»: «Устройства» / «Это не я»).
  final List<(String, VoidCallback)> actions;

  const MessageBubble({
    super.key,
    required this.message,
    required this.style,
    required this.tail,
    required this.showSender,
    required this.onLongPress,
    this.senderBadge = '',
    this.onMediaTap,
    this.avatar,
    this.highlight = '',
    this.focused = false,
    this.mark,
    this.onCancelUpload,
    this.onFileReveal,
    this.onReaction,
    this.onReactionLongPress,
    this.onDoubleTap,
    this.onReplyTap,
    this.onForwardTap,
    this.menuWrapper,
    this.onCommentsTap,
    this.commentsClosed = false,
    this.onPollVote,
    this.onPollVoters,
    this.onCallTap,
    this.onTextSelection,
    this.actions = const [],
  });

  static const _radius = Radius.circular(18);
  static const _tailRadius = Radius.circular(5);

  /// Поверх фото/альбома, пока грузится: кольцо прогресса с крестиком по
  /// центру и «1,2 из 3,4 МБ» в углу (как в Telegram).
  Widget _uploadOverlay(BuildContext context, models.Message m, Widget media) {
    if (!m.isUploading) return media;
    return Stack(
      children: [
        media,
        Positioned.fill(
          child: Center(
            child: UploadProgressRing(
              progress: m.uploadProgress,
              size: 48,
              color: const Color(0xFFFFFFFF),
              background: const Color(0x80000000),
              onCancel: onCancelUpload,
            ),
          ),
        ),
        Positioned(
          left: 8,
          top: 8,
          child: DecoratedBox(
            decoration: BoxDecoration(color: const Color(0x80000000), borderRadius: BorderRadius.circular(10)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              child: Text(uploadProgressText(context, m), style: style.textStyle.copyWith(fontSize: 12, color: const Color(0xFFFFFFFF))),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final m = message;
    final out = m.outgoing;
    final colors = out ? style.outgoingText : style.incomingText;
    // Значок в кружке цвета ссылки (файл, голосовое). У исходящих на iOS ссылка
    // белая — белый значок пропал бы, поэтому он цвета пузыря.
    final iconColor = out ? style.outgoing : style.incomingOnLink;
    final time = DateFormat.Hm().format(m.date.toLocal());
    final metaText = '${m.edited ? '${t.screenChat.edited} ' : ''}$time';
    // Видео-сообщение (план 32): время и статус — внутри формы. Без текста,
    // ответа, пересылки и имени — само по себе, без пузыря вокруг; реакции
    // не заворачивают фигуру в пузырь — идут строкой под ней (0.0.723:
    // подложка вокруг всей фигуры выглядела выделенной областью).
    final videoMessage = m.kind == models.MessageKind.videoMessage;
    final bare =
        videoMessage &&
        m.text.isEmpty &&
        m.reply == null &&
        m.forward == null &&
        onCommentsTap == null &&
        actions.isEmpty &&
        !(showSender && m.senderName.isNotEmpty);

    // Крупные эмодзи (1–3 без текста, вложений, ответа, пересылки) — без
    // пузыря, время — в плашке, как у дат.
    final bigEmoji =
        m.kind == models.MessageKind.text &&
            !m.isAlbum &&
            m.entities.isEmpty &&
            m.linkPreview == null &&
            m.reply == null &&
            m.forward == null &&
            onCommentsTap == null &&
            !(showSender && m.senderName.isNotEmpty)
        ? bigEmojiCount(m.text)
        : 0;
    final metaColor = bigEmoji > 0 ? style.pillText : (out ? style.outgoingMeta : style.incomingMeta);
    final metaStyle = style.textStyle.copyWith(fontSize: 12, color: metaColor);

    final views = m.views > 0 ? compactCount(m.views) : '';
    final metaRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Подпись автора поста канала.
        if (m.authorSignature.isNotEmpty) ...[Text(m.authorSignature, style: metaStyle), const SizedBox(width: 6)],
        // Просмотры поста канала — глазок и счётчик.
        if (views.isNotEmpty) ...[
          FaIcon(FontAwesomeIcons.eye, size: 10, color: metaColor),
          const SizedBox(width: 3),
          Text(views, style: metaStyle),
          const SizedBox(width: 6),
        ],
        if (m.pinned) ...[PinIcon(onlyMe: m.pinnedOnlyMe, size: 12, color: metaColor), const SizedBox(width: 2)],
        // Самоуничтожение (секретный чат) — остаток времени.
        if (m.selfDestructTtl > 0) ...[
          SelfDestructBadge(ttl: m.selfDestructTtl, expiresAt: m.selfDestructAt, style: metaStyle, color: metaColor),
          const SizedBox(width: 4),
        ],
        Text(metaText, style: metaStyle),
        if (out && m.kind != models.MessageKind.call) ...[
          const SizedBox(width: 3),
          FaIcon(
            switch (m.status) {
              models.MessageStatus.pending => FontAwesomeIcons.clock,
              models.MessageStatus.sent => FontAwesomeIcons.check,
              models.MessageStatus.read => FontAwesomeIcons.checkDouble,
              models.MessageStatus.failed => FontAwesomeIcons.circleExclamation,
            },
            size: 11,
            color: m.status == models.MessageStatus.failed ? failedStatusColor : metaColor,
          ),
        ],
      ],
    );
    final Widget meta = bigEmoji > 0
        ? DecoratedBox(
            decoration: BoxDecoration(color: style.pill, borderRadius: BorderRadius.circular(10)),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), child: metaRow),
          )
        : metaRow;
    // Невидимый хвост под время: nbsp, чтобы не переносился отдельно.
    final trailing =
        '  ${m.authorSignature.isNotEmpty ? '${m.authorSignature.replaceAll(' ', '\u00a0')}\u00a0\u00a0' : ''}${views.isNotEmpty ? '\u00a0\u00a0\u00a0\u00a0$views\u00a0\u00a0' : ''}${m.pinned ? '\u00a0\u00a0\u00a0' : ''}${m.selfDestructTtl > 0 ? SelfDestructBadge.reserve(m.selfDestructTtl) : ''}$metaText${out && m.kind != models.MessageKind.call ? '     ' : ''}';

    // Пока вложения грузятся — тап по медиа не открывает просмотр.
    final mediaTap = m.isUploading ? null : onMediaTap;
    Widget? mediaFor(bool forMenu) => switch (m.kind) {
      _ when m.isAlbum => _uploadOverlay(context, m, _AlbumGrid(message: m, onTap: mediaTap)),
      models.MessageKind.photo || models.MessageKind.video => _uploadOverlay(context, m, _MediaPreview(message: m, onTap: mediaTap)),
      models.MessageKind.videoMessage => _uploadOverlay(context, m, _VideoMessageRow(message: m, style: style, preview: forMenu)),
      models.MessageKind.file => _FileRow(
        message: m,
        colors: colors,
        iconColor: iconColor,
        metaStyle: metaStyle,
        onCancelUpload: onCancelUpload,
        onTap: mediaTap == null ? null : () => mediaTap(0),
        onReveal: onFileReveal,
      ),
      models.MessageKind.voice => _VoiceRow(message: m, colors: colors, iconColor: iconColor, metaStyle: metaStyle),
      models.MessageKind.poll when m.poll != null => _PollView(
        poll: m.poll!,
        colors: colors,
        onAccent: iconColor,
        metaStyle: metaStyle,
        textStyle: style.textStyle.copyWith(color: colors.text),
        onVote: onPollVote,
        onVoters: onPollVoters,
      ),
      models.MessageKind.call when m.phoneCall != null => _CallRow(
        message: m,
        call: m.phoneCall!,
        colors: colors,
        iconColor: iconColor,
        metaStyle: metaStyle,
        textStyle: style.textStyle.copyWith(color: colors.text),
        onTap: onCallTap,
      ),
      models.MessageKind.text || models.MessageKind.poll || models.MessageKind.call => null,
    };
    // Подпись и имя у фото — с отступами пузыря (само фото почти до краёв).
    final visual =
        m.kind == models.MessageKind.photo || m.kind == models.MessageKind.video || m.kind == models.MessageKind.videoMessage || m.isAlbum;
    final captionInset = visual ? 7.0 : 0.0;
    // [selectableText] (десктоп и превью меню) — текст живой, остальное без
    // жестов, кроме медиа: в ленте оно должно открываться (см. ниже).
    List<Widget> buildContent(Widget Function(Widget text)? selectableText, {bool forMenu = false}) {
      final content = <Widget>[];
      Widget? textBlock;
      if (showSender && m.senderName.isNotEmpty) {
        final name = Text(
          m.senderName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style.textStyle.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: senderColor(m.senderName)),
        );
        content.add(
          Padding(
            padding: EdgeInsets.fromLTRB(captionInset, captionInset / 2, captionInset, 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(child: name),
                if (m.senderUserID.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  EmojiStatusForUser(
                    userID: m.senderUserID,
                    style: style.textStyle.copyWith(fontSize: 12, color: style.incomingMeta),
                  ),
                ],
                if (senderBadge.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(senderBadge, maxLines: 1, style: style.textStyle.copyWith(fontSize: 12, color: style.incomingMeta)),
                ],
              ],
            ),
          ),
        );
      }
      if (m.forward case final forward?) {
        // «Переслано от Анна» — имя жирным, как в Telegram; пост канала —
        // «Переслано из Канал (подпись)».
        final name = forward.self ? t.screenChat.you : forward.title;
        final label = forward.fromChannel ? t.screenChat.forwardedFromChannel(name: '\u0000') : t.screenChat.forwardedFrom(name: '\u0000');
        final split = label.indexOf('\u0000');
        final linkStyle = style.textStyle.copyWith(fontSize: 13.5, height: 1.2, color: colors.link);
        // Своё — тап ничего не открывает.
        final onTap = forward.self ? null : onForwardTap;
        content.add(
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(captionInset, captionInset / 2, captionInset, 4),
              child: Text.rich(
                TextSpan(
                  style: linkStyle,
                  children: [
                    TextSpan(text: label.substring(0, split)),
                    TextSpan(
                      text: name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    TextSpan(text: label.substring(split + 1)),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        );
      }
      if (m.reply case final reply?) {
        content.add(_ReplyQuote(reply: reply, colors: colors, style: style, onTap: onReplyTap));
      }
      final media = mediaFor(forMenu);
      if (media != null) content.add(media);

      // С реакциями время уезжает в их строку (справа), как в Telegram; с
      // превью ссылки — под карточку.
      final hasReactions = m.reactions.isNotEmpty;
      final preview = m.linkPreview;
      final metaInText = !hasReactions && preview == null && bigEmoji == 0 && !videoMessage;
      // У опроса текст (= вопрос) рисует сам опрос.
      final showText = m.text.isNotEmpty && m.kind != models.MessageKind.poll;
      if (showText && bigEmoji > 0) {
        final emojiStyle = style.textStyle.copyWith(fontSize: bigEmojiFontSize(bigEmoji), height: 1.15);
        // В ленте — анимацией (Noto), в превью меню — обычным текстом.
        content.add(
          textBlock = selectableText == null
              ? AnimatedBigEmoji(text: m.text, style: emojiStyle)
              : selectableText(Text(m.text, style: emojiStyle)),
        );
      } else if (showText) {
        final text = MessageText(
          text: m.text,
          entities: m.entities,
          style: style.textStyle,
          colors: colors,
          trailing: metaInText ? trailing : '',
          trailingStyle: metaStyle,
          highlight: highlight,
          highlightColor: focused ? const Color(0xCCFF9500) : const Color(0x66FFCC00),
          mark: mark,
          markColor: colors.link.withValues(alpha: 0.3),
          spoilerKey: SpoilerReveals.key(m.chatID, m.id, 'text'),
        );
        content.add(
          textBlock = Padding(
            padding: EdgeInsets.fromLTRB(captionInset, media != null ? 6 : 0, captionInset, 0),
            child: Stack(
              children: [
                selectableText == null ? text : selectableText(text),
                if (metaInText) Positioned(right: 0, bottom: 0, child: IgnorePointer(child: meta)),
              ],
            ),
          ),
        );
      }
      if (preview != null) {
        content.add(
          Padding(
            padding: EdgeInsets.fromLTRB(captionInset, 6, captionInset, 0),
            child: _LinkPreviewCard(preview: preview, colors: colors, textStyle: style.textStyle),
          ),
        );
      }
      if (hasReactions) {
        // У видео-сообщения пузыря нет: чипы — строкой под самой фигурой, по
        // её ширине (время уже внутри формы). У остальных — строка внутри
        // пузыря: реакции слева, время прижато к правому краю.
        final row = Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final r in m.reactions)
                    _ReactionChip(
                      messageID: m.id,
                      reaction: r,
                      colors: colors,
                      chosenText: iconColor,
                      textStyle: metaStyle,
                      onTap: onReaction == null
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              onReaction!(r.emoji);
                            },
                      onLongPress: onReactionLongPress == null
                          ? null
                          : () {
                              HapticFeedback.mediumImpact();
                              onReactionLongPress!(r.emoji);
                            },
                    ),
                ],
              ),
            ),
            // У видео-сообщения время внутри формы.
            if (!videoMessage) ...[const SizedBox(width: 8), meta],
          ],
        );
        content.add(
          videoMessage
              ? SizedBox(
                  width: _VideoMessageRow.side,
                  child: Padding(padding: const EdgeInsets.only(top: 4), child: row),
                )
              : Padding(padding: EdgeInsets.fromLTRB(captionInset, 6, captionInset, 0), child: row),
        );
      } else if ((!showText || preview != null || bigEmoji > 0) && !videoMessage) {
        content.add(
          Align(
            alignment: Alignment.centerRight,
            child: Padding(padding: EdgeInsets.fromLTRB(0, 4, captionInset, 0), child: meta),
          ),
        );
      }

      if (onCommentsTap case final onTap?) {
        content.add(
          _CommentsBar(
            message: m,
            colors: colors,
            metaColor: metaColor,
            background: out ? style.outgoing : style.incoming,
            textStyle: style.textStyle,
            inset: captionInset,
            closed: commentsClosed,
            onTap: onTap,
          ),
        );
      }
      if (actions.isNotEmpty) {
        content.add(
          _ActionsBar(actions: actions, color: colors.link, separator: metaColor, textStyle: style.textStyle, inset: captionInset),
        );
      }
      if (selectableText == null) return content;
      // Медиа в ленте остаётся тапабельным: иначе у сообщения с текстом
      // (фото с подписью, файл с подписью) на десктопе просмотр/файл вообще
      // не открыть. В превью меню (iOS) пузырь — копия без жестов, как раньше.
      return [for (final w in content) identical(w, textBlock) ? w : (identical(w, media) && !forMenu ? w : IgnorePointer(child: w))];
    }

    // [maxWidth] — предел ширины: в ленте 80% строки, в превью меню — ширина
    // пузыря в ленте (чтобы текст перенёсся так же). [selectableText] — живой
    // текст на десктопе и в превью меню; в превью у пузыря своих жестов нет.
    Widget body(double maxWidth, {bool preview = false, Widget Function(Widget text)? selectableText}) => ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: MessageDoubleTap(
        messageID: m.id,
        onDoubleTap: preview ? null : onDoubleTap,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          // Обрабатываем нажатие до жестов SelectionArea: иначе правый клик по
          // тексту перехватывает его системное меню, а не меню сообщения.
          onPointerDown: AppPlatform.isDesktop && menuWrapper == null && !preview
              ? (event) {
                  if (event.kind != PointerDeviceKind.mouse || event.buttons != kSecondaryMouseButton) return;
                  DesktopPointer.last = event.position;
                  onLongPress();
                }
              : null,
          child: GestureDetector(
            // С обёрткой (iOS-меню) long-press ловит `CupertinoContextMenu`.
            onLongPress: menuWrapper == null && !preview ? onLongPress : null,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: bigEmoji > 0 || bare ? null : (out ? style.outgoing : style.incoming),
                borderRadius: BorderRadius.only(
                  topLeft: _radius,
                  topRight: _radius,
                  bottomLeft: !out && tail ? _tailRadius : _radius,
                  bottomRight: out && tail ? _tailRadius : _radius,
                ),
              ),
              child: Padding(
                padding: bare
                    ? EdgeInsets.zero
                    : bigEmoji > 0
                    ? const EdgeInsets.fromLTRB(2, 0, 2, 2)
                    : EdgeInsets.fromLTRB(visual ? 4 : 11, visual ? 4 : 7, visual ? 4 : 11, 7),
                child: IntrinsicWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: buildContent(selectableText, forMenu: preview),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final inList = LayoutBuilder(
      builder: (context, constraints) {
        final selectable =
            AppPlatform.isDesktop && m.text.isNotEmpty && m.kind != models.MessageKind.poll && !ChatContentProtection.of(context)
            ? (text) => _DesktopMessageSelection(onChanged: onTextSelection, child: text)
            : null;
        return body(math.min(constraints.maxWidth * 0.8, 520), selectableText: selectable);
      },
    );
    final bubble = menuWrapper == null
        ? inList
        : menuWrapper!(
            inList,
            (maxWidth, {selectableText}) => selectableText == null
                ? IgnorePointer(child: body(maxWidth, preview: true))
                : body(maxWidth, preview: true, selectableText: selectableText),
          );

    return Padding(
      padding: EdgeInsets.only(left: avatar == null ? 10 : 6, right: 10),
      child: Row(
        mainAxisAlignment: out ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ?avatar,
          Flexible(child: bubble),
        ],
      ),
    );
  }
}

class _DesktopMessageSelection extends StatefulWidget {
  final ValueChanged<(int, int)?>? onChanged;
  final Widget child;

  const _DesktopMessageSelection({required this.onChanged, required this.child});

  @override
  State<_DesktopMessageSelection> createState() => _DesktopMessageSelectionState();
}

class _DesktopMessageSelectionState extends State<_DesktopMessageSelection> {
  final _selection = SelectionListenerNotifier();

  @override
  void initState() {
    super.initState();
    _selection.addListener(_changed);
  }

  void _changed() {
    if (!_selection.registered) return;
    final range = _selection.selection.range;
    widget.onChanged?.call(range == null ? null : (range.startOffset, range.endOffset));
  }

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      gestures: {
        _SecondaryMenuGestureRecognizer: GestureRecognizerFactoryWithHandlers<_SecondaryMenuGestureRecognizer>(
          _SecondaryMenuGestureRecognizer.new,
          (recognizer) => recognizer.onSecondaryTapDown = (_) {},
        ),
      },
      child: mi.SelectionArea(
        child: SelectionListener(selectionNotifier: _selection, child: widget.child),
      ),
    );
  }
}

class _SecondaryMenuGestureRecognizer extends TapGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    // Меню сообщения открывает внешний Listener. Забираем правый клик у
    // SelectableRegion сразу, чтобы он не заменял выделение словом под курсором.
    if (event.buttons == kSecondaryMouseButton) resolve(GestureDisposition.accepted);
  }
}

/// Превью ссылки под текстом: полоска слева, сайт, заголовок, описание; тап —
/// открыть ссылку.
class _LinkPreviewCard extends StatelessWidget {
  final models.MessageLinkPreview preview;
  final MessageTextColors colors;
  final TextStyle textStyle;

  const _LinkPreviewCard({required this.preview, required this.colors, required this.textStyle});

  @override
  Widget build(BuildContext context) {
    final accent = colors.link;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        final uri = Uri.tryParse(preview.url);
        if (uri == null) return;
        final handler = MessageText.linkHandler;
        if (handler != null && await handler(context, uri)) return;
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border(left: BorderSide(color: accent, width: 3)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (preview.siteName.isNotEmpty)
                Text(
                  preview.siteName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: accent),
                ),
              if (preview.title.isNotEmpty && preview.title != preview.siteName)
                Text(
                  preview.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text),
                ),
              if (preview.description.isNotEmpty)
                Text(
                  preview.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle.copyWith(fontSize: 14, height: 1.25, color: colors.text),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReplyQuote extends StatelessWidget {
  final models.MessageReply reply;
  final MessageTextColors colors;
  final MessageBubbleStyle style;

  final VoidCallback? onTap;

  const _ReplyQuote({required this.reply, required this.colors, required this.style, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final quoted = reply.quote;
    final text = quoted?.text ?? (reply.text.isNotEmpty ? reply.text : messageKindLabel(t, reply.kind));
    final name = Text(
      reply.senderName.isEmpty ? t.screenChat.you : reply.senderName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style.textStyle.copyWith(fontSize: 13, fontWeight: FontWeight.w600, color: colors.link),
    );
    final quote = Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      decoration: BoxDecoration(
        color: colors.link.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border(left: BorderSide(color: colors.link, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Цитата фрагмента — значок «❝» справа и до 4 строк (как в Telegram).
          if (quoted == null)
            name
          else
            Row(
              children: [
                Expanded(child: name),
                const SizedBox(width: 6),
                FaIcon(FontAwesomeIcons.quoteRight, size: 10, color: colors.link),
              ],
            ),
          if (quoted == null)
            Text(
              text.replaceAll('\n', ' '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style.textStyle.copyWith(fontSize: 13, color: colors.text),
            )
          else
            // С разметкой исходного (спойлер остаётся скрытым); тап по цитате
            // — переход к исходному, поэтому ссылки и спойлер не нажимаются.
            IgnorePointer(
              child: MessageText(
                text: quoted.text,
                entities: quoted.entities,
                style: style.textStyle.copyWith(fontSize: 13),
                colors: colors,
                maxLines: 4,
              ),
            ),
        ],
      ),
    );
    if (onTap == null) return quote;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: quote);
  }
}

/// «Фото» / «Файл» … — для цитат и превью без текста.
String messageKindLabel(Translations t, models.MessageKind kind) => switch (kind) {
  models.MessageKind.photo => t.screenChat.photo,
  models.MessageKind.video => t.screenChat.video,
  models.MessageKind.videoMessage => t.screenChat.videoMessage,
  models.MessageKind.file => t.screenChat.file,
  models.MessageKind.voice => t.screenChat.voice,
  models.MessageKind.poll => t.screenChat.poll,
  models.MessageKind.call => t.screenChat.callOutgoing,
  models.MessageKind.text => '',
};

/// Подпись звонка по направлению: у звонящего неотвеченный — «Отменённый»
/// («Абонент был занят»), у вызываемого — «Пропущенный».
String callLabel(Translations t, {required bool outgoing, required models.MessageCall call}) {
  final s = t.screenChat;
  final video = call.video;
  return switch (call.outcome) {
    models.CallOutcome.ended => outgoing ? (video ? s.videoCallOutgoing : s.callOutgoing) : (video ? s.videoCallIncoming : s.callIncoming),
    models.CallOutcome.missed => outgoing ? (video ? s.videoCallCancelled : s.callCancelled) : (video ? s.videoCallMissed : s.callMissed),
    models.CallOutcome.busy => outgoing ? s.callBusy : (video ? s.videoCallMissed : s.callMissed),
    models.CallOutcome.declined => video ? s.videoCallDeclined : s.callDeclined,
  };
}

/// Длительность разговора: «2:15», «1:02:15».
String callDurationText(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = (seconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}

/// Подпись звонка с длительностью — для превью в списке чатов и цитат.
String callPreview(Translations t, {required bool outgoing, required models.MessageCall call}) {
  final label = callLabel(t, outgoing: outgoing, call: call);
  return call.outcome == models.CallOutcome.ended && call.duration > 0 ? '$label (${callDurationText(call.duration)})' : label;
}

/// Фото/видео: выбранный файл или (в демо-истории) цветная заглушка.
/// Миниатюра в пузыре: Hero для перехода в полноэкранный просмотр + тап.
Widget _tappableMedia(models.Message message, int index, ValueChanged<int>? onTap, Widget child) {
  final hero = Hero(tag: chatMediaHeroTag(message, index), child: child);
  if (onTap == null) return hero;
  return GestureDetector(onTap: () => onTap(index), child: hero);
}

class _MediaPreview extends StatelessWidget {
  final models.Message message;
  final ValueChanged<int>? onTap;

  const _MediaPreview({required this.message, this.onTap});

  static const _width = 260.0;

  @override
  Widget build(BuildContext context) {
    // Видео-сообщение — тоже видео (файл и обложка у него как у видео).
    final video = message.kind == models.MessageKind.video || message.kind == models.MessageKind.videoMessage;
    final meta = message.media.firstOrNull;
    // Пропорции из метаданных — пузырь не «прыгает», пока грузится картинка.
    final aspect = meta?.aspectRatio;
    final height = aspect == null ? (video ? 190.0 : _width) : (_width / aspect).clamp(140.0, 340.0);
    final Widget image;
    if (video && (meta?.thumbPath ?? '').isNotEmpty) {
      image = SizedBox(width: _width, height: height, child: chatVideoThumb(meta!, cacheWidth: 780));
    } else if (message.localPath.isNotEmpty && !video) {
      image = SizedBox(
        width: _width,
        height: height,
        child: ChatMediaImage(path: message.localPath, thumbhash: meta?.thumbhash ?? '', cacheWidth: 780),
      );
    } else {
      image = SizedBox(
        width: _width,
        height: height,
        child: chatMediaPlaceholder('${message.id}-0', video: video, thumbhash: meta?.thumbhash ?? ''),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: _tappableMedia(
        message,
        0,
        onTap,
        MediaSpoiler(enabled: meta?.spoiler ?? false, revealKey: SpoilerReveals.key(message.chatID, message.id, 0), child: image),
      ),
    );
  }
}

/// Альбом: фото/видео сеткой как в Telegram — ряды по 1–3 плитки, у первого
/// ряда крупнее; углы скруглены только снаружи.
class _AlbumGrid extends StatelessWidget {
  final models.Message message;
  final ValueChanged<int>? onTap;

  const _AlbumGrid({required this.message, this.onTap});

  static const _width = 260.0;
  static const _gap = 2.0;

  /// Сколько плиток в каждом ряду.
  static List<int> _rows(int n) => switch (n) {
    2 => [2],
    3 => [1, 2],
    4 => [1, 3],
    5 => [2, 3],
    6 => [3, 3],
    7 => [1, 3, 3],
    8 => [2, 3, 3],
    9 => [3, 3, 3],
    _ => [2, 2, 3, 3],
  };

  static double _rowHeight(int count) => switch (count) {
    1 => 170,
    2 => 130,
    _ => 90,
  };

  @override
  Widget build(BuildContext context) {
    final items = message.media.take(models.Message.maxAlbum).toList();
    final rows = <Widget>[];
    var index = 0;
    for (final count in _rows(items.length)) {
      final height = _rowHeight(count);
      final tileWidth = (_width - _gap * (count - 1)) / count;
      rows.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: _gap),
              SizedBox(width: tileWidth, height: height, child: _tile(items[index + i], index + i)),
            ],
          ],
        ),
      );
      index += count;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: _width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < rows.length; i++) ...[if (i > 0) const SizedBox(height: _gap), rows[i]],
          ],
        ),
      ),
    );
  }

  Widget _tile(models.MessageMedia item, int index) {
    final video = item.kind == models.MessageKind.video;
    final Widget child = video && item.thumbPath.isNotEmpty
        ? chatVideoThumb(item, playSize: 34, cacheWidth: 520)
        : item.localPath.isEmpty || video
        ? chatMediaPlaceholder('${message.id}-$index', video: video, iconSize: 26, thumbhash: item.thumbhash)
        : ChatMediaImage(path: item.localPath, thumbhash: item.thumbhash, cacheWidth: 520);
    return _tappableMedia(
      message,
      index,
      onTap,
      MediaSpoiler(enabled: item.spoiler, revealKey: SpoilerReveals.key(message.chatID, message.id, index), child: child),
    );
  }
}

class _FileRow extends StatelessWidget {
  final models.Message message;
  final MessageTextColors colors;
  final Color iconColor;
  final TextStyle metaStyle;
  final VoidCallback? onCancelUpload;

  /// Тап — открыть файл (пока грузится — нет).
  final VoidCallback? onTap;

  /// Десктоп: ссылка «Показать в Finder», когда файл скачан.
  final VoidCallback? onReveal;

  const _FileRow({
    required this.message,
    required this.colors,
    required this.iconColor,
    required this.metaStyle,
    this.onCancelUpload,
    this.onTap,
    this.onReveal,
  });

  @override
  Widget build(BuildContext context) {
    final name = message.fileName.isNotEmpty ? message.fileName : context.t.screenChat.file;
    final dot = name.lastIndexOf('.');
    final ext = dot > 0 ? name.substring(dot + 1).toUpperCase() : '';
    // Размер: настоящий у отправленного файла, у демо-истории — псевдослучайный,
    // стабильный для сообщения.
    final size = message.fileSize > 0 ? message.fileSize : 200000 + (message.id.hashCode.abs() % 480) * 10000;
    final uploading = message.isUploading;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        uploading
            ? UploadProgressRing(
                progress: message.uploadProgress,
                size: 44,
                color: iconColor,
                background: colors.link,
                onCancel: onCancelUpload,
              )
            : Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: colors.link, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: FaIcon(FontAwesomeIcons.solidFile, size: 18, color: iconColor),
              ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: metaStyle.copyWith(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text),
              ),
              Text(
                uploading ? uploadProgressText(context, message) : '${formatBytes(context, size)}${ext.isEmpty ? '' : ' · $ext'}',
                style: metaStyle.copyWith(fontSize: 13),
              ),
              if (onReveal != null && !uploading && message.localPath.isNotEmpty)
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: onReveal,
                    child: Text(chatFileRevealLabel(context.t), style: metaStyle.copyWith(fontSize: 13, color: colors.link)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    return onTap == null || uploading ? row : GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: row);
  }
}

/// Звонок: кружок с трубкой / камерой, подпись и длительность; тап —
/// перезвонить (как в Telegram).
class _CallRow extends StatelessWidget {
  final models.Message message;
  final models.MessageCall call;
  final MessageTextColors colors;
  final Color iconColor;
  final TextStyle metaStyle;
  final TextStyle textStyle;
  final VoidCallback? onTap;

  const _CallRow({
    required this.message,
    required this.call,
    required this.colors,
    required this.iconColor,
    required this.metaStyle,
    required this.textStyle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final missed = !message.outgoing && call.unanswered;
    final ended = call.outcome == models.CallOutcome.ended;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: colors.link, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: FaIcon(call.video ? FontAwesomeIcons.video : FontAwesomeIcons.phone, size: 15, color: iconColor),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                callLabel(t, outgoing: message.outgoing, call: call),
                style: textStyle.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FaIcon(
                    message.outgoing ? FontAwesomeIcons.arrowUp : FontAwesomeIcons.arrowDown,
                    size: 10,
                    color: missed ? failedStatusColor : metaStyle.color,
                  ),
                  if (ended && call.duration > 0) ...[const SizedBox(width: 4), Text(callDurationText(call.duration), style: metaStyle)],
                ],
              ),
            ],
          ),
        ),
      ],
    );
    if (onTap == null) return row;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: row);
  }
}

class _VoiceRow extends StatelessWidget {
  final models.Message message;
  final MessageTextColors colors;
  final Color iconColor;
  final TextStyle metaStyle;

  const _VoiceRow({required this.message, required this.colors, required this.iconColor, required this.metaStyle});

  static const _barWidth = 2.5;
  static const _barGap = 1.5;
  static const _height = 22.0;

  /// Уровни 0..1: записанная волна или (демо-история без неё) псевдослучайная.
  List<double> _bars() {
    if (message.waveform.isNotEmpty) return [for (final v in message.waveform) 0.12 + 0.88 * (v.clamp(0, 31) / 31)];
    final random = math.Random(message.id.hashCode);
    return List.generate(28, (_) => 0.2 + random.nextDouble() * 0.8);
  }

  static String _time(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final bars = _bars();
    final width = bars.length * (_barWidth + _barGap);
    final player = VoicePlayer.instance;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final current = player.currentID == message.id;
        final playing = player.isPlaying(message.id);
        // Тап по ещё не скачанному: ждём файл — индикатор вместо кнопки.
        final loading = current && player.loading;
        final progress = player.progressOf(message.id);
        // Играет — сколько прошло, иначе — длина.
        final seconds = current && !loading ? player.position.inSeconds : message.duration;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: () async {
                // Не скачалось (нет сети) — как у остальных вложений.
                if (!await player.toggle(message) && context.mounted) {
                  showChatToast(context, context.t.screenChat.mediaNotReady);
                }
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: colors.link, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: loading
                    ? _VoiceLoading(color: iconColor)
                    : Padding(
                        // Треугольник «play» визуально по центру — чуть правее.
                        padding: EdgeInsets.only(left: playing ? 0 : 2),
                        child: FaIcon(playing ? FontAwesomeIcons.pause : FontAwesomeIcons.play, size: 15, color: iconColor),
                      ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Тап по волне текущего голосового — перемотка.
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: current && !loading ? (details) => player.seek(message.id, details.localPosition.dx / width) : null,
                  child: SizedBox(
                    width: width,
                    height: _height,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        for (final (i, h) in bars.indexed)
                          Container(
                            width: _barWidth,
                            height: _height * h,
                            margin: const EdgeInsets.symmetric(horizontal: _barGap / 2),
                            decoration: BoxDecoration(
                              color: (i + 0.5) / bars.length <= progress ? colors.link : colors.link.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_time(seconds), style: metaStyle),
                    // Бейдж скорости — только на текущем голосовом: тап меняет
                    // скорость этого воспроизведения; стартовая — из настройки
                    // (docs/plans/08-voice-playback-speed.md).
                    if (current) ...[const SizedBox(width: 6), VoiceRateBadge(rate: player.rate, color: colors.link, style: metaStyle)],
                    // Не прослушано (входящее — нами, исходящее — собеседником).
                    if (message.mediaUnread)
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(left: 4),
                        decoration: BoxDecoration(color: colors.link, shape: BoxShape.circle),
                      ),
                  ],
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// В кружке кнопки голосового, пока качается файл (тап раньше автозагрузки):
/// iOS — «вертушка» Cupertino, остальные — кольцо Material.
class _VoiceLoading extends StatelessWidget {
  final Color color;

  const _VoiceLoading({required this.color});

  @override
  Widget build(BuildContext context) => Platform.isIOS
      ? c.CupertinoActivityIndicator(radius: 9, color: color)
      : SizedBox.square(dimension: 18, child: mi.CircularProgressIndicator(strokeWidth: 2, color: color));
}

/// Видео-сообщение (план 32): квадрат [_VideoMessageRow.side] в форме записи.
/// Слои — ThumbHash → обложка → кадры ([VideoMessagePlayer]); время и статус —
/// внутри формы. Общий для обеих платформ, как [_VoiceRow]. Нажатие — звук,
/// повторное — пауза; беззвучно играет ближайшее к центру списка.
///
/// Копия для превью контекстного меню ([preview]): только обложка, без
/// регистрации в плеере.
class _VideoMessageRow extends StatefulWidget {
  final models.Message message;
  final MessageBubbleStyle style;
  final bool preview;

  const _VideoMessageRow({required this.message, required this.style, this.preview = false});

  /// Сторона пузыря. 0.0.722: 160, 0.0.723: 200 — оба раза мелко (устройства).
  static const side = 240.0;

  @override
  State<_VideoMessageRow> createState() => _VideoMessageRowState();
}

class _VideoMessageRowState extends State<_VideoMessageRow> implements VideoMessageAnchor {
  /// Плеер на момент постройки: экземпляр подменяют тесты.
  late final _player = VideoMessagePlayer.instance;
  ModalRoute<dynamic>? _route;
  ScrollableState? _scrollable;
  models.VideoMessageShape? _pathShape;
  late Path _path;

  static const _metaTextStyle = TextStyle(fontSize: 12, height: 1.2, color: Color(0xFFFFFFFF), fontWeight: FontWeight.w500);

  /// Качается файл (тап раньше автозагрузки): ожидание вместо «play».
  static const _loading = DecoratedBox(
    decoration: BoxDecoration(color: Color(0x80000000), shape: BoxShape.circle),
    child: SizedBox.square(
      dimension: 56,
      child: Center(child: _VoiceLoading(color: Color(0xFFFFFFFF))),
    ),
  );

  @override
  models.Message get message => widget.message;

  @override
  String? get localPath {
    final path = message.localPath;
    return path.isNotEmpty && File(path).existsSync() ? path : null;
  }

  @override
  void initState() {
    super.initState();
    if (!widget.preview) _player.register(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    _scrollable = Scrollable.maybeOf(context);
  }

  @override
  void dispose() {
    if (!widget.preview) _player.unregister(this);
    super.dispose();
  }

  /// Хотя бы половина пузыря на экране своего списка и чат не перекрыт другим
  /// экраном.
  @override
  double? viewportDistance() {
    if (_route != null && !_route!.isCurrent) return null;
    final box = context.findRenderObject();
    final viewport = _scrollable?.context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    if (viewport is! RenderBox || !viewport.attached || !viewport.hasSize) return null;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    final visible = viewport.localToGlobal(Offset.zero) & viewport.size;
    final overlap = rect.intersect(visible);
    if (overlap.isEmpty || overlap.width * overlap.height < rect.width * rect.height / 2) return null;
    return (rect.center - visible.center).distance;
  }

  /// Обложка: файл кадра (под ним — превью из ThumbHash, пока декодируется);
  /// файла нет (демо-история) — цветная заглушка.
  Widget _cover(models.Message m) {
    final meta = m.media.firstOrNull;
    final thumb = meta?.thumbPath ?? '';
    if (thumb.isNotEmpty) return ChatMediaImage(path: thumb, thumbhash: meta?.thumbhash ?? '', cacheWidth: 480);
    return chatMediaPlaceholder('${m.id}-video', video: false, iconSize: 0, thumbhash: meta?.thumbhash ?? '');
  }

  /// Время и статус — на тёмной плашке внутри формы. Плашка не шире половины
  /// стороны: у звезды в центре только столько и помещается, а крупный шрифт
  /// иначе высовывался бы из впадин — плашка сжимается целиком.
  static const _metaMaxWidth = _VideoMessageRow.side / 2;

  Widget _timePill(models.Message m) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: _metaMaxWidth),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: DecoratedBox(
        decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (m.edited) ...[Text(context.t.screenChat.edited, style: _metaTextStyle), const SizedBox(width: 3)],
              Text(DateFormat.Hm().format(m.date.toLocal()), style: _metaTextStyle),
              if (m.outgoing) ...[
                const SizedBox(width: 3),
                FaIcon(
                  switch (m.status) {
                    models.MessageStatus.pending => FontAwesomeIcons.clock,
                    models.MessageStatus.sent => FontAwesomeIcons.check,
                    models.MessageStatus.read => FontAwesomeIcons.checkDouble,
                    models.MessageStatus.failed => FontAwesomeIcons.circleExclamation,
                  },
                  size: 11,
                  color: m.status == models.MessageStatus.failed ? failedStatusColor : const Color(0xFFFFFFFF),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final m = message;
    final t = context.t;
    final shape = m.media.firstOrNull?.shape ?? models.VideoMessageShape.circle;
    if (_pathShape != shape) {
      _pathShape = shape;
      _path = shape.path(_VideoMessageRow.side);
    }
    return ListenableBuilder(
      listenable: _player,
      builder: (context, _) {
        final onScreen = !widget.preview;
        final current = onScreen && _player.isCurrent(m.id);
        // По центру: не играет или на паузе — «play» (нажатие включит), качается — ожидание.
        final Widget? badge = !current || _player.paused
            ? const ChatVideoPlayBadge(size: 56)
            : _player.loading
            ? _loading
            : null;
        final muted = current && !_player.paused && !_player.loading && !_player.sound;
        final frames = current && _player.ready ? _player.viewOf(m.id) : null;
        return Semantics(
          button: true,
          label: t.screenChat.videoMessage,
          child: GestureDetector(
            onTap: !onScreen
                ? null
                : () async {
                    // Не скачалось (нет сети) — как у остальных вложений.
                    if (!await _player.toggle(m) && context.mounted) showChatToast(context, t.screenChat.mediaNotReady);
                  },
            child: SizedBox.square(
              dimension: _VideoMessageRow.side,
              child: VideoMessageShapeClip(
                shape: shape,
                child: ColoredBox(
                  color: const Color(0x33000000),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _cover(m),
                      // Кадры: файл квадратный, «cover» — на случай иного.
                      if (frames != null) FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: frames),
                      if (badge != null) Center(child: badge),
                      // Играет без звука: значок «звук выключен» — нажатие включит.
                      if (muted)
                        Positioned.fill(
                          child: CustomSingleChildLayout(
                            delegate: _InsideCornerLayout(_path, right: false),
                            child: const DecoratedBox(
                              decoration: BoxDecoration(color: Color(0x99000000), shape: BoxShape.circle),
                              child: SizedBox.square(
                                dimension: 22,
                                child: Center(child: FaIcon(FontAwesomeIcons.volumeXmark, size: 11, color: Color(0xFFFFFFFF))),
                              ),
                            ),
                          ),
                        ),
                      Positioned.fill(
                        child: CustomSingleChildLayout(delegate: _InsideCornerLayout(_path), child: _timePill(m)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Ставит плашку у правого нижнего угла формы ([right]) или левого нижнего:
/// от угла к центру шагами по 4, пока она не поместится целиком (с отступом
/// 3) — кругу хватает угла, звезде нужно ближе к центру. Путь — из общего
/// реестра форм, о новой форме пузырь не знает.
class _InsideCornerLayout extends SingleChildLayoutDelegate {
  final Path path;
  final bool right;

  const _InsideCornerLayout(this.path, {this.right = true});

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => BoxConstraints.loose(constraints.biggest);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    bool inside(Offset at) {
      final rect = (at & childSize).inflate(3);
      final c = rect.center;
      // Углы, центр и середины сторон: звезда не выпуклая.
      return [
        rect.topLeft,
        rect.topRight,
        rect.bottomLeft,
        rect.bottomRight,
        c,
        Offset(c.dx, rect.top),
        Offset(c.dx, rect.bottom),
        Offset(rect.left, c.dy),
        Offset(rect.right, c.dy),
      ].every(path.contains);
    }

    for (var inset = 14.0; inset * 2 < size.shortestSide; inset += 4) {
      final at = Offset(right ? size.width - inset - childSize.width : inset, size.height - inset - childSize.height);
      if (inside(at)) return at;
    }
    // Не поместилась у края (крупный шрифт) — по центру.
    return Offset(((size.width - childSize.width) / 2).clamp(0, size.width), ((size.height - childSize.height) / 2).clamp(0, size.height));
  }

  @override
  bool shouldRelayout(_InsideCornerLayout oldDelegate) => oldDelegate.path != path || oldDelegate.right != right;
}

/// Размер файла по-человечески: «340 КБ», «3,4 МБ», «1,2 ГБ» (дробная часть —
/// с разделителем текущего языка).
String formatBytes(BuildContext context, int bytes) {
  final t = context.t.screenChat;
  final locale = Localizations.maybeLocaleOf(context)?.toLanguageTag();
  const kb = 1024;
  const mb = kb * 1024;
  const gb = mb * 1024;
  if (bytes < mb) return '${(bytes / kb).ceil()} ${t.kb}';
  final oneDecimal = NumberFormat('0.0', locale);
  if (bytes < gb) return '${oneDecimal.format(bytes / mb)} ${t.mb}';
  return '${oneDecimal.format(bytes / gb)} ${t.gb}';
}

/// «1,2 из 3,4 МБ» — сколько вложений уже загружено.
String uploadProgressText(BuildContext context, models.Message m) {
  final total = formatBytes(context, m.uploadTotal);
  // Единица — один раз, у общего размера (если она совпадает).
  final unit = total.split(' ').last;
  var done = formatBytes(context, m.uploadedBytes);
  if (done.endsWith(' $unit')) done = done.substring(0, done.length - unit.length - 1);
  return context.t.screenChat.uploadProgress(done: done, total: total);
}

/// Кольцо прогресса загрузки с крестиком отмены по центру.
class UploadProgressRing extends StatelessWidget {
  final double progress;
  final double size;
  final Color color;
  final Color background;
  final VoidCallback? onCancel;

  const UploadProgressRing({
    super.key,
    required this.progress,
    required this.size,
    required this.color,
    required this.background,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onCancel,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        alignment: Alignment.center,
        // Плавно между шагами прогресса (они приходят пачками по чанкам).
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: progress),
          duration: const Duration(milliseconds: 200),
          builder: (context, value, child) => CustomPaint(
            size: Size.square(size),
            painter: _RingPainter(progress: value, color: color),
            child: child,
          ),
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: FaIcon(FontAwesomeIcons.xmark, size: size * 0.36, color: color),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _RingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.5;
    final rect = (Offset.zero & size).deflate(stroke / 2 + 3);
    // Минимальная дуга — чтобы в самом начале было видно, что загрузка идёт.
    final sweep = math.max(0.04, progress) * 2 * math.pi;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Реакция под сообщением: эмодзи + число. Наша — залита цветом ссылки.
class _ReactionChip extends StatelessWidget {
  final String messageID;
  final models.MessageReaction reaction;
  final MessageTextColors colors;

  /// Цвет числа на нашей (залитой) реакции — контрастный к цвету ссылки.
  final Color chosenText;
  final TextStyle textStyle;
  final VoidCallback? onTap;

  const _ReactionChip({
    required this.messageID,
    required this.reaction,
    required this.colors,
    required this.chosenText,
    required this.textStyle,
    this.onTap,
    this.onLongPress,
  });

  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final chosen = reaction.chosen;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: chosen ? colors.link : colors.link.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Непрозрачный цвет: у полупрозрачного эмодзи «выцветает».
            ReactionEmoji(
              messageID: messageID,
              emoji: reaction.emoji,
              chosen: chosen,
              style: textStyle.copyWith(fontSize: 15, color: const Color(0xFF000000)),
            ),
            const SizedBox(width: 4),
            Text(
              '${reaction.count}',
              style: textStyle.copyWith(fontSize: 13, fontWeight: FontWeight.w600, color: chosen ? chosenText : colors.link),
            ),
          ],
        ),
      ),
    );
  }
}

/// Полоса реакций в меню сообщения (long-press): тап — поставить/снять. С
/// [onMore] — «+» у правого края (закреплён: полоса прокручивается, «+» всегда
/// виден) открывает лист любого эмодзи (план 14-reactions-any-emoji).
class ReactionPicker extends StatelessWidget {
  final List<String> emojis;

  /// Уже поставленные нами — подсвечены.
  final List<String> selected;
  final Color selectedBackground;
  final ValueChanged<String> onSelected;

  /// «+»: лист эмодзи. Нет — только полоса.
  final VoidCallback? onMore;

  /// Подпись «+» для скринридера.
  final String? moreLabel;

  const ReactionPicker({
    super.key,
    required this.emojis,
    this.selected = const [],
    required this.selectedBackground,
    required this.onSelected,
    this.onMore,
    this.moreLabel,
  });

  static double get _size => AppPlatform.isDesktop ? 34 : 44;

  @override
  Widget build(BuildContext context) {
    // SingleChildScrollView, а не ListView: в меню iOS полоса стоит внутри
    // IntrinsicHeight, а вьюпорт ListView интринсики не поддерживает.
    final strip = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Row(
        children: [
          for (final emoji in emojis)
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onSelected(emoji);
              },
              child: Container(
                // Десктоп: полоса в компактном меню у курсора.
                width: _size,
                height: _size,
                margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: selected.contains(emoji) ? selectedBackground : null, shape: BoxShape.circle),
                child: Text(emoji, style: TextStyle(fontSize: AppPlatform.isDesktop ? 22 : 28)),
              ),
            ),
        ],
      ),
    );
    final more = onMore;
    if (more == null) return strip;
    return Row(
      children: [
        Expanded(child: strip),
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 2, 8, 2),
          child: Semantics(
            button: true,
            label: moreLabel,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                more();
              },
              child: Container(
                width: _size,
                height: _size,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: selectedBackground, shape: BoxShape.circle),
                child: Icon(mi.Icons.add, size: AppPlatform.isDesktop ? 18 : 22),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Компактный счётчик как в Telegram: 950, 1,2K, 15K, 1,3M (разделитель —
/// по локали).
String compactCount(int n) {
  final separator = NumberFormat.decimalPattern().symbols.DECIMAL_SEP;
  String short(double value) {
    final text = value < 10 ? value.toStringAsFixed(1) : value.toStringAsFixed(0);
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text.replaceAll('.', separator);
  }

  if (n < 1000) return '$n';
  if (n < 1000000) return '${short(n / 1000)}K';
  return '${short(n / 1000000)}M';
}

/// Низ поста канала: аватары последних комментаторов (или значок), «N
/// комментариев» / «Прокомментировать» и стрелка; тап — ветка комментариев.
/// Кнопки внизу пузыря (уведомление «Iperon»): над ними черта, как у
/// [_CommentsBar]; рядом — поровну, разделены вертикальной чертой.
class _ActionsBar extends StatelessWidget {
  final List<(String, VoidCallback)> actions;
  final Color color;
  final Color separator;
  final TextStyle textStyle;
  final double inset;

  const _ActionsBar({required this.actions, required this.color, required this.separator, required this.textStyle, required this.inset});

  @override
  Widget build(BuildContext context) {
    final line = separator.withValues(alpha: 0.4);
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, 6, inset, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 0.5, color: line),
          IntrinsicHeight(
            child: Row(
              children: [
                for (final (i, (title, onTap)) in actions.indexed) ...[
                  if (i > 0) Container(width: 0.5, margin: const EdgeInsets.symmetric(vertical: 6), color: line),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onTap,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(6, 9, 6, 2),
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: textStyle.copyWith(fontSize: 14.5, fontWeight: FontWeight.w500, color: color),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentsBar extends StatelessWidget {
  final models.Message message;
  final MessageTextColors colors;
  final Color metaColor;
  final Color background;
  final TextStyle textStyle;
  final double inset;
  final bool closed;
  final VoidCallback onTap;

  const _CommentsBar({
    required this.message,
    required this.colors,
    required this.metaColor,
    required this.background,
    required this.textStyle,
    required this.inset,
    required this.closed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final count = message.commentsCount;
    final names = message.commenters.take(3).toList();
    const size = 22.0;
    const step = 14.0;
    final Widget leading = names.isEmpty
        ? FaIcon(FontAwesomeIcons.comment, size: 16, color: colors.link)
        : SizedBox(
            width: size + step * (names.length - 1),
            height: size,
            child: Stack(
              children: [
                // Первый (самый свежий) — сверху, слева.
                for (var i = names.length - 1; i >= 0; i--)
                  Positioned(
                    left: step * i,
                    child: Container(
                      width: size,
                      height: size,
                      padding: const EdgeInsets.all(1.5),
                      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
                      child: _commenterAvatar(names[i], size - 3),
                    ),
                  ),
              ],
            ),
          );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(inset, 8, inset, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 0.5, color: metaColor.withValues(alpha: 0.4)),
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 4),
              child: Row(
                children: [
                  leading,
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      count > 0
                          ? t.screenChat.comments(n: count, count: count.grouped)
                          : (closed ? t.screenChat.commentsClosed : t.screenChat.leaveComment),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle.copyWith(fontSize: 14.5, fontWeight: FontWeight.w500, color: colors.link),
                    ),
                  ),
                  if (closed) ...[const SizedBox(width: 6), FaIcon(FontAwesomeIcons.lock, size: 12, color: metaColor)],
                  // Новое в ветке с моего последнего чтения.
                  if (message.commentsUnread) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: colors.link, shape: BoxShape.circle),
                    ),
                  ],
                  const SizedBox(width: 6),
                  FaIcon(FontAwesomeIcons.chevronRight, size: 12, color: colors.link),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Комментатор в строке «N комментариев»: на сервере — hex userID (фото из
/// кэша профилей, нет — плейсхолдер), в демо — имя (плейсхолдер по нему).
Widget _commenterAvatar(String commenter, double size) {
  final id = commenter.length >= 16 ? idBytes(commenter) : null;
  if (id != null && id.isNotEmpty) return UserAvatar(userID: id, placeholderName: commenter, size: size);
  return BoringAvatar(name: commenter, type: BoringAvatarType.beam, shape: const CircleBorder());
}

/// Опрос в пузыре: вопрос, тип («Анонимный опрос» / «Викторина»), варианты.
/// До голоса — кружки (мультивыбор — квадраты и «Голосовать»), после или у
/// завершённого — проценты полосками, наш выбор с галочкой; у викторины верный
/// — зелёным, наш неверный — красным, ниже пояснение. Внизу — «N голосов»
/// (открытый опрос — тап: кто за что).
class _PollView extends StatefulWidget {
  final models.MessagePoll poll;
  final MessageTextColors colors;

  /// Галочка на заливке цвета ссылки (у исходящих на iOS ссылка белая).
  final Color onAccent;
  final TextStyle metaStyle;
  final TextStyle textStyle;
  final ValueChanged<List<int>>? onVote;
  final VoidCallback? onVoters;

  const _PollView({
    required this.poll,
    required this.colors,
    required this.onAccent,
    required this.metaStyle,
    required this.textStyle,
    required this.onVote,
    required this.onVoters,
  });

  @override
  State<_PollView> createState() => _PollViewState();
}

class _PollViewState extends State<_PollView> {
  /// Отмеченные до «Голосовать» (мультивыбор).
  final _picked = <int>{};

  static const _green = Color(0xFF34C759);
  static const _red = Color(0xFFFF3B30);

  /// Итоги появились у нас на глазах (проголосовали) — полоски и проценты
  /// растут с нуля. Пузырь, у которого итоги уже были (прокрутка к нему,
  /// открытие чата), рисуется сразу без анимации.
  bool _growFromZero = false;

  @override
  void didUpdateWidget(covariant _PollView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.poll.showResults && widget.poll.showResults) _growFromZero = true;
  }

  void _tap(int index) {
    final vote = widget.onVote;
    if (vote == null) return;
    HapticFeedback.selectionClick();
    if (!widget.poll.multiple) return vote([index]);
    setState(() => _picked.contains(index) ? _picked.remove(index) : _picked.add(index));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenChat;
    final poll = widget.poll;
    final colors = widget.colors;
    final results = poll.showResults;
    final total = poll.totalVotes;
    final type = poll.quiz
        ? (poll.anonymous ? t.anonymousQuiz : t.publicQuiz)
        : (poll.closed ? t.pollClosed : (poll.anonymous ? t.anonymousPoll : t.publicPoll));

    Widget optionRow(int index, models.PollOption option) {
      final selected = _picked.contains(index);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tap(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: selected ? colors.link : null,
                  border: Border.all(color: selected ? colors.link : widget.metaStyle.color!, width: 1.5),
                  borderRadius: BorderRadius.circular(poll.multiple ? 5 : 10),
                ),
                alignment: Alignment.center,
                child: selected ? FaIcon(FontAwesomeIcons.check, size: 11, color: widget.onAccent) : null,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(option.text, style: widget.textStyle.copyWith(fontSize: 15))),
            ],
          ),
        ),
      );
    }

    Widget resultRow(models.PollOption option) {
      final share = total == 0 ? 0.0 : option.votes / total;
      final barColor = poll.quiz && option.correct ? _green : (poll.quiz && option.chosen ? _red : colors.link);
      // Новые голоса потом плавно сдвигают полоску с текущего значения.
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: _growFromZero ? 0 : share, end: share),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 42,
                    child: Text('${(value * 100).round()}%', style: widget.textStyle.copyWith(fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
                  Expanded(child: Text(option.text, style: widget.textStyle.copyWith(fontSize: 15))),
                  if (option.chosen || (poll.quiz && option.correct))
                    Padding(
                      padding: const EdgeInsets.only(left: 6, top: 2),
                      child: FaIcon(
                        poll.quiz && option.chosen && !option.correct ? FontAwesomeIcons.xmark : FontAwesomeIcons.check,
                        size: 13,
                        color: barColor,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 42),
                // Не LayoutBuilder: пузырь меряется IntrinsicWidth, а LayoutBuilder
                // интринсики не поддерживает.
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: value.clamp(0.02, 1.0),
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(color: barColor, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final votes = total == 0 ? t.noVotes : t.votes(n: total, count: total.grouped);
    final votersTap = !poll.anonymous && total > 0 ? widget.onVoters : null;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 240),
      child: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(poll.question, style: widget.textStyle.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(type, style: widget.metaStyle.copyWith(fontSize: 13)),
            const SizedBox(height: 6),
            for (final (i, option) in poll.options.indexed) results ? resultRow(option) : optionRow(i, option),
            if (poll.quiz && results && poll.explanation.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: colors.link.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                child: Text('💡 ${poll.explanation}', style: widget.textStyle.copyWith(fontSize: 14)),
              ),
            if (poll.multiple && !results && _picked.isNotEmpty)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  widget.onVote?.call(_picked.toList()..sort());
                  _picked.clear();
                },
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    t.vote,
                    textAlign: TextAlign.center,
                    style: widget.textStyle.copyWith(fontSize: 15, fontWeight: FontWeight.w600, color: colors.link),
                  ),
                ),
              ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: votersTap,
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  votes,
                  textAlign: TextAlign.center,
                  style: widget.metaStyle.copyWith(fontSize: 13, color: votersTap != null ? colors.link : null),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Строка ленты: наше сообщение с непрочитанными реакциями или упоминание
/// нас ещё не прочитано — сообщает [onShown], когда строка действительно
/// видна в ленте (а не только построена: ленивая лента строит и строки у
/// края, а на первом кадре чат стоит внизу, пока не перейдёт к первому
/// непрочитанному, — так упоминание выше по ленте считалось просмотренным, и
/// кнопка «@» сразу пропадала). Не видна — ждём прокрутки. Обёртка есть
/// всегда (дерево не меняется, когда флаг появляется / пропадает).
class _ReactionsShown extends StatefulWidget {
  final models.Message message;
  final ValueChanged<models.Message>? onShown;
  final Widget child;

  const _ReactionsShown({required this.message, required this.onShown, required this.child});

  @override
  State<_ReactionsShown> createState() => _ReactionsShownState();
}

class _ReactionsShownState extends State<_ReactionsShown> {
  ScrollPosition? _position;

  @override
  void initState() {
    super.initState();
    _notify();
  }

  @override
  void didUpdateWidget(_ReactionsShown old) {
    super.didUpdateWidget(old);
    if (!old.message.reactionsUnread || !old.message.mentionUnread) _notify();
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  bool get _unread => widget.message.outgoing ? widget.message.reactionsUnread : widget.message.mentionUnread;

  void _notify() {
    if (widget.onShown == null || !_unread) return;
    // После кадра и ещё одного: переход ленты к первому непрочитанному
    // (jumpTo после первого кадра) раскладывается только в следующем.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      if (!_check()) _attach();
    });
  }

  /// Видна — сообщить и больше не следить.
  bool _check() {
    if (!mounted || widget.onShown == null || !_unread) {
      _detach();
      return true;
    }
    if (!_visible()) return false;
    _detach();
    widget.onShown!(widget.message);
    return true;
  }

  bool _visible() {
    final box = context.findRenderObject();
    final scrollable = Scrollable.maybeOf(context);
    final viewport = scrollable?.context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize || viewport is! RenderBox || !viewport.hasSize) {
      // Не в прокрутке (закреплённые, шапка ветки) — показана, раз построена.
      return scrollable == null;
    }
    final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
    return top + box.size.height > 0 && top < viewport.size.height;
  }

  void _attach() {
    if (_position != null) return;
    _position = Scrollable.maybeOf(context)?.position;
    _position?.addListener(_onScroll);
  }

  void _detach() {
    _position?.removeListener(_onScroll);
    _position = null;
  }

  void _onScroll() => _check();

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Булавка закреплённого: залитая — у всех (личный: у обоих), контурная —
/// только у меня ([models.Message.pinnedOnlyMe]).
class PinIcon extends StatelessWidget {
  final bool onlyMe;
  final double size;
  final Color color;

  const PinIcon({super.key, required this.onlyMe, required this.size, required this.color});

  @override
  Widget build(BuildContext context) => Icon(onlyMe ? mi.Icons.push_pin_outlined : mi.Icons.push_pin, size: size, color: color);
}

/// Значок самоуничтожения у времени сообщения: секундомер и остаток —
/// «0:05», «12:30», «3 ч», «6 д». До прочтения ([expiresAt] = null) — сам
/// таймер, после — обратный отсчёт раз в секунду.
class SelfDestructBadge extends StatefulWidget {
  final int ttl;
  final DateTime? expiresAt;
  final TextStyle style;
  final Color color;

  const SelfDestructBadge({super.key, required this.ttl, required this.expiresAt, required this.style, required this.color});

  /// Короткая запись длительности [seconds].
  static String format(Translations t, int seconds) {
    final s = seconds < 0 ? 0 : seconds;
    if (s >= 86400) return t.secretChat.ttlShortDays(n: (s / 86400).ceil());
    if (s >= 3600) return t.secretChat.ttlShortHours(n: (s / 3600).ceil());
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  /// Невидимое место под значок в хвосте текста: секундомер с отступами и
  /// самая широкая запись, до которой дойдёт отсчёт ([ttl] от часа — «59:59»),
  /// чтобы цифры не наезжали на последнюю строку.
  static String reserve(int ttl) => '${'\u00a0' * 6}${ttl >= 600 ? '00:00' : '0:00'}';

  @override
  State<SelfDestructBadge> createState() => _SelfDestructBadgeState();
}

class _SelfDestructBadgeState extends State<SelfDestructBadge> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(SelfDestructBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  /// Тикать раз в секунду, только пока идёт отсчёт.
  void _sync() {
    if (widget.expiresAt == null) {
      _ticker?.cancel();
      _ticker = null;
    } else {
      _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final at = widget.expiresAt;
    final seconds = at == null ? widget.ttl : (at.difference(DateTime.now()).inMilliseconds / 1000).ceil();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FaIcon(FontAwesomeIcons.stopwatch, size: 10, color: widget.color),
        const SizedBox(width: 2),
        Text(
          SelfDestructBadge.format(context.t, seconds),
          style: widget.style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }
}

/// Удалённое сообщение, по которому летит пыль: место его высоты остаётся
/// пустым, пока пыль не разлетится, потом плавно схлопывается — соседние
/// строки подъезжают (как в Telegram). Убирает строку совсем MessageDust.vanish.
class _Vanishing extends StatefulWidget {
  final Widget child;

  const _Vanishing({super.key, required this.child});

  /// Пауза до схлопывания и само схлопывание (вместе — меньше
  /// `MessageDust.vanishDuration`).
  static const hold = Duration(milliseconds: 550);
  static const collapse = Duration(milliseconds: 320);

  @override
  State<_Vanishing> createState() => _VanishingState();
}

class _VanishingState extends State<_Vanishing> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: _Vanishing.collapse);
  late final _size = Tween<double>(begin: 1, end: 0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic));
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_Vanishing.hold, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizeTransition(
    sizeFactor: _size,
    child: IgnorePointer(
      child: Visibility(visible: false, maintainSize: true, maintainAnimation: true, maintainState: true, child: widget.child),
    ),
  );
}
