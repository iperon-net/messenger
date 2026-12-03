import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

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
import 'settings_tickets_material.dart';

/// Карточка обращения (Android и десктоп, план 15): номер, статус, описание,
/// вложения, сведения об устройстве, журнал, переписка с поддержкой; ввод —
/// только пока обращение открыто; «Закрыть обращение» — в меню навбара.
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
      await openTicketFile(context, attachment, refresh: () => context.read<TicketCubit>().freshFile(attachment.cdnID), cupertino: false);
    } finally {
      if (mounted) setState(() => _downloading.remove(key));
    }
  }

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
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(context.t.common.cancel)),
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
      unawaited(showTicketError(context, state.error ?? TicketError.unknown, floodSeconds: state.floodSeconds, cupertino: false));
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
        return Scaffold(
          appBar: AppBar(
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
          backgroundColor: scheme.surfaceContainer,
          body: SafeArea(
            top: false,
            child: ticket == null
                ? Center(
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
                  )
                : Column(
                    children: [
                      Expanded(
                        child: ReadableWidth(
                          child: ListView(
                            controller: _scroll,
                            padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
                            children: [
                              _header(context, ticket),
                              // Описание — первое сообщение в переписке
                              // (приёмка 2026-12-04), отдельного блока нет.
                              _description(context, ticket),
                              if (ticket.attachments.isNotEmpty) _files(context, ticket.attachments),
                              ..._device(context, ticket.device),
                              for (final comment in state.comments) _comment(context, comment),
                            ],
                          ),
                        ),
                      ),
                      if (open) _composer(context, state) else _finished(context),
                    ],
                  ),
          ),
        );
      },
    );
  }

  /// Шапка: номер (копируется по тапу) со статусом, дата создания и тип,
  /// «Исправлено в версии», тема и описание.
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

  /// Описание обращения — первое сообщение переписки, как исходящее.
  Widget _description(BuildContext context, Ticket ticket) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 48, end: 4, top: 4, bottom: 4),
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Material(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: SelectableText(
                ticket.description,
                style: TextStyle(fontSize: AppFontSizes.body, color: scheme.onPrimaryContainer),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _files(BuildContext context, List<Ticket_Attachment> attachments) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(children: [for (final a in attachments) _file(context, a)]),
  );

  /// Вложение: значок типа, имя и размер; тап — скачать и открыть.
  Widget _file(BuildContext context, Ticket_Attachment attachment) {
    final scheme = Theme.of(context).colorScheme;
    final key = TicketsRepository.idHex(attachment.cdnID);
    return ListTile(
      leading: FaIcon(imageOrFileIcon(attachment.contentType), size: 20, color: scheme.onSurfaceVariant),
      title: Text(attachment.fileName, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: _downloading.contains(key)
          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : attachment.size > 0
          ? Text(ticketFileSizeText(context, attachment.size.toInt()), style: TextStyle(color: scheme.onSurfaceVariant))
          : null,
      onTap: () => _open(context, attachment),
    );
  }

  /// Сведения об устройстве: свёрнуты (тип), по тапу — модель, система,
  /// приложение и язык.
  List<Widget> _device(BuildContext context, Ticket_Device device) {
    final t = context.t.screenTickets.card;
    final scheme = Theme.of(context).colorScheme;
    Widget row(String name, String value) => value.isEmpty
        ? const SizedBox.shrink()
        : ListTile(
            dense: true,
            title: Text(name),
            trailing: Text(value, style: TextStyle(color: scheme.onSurfaceVariant)),
          );
    return [
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            ListTile(
              leading: FaIcon(ticketDeviceIcon(device.kind), size: 20, color: scheme.onSurfaceVariant),
              title: Text(t.device),
              trailing: Icon(_deviceExpanded ? Icons.expand_less : Icons.expand_more),
              subtitle: Text(ticketDeviceKindText(context.t, device.kind)),
              onTap: () => setState(() => _deviceExpanded = !_deviceExpanded),
            ),
            if (_deviceExpanded) ...[
              row(t.deviceModel, device.model),
              row(t.deviceSystem, ticketDeviceOs(device)),
              row(
                t.deviceApp,
                device.appBuildNumber.isEmpty || device.appBuildNumber == device.appVersion
                    ? device.appVersion
                    : '${device.appVersion} (${device.appBuildNumber})',
              ),
              row(t.deviceLocale, device.locale),
              if (!device.isPhysicalDevice)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Text(
                    t.deviceEmulator,
                    style: TextStyle(fontSize: AppFontSizes.caption, color: scheme.onSurfaceVariant),
                  ),
                ),
            ],
          ],
        ),
      ),
    ];
  }

  /// Комментарий переписки: пользователя — справа (пузырь исходящего),
  /// поддержки — слева с именем «Поддержка Iperon»; под ним — вложения, время
  /// и смена статуса, если комментарий её сопровождал.
  Widget _comment(BuildContext context, Ticket_Comment comment) {
    final t = context.t.screenTickets.card;
    final scheme = Theme.of(context).colorScheme;
    final outgoing = !comment.byAdmin;
    final status = comment.statusAfter.value == 0 ? null : ticketStatusText(context.t, comment.statusAfter);
    final bubble = Material(
      color: outgoing ? scheme.primaryContainer : scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: SelectableText(
          comment.text,
          style: TextStyle(fontSize: AppFontSizes.body, color: outgoing ? scheme.onPrimaryContainer : scheme.onSurface),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsetsDirectional.only(start: outgoing ? 48 : 4, end: outgoing ? 4 : 48, top: 4, bottom: 4),
      child: Column(
        crossAxisAlignment: outgoing ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        spacing: 3,
        children: [
          if (!outgoing)
            Text(
              t.support,
              style: TextStyle(fontSize: AppFontSizes.caption, fontWeight: FontWeight.w600, color: scheme.primary),
            ),
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: bubble),
          for (final attachment in comment.attachments)
            TextButton.icon(
              onPressed: () => _open(context, attachment),
              icon: FaIcon(imageOrFileIcon(attachment.contentType), size: 16),
              label: Text(attachment.fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          Text(
            [if (status != null) t.statusChanged(status: status), comment.createdAt.toDateTime().relativeFormat(context.t)].join(' · '),
            style: TextStyle(fontSize: AppFontSizes.badge, color: scheme.onSurfaceVariant),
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
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_draft.isNotEmpty)
              SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 10, 22, 0),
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
            if (state.sending) LinearProgressIndicator(value: state.progress.clamp(0.0, 1.0), minHeight: 3),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 6, 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: context.t.screenTickets.create.addAttachment,
                    onPressed: state.sending || _draft.length >= ticketMaxAttachments ? null : _pick,
                    icon: FaIcon(FontAwesomeIcons.paperclip, size: 22, color: scheme.primary),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      enabled: !state.sending,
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
                      : IconButton(
                          tooltip: t.send,
                          onPressed: _send,
                          icon: FaIcon(FontAwesomeIcons.solidPaperPlane, size: 22, color: scheme.primary),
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
    return Material(
      color: scheme.surface,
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
    );
  }
}
