import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../components.dart';
import '../../cubit.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../i18n/translations.g.dart';
import '../../protobuf.dart';
import '../../themes.dart';
import '../../tickets/ticket_error.dart';
import '../../tickets/ticket_files.dart';
import 'settings_tickets_common.dart';
import 'settings_tickets_cupertino.dart';

/// «Новое обращение» (iOS, план 15): тип, тема, описание, вложения, чекбокс
/// журнала; отправка — галочка в навбаре. При отказе (нет сети, лимит, ошибка
/// загрузки) форма остаётся заполненной. Поля — как в редактировании моего
/// профиля: подпись поля — placeholder, длинное поле — отдельной секцией с
/// заголовком и счётчиком.
class SettingsTicketCreateCupertino extends StatefulWidget {
  const SettingsTicketCreateCupertino({super.key});

  @override
  State<SettingsTicketCreateCupertino> createState() => _SettingsTicketCreateCupertinoState();
}

class _SettingsTicketCreateCupertinoState extends State<SettingsTicketCreateCupertino> {
  final _formKey = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _description = TextEditingController();

  /// Знаков в описании — для счётчика в подвале секции, как у «О себе» в профиле.
  int _descriptionLength = 0;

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
      if (mounted) await showTicketError(context, TicketError.unknown, cupertino: true);
    }
  }

  /// Лист выбора типа: тап по варианту выбирает его и закрывает лист, на
  /// выбранном — галочка (как на экранах приватности).
  Future<void> _pickCategory(Ticket_Category current) async {
    final cubit = context.read<TicketCreateCubit>();
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) => Container(
        margin: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
        decoration: BoxDecoration(
          color: CupertinoColors.systemBackground.resolveFrom(sheetContext),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    sheetContext.t.screenTickets.create.category.toUpperCase(),
                    style: TextStyle(fontSize: AppFontSizes.caption, color: CupertinoColors.secondaryLabel.resolveFrom(sheetContext)),
                  ),
                ),
              ),
              for (final category in const [
                Ticket_Category.CATEGORY_BUG,
                Ticket_Category.CATEGORY_FEATURE,
                Ticket_Category.CATEGORY_QUESTION,
              ])
                CupertinoListTile(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  title: Text(ticketCategoryText(sheetContext.t, category)),
                  trailing: category == current
                      ? FaIcon(FontAwesomeIcons.solidCircleCheck, size: 18, color: CupertinoTheme.of(sheetContext).primaryColor)
                      : null,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    cubit.setCategory(category);
                  },
                ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenTickets.create;
    final e = context.t.screenTickets.error;
    final background = ThemesCupertino.groupedBackground.resolveFrom(context);
    // Карточки формы — как в редактировании профиля: радиус 18.
    final card = ThemesCupertino.groupedCard.resolveFrom(context);
    BoxDecoration decoration() => BoxDecoration(color: card, borderRadius: const BorderRadius.all(Radius.circular(18)));
    return BlocConsumer<TicketCreateCubit, TicketCreateState>(
      listenWhen: (previous, current) =>
          current.errorNotice > previous.errorNotice || (current.createdID != null && previous.createdID == null),
      listener: (context, state) {
        // Заведено — назад к списку (он обновится по кэшу).
        if (state.createdID != null) return Navigator.of(context).pop();
        showTicketError(context, state.error ?? TicketError.unknown, floodSeconds: state.floodSeconds, cupertino: true);
      },
      builder: (context, state) => CupertinoPageScaffold(
        backgroundColor: ThemesCupertino.groupedBackground,
        navigationBar: AppCupertinoNavigationBar(
          child: CupertinoNavigationBar(
            previousPageTitle: '',
            automaticBackgroundVisibility: false,
            backgroundColor: ThemesCupertino.groupedBackground,
            middle: Text(t.title),
            leading: NavBarButtonCupertino(NavBarAction.cancel, onPressed: state.sending ? null : () => Navigator.of(context).pop()),
            trailing: NavBarButtonCupertino(
              NavBarAction.done,
              label: t.send,
              loading: state.sending,
              onPressed: state.sending ? null : _submit,
            ),
          ),
        ),
        child: Form(
          key: _formKey,
          child: SafeArea(
            top: false,
            child: CupertinoScrollbar(
              child: ListView(
                children: [
                  if (state.sending) _progress(context, state.progress),
                  const SizedBox(height: 20),
                  // Тип — строкой, как «Дата рождения» в профиле: тап открывает
                  // лист с вариантами и галочкой на выбранном (приёмка
                  // 2026-12-03: сегменты читались как вкладки, не как выбор).
                  CupertinoFormSection.insetGrouped(
                    clipBehavior: Clip.antiAlias,
                    backgroundColor: background,
                    decoration: decoration(),
                    children: [
                      CupertinoListTileIcon(
                        title: Text(t.category),
                        color: ticketCategoryStyle(state.category).$2,
                        icon: ticketCategoryStyle(state.category).$1,
                        additionalInfo: Text(ticketCategoryText(context.t, state.category)),
                        isTrailing: true,
                        // Пока отправляется — форма заблокирована: ушло то,
                        // что было на момент отправки.
                        onTab: state.sending ? null : () => _pickCategory(state.category),
                      ),
                    ],
                  ),
                  // Тема — как имя в профиле: подпись поля — placeholder.
                  CupertinoFormSection.insetGrouped(
                    clipBehavior: Clip.antiAlias,
                    backgroundColor: background,
                    decoration: decoration(),
                    children: [
                      CupertinoTextFormFieldRow(
                        key: ObjectKey(_subject),
                        controller: _subject,
                        enabled: !state.sending,
                        // Borderless-поле без decoration при enabled: false
                        // рисует чёрный фон в тёмной теме (см. AGENTS).
                        decoration: const BoxDecoration(),
                        autofocus: true,
                        autofillHints: null,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.sentences,
                        maxLength: ticketSubjectMaxRunes,
                        placeholder: t.subject,
                        validator: (value) => value == null || value.trim().isEmpty ? e.subject(count: ticketSubjectMaxRunes) : null,
                      ),
                    ],
                  ),
                  // Описание — как «О себе» в профиле: заголовок секции, подсказка
                  // в placeholder и счётчик знаков в подвале.
                  CupertinoFormSection.insetGrouped(
                    header: Text(t.description.toUpperCase()),
                    footer: _descriptionLength > 0 ? Text('$_descriptionLength/$ticketDescriptionMaxRunes') : null,
                    clipBehavior: Clip.antiAlias,
                    backgroundColor: background,
                    decoration: decoration(),
                    children: [
                      CupertinoTextFormFieldRow(
                        key: ObjectKey(_description),
                        controller: _description,
                        enabled: !state.sending,
                        // См. тему выше: без decoration чернеет в тёмной теме.
                        decoration: const BoxDecoration(),
                        autofillHints: null,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 6,
                        maxLines: 14,
                        maxLength: ticketDescriptionMaxRunes,
                        placeholder: t.descriptionPlaceholder,
                        validator: (value) =>
                            value == null || value.trim().isEmpty ? e.description(count: ticketDescriptionMaxRunes) : null,
                        onChanged: (value) => setState(() => _descriptionLength = value.runes.length),
                      ),
                    ],
                  ),
                  // Вложения.
                  CupertinoFormSection.insetGrouped(
                    clipBehavior: Clip.antiAlias,
                    backgroundColor: background,
                    decoration: decoration(),
                    footer: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                      child: Text(
                        t.attachmentsHint(count: ticketMaxAttachments, size: ticketMaxAttachmentBytes ~/ (1024 * 1024)),
                        style: TextStyle(fontSize: AppFontSizes.caption, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
                      ),
                    ),
                    children: [
                      if (state.files.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                          child: SizedBox(
                            height: 84,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: state.files.length,
                              separatorBuilder: (context, index) => const SizedBox(width: 8),
                              itemBuilder: (context, index) => TicketFileChipCupertino(
                                file: state.files[index],
                                onRemove: state.sending ? null : () => context.read<TicketCreateCubit>().removeFile(state.files[index]),
                              ),
                            ),
                          ),
                        ),
                      CupertinoListTile(
                        leading: FaIcon(FontAwesomeIcons.paperclip, size: 20, color: ThemesCupertino.actionColor(context)),
                        title: Text(t.addAttachment, style: TextStyle(color: ThemesCupertino.actionColor(context))),
                        onTap: state.sending || state.files.length >= ticketMaxAttachments ? null : _pick,
                      ),
                    ],
                  ),
                  // Отступ между секциями: у insetGrouped он снизу маленький,
                  // блоки «Добавить файл» и «Приложить журнал» слипались
                  // (приёмка 2026-12-03).
                  const SizedBox(height: 14),
                  // Журнал приложения и сведения об устройстве.
                  CupertinoFormSection.insetGrouped(
                    clipBehavior: Clip.antiAlias,
                    backgroundColor: background,
                    decoration: decoration(),
                    footer: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                      child: Text(
                        state.device == null ? '' : ticketDeviceCaption(context.t, state.device!),
                        style: TextStyle(fontSize: AppFontSizes.caption, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
                      ),
                    ),
                    children: [
                      CupertinoListTile(
                        title: Text(t.attachLog),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            t.attachLogHint,
                            style: TextStyle(fontSize: AppFontSizes.caption, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
                          ),
                        ),
                        trailing: CupertinoSwitch(
                          value: state.attachLog,
                          onChanged: state.sending ? null : (value) => context.read<TicketCreateCubit>().setAttachLog(value),
                        ),
                        onTap: state.sending ? null : () => context.read<TicketCreateCubit>().setAttachLog(!state.attachLog),
                      ),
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

  /// Ход отправки: полоса под навбаром и «Отправка… 45%».
  Widget _progress(BuildContext context, double progress) {
    final t = context.t.screenTickets.create;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Text(
            t.sending(percent: (progress * 100).round()),
            style: TextStyle(fontSize: AppFontSizes.caption, color: secondary),
          ),
          ClipRRect(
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
        ],
      ),
    );
  }
}
