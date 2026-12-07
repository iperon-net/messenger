import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../split_layout.dart';
import '../../constants.dart';
import '../../cubit.dart';
import '../../di.dart';
import '../../extensions.dart';
import '../../themes.dart';
import '../../components.dart';
import '../../utils.dart';
import '../../i18n/translations.g.dart';
import '../../chats/users_search.dart';
import '../chats/users_search_list_cupertino.dart';

/// Экран «Контакты»: сверху — найденные в Iperon (тап → профиль), ниже —
/// остальные с кнопкой «Пригласить». Приватный поиск через OPRF (см. ContactsCubit).
class ContactsCupertino extends StatefulWidget {
  const ContactsCupertino({super.key});

  @override
  State<ContactsCupertino> createState() => _ContactsCupertinoState();
}

class _ContactsCupertinoState extends State<ContactsCupertino> with SearchHideOnScroll {
  @override
  void initState() {
    super.initState();
    // Первый показ вкладки — осознанный момент запросить доступ и запустить поиск
    // (если фоновая дозагрузка на shell ещё не стартовала при уже выданном доступе).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ContactsCubit>().discoverOnFirstView();
    });
  }

  bool _matchesQuery(ContactItem item, String query) {
    if (query.isEmpty) return true;
    final lower = query.toLowerCase();
    return item.displayName.toLowerCase().contains(lower) || item.phone.toLowerCase().contains(lower);
  }

  /// Виден ли контакт с учётом скрытия. Скрытый профиль показывается, только
  /// если раскрыт текущей «/код-фразой» (см. ContactsCubit.search); иначе он
  /// исчезает из списка. Не скрытые фильтруются по строке поиска как обычно.
  bool _visible(ContactsState state, ContactItem item) {
    final userID = item.userID;
    if (userID != null) {
      final hex = getIt.get<Utils>().bytesToHex(userID);
      if (state.hiddenHashByHex.containsKey(hex)) return state.revealedHex.contains(hex);
    }
    return _matchesQuery(item, state.query);
  }

  Future<void> _invite(String phoneE164) async {
    final uri = Uri.parse('sms:${Uri.encodeComponent(phoneE164)}?body=${Uri.encodeComponent(t.screenContacts.inviteMessage)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      // Клавиатура не ужимает список (её закрытие после чата — «пропадающие»
      // нижние чаты): его низ под клавиатурой — отступ в searchListView.
      resizeToAvoidBottomInset: false,
      backgroundColor: ThemesCupertino.appBackground,
      navigationBar: AppCupertinoNavigationBar(
        child: CupertinoNavigationBar(
          automaticBackgroundVisibility: false,
          backgroundColor: ThemesCupertino.appBackground,
          middle: Text(context.t.screenContacts.title),
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _showAddByNumber(context),
            child: const Icon(CupertinoIcons.add),
          ),
        ),
      ),
      child: SafeArea(
        // Поле поиска — вне BlocBuilder, чтобы не пересоздаваться на каждый emit
        // от search(). На iOS перестроение CupertinoTextField во время ввода
        // сбрасывает область композиции клавиатуры, из-за чего onChanged
        // «залипал» и результат появлялся только после нажатия Enter.
        child: searchHideOnScrollBody(
          // Шапка (поиск, баннер) поверх списка: поиск уезжает вместе со
          // списком, как в Telegram (см. SearchHideOnScroll).
          background: ThemesCupertino.appBackground.resolveFrom(context),
          search: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: SearchFieldCupertino(
              controller: searchController,
              focusNode: searchFocus,
              placeholder: context.t.screenContacts.search,
              onChanged: (value) => context.read<ContactsCubit>().search(value),
            ),
          ),
          header: [
            // Мягкий баннер-объяснение о доступе к книге. Показывается, только пока
            // доступ не выдан и пользователь не закрыл его. Поиск и облачные
            // контакты остаются доступны — экран не блокируется.
            BlocSelector<ContactsCubit, ContactsState, bool>(
              selector: (state) => !state.permissionGranted && !state.bannerDismissed,
              builder: (context, showBanner) => showBanner
                  ? PermissionBannerCupertino(
                      icon: HugeIcons.strokeRoundedUsersRound,
                      title: context.t.screenContacts.permissionTitle,
                      message: context.t.screenContacts.permissionMessage,
                      actionLabel: context.t.screenContacts.allowAccess,
                      onAction: () => context.read<ContactsCubit>().requestAccess(),
                      onDismiss: () => context.read<ContactsCubit>().dismissBanner(),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
          body: BlocBuilder<ContactsCubit, ContactsState>(
            builder: (context, state) {
              // Pull-to-refresh: форс-пересинхронизация книги (OPRF), облачных и
              // присутствия (ContactsCubit.refresh). Слайдер — слайвером перед списком.
              final topSlivers = [CupertinoSliverRefreshControl(onRefresh: () => context.read<ContactsCubit>().refresh())];
              if (state.status != Status.success && state.registered.isEmpty && state.invitable.isEmpty && state.cloud.isEmpty) {
                // Кэш пуст: пока идёт discovery — прогресс поиска (план
                // 01-contacts-loading, шаг 3); голый спиннер — только в короткое
                // окно до его старта.
                return searchListView(
                  empty: _searchingBook(context, state.discovering, const CupertinoActivityIndicator()),
                  topSlivers: topSlivers,
                );
              }

              final registered = state.registered.where((item) => _visible(state, item)).toList();
              final invitable = state.invitable.where((item) => _visible(state, item)).toList();
              final cloud = state.cloud.where((item) => _visible(state, item)).toList();

              // Виртуализация (план 01-contacts-loading, шаг 4): список отдаётся
              // itemCount/itemBuilder — плитки строятся лениво по индексу, а не все
              // сразу одним кадром (6000 плиток замораживали растеризатор).
              // Раскладка плоская: секция = заголовок + её плитки, затем результаты
              // глобального поиска людей и пустое состояние.
              final sections = <_ContactsSection>[
                if (registered.isNotEmpty)
                  _ContactsSection(header: context.t.screenContacts.onContacts, kind: _SectionKind.registered, items: registered),
                if (cloud.isNotEmpty)
                  _ContactsSection(header: context.t.screenContacts.cloudContacts, kind: _SectionKind.cloud, items: cloud),
                if (invitable.isNotEmpty)
                  _ContactsSection(header: context.t.screenContacts.invite, kind: _SectionKind.invitable, items: invitable),
              ];
              // Глобальный поиск людей (номер / @username) — тап открывает профиль;
              // результатов немного, остаётся готовым списком.
              final searchRows = usersSearchListCupertino(
                context,
                status: state.query.trim().isEmpty ? UsersSearchStatus.idle : state.globalStatus,
                results: state.globalResults,
                onTap: (member) => openProfileFromList(context, member.id),
              );
              final showEmpty = registered.isEmpty && invitable.isEmpty && cloud.isEmpty && state.globalStatus == UsersSearchStatus.idle;
              final rowCount = sections.fold(0, (n, s) => n + 1 + s.items.length) + searchRows.length + (showEmpty ? 1 : 0);

              // Отступ сверху под шапку — строки проезжают под ней.
              return searchListView(
                topSlivers: topSlivers,
                itemCount: rowCount,
                itemBuilder: (context, index) {
                  var i = index;
                  for (final section in sections) {
                    if (i == 0) return _sectionHeader(context, section.header);
                    i -= 1;
                    if (i < section.items.length) {
                      return _sectionTile(context, section, section.items[i], isLast: i == section.items.length - 1);
                    }
                    i -= section.items.length;
                  }
                  if (i < searchRows.length) return searchRows[i];
                  return Padding(
                    padding: const EdgeInsets.only(top: 60),
                    child: Center(child: Text(context.t.screenContacts.empty)),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  /// Пустой экран с прогрессом discovery (план 01-contacts-loading, шаг 3):
  /// подпись «Ищем контакты…» — пока поиск идёт ([discovering]); до его старта —
  /// только [indicator].
  Widget _searchingBook(BuildContext context, bool discovering, Widget indicator) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (discovering) ...[
          Text(
            context.t.screenContacts.searchingBook,
            style: TextStyle(fontSize: 14, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
          ),
          const SizedBox(height: 12),
        ],
        indicator,
      ],
    );
  }

  /// Заголовок секции («В контактах», «Облачные», «Пригласить»).
  Widget _sectionHeader(BuildContext context, String header) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 6),
      child: Text(
        header.toUpperCase(),
        style: TextStyle(fontSize: 13, letterSpacing: -0.08, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
      ),
    );
  }

  /// Плитка секции на сплошном листе (белая подложка без обрамления), с тонким
  /// разделителем снизу, если это не последняя плитка секции.
  Widget _sectionTile(BuildContext context, _ContactsSection section, ContactItem item, {required bool isLast}) {
    final tile = switch (section.kind) {
      _SectionKind.registered => _registeredTile(context, item),
      _SectionKind.cloud =>
        item.isRegistered ? _registeredTile(context, item, removable: true) : _invitableTile(context, item, removable: true),
      _SectionKind.invitable => _invitableTile(context, item),
    };
    return Container(
      color: ThemesCupertino.appBackground.resolveFrom(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          tile,
          if (!isLast)
            Container(
              margin: const EdgeInsetsDirectional.only(start: 60),
              height: 0.5,
              color: CupertinoColors.separator.resolveFrom(context),
            ),
        ],
      ),
    );
  }

  /// Статус контакта: «в сети» (зелёная точка), «был(а) <дата>» или «был(а) недавно».
  /// TODO: подключить реальные данные о присутствии — сейчас плейсхолдер.
  Widget _status(BuildContext context, {bool online = false, DateTime? lastSeen}) {
    if (online) {
      final green = ThemesCupertino().green.resolveFrom(context);
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: green, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(context.t.screenContacts.statusOnline, style: TextStyle(fontSize: 14, color: green)),
        ],
      );
    }
    final text = lastSeen != null
        ? context.t.screenContacts.statusLastSeen(date: lastSeen.relativeFormat(context.t))
        : context.t.screenContacts.statusLastSeenRecently;
    return Text(text, style: TextStyle(fontSize: 14, color: CupertinoColors.secondaryLabel.resolveFrom(context)));
  }

  /// Свайп-удаление ([removable]) есть только у «облачных» контактов — их
  /// пользователь добавил вручную и ими управляет в приложении. Контакты из
  /// телефонной книги не удаляются здесь (их место — системная адресная книга).
  Widget _registeredTile(BuildContext context, ContactItem item, {bool removable = false}) {
    final hex = getIt.get<Utils>().bytesToHex(item.userID!);
    final tile = CupertinoListTile(
      leading: UserAvatar(userID: item.userID, placeholderName: hex),
      title: Text(item.displayName),
      subtitle: _status(context, online: item.online, lastSeen: item.lastSeen),
      trailing: const CupertinoListTileChevron(),
      backgroundColor: splitSelectedBackground(context, hex, base: ThemesCupertino.appBackground.resolveFrom(context)),
      onTap: () => openProfileFromList(context, hex),
    );
    return removable ? _dismissible(context, item, tile) : tile;
  }

  /// Обёртка свайпа «удалить» (только для облачных контактов).
  Widget _dismissible(BuildContext context, ContactItem item, Widget child) {
    final cubit = context.read<ContactsCubit>();
    return Dismissible(
      key: ValueKey('contact_${item.phoneE164}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmRemove(context),
      onDismissed: (_) => cubit.removeContact(item),
      background: Container(
        color: CupertinoColors.destructiveRed,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Text(context.t.screenContacts.remove, style: const TextStyle(color: CupertinoColors.white)),
      ),
      child: child,
    );
  }

  /// Диалог подтверждения удаления контакта из облачной книги.
  Future<bool> _confirmRemove(BuildContext context) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(dialogContext.t.screenContacts.removeTitle),
        content: Text(dialogContext.t.screenContacts.removeMessage),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(dialogContext.t.common.cancel)),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.t.screenContacts.remove),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  /// Открывает полноэкранную форму добавления по номеру; по возврату (pop с
  /// [ContactAddInput]) зовёт cubit.addByNumber и показывает результат.
  Future<void> _showAddByNumber(BuildContext context) async {
    final cubit = context.read<ContactsCubit>();
    final input = await context.push<ContactAddInput>('/contacts/add');
    if (input == null || !context.mounted) return;

    final result = await cubit.addByNumber(firstName: input.firstName, lastName: input.lastName, rawNumber: input.phone);
    if (!context.mounted) return;
    _showAddResult(context, result);
  }

  void _showAddResult(BuildContext context, ContactAddResult result) {
    final t = context.t.screenContacts;
    // Нет сети — общий алерт «нет интернета» (единый для звонков и контактов).
    if (result == ContactAddResult.noConnection) {
      showNoConnectionAlert(context);
      return;
    }
    // Успех не показываем: добавленный контакт сразу появляется в списке
    // (оптимистично) — баннер лишний. Сообщаем только об ошибках.
    final message = switch (result) {
      ContactAddResult.addedRegistered || ContactAddResult.addedPending => null,
      ContactAddResult.invalidNumber => t.addInvalidNumber,
      ContactAddResult.limitReached => t.validationCloudLimitReached,
      ContactAddResult.noConnection => null,
      ContactAddResult.failed => t.addFailed,
    };
    if (message == null) return;

    showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        content: Text(message),
        actions: [CupertinoDialogAction(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(dialogContext.t.common.done))],
      ),
    );
  }

  Widget _invitableTile(BuildContext context, ContactItem item, {bool removable = false}) {
    final tile = CupertinoListTile(
      leading: UserAvatar(userID: item.userID, placeholderName: item.phoneE164),
      title: Text(item.displayName),
      subtitle: Text(item.phone),
      trailing: CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        onPressed: () => _invite(item.phoneE164),
        child: Text(context.t.screenContacts.inviteAction),
      ),
    );
    return removable ? _dismissible(context, item, tile) : tile;
  }
}

/// Тип секции списка контактов — определяет вид плиток ([_sectionTile]).
enum _SectionKind { registered, cloud, invitable }

/// Секция виртуализированного списка: заголовок + её плитки. Виджеты строятся
/// лениво в itemBuilder по плоскому индексу (план 01-contacts-loading, шаг 4).
class _ContactsSection {
  final String header;
  final _SectionKind kind;
  final List<ContactItem> items;

  const _ContactsSection({required this.header, required this.kind, required this.items});
}
