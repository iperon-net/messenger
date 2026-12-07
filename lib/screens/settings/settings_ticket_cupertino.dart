import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart';

import '../../components.dart';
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
import '../chats/chat_cupertino.dart';
import '../chats/chat_common.dart' show ChatWallpaperLayer;
import 'settings_ticket_bubble.dart';
import 'settings_tickets_common.dart';
import 'settings_tickets_cupertino.dart';

/// Карточка обращения (iOS, план 15): номер, статус, тема и переписка с
/// поддержкой — описание первое сообщение, вложения как в чатах; ввод — только
/// пока обращение открыто; «Закрыть обращение» — в меню навбара. Переписка —
/// как лента чата: на обоях из «Тем для чатов», время в пузырях, даты и смена
/// статуса — плашками.
class SettingsTicketCupertino extends StatefulWidget {
  const SettingsTicketCupertino({super.key});

  @override
  State<SettingsTicketCupertino> createState() => _SettingsTicketCupertinoState();
}

class _SettingsTicketCupertinoState extends State<SettingsTicketCupertino> {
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

  static const _sectionMargin = EdgeInsets.fromLTRB(12, 0, 12, 10);

  /// Поля ленты переписки.
  static const _feedPadding = EdgeInsets.only(top: 8, bottom: 8);

  /// Пузырь — от края экрана; имя поддержки — над ним, с того же края.
  static const _bubbleInset = 12.0;
  static const _tilePadding = EdgeInsetsDirectional.only(start: 14, end: 12, top: 8, bottom: 8);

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
      await openTicketFile(context, attachment, download: () => _cubit.file(attachment), cupertino: true);
    } finally {
      if (mounted) setState(() => _downloading.remove(key));
    }
  }

  bool _opening(Ticket_Attachment attachment) => _downloading.contains(TicketsRepository.idHex(attachment.cdnID));

  /// Скопировать номер обращения (как ссылку чата: тактильный отклик, без
  /// диалога).
  Future<void> _copyNumber(String number) async {
    await Clipboard.setData(ClipboardData(text: number));
    await HapticFeedback.selectionClick();
  }

  /// «Закрыть обращение» — с подтверждением.
  Future<void> _confirmClose() async {
    final t = context.t.screenTickets.card;
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(t.closeTitle),
        content: Text(t.closeMessage),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(dialogContext.t.common.cancel)),
          CupertinoDialogAction(
            isDestructiveAction: true,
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
    if (error != null) await showTicketError(context, error, cupertino: true);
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
      unawaited(showTicketError(context, state.error ?? TicketError.unknown, floodSeconds: state.floodSeconds, cupertino: true));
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

  /// Меню навбара: закрыть обращение (только пока оно открыто).
  Widget _menu(BuildContext context) => CupertinoMenuAnchor(
    consumeOutsideTaps: true,
    menuChildren: [
      CupertinoMenuItem(isDestructiveAction: true, onPressed: _confirmClose, child: Text(context.t.screenTickets.card.closeTicket)),
    ],
    builder: (context, controller, child) => NavBarButtonCupertino(
      NavBarAction.more,
      label: context.t.screenTickets.card.closeTicket,
      onPressed: () => controller.isOpen ? controller.close() : controller.open(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenTickets;
    return BlocConsumer<TicketCubit, TicketState>(
      listenWhen: (previous, current) =>
          current.errorNotice != previous.errorNotice ||
          current.sending != previous.sending ||
          current.comments.length != previous.comments.length ||
          current.ticket?.id != previous.ticket?.id,
      listener: _onState,
      builder: (context, state) {
        final ticket = state.ticket;
        // Обои из «Тем для чатов» (Настройки → Оформление) — как в окне чата:
        // на весь экран, в том числе под полупрозрачной панелью навигации и
        // вводом (у панели и ввода нет своей непрозрачной подложки).
        final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
        final barColor = ThemesCupertino.appBackground.resolveFrom(context).withValues(alpha: 0.92);
        return CupertinoPageScaffold(
          backgroundColor: dark ? const Color(0xFF000000) : CupertinoColors.systemGroupedBackground.resolveFrom(context),
          navigationBar: AppCupertinoNavigationBar(
            child: CupertinoNavigationBar(
              automaticallyImplyLeading: !context.isSplitPaneRoot,
              previousPageTitle: '',
              automaticBackgroundVisibility: false,
              backgroundColor: barColor,
              middle: Text(ticket?.number ?? ''),
              trailing: ticket != null && ticket.status.isOpen ? _menu(context) : null,
            ),
          ),
          // Панель полупрозрачная — тело идёт от верха экрана, `SafeArea`
          // опускает переписку под панель.
          child: Stack(
            children: [
              Positioned.fill(child: ChatWallpaperLayer(dark: dark)),
              SafeArea(
                bottom: false,
                child: ticket == null
                    ? Center(
                        child: state.failed
                            ? Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 8,
                                  children: [
                                    Text(
                                      t.loadFailed,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: CupertinoColors.secondaryLabel.resolveFrom(context)),
                                    ),
                                    CupertinoButton(onPressed: () => context.read<TicketCubit>().refresh(), child: Text(t.retry)),
                                  ],
                                ),
                              )
                            : const CupertinoActivityIndicator(),
                      )
                    : Column(
                        children: [
                          // Как в чате — во всю ширину, наравне с вводом: в альбомной
                          // ориентации телефона переписка узкой колонкой по центру не
                          // сходилась с вводом на всю ширину — исходящие пузыри
                          // останавливались далеко слева от кнопки отправки
                          // (приёмка 2026-12-05).
                          Expanded(
                            child: CupertinoScrollbar(
                              controller: _scroll,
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
                                        top: 8,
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
                                  pill: (text) => ChatPill(text: text, style: ChatCupertino.bubbleStyle(context)),
                                ),
                              ),
                            ),
                          ),
                          if (ticket.status.isOpen) _composer(context, state) else _finished(context),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _section(BuildContext context, {required List<Widget> children}) => CupertinoListSection.insetGrouped(
    margin: _sectionMargin,
    backgroundColor: ThemesCupertino.groupedBackground.resolveFrom(context),
    decoration: BoxDecoration(
      color: ThemesCupertino.groupedCard.resolveFrom(context),
      borderRadius: const BorderRadius.all(Radius.circular(10)),
    ),
    children: children,
  );

  /// Шапка: номер (копируется по тапу) со статусом, дата создания и тип,
  /// «Исправлено в версии», тема.
  Widget _header(BuildContext context, Ticket ticket) {
    final t = context.t.screenTickets.card;
    final created = DateFormat.yMMMMd(
      Localizations.maybeLocaleOf(context)?.toLanguageTag(),
    ).format(ticket.createdAt.toDateTime().toLocal());
    return _section(
      context,
      children: [
        CupertinoListTile(
          padding: _tilePadding,
          leading: FaIcon(FontAwesomeIcons.solidCopy, size: 18, color: ThemesCupertino.actionColor(context)),
          title: Text(t.number),
          additionalInfo: Semantics(
            label: t.copyNumber,
            child: Text(ticket.number, style: TextStyle(color: ThemesCupertino.actionColor(context))),
          ),
          trailing: TicketStatusPillCupertino(status: ticket.status),
          onTap: () => _copyNumber(ticket.number),
        ),
        CupertinoListTile(
          padding: _tilePadding,
          title: Text(t.created(date: created)),
          additionalInfo: Text(ticketCategoryText(context.t, ticket.category)),
        ),
        if (ticket.fixedInVersion.isNotEmpty)
          CupertinoListTile(
            padding: _tilePadding,
            leading: FaIcon(FontAwesomeIcons.solidCircleCheck, size: 18, color: CupertinoColors.systemGreen.resolveFrom(context)),
            title: Text(t.fixedIn(version: ticket.fixedInVersion)),
          ),
        CupertinoListTile(
          padding: _tilePadding,
          title: Text(ticket.subject, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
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
    padding: EdgeInsetsDirectional.only(start: outgoing ? 64 : _bubbleInset, end: outgoing ? _bubbleInset : 64, top: top, bottom: bottom),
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

  /// Цвета пузыря — как у сообщений чата (`ChatCupertino.bubbleStyle`): на
  /// обоях входящий непрозрачный, как в чате; кружок значка файла — цвета
  /// ссылки, у исходящих значок в нём цвета пузыря (белое на белом не видно);
  /// время — мета сообщения чата.
  TicketBubbleStyle _bubbleStyle(BuildContext context, {required bool outgoing}) {
    final chat = ChatCupertino.bubbleStyle(context);
    final textColor = outgoing ? chat.outgoingText.text : chat.incomingText.text;

    return TicketBubbleStyle(
      background: outgoing ? chat.outgoing : chat.incoming,
      textColor: textColor,
      fileColor: outgoing ? chat.outgoingText.link : chat.incomingText.link,
      onFileColor: outgoing ? chat.outgoing : chat.incomingOnLink,
      placeholder: textColor.withValues(alpha: 0.1),
      metaColor: textColor.withValues(alpha: 0.75),
      progress: const CupertinoActivityIndicator(),
      textStyle: TextStyle(fontSize: AppFontSizes.body, height: 1.25, color: textColor),
      timeStyle: TextStyle(fontSize: 12, height: 1.25, color: outgoing ? chat.outgoingMeta : chat.incomingMeta),
      text: (text, style) => Text.rich(text, style: style),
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
                style: TextStyle(fontSize: AppFontSizes.caption, fontWeight: FontWeight.w600, color: ThemesCupertino.chatAccent(context)),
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

  /// Полоса хода отправки вложений.
  ///
  /// С ключом: полоса и ряд с полем ввода — оба `Padding`, и без ключей Flutter
  /// при её появлении «склеивал» их (первым ребёнком становилась полоса, ряд
  /// создавался заново) — новое поле оставалось без фокуса, и клавиатура
  /// закрывалась с началом каждой отправки (приёмка 2026-12-05).
  Widget _sendProgress(BuildContext context, double progress) => Padding(
    key: const ValueKey('progress'),
    padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        height: 3,
        child: ColoredBox(
          color: CupertinoColors.systemFill.resolveFrom(context),
          child: FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: progress.clamp(0.0, 1.0),
            child: ColoredBox(color: CupertinoTheme.of(context).primaryColor),
          ),
        ),
      ),
    ),
  );

  /// Ввод комментария: вложение (скрепка), поле, отправка; над полем —
  /// черновики вложений и ход отправки. Панель — как ввод чата (`_ComposeBar`):
  /// непрозрачная, с разделителем сверху, на обоях она отделяет ввод от ленты.
  Widget _composer(BuildContext context, TicketState state) {
    final t = context.t.screenTickets.card;
    final primary = CupertinoTheme.of(context).primaryColor;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ThemesCupertino.appBackground.resolveFrom(context),
        border: Border(top: BorderSide(color: CupertinoColors.separator.resolveFrom(context), width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_draft.isNotEmpty)
              SizedBox(
                height: TicketFileChipCupertino.size + 16,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(14, 10, 20, 6),
                  itemCount: _draft.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 10),
                  itemBuilder: (context, index) => TicketFileChipCupertino(
                    file: _draft[index],
                    onRemove: state.sending
                        ? null
                        : () => setState(() {
                            _draft.removeAt(index);
                          }),
                  ),
                ),
              ),
            if (state.sending) _sendProgress(context, state.progress),
            Padding(
              key: const ValueKey('input'),
              padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(36, 36),
                    onPressed: state.sending || _draft.length >= ticketMaxAttachments ? null : _pick,
                    child: Semantics(
                      label: context.t.screenTickets.create.addAttachment,
                      button: true,
                      child: FaIcon(FontAwesomeIcons.paperclip, size: 22, color: secondary),
                    ),
                  ),
                  Expanded(
                    child: CupertinoTextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      placeholder: t.inputPlaceholder,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (state.sending)
                    const Padding(padding: EdgeInsets.all(10), child: CupertinoActivityIndicator())
                  else
                    // Как в чатах: акцент, когда есть что отправить, иначе серая.
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _input,
                      builder: (context, value, _) {
                        final canSend = value.text.trim().isNotEmpty || _draft.isNotEmpty;
                        return CupertinoButton(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(36, 36),
                          onPressed: canSend ? _send : null,
                          child: Semantics(
                            label: t.send,
                            button: true,
                            child: Icon(
                              CupertinoIcons.arrow_up_circle_fill,
                              size: 32,
                              color: canSend ? primary : CupertinoColors.systemGrey3.resolveFrom(context),
                            ),
                          ),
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

  /// Закрытое или выполненное: вместо ввода — пояснение и «Новое обращение»;
  /// панель — как ввод чата.
  Widget _finished(BuildContext context) {
    final t = context.t.screenTickets;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ThemesCupertino.appBackground.resolveFrom(context),
        border: Border(top: BorderSide(color: CupertinoColors.separator.resolveFrom(context), width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                Text(
                  t.card.finishedNote,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: AppFontSizes.caption, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
                ),
                CupertinoButton.filled(onPressed: () => context.push('/settings/tickets/create'), child: Text(t.newTicket)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
