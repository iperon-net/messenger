import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart';

import '../../components/chats/message_bubble.dart' show ChatPill;
import '../../cubit.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../i18n/translations.g.dart';
import '../../protobuf.dart';
import '../../repositories.dart';
import '../../split_layout.dart';
import '../../themes.dart';
import '../../tickets/ticket_error.dart';
import '../../tickets/ticket_files.dart';
import '../chats/chat_common.dart' show ChatWallpaperLayer;
import '../chats/chat_material.dart' show ChatMaterial;
import 'settings_ticket_bubble.dart';
import 'settings_tickets_common.dart';
import 'settings_tickets_material.dart';

/// Карточка обращения (Android и десктоп, план 15): номер, статус, тема и
/// переписка с поддержкой — описание первое сообщение, вложения как в чатах;
/// ввод — только пока обращение открыто; «Закрыть обращение» — в меню навбара.
/// Переписка — как лента чата: на обоях из «Тем для чатов», время в пузырях,
/// даты и смена статуса — плашками.
class SettingsTicketMaterial extends StatefulWidget {
  const SettingsTicketMaterial({super.key});

  @override
  State<SettingsTicketMaterial> createState() => _SettingsTicketMaterialState();
}

class _SettingsTicketMaterialState extends State<SettingsTicketMaterial> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  /// Вложения ещё не отправленного комментария.
  final _draft = <TicketFile>[];

  /// Кубит карточки и скачанные фотографии переписки — миниатюры в пузырях.
  late final _cubit = context.read<TicketCubit>();
  late final _photos = TicketImageCache(load: _cubit.file);

  /// Файлы, которые сейчас качаются (hex cdnID) — индикатор вместо размера.
  final _downloading = <String>{};

  /// Что уже показано: последний отказ, шла ли отправка, сколько комментариев
  /// видно — по разнице с новым состоянием решаем, что сделать (показать
  /// отказ, очистить ввод, прокрутить к новому комментарию).
  int _notice = 0;
  bool _wasSending = false;
  int _seenComments = -1;

  /// Текст, ушедший последним комментарием: после отправки поле чистится, только
  /// если за это время в нём не набрали другое.
  String? _sentText;

  /// Пузырь — от края ленты; имя поддержки — над ним, с того же края.
  static const _bubbleInset = 4.0;

  /// Поля ленты переписки.
  static const _feedPadding = EdgeInsets.fromLTRB(6, 10, 6, 10);

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Открыть вложение: скачать, если ещё нет (устаревшую ссылку кубит обновит
  /// карточкой), и открыть.
  Future<void> _open(Ticket_Attachment attachment) async {
    final key = TicketsRepository.idHex(attachment.cdnID);
    setState(() => _downloading.add(key));
    try {
      await openTicketFile(context, attachment, download: () => _cubit.file(attachment), cupertino: false);
    } finally {
      if (mounted) setState(() => _downloading.remove(key));
    }
  }

  bool _opening(Ticket_Attachment attachment) => _downloading.contains(TicketsRepository.idHex(attachment.cdnID));

  /// Скопировать номер обращения — плашка «скопировано».
  Future<void> _copyNumber(BuildContext context, String number) async {
    await Clipboard.setData(ClipboardData(text: number));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.t.screenTickets.card.numberCopied)));
  }

  /// «Закрыть обращение» — с подтверждением.
  Future<void> _confirmClose() async {
    final t = context.t.screenTickets.card;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.closeTitle),
        content: Text(t.closeMessage),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(dialogContext.t.common.cancel)),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Theme.of(dialogContext).colorScheme.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(t.closeTicket),
          ),
        ],
      ),
    );
    if (mounted && (confirmed ?? false)) {
      await context.read<TicketCubit>().closeTicket();
    }
  }

  Future<void> _pick() async {
    // До первого не прошедшего лимиты; предыдущие остаются в черновике.
    final draft = [..._draft];
    TicketError? error;
    // Пикер — нативный, файл мог исчезнуть между выбором и чтением — не
    // падать, а объяснить.
    try {
      final picked = await pickTicketAttachments(context);
      if (picked.isEmpty || !mounted) return;
      for (final file in picked) {
        final accepted = await TicketFile.accept(file, alreadySelected: draft.length);
        if (accepted.error != null) {
          error = accepted.error;
          break;
        }
        draft.add(accepted.file!);
      }
    } catch (failure, stackTrace) {
      getIt.get<Logger>().handle(failure, stackTrace, 'tickets: file read failed');
      error = TicketError.unknown;
    }
    if (!mounted) return;
    setState(
      () => _draft
        ..clear()
        ..addAll(draft),
    );
    if (error != null) await showTicketError(context, error, cupertino: false);
  }

  Future<void> _send() async {
    final text = _input.text;
    if (text.trim().isEmpty && _draft.isEmpty) return;
    _sentText = text;
    await context.read<TicketCubit>().sendComment(text, files: List.of(_draft));
  }

  /// К последнему комментарию — после кадра, когда список знает свою высоту.
  /// Лента идёт снизу вверх, её конец — смещение 0.
  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.minScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  void _onState(BuildContext context, TicketState state) {
    if (state.errorNotice > _notice) {
      _notice = state.errorNotice;
      unawaited(showTicketError(context, state.error ?? TicketError.unknown, floodSeconds: state.floodSeconds, cupertino: false));
    } else if (_wasSending && !state.sending) {
      // Отправилось без отказа — ввод чистый, как в чатах. Поле на время
      // отправки не блокируется: заблокированное теряет фокус, и клавиатура
      // уходила после каждого сообщения (приёмка 2026-12-05) — набранное за
      // это время остаётся.
      if (_input.text == _sentText) _input.clear();
      _sentText = null;
      _draft.clear();
    }
    _wasSending = state.sending;
    if (state.comments.length > _seenComments) {
      _seenComments = state.comments.length;
      _scrollToEnd();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenTickets;
    final scheme = Theme.of(context).colorScheme;
    return BlocConsumer<TicketCubit, TicketState>(
      listenWhen: (previous, current) =>
          current.errorNotice != previous.errorNotice ||
          current.sending != previous.sending ||
          current.comments.length != previous.comments.length ||
          current.ticket?.id != previous.ticket?.id,
      listener: _onState,
      builder: (context, state) {
        final ticket = state.ticket;
        final open = ticket != null && ticket.status.isOpen;
        // Как в окне чата: обои из «Тем для чатов» (Настройки → Оформление) —
        // под перепиской, панель сверху и ввод — цветом панели.
        final dark = Theme.of(context).brightness == Brightness.dark;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: _barColor(context),
            automaticallyImplyLeading: !context.isSplitPaneRoot,
            title: Text(ticket?.number ?? ''),
            actions: [
              if (open)
                PopupMenuButton<bool>(
                  useRootNavigator: true,
                  tooltip: t.card.closeTicket,
                  onSelected: (close) {
                    if (close) _confirmClose();
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: true,
                      child: Text(t.card.closeTicket, style: TextStyle(color: scheme.error)),
                    ),
                  ],
                ),
            ],
          ),
          backgroundColor: dark ? const Color(0xFF000000) : scheme.surfaceContainerLow,
          body: ticket == null
              // Загрузка и отказ — на тех же обоях (иначе в тёмной теме чёрный фон).
              ? Stack(
                  children: [
                    Positioned.fill(child: ChatWallpaperLayer(dark: dark)),
                    SafeArea(
                      child: Center(
                        child: state.failed
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 8,
                                children: [
                                  Text(
                                    t.loadFailed,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: scheme.onSurfaceVariant),
                                  ),
                                  TextButton(onPressed: () => context.read<TicketCubit>().refresh(), child: Text(t.retry)),
                                ],
                              )
                            : const CircularProgressIndicator(),
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(child: ChatWallpaperLayer(dark: dark)),
                          // Как в чате — во всю ширину, наравне с вводом: в альбомной
                          // ориентации переписка узкой колонкой по центру не
                          // сходилась с вводом на всю ширину — исходящие пузыри
                          // останавливались далеко слева от кнопки отправки
                          // (приёмка 2026-12-05).
                          Positioned.fill(
                            child: TicketFeed(
                              controller: _scroll,
                              padding: _feedPadding,
                              // Шапка — над перепиской.
                              header: _header(context, ticket),
                              // Описание — первое сообщение в переписке
                              // (приёмка 2026-12-04), отдельного блока нет;
                              // вложения обращения — в этом же пузыре.
                              conversation: ticketConversation(
                                context,
                                [
                                  (
                                    at: ticket.createdAt.toDateTime(),
                                    notice: null,
                                    build: (context) => _message(
                                      context,
                                      outgoing: true,
                                      attachments: ticket.attachments,
                                      text: ticket.description,
                                      top: 6,
                                      time: _time(ticket.createdAt),
                                    ),
                                  ),
                                  for (final comment in state.comments)
                                    (
                                      at: comment.createdAt.toDateTime(),
                                      notice: _statusNotice(context, comment),
                                      build: (context) => _comment(context, comment),
                                    ),
                                ],
                                // Плашки дат и смены статуса — как в чате.
                                pill: (text) => ChatPill(text: text, style: ChatMaterial.bubbleStyle(context)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (open) _composer(context, state) else _finished(context),
                  ],
                ),
        );
      },
    );
  }

  /// Цвет панели сверху и полосы ввода — как в окне чата.
  Color _barColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? ThemesCupertino.groupedCard.darkColor : ThemesCupertino.groupedCard.color;

  /// Шапка: номер (копируется по тапу) со статусом, дата создания и тип,
  /// «Исправлено в версии», тема.
  Widget _header(BuildContext context, Ticket ticket) {
    final t = context.t.screenTickets.card;
    final scheme = Theme.of(context).colorScheme;
    final created = DateFormat.yMMMMd(
      Localizations.maybeLocaleOf(context)?.toLanguageTag(),
    ).format(ticket.createdAt.toDateTime().toLocal());
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: FaIcon(FontAwesomeIcons.solidCopy, size: 18, color: scheme.primary),
            title: Text(t.number),
            subtitle: Text(ticket.number),
            trailing: TicketStatusPillMaterial(status: ticket.status),
            onTap: () => _copyNumber(context, ticket.number),
          ),
          ListTile(
            dense: true,
            title: Text(t.created(date: created)),
            trailing: Text(ticketCategoryText(context.t, ticket.category)),
          ),
          if (ticket.fixedInVersion.isNotEmpty)
            ListTile(
              leading: FaIcon(FontAwesomeIcons.solidCircleCheck, size: 18, color: Colors.green),
              title: Text(t.fixedIn(version: ticket.fixedInVersion)),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Text(ticket.subject, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  /// Сообщение переписки — пузырь как в чатах: вложения (фото миниатюрами,
  /// файлы строками) и текст под ними. Пользователя — справа, поддержки — слева.
  Widget _message(
    BuildContext context, {
    required bool outgoing,
    required List<Ticket_Attachment> attachments,
    required String text,
    required String time,
    double top = 4,
    double bottom = 4,
  }) => Padding(
    padding: EdgeInsetsDirectional.only(start: outgoing ? 48 : _bubbleInset, end: outgoing ? _bubbleInset : 48, top: top, bottom: bottom),
    child: Align(
      alignment: outgoing ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: TicketBubble(
          style: _bubbleStyle(context, outgoing: outgoing),
          photos: _photos,
          attachments: attachments,
          text: text,
          time: time,
          onOpen: _open,
          opening: _opening,
        ),
      ),
    ),
  );

  /// Цвета пузыря — как у сообщений чата (`ChatMaterial.bubbleStyle`): на обоях
  /// входящий непрозрачный, как в чате; кружок значка файла — акцент, у
  /// исходящих значок в нём цвета пузыря (белое на белом не видно); время —
  /// мета сообщения чата.
  TicketBubbleStyle _bubbleStyle(BuildContext context, {required bool outgoing}) {
    final scheme = Theme.of(context).colorScheme;
    final chat = ChatMaterial.bubbleStyle(context);
    final textColor = outgoing ? chat.outgoingText.text : chat.incomingText.text;

    return TicketBubbleStyle(
      background: outgoing ? chat.outgoing : chat.incoming,
      textColor: textColor,
      fileColor: scheme.primary,
      onFileColor: outgoing ? scheme.primaryContainer : Colors.white,
      placeholder: textColor.withValues(alpha: 0.08),
      metaColor: textColor.withValues(alpha: 0.75),
      progress: const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
      textStyle: TextStyle(fontSize: AppFontSizes.body, height: 1.25, color: textColor),
      timeStyle: TextStyle(fontSize: 12, height: 1.25, color: outgoing ? chat.outgoingMeta : chat.incomingMeta),
      text: (text, style) => SelectableText.rich(text, style: style),
    );
  }

  /// Время в пузыре — «14:27», как у сообщений чата.
  String _time(Timestamp at) => DateFormat.Hm().format(at.toDateTime().toLocal());

  /// Комментарий со сменой статуса — текст плашки после него.
  String? _statusNotice(BuildContext context, Ticket_Comment comment) => comment.statusAfter.value == 0
      ? null
      : context.t.screenTickets.card.statusChanged(status: ticketStatusText(context.t, comment.statusAfter));

  /// Комментарий переписки: пользователя — справа, поддержки — слева с именем
  /// «Поддержка Iperon» над пузырём, с его края; время — в пузыре, смена
  /// статуса — плашкой после комментария (см. `ticketConversation`).
  Widget _comment(BuildContext context, Ticket_Comment comment) {
    final t = context.t.screenTickets.card;
    final scheme = Theme.of(context).colorScheme;
    final outgoing = !comment.byAdmin;

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 4),
      child: Column(
        crossAxisAlignment: outgoing ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        spacing: 3,
        children: [
          if (!outgoing)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: _bubbleInset),
              child: Text(
                t.support,
                style: TextStyle(fontSize: AppFontSizes.caption, fontWeight: FontWeight.w600, color: scheme.primary),
              ),
            ),
          if (comment.text.isNotEmpty || comment.attachments.isNotEmpty)
            _message(
              context,
              outgoing: outgoing,
              attachments: comment.attachments,
              text: comment.text,
              bottom: 0,
              time: _time(comment.createdAt),
            ),
        ],
      ),
    );
  }

  /// Ввод комментария: вложение (скрепка), поле, отправка; над полем —
  /// черновики вложений и ход отправки.
  Widget _composer(BuildContext context, TicketState state) {
    final t = context.t.screenTickets.card;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: _barColor(context),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_draft.isNotEmpty)
              SizedBox(
                height: TicketFileChipMaterial.size + 16,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 10, 22, 6),
                  itemCount: _draft.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 10),
                  itemBuilder: (context, index) => TicketFileChipMaterial(
                    file: _draft[index],
                    onRemove: state.sending
                        ? null
                        : () => setState(() {
                            _draft.removeAt(index);
                          }),
                  ),
                ),
              ),
            // Ключи — как на Cupertino: полоса и ряд с полем не должны
            // «склеиваться» при появлении полосы, иначе поле создаётся заново и
            // теряет фокус (клавиатура закрывалась с началом отправки).
            if (state.sending)
              LinearProgressIndicator(key: const ValueKey('progress'), value: state.progress.clamp(0.0, 1.0), minHeight: 3),
            Padding(
              key: const ValueKey('input'),
              padding: const EdgeInsets.fromLTRB(4, 6, 6, 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: context.t.screenTickets.create.addAttachment,
                    onPressed: state.sending || _draft.length >= ticketMaxAttachments ? null : _pick,
                    icon: const Icon(Icons.attach_file),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: scheme.surfaceContainerHighest,
                        hintText: t.inputPlaceholder,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  state.sending
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      // Как в чатах: акцент, когда есть что отправить, иначе неактивна.
                      : ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _input,
                          builder: (context, value, _) {
                            final canSend = value.text.trim().isNotEmpty || _draft.isNotEmpty;
                            return IconButton(
                              tooltip: t.send,
                              color: scheme.primary,
                              onPressed: canSend ? _send : null,
                              icon: const Icon(Icons.send),
                            );
                          },
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Закрытое или выполненное: вместо ввода — пояснение и «Новое обращение».
  Widget _finished(BuildContext context) {
    final t = context.t.screenTickets;
    final scheme = Theme.of(context).colorScheme;
    // Полоса — во всю ширину, иначе она по ширине подписи.
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: _barColor(context),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                Text(
                  t.card.finishedNote,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: AppFontSizes.caption, color: scheme.onSurfaceVariant),
                ),
                FilledButton(onPressed: () => context.push('/settings/tickets/create'), child: Text(t.newTicket)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
