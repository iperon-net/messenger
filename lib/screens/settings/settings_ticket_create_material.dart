import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../cubit.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../i18n/translations.g.dart';
import '../../protobuf.dart';
import '../../themes.dart';
import '../../tickets/ticket_error.dart';
import '../../tickets/ticket_files.dart';
import 'settings_tickets_common.dart';
import 'settings_tickets_material.dart';

/// «Новое обращение» (Android и десктоп, план 15): тип, тема, описание,
/// вложения, чекбокс журнала; отправка — галочка в навбаре. При отказе (нет
/// сети, лимит, ошибка загрузки) форма остаётся заполненной.
class SettingsTicketCreateMaterial extends StatefulWidget {
  const SettingsTicketCreateMaterial({super.key});

  @override
  State<SettingsTicketCreateMaterial> createState() => _SettingsTicketCreateMaterialState();
}

class _SettingsTicketCreateMaterialState extends State<SettingsTicketCreateMaterial> {
  final _formKey = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _description = TextEditingController();

  @override
  void dispose() {
    _subject.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;
    await context.read<TicketCreateCubit>().submit(subject: _subject.text, description: _description.text);
  }

  Future<void> _pick() async {
    // Пикер — нативный: отказ (разрешение, файл прочитался с ошибкой) —
    // сообщением, а не необработанным исключением.
    try {
      final picked = await pickTicketAttachments(context);
      if (picked.isNotEmpty && mounted) await context.read<TicketCreateCubit>().addFiles(picked);
    } catch (error, stackTrace) {
      getIt.get<Logger>().handle(error, stackTrace, 'tickets: pick attachments failed');
      if (mounted) await showTicketError(context, TicketError.unknown, cupertino: false);
    }
  }

  // Единый стиль полей ввода: без рамки, чтобы жить внутри блока (Card), как в
  // форме профиля.
  InputDecoration _decoration({required String label, String? hint}) => InputDecoration(
    labelText: label,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    hintText: hint,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
    disabledBorder: InputBorder.none,
    contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenTickets.create;
    final e = context.t.screenTickets.error;
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    return BlocConsumer<TicketCreateCubit, TicketCreateState>(
      listenWhen: (previous, current) =>
          current.errorNotice > previous.errorNotice || (current.createdID != null && previous.createdID == null),
      listener: (context, state) {
        // Заведено — назад к списку (он обновится по кэшу).
        if (state.createdID != null) return Navigator.of(context).pop();
        showTicketError(context, state.error ?? TicketError.unknown, floodSeconds: state.floodSeconds, cupertino: false);
      },
      builder: (context, state) => Scaffold(
        backgroundColor: scheme.surfaceContainerLow,
        appBar: AppBar(
          title: Text(t.title),
          actions: [
            if (state.sending)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: SizedBox(
                    width: 64,
                    height: 16,
                    child: LinearProgressIndicator(value: state.progress.clamp(0.0, 1.0), minHeight: 3),
                  ),
                ),
              )
            else
              IconButton(
                tooltip: t.send,
                onPressed: _submit,
                icon: FaIcon(FontAwesomeIcons.check, color: scheme.onSurfaceVariant),
              ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
              children: [
                if (state.sending)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                    child: Text(
                      t.sending(percent: (state.progress * 100).round()),
                      style: TextStyle(color: muted),
                    ),
                  ),
                // Тип.
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                  child: SegmentedButton<Ticket_Category>(
                    segments: [
                      for (final category in const [
                        Ticket_Category.CATEGORY_BUG,
                        Ticket_Category.CATEGORY_FEATURE,
                        Ticket_Category.CATEGORY_QUESTION,
                      ])
                        ButtonSegment(value: category, label: Text(ticketCategoryText(context.t, category))),
                    ],
                    selected: {state.category},
                    showSelectedIcon: false,
                    // Пока отправляется — форма заблокирована: ушло то, что
                    // было на момент отправки.
                    onSelectionChanged: state.sending ? null : (selected) => context.read<TicketCreateCubit>().setCategory(selected.first),
                  ),
                ),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        key: ObjectKey(_subject),
                        controller: _subject,
                        enabled: !state.sending,
                        autofocus: true,
                        autofillHints: null,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.sentences,
                        maxLength: ticketSubjectMaxRunes,
                        decoration: _decoration(label: t.subject, hint: t.subjectPlaceholder),
                        validator: (value) => value == null || value.trim().isEmpty ? e.subject(count: ticketSubjectMaxRunes) : null,
                      ),
                      const Divider(height: 1),
                      TextFormField(
                        key: ObjectKey(_description),
                        controller: _description,
                        enabled: !state.sending,
                        autofillHints: null,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 6,
                        maxLines: 14,
                        maxLength: ticketDescriptionMaxRunes,
                        decoration: _decoration(label: t.description, hint: t.descriptionPlaceholder),
                        validator: (value) =>
                            value == null || value.trim().isEmpty ? e.description(count: ticketDescriptionMaxRunes) : null,
                      ),
                    ],
                  ),
                ),
                // Вложения.
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (state.files.isNotEmpty)
                        SizedBox(
                          height: 92,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                            itemCount: state.files.length,
                            separatorBuilder: (context, index) => const SizedBox(width: 10),
                            itemBuilder: (context, index) => TicketFileChipMaterial(
                              file: state.files[index],
                              onRemove: state.sending ? null : () => context.read<TicketCreateCubit>().removeFile(state.files[index]),
                            ),
                          ),
                        ),
                      ListTile(
                        leading: FaIcon(FontAwesomeIcons.paperclip, size: 20, color: scheme.primary),
                        title: Text(t.addAttachment, style: TextStyle(color: scheme.primary)),
                        onTap: state.sending || state.files.length >= ticketMaxAttachments ? null : _pick,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: Text(
                          t.attachmentsHint(count: ticketMaxAttachments, size: ticketMaxAttachmentBytes ~/ (1024 * 1024)),
                          style: TextStyle(fontSize: AppFontSizes.caption, color: muted),
                        ),
                      ),
                    ],
                  ),
                ),
                // Журнал приложения.
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile(
                        contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 16, top: 2, bottom: 2),
                        title: Text(t.attachLog),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            t.attachLogHint,
                            style: TextStyle(fontSize: AppFontSizes.caption, color: muted),
                          ),
                        ),
                        value: state.attachLog,
                        onChanged: state.sending ? null : (value) => context.read<TicketCreateCubit>().setAttachLog(value),
                      ),
                      if (state.device != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Text(
                            ticketDeviceCaption(context.t, state.device!),
                            style: TextStyle(fontSize: AppFontSizes.caption, color: muted),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
