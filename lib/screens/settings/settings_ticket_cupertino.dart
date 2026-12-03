import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../components.dart';
import '../../cubit.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../extensions.dart';
import '../../i18n/translations.g.dart';
import '../../protobuf.dart';
import '../../repositories.dart';
import '../../split_layout.dart';
import '../../components/readable_width.dart';
import '../../themes.dart';
import '../../tickets/ticket_error.dart';
import '../../tickets/ticket_files.dart';
import 'settings_tickets_common.dart';
import 'settings_tickets_cupertino.dart';

/// Карточка обращения (iOS, план 15): номер, статус, описание, вложения,
/// сведения об устройстве, журнал, переписка с поддержкой; ввод — только пока
/// обращение открыто; «Закрыть обращение» — в меню навбара.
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

  /// Сведения об устройстве развёрнуты.
  bool _deviceExpanded = false;

  /// Файлы, которые сейчас качаются (hex cdnID) — крутилка вместо размера.
  final _downloading = <String>{};

  /// Что уже показано: последний отказ, шла ли отправка, сколько комментариев
  /// видно — по разнице с новым состоянием решаем, что сделать (показать
  /// отказ, очистить ввод, прокрутить к новому комментарию).
  int _notice = 0;
  bool _wasSending = false;
  int _seenComments = -1;

  static const _sectionMargin = EdgeInsets.fromLTRB(12, 0, 12, 10);
  static const _tilePadding = EdgeInsetsDirectional.only(start: 14, end: 12, top: 8, bottom: 8);

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Открыть вложение (или журнал): устаревшую ссылку кубит обновит карточкой.
  Future<void> _open(BuildContext context, Ticket_Attachment attachment) async {
    final key = TicketsRepository.idHex(attachment.cdnID);
    setState(() => _downloading.add(key));
    try {
      await openTicketFile(context, attachment, refresh: () => context.read<TicketCubit>().freshFile(attachment.cdnID), cupertino: true);
    } finally {
      if (mounted) setState(() => _downloading.remove(key));
    }
  }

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
          CupertinoDialogAction(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(context.t.common.cancel)),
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
    await context.read<TicketCubit>().sendComment(text, files: List.of(_draft));
  }

  /// К последнему комментарию — после кадра, когда список знает свою высоту.
  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  void _onState(BuildContext context, TicketState state) {
    if (state.errorNotice > _notice) {
      _notice = state.errorNotice;
      unawaited(showTicketError(context, state.error ?? TicketError.unknown, floodSeconds: state.floodSeconds, cupertino: true));
    } else if (_wasSending && !state.sending) {
      // Отправилось без отказа — ввод чистый, как в чатах.
      _input.clear();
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
        return CupertinoPageScaffold(
          backgroundColor: ThemesCupertino.groupedBackground,
          navigationBar: AppCupertinoNavigationBar(
            child: CupertinoNavigationBar(
              automaticallyImplyLeading: !context.isSplitPaneRoot,
              previousPageTitle: '',
              automaticBackgroundVisibility: false,
              backgroundColor: ThemesCupertino.groupedBackground,
              middle: Text(ticket?.number ?? ''),
              trailing: ticket != null && ticket.status.isOpen ? _menu(context) : null,
            ),
          ),
          child: SafeArea(
            top: false,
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
                      Expanded(
                        child: ReadableWidth(
                          child: CupertinoScrollbar(
                            controller: _scroll,
                            child: ListView(
                              controller: _scroll,
                              padding: const EdgeInsets.only(top: 8, bottom: 8),
                              children: [
                                _header(context, ticket),
                                // Описание — первое сообщение в переписке
                                // (приёмка 2026-12-04), отдельного блока нет.
                                _description(context, ticket),
                                if (ticket.attachments.isNotEmpty) _files(context, ticket.attachments),
                                _device(context, ticket.device),
                                for (final comment in state.comments) _comment(context, comment),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (ticket.status.isOpen) _composer(context, state) else _finished(context),
                    ],
                  ),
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
  /// «Исправлено в версии», тема и описание.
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

  /// Описание обращения — первое сообщение переписки, как исходящее.
  Widget _description(BuildContext context, Ticket ticket) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 64, end: 12, top: 8, bottom: 4),
    child: Align(
      alignment: AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: DecoratedBox(
          decoration: BoxDecoration(color: ThemesCupertino.chatOutgoing(context), borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              ticket.description,
              style: TextStyle(fontSize: AppFontSizes.body, color: ThemesCupertino.chatOnOutgoing(context)),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _files(BuildContext context, List<Ticket_Attachment> attachments) =>
      _section(context, children: [for (final attachment in attachments) _file(context, attachment)]);

  /// Вложение: значок типа, имя и размер; тап — скачать и открыть.
  Widget _file(BuildContext context, Ticket_Attachment attachment) {
    final key = TicketsRepository.idHex(attachment.cdnID);
    return CupertinoListTile(
      padding: _tilePadding,
      leading: FaIcon(imageOrFileIcon(attachment.contentType), size: 20, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
      title: Text(
        attachment.fileName,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: ThemesCupertino.actionColor(context)),
      ),
      additionalInfo: _downloading.contains(key)
          ? const CupertinoActivityIndicator()
          : attachment.size > 0
          ? Text(ticketFileSizeText(context, attachment.size.toInt()))
          : null,
      onTap: () => _open(context, attachment),
    );
  }

  /// Сведения об устройстве: свёрнуты (тип), по тапу — модель, система,
  /// приложение и язык.
  Widget _device(BuildContext context, Ticket_Device device) {
    final t = context.t.screenTickets.card;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return _section(
      context,
      children: [
        CupertinoListTile(
          padding: _tilePadding,
          leading: FaIcon(ticketDeviceIcon(device.kind), size: 20, color: secondary),
          title: Text(t.device),
          additionalInfo: Text(ticketDeviceKindText(context.t, device.kind)),
          trailing: Icon(_deviceExpanded ? CupertinoIcons.chevron_up : CupertinoIcons.chevron_down, size: 18, color: secondary),
          onTap: () => setState(() => _deviceExpanded = !_deviceExpanded),
        ),
        if (_deviceExpanded) ...[
          _deviceRow(context, t.deviceModel, device.model),
          _deviceRow(context, t.deviceSystem, ticketDeviceOs(device)),
          _deviceRow(
            context,
            t.deviceApp,
            device.appBuildNumber.isEmpty || device.appBuildNumber == device.appVersion
                ? device.appVersion
                : '${device.appVersion} (${device.appBuildNumber})',
          ),
          _deviceRow(context, t.deviceLocale, device.locale),
          if (!device.isPhysicalDevice)
            CupertinoListTile(
              padding: _tilePadding,
              title: Text(
                t.deviceEmulator,
                style: TextStyle(fontSize: AppFontSizes.caption, color: secondary),
              ),
            ),
        ],
      ],
    );
  }

  Widget _deviceRow(BuildContext context, String name, String value) =>
      value.isEmpty ? const SizedBox.shrink() : CupertinoListTile(padding: _tilePadding, title: Text(name), additionalInfo: Text(value));

  /// Комментарий переписки: пользователя — справа (пузырь исходящего), поддержки
  /// — слева с именем «Поддержка Iperon»; под ним — вложения, время и смена
  /// статуса, если комментарий её сопровождал.
  Widget _comment(BuildContext context, Ticket_Comment comment) {
    final t = context.t.screenTickets.card;
    final outgoing = !comment.byAdmin;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final status = comment.statusAfter.value == 0 ? null : ticketStatusText(context.t, comment.statusAfter);
    return Padding(
      padding: EdgeInsetsDirectional.only(start: outgoing ? 64 : 12, end: outgoing ? 12 : 64, top: 4, bottom: 4),
      child: Column(
        crossAxisAlignment: outgoing ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        spacing: 3,
        children: [
          if (!outgoing)
            Text(
              t.support,
              style: TextStyle(fontSize: AppFontSizes.caption, fontWeight: FontWeight.w600, color: ThemesCupertino.chatAccent(context)),
            ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: outgoing ? ThemesCupertino.chatOutgoing(context) : CupertinoColors.tertiarySystemFill.resolveFrom(context),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(
                  comment.text,
                  style: TextStyle(
                    fontSize: AppFontSizes.body,
                    color: outgoing ? ThemesCupertino.chatOnOutgoing(context) : CupertinoColors.label.resolveFrom(context),
                  ),
                ),
              ),
            ),
          ),
          for (final attachment in comment.attachments)
            CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              onPressed: () => _open(context, attachment),
              child: Text(
                attachment.fileName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: AppFontSizes.label, color: ThemesCupertino.actionColor(context)),
              ),
            ),
          Text(
            [if (status != null) t.statusChanged(status: status), comment.createdAt.toDateTime().relativeFormat(context.t)].join(' · '),
            style: TextStyle(fontSize: AppFontSizes.badge, color: secondary),
          ),
        ],
      ),
    );
  }

  /// Полоса хода отправки вложений.
  Widget _sendProgress(BuildContext context, double progress) => Padding(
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
  /// черновики вложений и ход отправки.
  Widget _composer(BuildContext context, TicketState state) {
    final t = context.t.screenTickets.card;
    final action = ThemesCupertino.actionColor(context);
    return Container(
      decoration: BoxDecoration(
        color: ThemesCupertino.groupedCard.resolveFrom(context),
        border: Border(top: BorderSide(color: CupertinoColors.separator.resolveFrom(context), width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_draft.isNotEmpty)
              SizedBox(
                height: 84,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(14, 10, 20, 0),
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
                      child: FaIcon(FontAwesomeIcons.paperclip, size: 22, color: action),
                    ),
                  ),
                  Expanded(
                    child: CupertinoTextField(
                      controller: _input,
                      enabled: !state.sending,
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
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(36, 36),
                      onPressed: _send,
                      child: Semantics(
                        label: t.send,
                        button: true,
                        child: FaIcon(FontAwesomeIcons.solidPaperPlane, size: 22, color: action),
                      ),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: ThemesCupertino.groupedCard.resolveFrom(context),
        border: Border(top: BorderSide(color: CupertinoColors.separator.resolveFrom(context), width: 0.5)),
      ),
      child: SafeArea(
        top: false,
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
    );
  }
}
