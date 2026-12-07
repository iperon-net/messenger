import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../split_layout.dart';
import '../../chats/chats_mapping.dart';
import '../../chats/reactions.dart';
import '../../chats/slow_mode.dart';
import '../../components.dart';
import '../../cubit.dart';
import '../../utils.dart';
import '../../di.dart';
import '../../i18n/translations.g.dart';
import '../../platform.dart';
import '../../models.dart' as models;
import '../../themes.dart';
import 'chat_common.dart';
import 'secret_chat_common.dart';
import 'chat_admins_material.dart';
import 'chat_banned_material.dart';
import 'chat_create_form_material.dart';
import 'chat_create_members_material.dart';
import 'chat_invite_links_material.dart';
import 'chat_join_requests_material.dart';
import 'chat_info_common.dart';
import 'chat_mute.dart';
import 'chat_no_forwards.dart';
import 'chat_ttl.dart';
import 'community_common.dart';
import 'community_material.dart';
import 'chat_actions_material.dart';
import '../profile/profile_material.dart';
import '../report/report_common.dart';
import '../report/report_material.dart';

/// Профиль чата (Android) — тап по шапке окна чата. Результат — что сделать в
/// чате: поиск или переход к сообщению.
/// У личного чата с собеседником — его профиль пользователя
/// ([ProfileMaterial]) на том же cubit чата.
Future<ChatInfoResult?> showChatInfoMaterial(BuildContext context, ChatCubit cubit) {
  final chat = cubit.state.chat;
  return Navigator.of(context).push<ChatInfoResult>(
    FullSwipeBackRoute(
      builder: (_) => chat != null && chatInfoIsUser(chat)
          ? MultiBlocProvider(
              providers: [
                BlocProvider.value(value: cubit),
                BlocProvider(
                  create: (_) => ProfileCubit()
                    ..initialization(
                      userID: idBytes(chat.peerUserID),
                      locale: context.read<CommonCubit>().state.settingsDevice.locale ?? AppLocale.en,
                      demo: context.read<CommonCubit>().state.settingsDevice.chatsDemo,
                      chatID: chat.id,
                    ),
                ),
              ],
              child: const ProfileMaterial(fromChat: true),
            )
          : BlocProvider.value(value: cubit, child: const ChatInfoMaterial()),
    ),
  );
}

/// «Звук» в профиле: заглушённый — включить сразу, иначе — «Заглушить на…».
Future<void> toggleChatMuteMaterial(BuildContext context, models.Chat chat) async {
  final cubit = context.read<ChatCubit>();
  if (chat.muted) return cubit.setMuted(false);
  final choice = await pickChatMute(context);
  if (choice != null) await cubit.setMuted(true, until: chatMuteUntil(choice));
}

/// Аватар, название и статус, кнопки «Звук» / «Поиск», «О себе» / описание
/// и @username, для админа — «Реакции», вкладки «Участники / Медиа / Файлы /
/// Ссылки / Голосовые», внизу — «Удалить чат» / «Покинуть группу».
class ChatInfoMaterial extends StatefulWidget {
  const ChatInfoMaterial({super.key});

  @override
  State<ChatInfoMaterial> createState() => _ChatInfoMaterialState();
}

class _ChatInfoMaterialState extends State<ChatInfoMaterial> {
  /// «Начать секретный чат» в «Ещё» — для собеседника [_secretCheckedFor]
  /// (проверка асинхронная: флаги и Premium из кэша).
  bool _secretAvailable = false;
  String? _secretCheckedFor;

  void _checkSecret(models.Chat chat) {
    if (chat.type != models.ChatType.private || chat.peerUserID.isEmpty || chat.peerUserID == _secretCheckedFor) return;
    _secretCheckedFor = chat.peerUserID;
    secretChatAvailable(getIt.get<Utils>().hexToBytes(chat.peerUserID)).then((available) {
      if (mounted && available != _secretAvailable) setState(() => _secretAvailable = available);
    });
  }

  ChatInfoTab? _tab;
  final _scroll = ScrollController();

  /// Открыта вкладка «Участники» — догружать страницы при прокрутке.
  bool _membersTab = false;

  /// Поиск по «Участникам».
  final _memberSearch = TextEditingController();

  /// Страница сообщества: AppBar прозрачный поверх обложки, пока обложка не
  /// уехала под него.
  bool _overCover = true;

  @override
  void initState() {
    super.initState();
    context.read<ChatCubit>()
      ..loadMembers()
      ..loadMemberPage();
    _scroll.addListener(() {
      final over = _scroll.offset < CommunityCover.height - kToolbarHeight;
      if (over != _overCover) setState(() => _overCover = over);
      // У конца «Участников» — следующая страница.
      if (_membersTab && _scroll.position.extentAfter < 600) context.read<ChatCubit>().loadMemberPage(more: true);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _memberSearch.dispose();
    super.dispose();
  }

  /// «Ещё»: шторка — «Автоудаление сообщений» (личный чат) и удалить /
  /// покинуть; выбор у пункта — следующей шторкой.
  Future<void> _more(BuildContext context, models.Chat chat) async {
    final t = context.t;
    final error = Theme.of(context).colorScheme.error;
    final action = await showActionsMaterial<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Секретный чат с собеседником (как «Начать секретный чат» в Telegram).
            if (chat.type == models.ChatType.private && _secretAvailable)
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(t.secretChat.start),
                onTap: () => Navigator.of(sheetContext).pop('secret'),
              ),
            if (chat.type == models.ChatType.private)
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: Text(t.chatTtl.titleLong),
                subtitle: Text(chatTTLLabel(t, chat.ttlPeriod)),
                onTap: () => Navigator.of(sheetContext).pop('ttl'),
              ),
            // Защита содержимого: включить; включил я — снять; собеседник — попросить.
            if (chat.type == models.ChatType.private)
              ListTile(
                leading: Icon(chat.noForwards ? Icons.lock_open_outlined : Icons.shield_outlined),
                title: Text(chatNoForwardsActionLabel(t, noForwards: chat.noForwards, mine: chat.noForwardsMine)),
                onTap: () => Navigator.of(sheetContext).pop('noForwards'),
              ),
            if (ReportTarget.fromChat(chat) != null)
              ListTile(
                leading: Icon(Icons.flag_outlined, color: error),
                title: Text(t.report.title, style: TextStyle(color: error)),
                onTap: () => Navigator.of(sheetContext).pop('report'),
              ),
            if (!chat.announcements)
              ListTile(
                leading: Icon(chatInfoDeletes(chat) ? Icons.delete_outline : Icons.logout, color: error),
                title: Text(chatLeaveLabel(t, chat), style: TextStyle(color: error)),
                onTap: () => Navigator.of(sheetContext).pop('leave'),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    switch (action) {
      case 'ttl':
        final cubit = context.read<ChatCubit>();
        final period = await pickChatTTLMaterial(context, chat.ttlPeriod);
        if (period != null && period != chat.ttlPeriod && context.mounted) await setChatTTL(context, cubit, period);
      case 'noForwards':
        await setChatNoForwards(context, context.read<ChatCubit>(), !chat.noForwards);
      case 'leave':
        await _leave(context, chat);
      case 'secret':
        await startSecretChat(context, getIt.get<Utils>().hexToBytes(chat.peerUserID));
      case 'report':
        final report = ReportTarget.fromChat(chat);
        if (report != null) await showReportMaterial(context, report);
    }
  }

  Future<void> _leave(BuildContext context, models.Chat chat) async {
    // Личный — с выбором «и у собеседника» (как в списке чатов).
    if (chat.type == models.ChatType.private) {
      final forEveryone = await askDeleteChatMaterial(context, chat);
      if (forEveryone == null || !context.mounted) return;
      if (!await context.read<ChatCubit>().deleteChat(forEveryone: forEveryone)) return;
      if (context.mounted) context.go(chatLeaveRoute(chat));
      return;
    }
    final confirm = chatLeaveConfirm(context.t, chat);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(confirm.title),
        content: confirm.message == null ? null : Text(confirm.message!),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(dialogContext.t.common.cancel)),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Theme.of(dialogContext).colorScheme.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(chatLeaveLabel(dialogContext.t, chat)),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !context.mounted) return;
    // Без сети чат не удалён — остаёмся (окно чата покажет «Нет соединения»).
    if (!await context.read<ChatCubit>().deleteChat()) return;
    if (context.mounted) context.go(chatLeaveRoute(chat));
  }

  /// «Как в сообществе»: вернуть чату сообщества его настройки по умолчанию.
  Future<void> _resetToCommunity(BuildContext context) async {
    final t = context.t.screenChatInfo;
    final cubit = context.read<ChatCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.communityDefaultsTitle),
        content: Text(t.communityDefaultsMessage),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(dialogContext.t.common.cancel)),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(t.communityDefaultsReset)),
        ],
      ),
    );
    if (confirmed ?? false) await cubit.resetToCommunity();
  }

  /// Тап по участнику: «Написать сообщение»; с правом блокировать (для
  /// «Чтения» / «Записи») — роль, «Исключить», «Заблокировать»; с правом
  /// назначать админов — «Назначить админом» / «Права админа».
  Future<void> _memberActions(BuildContext context, models.Chat chat, models.ChatMember member) async {
    if (member.isSelf) return;
    final t = context.t.screenChatInfo;
    final cubit = context.read<ChatCubit>();
    final error = Theme.of(context).colorScheme.error;
    final members = cubit.state.members;
    // Роли, исключение и админы — демо и группы на сервере (подэтап 3.2).
    final roles = chatRolesEnabled(cubit.features);
    final manage = roles && canRestrictMember(chat, members, member);
    final promote = roles && canPromoteMember(chat, members, member);
    final ban = roles && canBanMember(chat, members, member);
    final action = await showActionsMaterial<String>(
      context: context,
      builder: (sheetContext) {
        Widget item(List<List<dynamic>> icon, String title, String value, {bool destructive = false}) => ListTile(
          leading: HugeIcon(icon: icon, color: destructive ? error : null),
          title: Text(title, style: destructive ? TextStyle(color: error) : null),
          onTap: () => Navigator.of(sheetContext).pop(value),
        );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(member.name, style: Theme.of(sheetContext).textTheme.titleMedium),
              ),
              item(HugeIcons.strokeRoundedMessage01, t.sendMessage, 'message'),
              if (promote) item(HugeIcons.strokeRoundedUserStar01, promoteMemberLabel(sheetContext.t, chat, member), 'admin'),
              if (manage) ...[
                item(
                  member.role == models.ChatRole.reader ? HugeIcons.strokeRoundedPencilEdit02 : HugeIcons.strokeRoundedView,
                  member.role == models.ChatRole.reader ? t.allowWriting : t.makeReadOnly,
                  'role',
                ),
                item(HugeIcons.strokeRoundedUserRemove01, t.removeMember, 'remove', destructive: true),
                if (ban) item(HugeIcons.strokeRoundedUserBlock01, t.banMember, 'ban', destructive: true),
              ],
            ],
          ),
        );
      },
    );
    if (!context.mounted) return;
    Future<bool> confirm(String title, String message, String label) async =>
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(dialogContext.t.common.cancel)),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Theme.of(dialogContext).colorScheme.error),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(label),
              ),
            ],
          ),
        ) ??
        false;
    switch (action) {
      case 'message':
        final chatID = await cubit.privateChatWith(member);
        if (chatID != null && chatID.isNotEmpty && context.mounted) {
          // Поверх профиля / сообщества — «назад» вернёт туда.
          await openChat(context, '/chats/chat/$chatID');
        }
      case 'admin':
        await showChatAdminRightsMaterial(context, cubit, member);
      case 'role':
        await cubit.setMemberRole(member, member.role == models.ChatRole.reader ? models.ChatRole.writer : models.ChatRole.reader);
      case 'remove':
        final text = memberRemoveConfirm(context.t, chat, member, ban: false);
        if (await confirm(text.title, text.message, t.removeMember)) {
          await cubit.removeMember(member);
        }
      case 'ban':
        final text = memberRemoveConfirm(context.t, chat, member, ban: true);
        if (await confirm(text.title, text.message, t.banMember)) {
          await cubit.removeMember(member, ban: true);
        }
    }
  }

  /// Тап по участнику — его профиль; действия (написать, роль, исключить) —
  /// по удержанию. В демо у людей нет настоящих userID — действия по тапу.
  bool get _demo => context.read<CommonCubit>().state.settingsDevice.chatsDemo;

  Future<void> _memberTap(BuildContext context, models.Chat chat, models.ChatMember member) async {
    if (member.isSelf) return;
    if (_demo) return _memberActions(context, chat, member);
    await openUserProfile(context, member.id);
  }

  Widget Function(models.ChatMember member, Widget row)? _memberLongPress(BuildContext context, models.Chat chat) =>
      _demo ? null : (member, row) => GestureDetector(onLongPress: () => _memberActions(context, chat, member), child: row);

  /// «Добавить участников» (админ): выбор из контактов, кроме участников.
  Future<void> _addMembers(BuildContext context) async {
    final cubit = context.read<ChatCubit>();
    final demo = context.read<CommonCubit>().state.settingsDevice.chatsDemo;
    final exclude = {for (final m in cubit.state.members) m.id};
    await Navigator.of(context).push<void>(
      FullSwipeBackRoute(
        builder: (routeContext) => BlocProvider(
          create: (_) => ChatCreateCubit()..initialization(demo: demo, type: models.ChatType.group, exclude: exclude),
          child: ChatCreateMembersMaterial(
            onDone: (selected) {
              Navigator.of(routeContext).pop();
              cubit.addMembers(selected);
            },
          ),
        ),
      ),
    );
  }

  void _copy(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t.screenChat.copied)));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = dark ? ThemesCupertino.groupedCard.darkColor : ThemesCupertino.groupedCard.color;
    return BlocBuilder<ChatCubit, ChatState>(
      builder: (context, state) {
        final chat = state.chat;
        if (chat != null) _checkSecret(chat);
        final tabs = chat == null ? const <ChatInfoTab>[] : chatInfoTabs(chat);
        final tab = tabs.contains(_tab) ? _tab! : (tabs.firstOrNull ?? ChatInfoTab.media);
        _membersTab = tab == ChatInfoTab.members;
        final subtitle = chat == null ? null : chatSubtitle(t, chat);
        final community = chat?.type == models.ChatType.community;
        // У сообщества — обложка под AppBar: он прозрачный, «назад» и
        // «Изменить» — «стёкла» поверх обложки, пока она видна.
        final onCover = community && _overCover;
        final canEdit = chat != null && chatInfoCanEdit(chat, state.members);
        // Реакции, медленный режим — с сообщениями в группе (3.4); ссылки и
        // заявки — с вступлением (3.3) и правом приглашать (демо с каналами и
        // сообществами — по своим правилам).
        final features = context.read<ChatCubit>().features;
        final extras = features.groupExtras;
        final demoRules = features.demoRules;
        final invites = chat != null && (demoRules ? !chat.inCommunity : chatInfoShowsInvites(chat, features, state.members));
        final requests =
            chat != null &&
            (demoRules
                ? (!chat.inCommunity || chat.joinMode == models.ChatJoinMode.request)
                : chatInfoShowsInvites(chat, features, state.members));
        return Scaffold(
          backgroundColor: scheme.surfaceContainerLow,
          extendBodyBehindAppBar: community,
          appBar: AppBar(
            backgroundColor: onCover ? Colors.transparent : scheme.surfaceContainerLow,
            foregroundColor: onCover ? Colors.white : null,
            scrolledUnderElevation: 0,
            systemOverlayStyle: onCover ? SystemUiOverlayStyle.light : null,
            leading: onCover
                ? Center(
                    child: CoverGlassButton(
                      label: MaterialLocalizations.of(context).backButtonTooltip,
                      onTap: () => Navigator.of(context).maybePop(),
                      child: const Icon(Icons.arrow_back),
                    ),
                  )
                : null,
            // Обложка уехала — название сообщества в AppBar.
            title: community && !onCover ? Text(chat!.title) : null,
            // «Изменить» — админу группы / канала / сообщества.
            actions: [
              if (canEdit && onCover)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: CoverGlassButton(
                    label: t.common.edit,
                    onTap: () => showChatEditMaterial(context, chat),
                    child: const HugeIcon(icon: HugeIcons.strokeRoundedPencilEdit02, color: Colors.white, size: 20),
                  ),
                )
              else if (canEdit)
                IconButton(
                  tooltip: t.common.edit,
                  onPressed: () => showChatEditMaterial(context, chat),
                  icon: const HugeIcon(icon: HugeIcons.strokeRoundedPencilEdit02),
                ),
            ],
          ),
          body: chat == null
              ? const SizedBox.shrink()
              : CustomScrollView(
                  controller: _scroll,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverList.list(
                      children: [
                        if (community)
                          CommunityCover(
                            chat: chat,
                            subtitle: subtitle?.text ?? '',
                            accentColor: scheme.primary,
                            accentForeground: scheme.onPrimary,
                          )
                        else ...[
                          Center(
                            child: ChatInfoAvatar(chat: chat, accentColor: scheme.primary, accentForeground: scheme.onPrimary),
                          ),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    ChatTileContent.title(t, chat),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.headlineSmall,
                                  ),
                                ),
                                if (chat.verified) VerifiedBadge(color: scheme.primary, size: 20),
                              ],
                            ),
                          ),
                          if (subtitle != null && subtitle.text.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                subtitle.text,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: subtitle.active ? scheme.primary : scheme.onSurfaceVariant),
                              ),
                            ),
                        ],
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            children: [
                              // Звонок — только собеседнику личного чата (в демо
                              // peerUserID пуст: звонить некому); на десктопе
                              // звонков пока нет.
                              if (chat.peerUserID.isNotEmpty && AppPlatform.hasCalls) ...[
                                ChatInfoActionButton(
                                  icon: HugeIcons.strokeRoundedCall02,
                                  label: t.screenChatInfo.call,
                                  color: scheme.primary,
                                  background: card,
                                  onTap: () => chatInfoCall(chat, video: false),
                                ),
                                ChatInfoActionButton(
                                  icon: HugeIcons.strokeRoundedVideo01,
                                  label: t.screenChatInfo.video,
                                  color: scheme.primary,
                                  background: card,
                                  onTap: () => chatInfoCall(chat, video: true),
                                ),
                              ],
                              if (!chat.isSelf)
                                ChatInfoActionButton(
                                  // Значок — текущее состояние: звук включён / выключен.
                                  icon: chat.muted ? HugeIcons.strokeRoundedNotificationOff01 : HugeIcons.strokeRoundedNotification01,
                                  // Заглушён на время — «до 18:30» вместо «Звук».
                                  label: chat.muted && chat.mutedUntil != null
                                      ? chatMutedUntilLabel(t, chat.mutedUntil!)
                                      : t.screenChatInfo.sound,
                                  color: scheme.primary,
                                  background: card,
                                  onTap: () => toggleChatMuteMaterial(context, chat),
                                ),
                              // У сообщества своей ленты нет — искать негде.
                              if (!community)
                                ChatInfoActionButton(
                                  icon: HugeIcons.strokeRoundedSearch01,
                                  label: t.screenChatInfo.search,
                                  color: scheme.primary,
                                  background: card,
                                  onTap: () => Navigator.of(context).pop(const ChatInfoResult.search()),
                                ),
                              // «Ещё» (как в Telegram): автоудаление и удалить / покинуть
                              // (канал объявлений покидают только вместе с сообществом).
                              if (!chat.isSelf && chat.isMember && (chat.type == models.ChatType.private || !chat.announcements))
                                ChatInfoActionButton(
                                  icon: HugeIcons.strokeRoundedMoreHorizontal,
                                  label: t.screenChatInfo.more,
                                  color: scheme.primary,
                                  background: card,
                                  onTap: () => _more(context, chat),
                                ),
                            ],
                          ),
                        ),
                        if (chat.about.isNotEmpty || chat.linkPath.isNotEmpty || (community && communityHasContacts(chat)))
                          Card(
                            margin: const EdgeInsets.fromLTRB(12, 16, 12, 0),
                            color: card,
                            child: Column(
                              children: [
                                if (chat.about.isNotEmpty)
                                  ListTile(
                                    leading: HugeIcon(icon: HugeIcons.strokeRoundedInformationCircle, color: scheme.onSurfaceVariant),
                                    title: Text(chat.about),
                                    subtitle: Text(
                                      chat.type == models.ChatType.private ? t.screenChatInfo.about : t.screenChatInfo.description,
                                    ),
                                    onTap: () => _copy(context, chat.about),
                                  ),
                                // Сообщество: телефон и адрес — под описанием.
                                if (community) ...communityContactTilesMaterial(context, chat),
                                if (chat.linkPath.isNotEmpty)
                                  chat.type == models.ChatType.private
                                      ? ListTile(
                                          leading: HugeIcon(icon: HugeIcons.strokeRoundedAt, color: scheme.onSurfaceVariant),
                                          title: Text('@${chat.username}'),
                                          subtitle: Text(t.screenChatInfo.username),
                                          onTap: () => _copy(context, '@${chat.username}'),
                                        )
                                      : ListTile(
                                          leading: HugeIcon(icon: HugeIcons.strokeRoundedLink01, color: scheme.onSurfaceVariant),
                                          title: Text('iperon.net/${chat.linkPath}'),
                                          subtitle: Text(t.screenChatInfo.link),
                                          onTap: () => _copy(context, 'https://iperon.net/${chat.linkPath}'),
                                        ),
                              ],
                            ),
                          ),
                        if (community && !chat.isMember)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
                            child: FilledButton(
                              onPressed: chat.joinRequested ? null : () => context.read<ChatCubit>().join(),
                              child: Text(
                                chat.joinRequested
                                    ? t.screenChat.requestSent
                                    : (chat.joinMode == models.ChatJoinMode.request
                                          ? t.screenChat.requestJoin
                                          : t.screenChatInfo.joinCommunity),
                              ),
                            ),
                          ),
                        if (community && chat.isMember) CommunityChatsMaterial(community: chat, chats: state.communityChats, card: card),
                        if (chat.canManage && chat.type != models.ChatType.private && chatRolesEnabled(features))
                          Card(
                            margin: const EdgeInsets.fromLTRB(12, 16, 12, 0),
                            color: card,
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                // У чатов сообщества своих ссылок и блокировок нет —
                                // вступают и блокируются через сообщество.
                                // Реакции и медленный режим — на сервере в 3.4.
                                if (invites)
                                  ListTile(
                                    leading: HugeIcon(icon: HugeIcons.strokeRoundedLink01, color: scheme.onSurfaceVariant),
                                    title: Text(t.screenChatInvites.inviteLinks),
                                    onTap: () => showChatInviteLinksMaterial(context, chat.id),
                                  ),
                                if (requests)
                                  ListTile(
                                    leading: HugeIcon(icon: HugeIcons.strokeRoundedUserAdd01, color: scheme.onSurfaceVariant),
                                    title: Text(t.screenChatInvites.joinRequests),
                                    trailing: chat.pendingRequests > 0 ? Badge(label: Text('${chat.pendingRequests}')) : null,
                                    onTap: () => showChatJoinRequestsMaterial(context, chat.id),
                                  ),
                                if (extras)
                                  ListTile(
                                    leading: HugeIcon(icon: HugeIcons.strokeRoundedSmile, color: scheme.onSurfaceVariant),
                                    title: Text(t.screenChatInfo.reactions),
                                    trailing: Text(reactionsSummary(t, chat), style: TextStyle(color: scheme.onSurfaceVariant)),
                                    onTap: () => Navigator.of(context).push(
                                      FullSwipeBackRoute<void>(
                                        builder: (_) => BlocProvider.value(
                                          value: context.read<ChatCubit>(),
                                          child: const ChatReactionsSettingsMaterial(),
                                        ),
                                      ),
                                    ),
                                  ),
                                if (extras && (chat.type == models.ChatType.group || chat.type == models.ChatType.community))
                                  ListTile(
                                    leading: HugeIcon(icon: HugeIcons.strokeRoundedTimer02, color: scheme.onSurfaceVariant),
                                    title: Text(t.screenChatInfo.slowMode),
                                    trailing: Text(slowModeLabel(t, chat.slowMode), style: TextStyle(color: scheme.onSurfaceVariant)),
                                    onTap: () => Navigator.of(context).push(
                                      FullSwipeBackRoute<void>(
                                        builder: (_) => BlocProvider.value(
                                          value: context.read<ChatCubit>(),
                                          child: const ChatSlowModeSettingsMaterial(),
                                        ),
                                      ),
                                    ),
                                  ),
                                ListTile(
                                  leading: HugeIcon(icon: HugeIcons.strokeRoundedUserStar01, color: scheme.onSurfaceVariant),
                                  title: Text(t.screenChatAdmins.admins),
                                  trailing: Text(
                                    '${state.members.where((m) => m.role == models.ChatRole.admin || m.role == models.ChatRole.owner).length}',
                                    style: TextStyle(color: scheme.onSurfaceVariant),
                                  ),
                                  onTap: () => showChatAdminsMaterial(context, context.read<ChatCubit>()),
                                ),
                                if (chatInfoShowsBanned(chat, state.members))
                                  ListTile(
                                    leading: HugeIcon(icon: HugeIcons.strokeRoundedUserBlock01, color: scheme.onSurfaceVariant),
                                    title: Text(t.screenChatInfo.banned),
                                    trailing: state.banned.isEmpty
                                        ? null
                                        : Text('${state.banned.length}', style: TextStyle(color: scheme.onSurfaceVariant)),
                                    onTap: () => showChatBannedMaterial(context, context.read<ChatCubit>()),
                                  ),
                                // Чат сообщества: какие настройки по умолчанию свои.
                                if (communityOverridesText(t, chat) case final own?)
                                  ListTile(
                                    leading: HugeIcon(icon: HugeIcons.strokeRoundedArrowTurnBackward, color: scheme.onSurfaceVariant),
                                    title: Text(t.screenChatInfo.communityDefaults),
                                    subtitle: Text(own),
                                    onTap: () => _resetToCommunity(context),
                                  ),
                              ],
                            ),
                          ),
                        // Вкладки — полосой над карточкой (как папки на «Чатах»: при
                        // переполнении листается по горизонтали), содержимое — карточкой.
                        if (tabs.length > 1)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                            child: ChatFolderTabsMaterial(
                              tabs: [for (final item in tabs) ChatFolderTab(title: chatInfoTabLabel(t, item, chat))],
                              selectedIndex: tabs.indexOf(tab),
                              onTap: (index) => setState(() => _tab = tabs[index]),
                            ),
                          ),
                      ],
                    ),
                    // Участники — ленивым списком со страницами (их могут быть сотни
                    // тысяч), остальные вкладки — карточкой целиком.
                    if (tab == ChatInfoTab.members)
                      ChatMembersSliver(
                        chat: chat,
                        members: state.memberPage,
                        loading: state.memberPageLoading,
                        query: state.memberQuery,
                        // Поиск — когда листать долго (скрытый список не админу —
                        // только админы, искать незачем).
                        search: !membersOnlyAdmins(chat) && (state.membersTotal > 20 || state.memberQuery.isNotEmpty)
                            ? SearchFieldMaterial(
                                controller: _memberSearch,
                                hintText: t.screenChatInfo.membersSearch,
                                onChanged: context.read<ChatCubit>().searchMembers,
                              )
                            : null,
                        loader: const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.5)),
                        style: ChatInfoStyle(
                          text: scheme.onSurface,
                          secondary: scheme.onSurfaceVariant,
                          accent: scheme.primary,
                          onAccent: scheme.onPrimary,
                          separator: scheme.outlineVariant,
                        ),
                        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(12)),
                        margin: EdgeInsets.fromLTRB(12, tabs.length > 1 ? 0 : 16, 12, 0),
                        onMemberTap: (member) => _memberTap(context, chat, member),
                        memberWrapper: _memberLongPress(context, chat),
                        onAddMembers: canAddMembers(chat, context.read<ChatCubit>().features, state.members)
                            ? () => _addMembers(context)
                            : null,
                      )
                    else if (tabs.isNotEmpty)
                      SliverToBoxAdapter(
                        child: Card(
                          margin: EdgeInsets.fromLTRB(12, tabs.length > 1 ? 0 : 16, 12, 0),
                          color: card,
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ChatInfoTabContent(
                                tab: tab,
                                chat: chat,
                                messages: state.messages,
                                members: state.members,
                                style: ChatInfoStyle(
                                  text: scheme.onSurface,
                                  secondary: scheme.onSurfaceVariant,
                                  accent: scheme.primary,
                                  onAccent: scheme.onPrimary,
                                  separator: scheme.outlineVariant,
                                ),
                                onOpenMessage: (id) => Navigator.of(context).pop(ChatInfoResult.goTo(id)),
                                onMemberTap: (member) => _memberTap(context, chat, member),
                                memberWrapper: _memberLongPress(context, chat),
                                onAddMembers: canAddMembers(chat, context.read<ChatCubit>().features, state.members)
                                    ? () => _addMembers(context)
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom)),
                  ],
                ),
        );
      },
    );
  }
}

/// Кнопка под шапкой профиля: значок и подпись на карточке; все кнопки ряда —
/// одной ширины.
class ChatInfoActionButton extends StatelessWidget {
  /// HugeIcons.* (сырые данные пути, не IconData).
  final List<List<dynamic>> icon;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  const ChatInfoActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 9),
              child: Column(
                children: [
                  HugeIcon(icon: icon, size: 24, strokeWidth: 1.8, color: color),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Профиль чата → «Реакции» (Android, админ): все / некоторые (сетка эмодзи)
/// / никаких. Сохраняется сразу.
class ChatReactionsSettingsMaterial extends StatelessWidget {
  const ChatReactionsSettingsMaterial({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenChatInfo;
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = dark ? ThemesCupertino.groupedCard.darkColor : ThemesCupertino.groupedCard.color;
    return BlocBuilder<ChatCubit, ChatState>(
      builder: (context, state) {
        final chat = state.chat;
        final cubit = context.read<ChatCubit>();
        final mode = chat?.reactionsMode ?? models.ChatReactionsMode.all;
        final selected = chat?.reactions ?? const <String>[];
        final atLimit = selected.length >= maxSomeReactions;
        void setMode(models.ChatReactionsMode? value) {
          if (value == null) return;
          // «Некоторые» впервые — начинаем с набора личных чатов.
          cubit.setChatReactions(value, value == models.ChatReactionsMode.some && selected.isEmpty ? privateChatReactions : selected);
        }

        return Scaffold(
          backgroundColor: scheme.surfaceContainerLow,
          appBar: AppBar(title: Text(t.reactions)),
          body: ListView(
            padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
            children: [
              Card(
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                color: card,
                child: RadioGroup<models.ChatReactionsMode>(
                  groupValue: mode,
                  onChanged: setMode,
                  child: Column(
                    children: [
                      RadioListTile(value: models.ChatReactionsMode.all, title: Text(t.reactionsAll)),
                      RadioListTile(value: models.ChatReactionsMode.some, title: Text(t.reactionsSome)),
                      RadioListTile(value: models.ChatReactionsMode.none, title: Text(t.reactionsNone)),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: Text(t.reactionsFooter, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
              ),
              if (mode == models.ChatReactionsMode.some) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 6),
                  child: Text(
                    t.reactionsPick,
                    style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600),
                  ),
                ),
                Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: card,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: ReactionsChips(
                      selected: selected,
                      highlight: scheme.primary,
                      addLabel: t.reactionsPickAdd,
                      onRemove: (emoji) => setSomeReaction(cubit, selected, emoji),
                      onAdd: atLimit ? null : () => pickSomeReaction(context, cubit, selected),
                    ),
                  ),
                ),
                // Лимит набран — вместо «Добавить» подпись о нём.
                if (atLimit)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                    child: Text(
                      t.reactionsPickLimit(n: maxSomeReactions),
                      style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                  ),
              ],
              if (chat?.type == models.ChatType.channel && mode != models.ChatReactionsMode.none) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 6),
                  child: Text(
                    t.maxReactions,
                    style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600),
                  ),
                ),
                Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: card,
                  child: _MaxReactionsSlider(
                    value: chat!.maxReactions,
                    onChanged: (value) => cubit.setChatReactions(mode, selected, maxReactions: value),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  child: Text(t.maxReactionsFooter, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Ползунок «Максимум реакций под постом» (1–11, с делениями и значением над
/// бегунком); сохраняется, когда палец отпущен.
class _MaxReactionsSlider extends StatefulWidget {
  final int value;

  /// Сохранить; `false` — не сохранилось (нет сети / отказ — экран уже
  /// объяснил): бегунок возвращается к сохранённому значению.
  final Future<bool> Function(int value) onChanged;

  const _MaxReactionsSlider({required this.value, required this.onChanged});

  @override
  State<_MaxReactionsSlider> createState() => _MaxReactionsSliderState();
}

class _MaxReactionsSliderState extends State<_MaxReactionsSlider> {
  late double _value = widget.value.toDouble();

  @override
  void didUpdateWidget(_MaxReactionsSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _value = widget.value.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Slider(
              value: _value,
              min: 1,
              max: maxReactionsPerPost.toDouble(),
              divisions: maxReactionsPerPost - 1,
              label: '${_value.round()}',
              onChanged: (value) => setState(() => _value = value),
              onChangeEnd: (value) async {
                if (!await widget.onChanged(value.round()) && mounted) setState(() => _value = widget.value.toDouble());
              },
            ),
          ),
          SizedBox(
            width: 28,
            child: Text('${_value.round()}', textAlign: TextAlign.end, style: Theme.of(context).textTheme.titleMedium),
          ),
        ],
      ),
    );
  }
}

/// Профиль чата → «Медленный режим» (Android, админ группы/сообщества): выкл.
/// или интервал. Сохраняется сразу.
class ChatSlowModeSettingsMaterial extends StatelessWidget {
  const ChatSlowModeSettingsMaterial({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = dark ? ThemesCupertino.groupedCard.darkColor : ThemesCupertino.groupedCard.color;
    return BlocBuilder<ChatCubit, ChatState>(
      builder: (context, state) {
        return Scaffold(
          backgroundColor: scheme.surfaceContainerLow,
          appBar: AppBar(title: Text(t.screenChatInfo.slowMode)),
          body: ListView(
            padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
            children: [
              Card(
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                color: card,
                child: RadioGroup<int>(
                  groupValue: state.chat?.slowMode ?? 0,
                  onChanged: (seconds) {
                    if (seconds != null) context.read<ChatCubit>().setSlowMode(seconds);
                  },
                  child: Column(
                    children: [
                      for (final seconds in slowModeOptions) RadioListTile(value: seconds, title: Text(slowModeLabel(t, seconds))),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: Text(t.screenChatInfo.slowModeFooter, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
              ),
            ],
          ),
        );
      },
    );
  }
}
