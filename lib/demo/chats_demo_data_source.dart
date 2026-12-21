import 'dart:async';
import 'dart:io';
import 'dart:math';

import '../chats/chats_data_source.dart';
import '../auth.dart';
import '../chats/invite_link.dart';
import '../di.dart';
import '../repositories.dart';
import '../chats/member_search.dart';
import '../chats/message_formatting.dart';
import '../chats/reactions.dart';
import '../chats/reactions_list.dart';
import '../chats/read_receipts.dart';
import '../chats/users_search.dart';
import '../models.dart' as models;
import '../chats/chats_mapping.dart';
import '../chats/edit_media.dart';
import '../i18n/translations.g.dart';
import '../protobuf/protos/chats_v1.pb.dart' as pb;

/// Фейковые чаты и папки для UX-демо (флаг «Демо чатов» на экране
/// «Разработчик»). Состояние живёт в памяти процесса — одно на всё приложение,
/// чтобы список и «Архив» показывали одно и то же. Пока есть подписчики,
/// имитирует жизнь: кто-то печатает, приходят новые сообщения, наши исходящие
/// становятся прочитанными.
class ChatsDemoDataSource implements ChatsDataSource {
  ChatsDemoDataSource._() {
    _chats = [for (final c in _seedChats()) _withProfile(c)];
    _folders = _seedFolders();
  }

  static final ChatsDemoDataSource instance = ChatsDemoDataSource._();

  final _random = Random();
  late List<models.Chat> _chats;
  late List<models.ChatFolder> _folders;

  late final StreamController<List<models.Chat>> _chatsController = StreamController.broadcast(
    onListen: _startSimulation,
    onCancel: _stopSimulation,
  );
  final _foldersController = StreamController<List<models.ChatFolder>>.broadcast();

  Timer? _timer;

  @override
  ChatsFeatures get features => const ChatsFeatures.all();

  @override
  Stream<List<models.Chat>> watchChats() async* {
    yield _present();
    yield* _chatsController.stream;
  }

  void _emit() => _chatsController.add(_present());

  /// Чаты для подписчиков: строки сообществ — сводкой по их чатам, где мы
  /// участник (см. «Сообщества» в docs/plans/chats-groups-channels.md):
  /// последнее сообщение с подписью «Группа › Отправитель» и суммарные
  /// непрочитанные без заглушённых чатов.
  List<models.Chat> _present() {
    final byCommunity = <String, List<models.Chat>>{};
    for (final c in _chats) {
      if (c.inCommunity && c.isMember) (byCommunity[c.communityID] ??= []).add(c);
    }
    return [
      for (final c in _chats)
        if (c.type == models.ChatType.community) _summary(c, byCommunity[c.id] ?? const []) else _effective(c),
    ];
  }

  models.Chat _summary(models.Chat community, List<models.Chat> chats) {
    models.Chat? latest;
    for (final c in chats) {
      final date = c.lastMessage?.date;
      if (date != null && (latest == null || date.isAfter(latest.lastMessage!.date))) latest = c;
    }
    final audible = chats.where((c) => !c.muted);
    return community.copyWith(
      lastMessage: latest == null
          ? community.lastMessage
          : latest.lastMessage!.copyWith(chatTitle: latest.announcements ? '' : latest.title),
      unreadCount: audible.fold<int>(0, (sum, c) => sum + c.unreadCount),
      unreadMentions: audible.fold<int>(0, (sum, c) => sum + c.unreadMentions),
    );
  }

  /// Чаты сообщества [communityID]: канал объявлений первым.
  List<models.Chat> _communityChats(String communityID) => [
    ..._chats.where((c) => c.communityID == communityID && c.announcements),
    ..._chats.where((c) => c.communityID == communityID && !c.announcements),
  ];

  @override
  Stream<List<models.ChatFolder>> watchFolders() async* {
    yield _folders;
    yield* _foldersController.stream;
  }

  @override
  Future<void> setPinned(String chatID, bool pinned) async => _update(chatID, (c) => c.copyWith(pinned: pinned));

  /// Таймеры «включить уведомления» для заглушённых на время.
  final _unmuteTimers = <String, Timer>{};

  @override
  Future<void> setMuted(String chatID, bool muted, {DateTime? until}) async {
    _unmuteTimers.remove(chatID)?.cancel();
    final timed = muted ? until : null;
    _update(chatID, (c) => c.copyWith(muted: muted, mutedUntil: timed));
    if (timed != null) {
      final delay = timed.difference(DateTime.now());
      _unmuteTimers[chatID] = Timer(delay.isNegative ? Duration.zero : delay, () => setMuted(chatID, false));
    }
  }

  /// Автоудаление: таймер чата и служебное «Вы включили автоудаление» (сами
  /// сообщения в демо не удаляются).
  @override
  Future<void> setTTL(String chatID, int period) async {
    final chat = _chat(chatID);
    if (chat == null || chat.ttlPeriod == period) return;
    _update(chatID, (c) => c.copyWith(ttlPeriod: period));
    if (_messages.containsKey(chatID)) {
      _setMessages(chatID, [
        ..._history(chatID),
        models.Message(
          id: _id(),
          chatID: chatID,
          outgoing: true,
          service: true,
          status: models.MessageStatus.read,
          date: DateTime.now(),
          ttlChange: period,
        ),
      ]);
    }
  }

  /// Защита содержимого: включаю / снимаю сам (запросов в демо нет —
  /// собеседник «соглашается» сразу), служебное в ленту.
  @override
  Future<void> setNoForwards(String chatID, bool enabled, {String requestID = ''}) async {
    final chat = _chat(chatID);
    if (chat == null || chat.noForwards == enabled) return;
    _update(chatID, (c) => c.copyWith(noForwards: enabled, noForwardsMine: enabled));
    if (_messages.containsKey(chatID)) {
      _setMessages(chatID, [
        ..._history(chatID),
        models.Message(
          id: _id(),
          chatID: chatID,
          outgoing: true,
          service: true,
          status: models.MessageStatus.read,
          date: DateTime.now(),
          noForwardsChange: enabled,
          noForwardsPrev: !enabled,
        ),
      ]);
    }
  }

  /// В архив / из архива — без закрепа (как сервер и Telegram).
  @override
  Future<void> setArchived(String chatID, bool archived) async => _update(chatID, (c) => c.copyWith(archived: archived, pinned: false));

  @override
  Future<void> setRead(String chatID, bool read) async {
    // Сообщество «прочитано» — прочитаны все его чаты.
    if (read && _chats.any((c) => c.id == chatID && c.type == models.ChatType.community)) {
      await readAll([chatID, for (final c in _communityChats(chatID)) c.id]);
      return;
    }
    // Упоминания остаются, пока их не увидят (readMentions), как в Telegram.
    _update(chatID, (c) => read ? c.copyWith(unreadCount: 0, markedUnread: false) : c.copyWith(markedUnread: true));
  }

  @override
  Future<void> readAll(List<String> chatIDs) async {
    // Сообщество в папке — и все его чаты.
    final ids = {
      ...chatIDs,
      for (final c in _chats)
        if (chatIDs.contains(c.communityID)) c.id,
    };
    _chats = [for (final c in _chats) ids.contains(c.id) ? c.copyWith(unreadCount: 0, unreadMentions: 0, markedUnread: false) : c];
    for (final id in ids) {
      for (final m in [...?_messages[id]]) {
        if (m.mentionUnread) _updateMessage(id, m.id, (m) => m.copyWith(mentionUnread: false));
      }
    }
    _emit();
  }

  @override
  Future<void> setChatReactions(String chatID, models.ChatReactionsMode mode, List<String> reactions, {int? maxReactions}) async {
    _update(chatID, (c) {
      final community = _communityOf(c);
      final same =
          community != null &&
          community.reactionsMode == mode &&
          (mode != models.ChatReactionsMode.some || _sameList(community.reactions, reactions));
      return _override(
        c.copyWith(reactionsMode: mode, reactions: reactions, maxReactions: maxReactions ?? c.maxReactions),
        models.ChatInheritedSetting.reactions,
        same,
      );
    });
  }

  static bool _sameList(List<String> a, List<String> b) => a.length == b.length && a.toSet().containsAll(b);

  @override
  Future<void> setSlowMode(String chatID, int seconds) async => _update(
    chatID,
    (c) => _override(c.copyWith(slowMode: seconds), models.ChatInheritedSetting.slowMode, _communityOf(c)?.slowMode == seconds),
  );

  /// Медленный режим: после нашей отправки следующее — не раньше чем через
  /// `slowMode` секунд (настоящий сервер ещё и отклонит слишком раннее).
  void _slowModeSent(String chatID) {
    final chat = _chat(chatID);
    if (chat == null || !_effective(chat).slowModeApplies) return;
    _update(chatID, (c) => c.copyWith(slowModeUntil: DateTime.now().add(Duration(seconds: chat.slowMode))));
  }

  final _members = <String, List<models.ChatMember>>{};

  /// id чатов, у которых изменились участники / роли / блокировки.
  final _membersController = StreamController<String>.broadcast();

  @override
  Stream<void> watchMembersChanged(String chatID) => _membersController.stream.where((id) => id == chatID);

  /// Участники [chatID] изменились; у сообщества — и во всех его чатах
  /// (владелец, админы и блокировки сообщества в них сквозные).
  void _membersChanged(String chatID) {
    _membersController.add(chatID);
    for (final c in _chats) {
      if (c.communityID == chatID) _membersController.add(c.id);
    }
  }

  /// Сообщество чата [chat] (`null` — чат не в сообществе).
  models.Chat? _communityOf(models.Chat chat) => chat.inCommunity ? _chats.where((c) => c.id == chat.communityID).firstOrNull : null;

  /// Наша роль в чате с учётом сообщества (см. «Настройки групп и каналов
  /// внутри сообщества» в docs/plans/chats-groups-channels.md): владелец и
  /// админы сообщества — владелец и админы во всех его чатах, владельцем чата
  /// сообщества может быть только владелец сообщества.
  models.ChatRole _roleIn(models.Chat chat) {
    final community = _communityOf(chat);
    if (community == null) return chat.myRole;
    if (community.myRole == models.ChatRole.owner || community.myRole == models.ChatRole.admin) return community.myRole;
    return chat.myRole == models.ChatRole.owner ? models.ChatRole.admin : chat.myRole;
  }

  /// Чат по id — каким его видят подписчики (см. [_effective]).
  models.Chat? _chat(String chatID) {
    final chat = _chats.where((c) => c.id == chatID).firstOrNull;
    return chat == null ? null : _effective(chat);
  }

  /// Чат сообщества с учётом сообщества — на лету: наша роль ([_roleIn]) и
  /// настройки по умолчанию от сообщества, кроме заданных своими
  /// ([models.Chat.overrides]). Обычный чат — как есть.
  models.Chat _effective(models.Chat chat) {
    final community = _communityOf(chat);
    if (community == null) return chat;
    bool own(models.ChatInheritedSetting setting) => chat.overrides.contains(setting);
    final group = chat.type == models.ChatType.group;
    final reactions = own(models.ChatInheritedSetting.reactions);
    return chat.copyWith(
      myRole: _roleIn(chat),
      defaultRole: group && !own(models.ChatInheritedSetting.defaultRole) ? community.defaultRole : chat.defaultRole,
      slowMode: group && !own(models.ChatInheritedSetting.slowMode) ? community.slowMode : chat.slowMode,
      reactionsMode: reactions ? chat.reactionsMode : community.reactionsMode,
      reactions: reactions ? chat.reactions : community.reactions,
      newcomerMediaDelay: own(models.ChatInheritedSetting.newcomerMediaDelay) ? chat.newcomerMediaDelay : community.newcomerMediaDelay,
      // Видимость списка участников — настройка только сообщества (у
      // каналов подписчиков видят админы, как обычно).
      membersHidden: group ? community.membersHidden : chat.membersHidden,
    );
  }

  /// Записать свою настройку [setting] чата сообщества: совпала с сообществом
  /// ([same]) — снова берётся от него, иначе — своя.
  models.Chat _override(models.Chat chat, models.ChatInheritedSetting setting, bool same) {
    if (!chat.inCommunity) return chat;
    final rest = chat.overrides.where((s) => s != setting).toList();
    return chat.copyWith(overrides: same ? rest : [...rest, setting]);
  }

  @override
  Future<void> resetToCommunity(String chatID) async => _update(chatID, (c) => c.copyWith(overrides: const []));

  /// Сколько «известных» участников отдаёт [members] сверх владельца, админов
  /// и нас — недавно активные (для упоминаний и выбора).
  static const _knownMembers = 200;

  /// Демо-список участников не длиннее (у больших сообществ `membersCount` —
  /// тысячи; остальные «за кадром»).
  static const _demoMembersLimit = 5000;

  @override
  Future<bool> refreshAdmins(String chatID) async => false;

  @override
  Future<List<models.ChatMember>> members(String chatID) async {
    final all = _byActivity(_allMembers(chatID));
    return all.take(_staffCount(all) + _knownMembers).toList();
  }

  @override
  Future<ChatMembersPage> membersPage(String chatID, {String cursor = '', int limit = 50, String query = ''}) async {
    final chat = _chat(chatID);
    if (chat == null) return const ChatMembersPage(members: [], nextCursor: '', total: 0);
    var all = _byActivity(_allMembers(chatID));
    // Скрытый список — не админу только владелец и админы (сервер не отдаёт
    // остальных).
    if (chat.membersHidden && !chat.canManage) all = all.take(_staffCount(all)).toList();
    final q = normalizeMemberQuery(query);
    if (q.isNotEmpty) {
      // По имени — только те, чьи имена знает клиент: «известные» и контакты.
      final named = {for (final m in all.take(_staffCount(all) + _knownMembers)) m.id, for (final c in _contacts()) c.id};
      all = all.where((m) => memberMatches(m, q, byName: named.contains(m.id))).toList();
    }
    final from = min(int.tryParse(cursor) ?? 0, all.length);
    final to = min(from + limit, all.length);
    await Future<void>.delayed(const Duration(milliseconds: 250)); // как запрос к серверу
    return ChatMembersPage(
      members: all.sublist(from, to),
      nextCursor: to < all.length ? '$to' : '',
      total: q.isNotEmpty || (chat.membersHidden && !chat.canManage) ? all.length : max(chat.membersCount, all.length),
    );
  }

  /// Все участники чата (у чата сообщества — с владельцем и админами
  /// сообщества): владелец и админы первыми.
  List<models.ChatMember> _allMembers(String chatID) {
    final chat = _chat(chatID);
    if (chat == null || chat.type == models.ChatType.private) return const [];
    final community = _communityOf(chat);
    return community == null ? _own(chat) : _inherit(community, _own(chat));
  }

  /// Владелец, админы (модераторы), затем по активности: в сети, потом по
  /// времени последнего визита (давно / скрыто — в конце).
  static List<models.ChatMember> _byActivity(List<models.ChatMember> members) {
    int rank(models.ChatMember m) => m.role == models.ChatRole.owner ? 0 : (m.role == models.ChatRole.admin ? 1 : 2);
    int seen(models.ChatMember m) => m.online || m.isSelf ? 1 << 62 : (m.lastSeen?.millisecondsSinceEpoch ?? 0);
    final indexed = members.indexed.toList()
      ..sort((a, b) {
        final byRank = rank(a.$2).compareTo(rank(b.$2));
        if (byRank != 0) return byRank;
        final bySeen = seen(b.$2).compareTo(seen(a.$2));
        return bySeen != 0 ? bySeen : a.$1.compareTo(b.$1);
      });
    return [for (final (_, m) in indexed) m];
  }

  static int _staffCount(List<models.ChatMember> members) =>
      members.where((m) => m.role == models.ChatRole.owner || m.role == models.ChatRole.admin).length;

  /// Участники чата [chat] — свои, без учёта сообщества.
  List<models.ChatMember> _ownByID(String chatID) {
    final chat = _chat(chatID);
    return chat == null || chat.type == models.ChatType.private ? const [] : _own(chat);
  }

  /// Участники чата сообщества: владелец и админы сообщества — с его ролью и
  /// правами (`fromCommunity`, в самом чате не меняются), остальные — свои,
  /// кроме заблокированных в сообществе. Свой «владелец» у чата сообщества
  /// невозможен — такой остаётся админом (модератором темы).
  List<models.ChatMember> _inherit(models.Chat community, List<models.ChatMember> own) {
    final staff = [
      for (final m in _own(community))
        if (m.role == models.ChatRole.owner || m.role == models.ChatRole.admin) m.copyWith(fromCommunity: true),
    ];
    final staffIDs = {for (final m in staff) m.id};
    final bannedIDs = {for (final m in _banned[community.id] ?? const <models.ChatMember>[]) m.id};
    return _sortedMembers([
      ...staff,
      for (final m in own)
        if (!staffIDs.contains(m.id) && !bannedIDs.contains(m.id))
          m.role == models.ChatRole.owner ? m.copyWith(role: models.ChatRole.admin, rights: models.ChatAdminRights.standard) : m,
    ]);
  }

  /// Владелец, затем админы, затем остальные (внутри — в прежнем порядке).
  static List<models.ChatMember> _sortedMembers(List<models.ChatMember> members) {
    int rank(models.ChatMember m) => m.role == models.ChatRole.owner ? 0 : (m.role == models.ChatRole.admin ? 1 : 2);
    final indexed = members.indexed.toList()
      ..sort((a, b) => rank(a.$2) != rank(b.$2) ? rank(a.$2).compareTo(rank(b.$2)) : a.$1.compareTo(b.$1));
    return [for (final (_, m) in indexed) m];
  }

  List<models.ChatMember> _own(models.Chat chat) {
    return _members.putIfAbsent(chat.id, () {
      final now = DateTime.now();
      // Демо: участники из имён истории + «Вы»; список — первые до 30.
      const surnames = ['Смирнова', 'Козлов', 'Иванова', 'Петров', 'Соколова', 'Морозов', 'Волкова', 'Новиков'];
      final count = min(chat.membersCount, _demoMembersLimit);
      // Мы-админ — со всеми правами (в демо можно показать назначение админов);
      // в чате сообщества свой админ — модератор темы (без назначения админов).
      final moderators = chat.inCommunity;
      final result = <models.ChatMember>[
        if (chat.isMember)
          models.ChatMember(
            id: 'me',
            name: 'Вы',
            role: chat.myRole,
            online: true,
            isSelf: true,
            rights: chat.myRole == models.ChatRole.admin
                ? (moderators ? models.ChatAdminRights.standard : models.ChatAdminRights.all)
                : const models.ChatAdminRights(),
          ),
      ];
      for (var i = 0; result.length < count; i++) {
        final name = '${_names[i % _names.length]} ${surnames[(i * 3) % surnames.length]}';
        final role = i == 0 && chat.myRole != models.ChatRole.owner
            ? models.ChatRole.owner
            // В группе сообщества u5 — модератор темы (u0 / u1 — админы
            // сообщества, их роль берётся оттуда).
            : i < 2 || (i == 5 && moderators && chat.type == models.ChatType.group)
            ? models.ChatRole.admin
            : (i % 4 == 3 ? models.ChatRole.reader : models.ChatRole.writer);
        result.add(
          models.ChatMember(
            id: 'u$i',
            name: name,
            // У половины — @username (упоминание «@»), у остальных — по имени.
            username: i.isEven ? _translit(name) : '',
            role: role,
            rights: role == models.ChatRole.admin ? models.ChatAdminRights.standard : const models.ChatAdminRights(),
            rank: role == models.ChatRole.admin && i == 1 ? 'модератор' : '',
            // В больших чатах в сети — немногие.
            online: i % 3 == 0 && i < 60,
            lastSeen: i % 3 == 0 && i < 60 ? null : now.subtract(Duration(minutes: 7 + (i * 53) % 200000)),
          ),
        );
      }
      return _sortedMembers(result);
    });
  }

  // ─── Новые чаты ───────────────────────────────────────────────────────────

  /// Демо-контакты: собеседники личных чатов (id контакта = id чата) и ещё
  /// несколько человек, с кем переписки пока нет.
  List<models.ChatMember> _contacts() {
    final now = DateTime.now();
    final fromChats = [
      for (final c in _chats)
        if (c.type == models.ChatType.private && !c.isSelf && c.isContact)
          models.ChatMember(id: c.id, name: c.title, username: c.username, online: c.online, lastSeen: c.lastSeen),
    ];
    final known = {for (final m in fromChats) m.id};
    final extra = [
      models.ChatMember(id: 'ekaterina', name: 'Екатерина Волкова', lastSeen: now.subtract(const Duration(minutes: 40))),
      models.ChatMember(id: 'ivan', name: 'Иван Новиков', online: true),
      models.ChatMember(id: 'pavel', name: 'Павел Морозов', lastSeen: now.subtract(const Duration(hours: 3))),
      models.ChatMember(id: 'natalia', name: 'Наталья Соколова', lastSeen: now.subtract(const Duration(days: 2))),
      models.ChatMember(id: 'mikhail', name: 'Михаил Орлов'),
      models.ChatMember(id: 'tatiana', name: 'Татьяна Лебедева', online: true),
      models.ChatMember(id: 'andrey', name: 'Андрей Захаров', lastSeen: now.subtract(const Duration(minutes: 5))),
      models.ChatMember(id: 'yulia', name: 'Юлия Кузнецова', lastSeen: now.subtract(const Duration(hours: 20))),
    ].where((m) => !known.contains(m.id));
    return [...fromChats, ...extra]..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<List<models.ChatMember>> contacts() async => _contacts();

  /// Глобального поиска в демо нет — люди только из контактов и чатов.
  @override
  Future<List<models.ChatMember>> searchUsers(String query) async => const [];

  /// Публичные группы и каналы демо (с публичным именем, открытые): по
  /// началу слов названия (все слова запроса) или «@имени» — как на сервере.
  @override
  Future<List<models.Chat>> searchChats(String query) async {
    final trimmed = query.trim();
    final byUsername = trimmed.startsWith('@');
    final prefix = trimmed.replaceFirst('@', '').toLowerCase();
    final words = byUsername ? const <String>[] : UsersSearch.words(trimmed);
    final found = _chats.where((c) {
      if (c.username.isEmpty || c.isThread || c.inCommunity) return false;
      if (c.type != models.ChatType.group && c.type != models.ChatType.channel) return false;
      if (prefix.isNotEmpty && c.username.toLowerCase().startsWith(prefix)) return true;
      final titleWords = UsersSearch.words(c.title);
      return words.isNotEmpty && words.every((w) => titleWords.any((t) => t.startsWith(w)));
    }).toList()..sort((a, b) => b.membersCount.compareTo(a.membersCount));
    return found.take(20).toList();
  }

  @override
  Future<String> findPrivateChat(String userID) async => _chats.any((c) => c.id == userID) ? userID : '';

  @override
  Future<String> openPrivateChat(String userID) async {
    if (_chats.any((c) => c.id == userID)) {
      // Чат мог быть в архиве — достаём, как при новом сообщении.
      _update(userID, (c) => c.copyWith(archived: false));
      return userID;
    }
    // Не только контакт — и участник группы («Написать сообщение» в профиле).
    final contacts = _contacts();
    final contact =
        contacts.where((m) => m.id == userID).firstOrNull ??
        _members.values.expand((list) => list).where((m) => m.id == userID).firstOrNull;
    if (contact == null) return '';
    // Пустая история — иначе при открытии сгенерировалась бы демо-переписка.
    _messages[userID] = [];
    _chats = [
      ..._chats,
      models.Chat(
        id: userID,
        type: models.ChatType.private,
        title: contact.name,
        isContact: contacts.any((m) => m.id == userID),
        online: contact.online,
        lastSeen: contact.lastSeen,
        createdAt: DateTime.now(),
      ),
    ];
    _emit();
    return userID;
  }

  /// Занятые публичные имена: у демо-чатов и несколько зарезервированных.
  @override
  Future<bool> isUsernameAvailable(String username, {String exceptChatID = ''}) async {
    await Future<void>.delayed(const Duration(milliseconds: 350)); // как запрос к серверу
    const reserved = {'iperon', 'admin', 'support', 'settings', 'channel', 'group', 'community'};
    final name = username.toLowerCase();
    return !reserved.contains(name) && !_chats.any((c) => c.id != exceptChatID && c.username.toLowerCase() == name);
  }

  var _nextChatID = 0;

  @override
  Future<String> createChat({
    required models.ChatType type,
    required String title,
    String about = '',
    List<String> memberIDs = const [],
    String username = '',
    String inviteLink = '',
    String avatarPath = '',
    String communityID = '',
    models.ChatJoinMode joinMode = models.ChatJoinMode.open,
    bool historyHidden = false,
    bool commentsEnabled = false,
    int commentsTimeLimit = 0,
    models.ChatCommentsWho commentsWho = models.ChatCommentsWho.all,
    int commentsMinSubscription = 0,
    int newcomerMediaDelay = 0,
  }) async {
    final now = DateTime.now();
    final id = 'new${_nextChatID++}';
    final community = _chats.where((c) => c.id == communityID && c.type == models.ChatType.community).firstOrNull;
    final contacts = {for (final m in _contacts()) m.id: m};
    final members = [
      for (final memberID in memberIDs)
        if (contacts[memberID] case final m?) m.copyWith(role: models.ChatRole.writer),
    ];
    // В сообществе наша роль — как в сообществе (его админы — админы во всех
    // его чатах).
    final myRole = community?.myRole ?? models.ChatRole.owner;
    _members[id] = [models.ChatMember(id: 'me', name: 'Вы', role: myRole, online: true, isSelf: true), ...members];

    // Сервисное «создан» первым сообщением (в демо — по-русски, как прочие
    // сервисные; настоящие придут с сервера структурой и локализуются).
    final service = switch (type) {
      models.ChatType.group => 'Вы создали группу «$title»',
      models.ChatType.channel => 'Канал создан',
      models.ChatType.community => 'Сообщество создано',
      models.ChatType.private => '',
    };
    _messages[id] = [
      models.Message(id: _id(), chatID: id, text: service, outgoing: true, service: true, status: models.MessageStatus.read, date: now),
      if (type == models.ChatType.group && members.isNotEmpty)
        models.Message(
          id: _id(),
          chatID: id,
          text: 'Вы добавили ${members.map((m) => m.name).join(', ')}',
          outgoing: true,
          service: true,
          status: models.MessageStatus.read,
          date: now,
        ),
    ];

    final chat = models.Chat(
      id: id,
      type: type,
      title: title,
      about: about,
      username: username,
      inviteLink: username.isEmpty ? inviteLink : '',
      joinMode: username.isEmpty ? models.ChatJoinMode.link : models.ChatJoinMode.open,
      avatarPath: avatarPath,
      commentsEnabled: type == models.ChatType.channel && commentsEnabled,
      commentsTimeLimit: type == models.ChatType.channel ? commentsTimeLimit : 0,
      commentsWho: commentsWho,
      commentsMinSubscription: commentsWho == models.ChatCommentsWho.subscribers ? commentsMinSubscription : 0,
      newcomerMediaDelay: type == models.ChatType.channel ? newcomerMediaDelay : 0,
      // Подписчиков канала и участников сообщества (их могут быть сотни
      // тысяч) по умолчанию видят только админы.
      membersHidden: type == models.ChatType.channel || type == models.ChatType.community,
      historyHidden: historyHidden && username.isEmpty,
      membersCount: 1 + members.length,
      myRole: myRole,
      createdAt: now,
      lastMessage: type == models.ChatType.community ? null : models.ChatLastMessage(text: service, date: now),
    );
    _chats = [
      ..._chats,
      if (community != null)
        // Чат сообщества: своих ссылок нет, настройки по умолчанию — от
        // сообщества на лету (см. [_effective]; админ может задать свои).
        chat.copyWith(
          communityID: community.id,
          username: '',
          inviteLink: '',
          // Одним нажатием / по заявке (закрытая тема) / скрытая (добавляют админы).
          joinMode: joinMode == models.ChatJoinMode.link ? models.ChatJoinMode.open : joinMode,
        )
      else
        chat,
      // У сообщества своей ленты нет — сразу канал объявлений.
      if (type == models.ChatType.community) _announcementsFor(chat, now),
    ];
    _emit();
    return id;
  }

  /// Канал объявлений нового сообщества [community]: его название и фото, мы
  /// — владелец; первым — сервисное «Сообщество создано».
  models.Chat _announcementsFor(models.Chat community, DateTime now) {
    final id = '${community.id}_news';
    const service = 'Сообщество создано';
    _members[id] = [const models.ChatMember(id: 'me', name: 'Вы', role: models.ChatRole.owner, online: true, isSelf: true)];
    _messages[id] = [
      models.Message(id: _id(), chatID: id, text: service, outgoing: true, service: true, status: models.MessageStatus.read, date: now),
    ];
    return models.Chat(
      id: id,
      type: models.ChatType.channel,
      title: community.title,
      avatarPath: community.avatarPath,
      communityID: community.id,
      announcements: true,
      joinMode: models.ChatJoinMode.open,
      membersHidden: true,
      membersCount: 1,
      myRole: models.ChatRole.owner,
      createdAt: now,
      lastMessage: models.ChatLastMessage(text: service, date: now),
    );
  }

  @override
  Future<void> updateChat(
    String chatID, {
    required String title,
    required String about,
    required String avatarPath,
    String coverPath = '',
    String phone = '',
    String address = '',
    double? latitude,
    double? longitude,
    required models.ChatJoinMode joinMode,
    required String username,
    required String inviteLink,
    required models.ChatRole defaultRole,
    bool commentsEnabled = false,
    int commentsTimeLimit = 0,
    models.ChatCommentsWho commentsWho = models.ChatCommentsWho.all,
    int commentsMinSubscription = 0,
    int newcomerMediaDelay = 0,
    bool signMessages = false,
    bool membersHidden = false,
    bool historyHidden = false,
    bool noForwards = false,
  }) async {
    final chat = _chat(chatID);
    if (chat == null) return;
    final open = joinMode == models.ChatJoinMode.open;
    // Чат сообщества: изменённая настройка по умолчанию становится своей
    // (совпала с сообществом — снова от него); не трогали — как была.
    final community = _communityOf(chat);
    models.Chat inherit(models.Chat c) {
      if (community == null) return c;
      var result = c;
      if (defaultRole != chat.defaultRole) {
        result = _override(result, models.ChatInheritedSetting.defaultRole, defaultRole == community.defaultRole);
      }
      if (newcomerMediaDelay != chat.newcomerMediaDelay) {
        result = _override(result, models.ChatInheritedSetting.newcomerMediaDelay, newcomerMediaDelay == community.newcomerMediaDelay);
      }
      return result;
    }

    _update(
      chatID,
      (c) => inherit(c).copyWith(
        title: title,
        about: about,
        avatarPath: avatarPath,
        coverPath: chat.type == models.ChatType.community ? coverPath : '',
        phone: chat.type == models.ChatType.community ? phone : '',
        address: chat.type == models.ChatType.community ? address : '',
        latitude: chat.type == models.ChatType.community ? latitude : null,
        longitude: chat.type == models.ChatType.community ? longitude : null,
        joinMode: joinMode,
        username: open ? username : '',
        // Ссылка-приглашение сохраняется и у публичного — вернётся при
        // переключении обратно; у «только админы» она тоже есть — ссылкой
        // приглашают админы (как на сервере).
        inviteLink: inviteLink,
        defaultRole: defaultRole,
        commentsEnabled: chat.type == models.ChatType.channel && commentsEnabled,
        commentsTimeLimit: chat.type == models.ChatType.channel ? commentsTimeLimit : 0,
        commentsWho: commentsWho,
        commentsMinSubscription: commentsWho == models.ChatCommentsWho.subscribers ? commentsMinSubscription : 0,
        newcomerMediaDelay: newcomerMediaDelay,
        signMessages: chat.type == models.ChatType.channel && signMessages,
        membersHidden: membersHidden,
        // «Скрыть историю» — только у частной группы.
        historyHidden: chat.type == models.ChatType.group && !open && historyHidden,
        noForwards: noForwards,
      ),
    );
    // Основная ссылка — та же, что в чате (форма могла выдать новую).
    final links = _links[chatID];
    if (links != null && inviteLink.isNotEmpty) {
      _setLinks(chatID, [for (final l in links) l.primary ? l.copyWith(link: inviteLink) : l]);
    }
    // Включили «По заявке» — в демо сразу пара заявок, чтобы было что смотреть.
    if (joinMode == models.ChatJoinMode.request && chat.joinMode != models.ChatJoinMode.request && _requestsOf(chatID).isEmpty) {
      _addRequest(chatID, ago: const Duration(minutes: 42));
      _addRequest(chatID, ago: const Duration(minutes: 3));
    }
    // Сервисные «изменил название / фото» (в демо — по-русски, как прочие).
    final channel = chat.type == models.ChatType.channel;
    final now = DateTime.now();
    models.Message service(String text) =>
        models.Message(id: _id(), chatID: chatID, text: text, outgoing: true, service: true, status: models.MessageStatus.read, date: now);
    _setMessages(chatID, [
      ..._history(chatID),
      if (chat.title != title) service(channel ? 'Название канала изменено на «$title»' : 'Вы изменили название на «$title»'),
      if (chat.avatarPath != avatarPath)
        service(
          avatarPath.isEmpty
              ? (channel ? 'Фото канала удалено' : 'Вы удалили фото')
              : (channel ? 'Фото канала изменено' : 'Вы изменили фото'),
        ),
    ]);
  }

  // ─── Ссылки-приглашения и заявки ──────────────────────────────────────────

  final _links = <String, List<models.ChatInviteLink>>{};
  final _linksController = StreamController<String>.broadcast();
  final _requests = <String, List<models.ChatJoinRequest>>{};
  final _requestsController = StreamController<String>.broadcast();
  var _nextLinkID = 0;

  /// Ссылки чата; при первом обращении — основная (из `Chat.inviteLink`) и у
  /// «Команды Iperon» несколько дополнительных для наглядности.
  List<models.ChatInviteLink> _linksOf(String chatID) => _links.putIfAbsent(chatID, () {
    final chat = _chat(chatID);
    final now = DateTime.now();
    var code = chat?.inviteLink ?? '';
    if (code.isEmpty) {
      code = newInviteCode();
      _update(chatID, (c) => c.copyWith(inviteLink: code));
    }
    return [
      models.ChatInviteLink(id: 'l${_nextLinkID++}', link: code, primary: true, usage: chat?.membersCount ?? 0, createdAt: now),
      if (chatID == 'team') ...[
        models.ChatInviteLink(
          id: 'l${_nextLinkID++}',
          link: newInviteCode(),
          title: 'Для подрядчиков',
          usageLimit: 10,
          usage: 3,
          createdAt: now.subtract(const Duration(days: 4)),
        ),
        models.ChatInviteLink(
          id: 'l${_nextLinkID++}',
          link: newInviteCode(),
          title: 'Митап',
          usage: 17,
          expireDate: now.subtract(const Duration(days: 1)),
          createdAt: now.subtract(const Duration(days: 9)),
        ),
        models.ChatInviteLink(
          id: 'l${_nextLinkID++}',
          link: newInviteCode(),
          title: 'Старая ссылка',
          revoked: true,
          usage: 5,
          createdAt: now.subtract(const Duration(days: 40)),
        ),
      ],
    ];
  });

  void _setLinks(String chatID, List<models.ChatInviteLink> links) {
    _links[chatID] = links;
    _linksController.add(chatID);
  }

  @override
  Stream<List<models.ChatInviteLink>> watchInviteLinks(String chatID) async* {
    yield _linksOf(chatID);
    yield* _linksController.stream.where((id) => id == chatID).map((_) => _linksOf(chatID));
  }

  @override
  Future<void> createInviteLink(
    String chatID, {
    String title = '',
    DateTime? expireDate,
    int usageLimit = 0,
    bool requestApproval = false,
  }) async {
    final links = _linksOf(chatID);
    final link = models.ChatInviteLink(
      id: 'l${_nextLinkID++}',
      link: newInviteCode(),
      title: title,
      expireDate: expireDate,
      usageLimit: requestApproval ? 0 : usageLimit,
      requestApproval: requestApproval,
      createdAt: DateTime.now(),
    );
    // Новая — сразу после основной.
    _setLinks(chatID, [...links.where((l) => l.primary), link, ...links.where((l) => !l.primary)]);
  }

  @override
  Future<void> editInviteLink(
    String chatID,
    String linkID, {
    required String title,
    DateTime? expireDate,
    required int usageLimit,
    required bool requestApproval,
  }) async {
    _setLinks(chatID, [
      for (final l in _linksOf(chatID))
        l.id == linkID
            ? models.ChatInviteLink(
                id: l.id,
                link: l.link,
                title: title,
                primary: l.primary,
                revoked: l.revoked,
                expireDate: expireDate,
                usageLimit: requestApproval ? 0 : usageLimit,
                usage: l.usage,
                requestApproval: requestApproval,
                createdAt: l.createdAt,
              )
            : l,
    ]);
  }

  @override
  bool get deletesRevokedLinkSingly => true;

  @override
  Future<void> revokeInviteLink(String chatID, String linkID) async {
    final links = _linksOf(chatID);
    final link = links.where((l) => l.id == linkID).firstOrNull;
    if (link == null) return;
    final revoked = link.copyWith(revoked: true, primary: false);
    if (!link.primary) {
      _setLinks(chatID, [for (final l in links) l.id == linkID ? revoked : l]);
      return;
    }
    // Основная — заменяется новой.
    final fresh = models.ChatInviteLink(id: 'l${_nextLinkID++}', link: newInviteCode(), primary: true, createdAt: DateTime.now());
    _setLinks(chatID, [fresh, ...links.where((l) => l.id != linkID), revoked]);
    _update(chatID, (c) => c.copyWith(inviteLink: fresh.link));
  }

  @override
  Future<void> deleteRevokedLinks(String chatID, {String linkID = ''}) async {
    _setLinks(chatID, [
      for (final l in _linksOf(chatID))
        if (!l.revoked || (linkID.isNotEmpty && l.id != linkID)) l,
    ]);
  }

  static const _applicants = [
    ('Виктория Белова', 'Фронтенд-разработчик'),
    ('Григорий Седов', ''),
    ('Ксения Павлова', 'Продакт в финтехе'),
    ('Роман Тихонов', 'Учусь на iOS-разработчика'),
    ('Елена Фомина', ''),
    ('Олег Жуков', 'Дизайнер'),
  ];
  var _nextApplicant = 0;

  List<models.ChatJoinRequest> _requestsOf(String chatID) => _requests[chatID] ?? const [];

  void _setRequests(String chatID, List<models.ChatJoinRequest> requests) {
    _requests[chatID] = requests;
    _requestsController.add(chatID);
    _update(chatID, (c) => c.copyWith(pendingRequests: requests.length));
  }

  /// Новая заявка в чат по ссылке [link] (`null` — по основной).
  void _addRequest(String chatID, {models.ChatInviteLink? link, Duration ago = Duration.zero}) {
    final via = link ?? _linksOf(chatID).firstWhere((l) => l.primary);
    final (name, about) = _applicants[_nextApplicant % _applicants.length];
    final request = models.ChatJoinRequest(
      userID: 'applicant${_nextApplicant++}',
      name: name,
      about: about,
      date: DateTime.now().subtract(ago),
      linkID: via.id,
      linkTitle: via.title,
    );
    _setRequests(chatID, [request, ..._requestsOf(chatID)]);
  }

  /// Заявки возможны: вступление «по заявке» или есть живая ссылка с
  /// одобрением.
  bool _acceptsRequests(models.Chat chat) {
    if (!_effective(chat).canManage || chat.type == models.ChatType.private) return false;
    if (chat.joinMode == models.ChatJoinMode.request) return true;
    final now = DateTime.now();
    return (_links[chat.id] ?? const <models.ChatInviteLink>[]).any((l) => l.requestApproval && l.isActive(now));
  }

  @override
  Stream<List<models.ChatJoinRequest>> watchJoinRequests(String chatID) async* {
    yield _requestsOf(chatID);
    yield* _requestsController.stream.where((id) => id == chatID).map((_) => _requestsOf(chatID));
  }

  @override
  Future<void> answerJoinRequest(String chatID, {String userID = '', required bool approve}) async {
    final all = _requestsOf(chatID);
    final answered = all.where((r) => userID.isEmpty || r.userID == userID).toList();
    if (answered.isEmpty) return;
    _setRequests(chatID, all.where((r) => !answered.contains(r)).toList());
    if (!approve) return;

    final chat = _chat(chatID);
    if (chat == null) return;
    _update(chatID, (c) => c.copyWith(membersCount: c.membersCount + answered.length));
    final members = _members[chatID];
    if (members != null) {
      _members[chatID] = [
        ...members,
        for (final r in answered) models.ChatMember(id: r.userID, name: r.name, role: chat.defaultRole, online: true),
      ];
      _membersChanged(chatID);
    }
    // Вступление по ссылке засчитывается ей.
    if (_links.containsKey(chatID)) {
      _setLinks(chatID, [for (final l in _linksOf(chatID)) l.copyWith(usage: l.usage + answered.where((r) => r.linkID == l.id).length)]);
    }
    final now = DateTime.now();
    _setMessages(chatID, [
      ..._history(chatID),
      for (final r in answered)
        models.Message(
          id: _id(),
          chatID: chatID,
          text: chat.type == models.ChatType.channel ? '${r.name} подписался(-ась) на канал' : '${r.name} вступил(а) в группу',
          service: true,
          status: models.MessageStatus.read,
          date: now,
        ),
    ]);
  }

  // ─── Участники: роль, исключение, блокировка, добавление ──────────────────

  final _banned = <String, List<models.ChatMember>>{};

  /// Сервисное сообщение от нас (в демо — по-русски, как прочие).
  void _service(String chatID, String text) {
    _setMessages(chatID, [
      ..._history(chatID),
      models.Message(
        id: _id(),
        chatID: chatID,
        text: text,
        outgoing: true,
        service: true,
        status: models.MessageStatus.read,
        date: DateTime.now(),
      ),
    ]);
  }

  @override
  Future<void> setMemberRole(String chatID, String userID, models.ChatRole role) async {
    _members[chatID] = [for (final m in _ownByID(chatID)) m.id == userID ? m.copyWith(role: role) : m];
    _membersChanged(chatID);
  }

  @override
  Future<void> removeMember(String chatID, String userID, {bool ban = false}) async {
    final chat = _chat(chatID);
    if (chat == null) return;
    final member = _allMembers(chatID).where((m) => m.id == userID && !m.fromCommunity).firstOrNull;
    if (member == null) return;
    final community = _communityOf(chat);
    if (ban && community != null) {
      // Блокировка в сообществе — только его владельцу и админам (модератор
      // темы может ограничить и исключить из своего чата).
      if (!_allMembers(chatID).any((m) => m.isSelf && m.fromCommunity)) return;
      // Своего списка блокировок у чата сообщества нет — блокируем в самом
      // сообществе: исключён из него и из всех его чатов.
      _expel(community.id, member, ban: true);
      _service(chatID, 'Вы заблокировали ${member.name} в сообществе');
    } else {
      _expel(chatID, member, ban: ban);
      if (chat.type != models.ChatType.community) _service(chatID, 'Вы исключили ${member.name}');
    }
    _membersChanged(community?.id ?? chatID);
  }

  @override
  Future<void> banUser(String chatID, models.ChatMember user) async {
    if (_allMembers(chatID).any((m) => m.id == user.id && !m.fromCommunity)) return removeMember(chatID, user.id, ban: true);
    final scope = _banScope(chatID);
    if ((_banned[scope] ?? const <models.ChatMember>[]).any((m) => m.id == user.id)) return;
    _banned[scope] = [user.copyWith(role: models.ChatRole.writer, fromCommunity: false, isSelf: false), ...?_banned[scope]];
    _membersChanged(scope);
  }

  /// Убрать [member] из участников [chatID] (и в [_banned], если [ban]).
  /// Из сообщества — и из всех его чатов: выход из сообщества = выход из
  /// всех его групп.
  void _expel(String chatID, models.ChatMember member, {required bool ban}) {
    void drop(String id) {
      final own = _ownByID(id);
      if (!own.any((m) => m.id == member.id)) return;
      _members[id] = own.where((m) => m.id != member.id).toList();
      _update(id, (c) => c.copyWith(membersCount: max(1, c.membersCount - 1)));
    }

    drop(chatID);
    for (final c in _communityChats(chatID)) {
      drop(c.id);
    }
    if (ban) _banned[chatID] = [member.copyWith(role: models.ChatRole.writer, fromCommunity: false), ...?_banned[chatID]];
  }

  /// Чьи блокировки действуют в [chatID]: у чата сообщества — сообщества.
  String _banScope(String chatID) {
    final chat = _chat(chatID);
    return chat == null ? chatID : (_communityOf(chat)?.id ?? chatID);
  }

  @override
  Future<List<models.ChatMember>> banned(String chatID) async => _banned[_banScope(chatID)] ?? const [];

  @override
  Future<void> unbanMember(String chatID, String userID) async {
    final scope = _banScope(chatID);
    final list = _banned[scope] ?? const <models.ChatMember>[];
    if (!list.any((m) => m.id == userID)) return;
    _banned[scope] = [
      for (final m in list)
        if (m.id != userID) m,
    ];
    _membersChanged(scope);
  }

  @override
  Future<void> addMembers(String chatID, List<String> userIDs) async {
    final chat = _chat(chatID);
    if (chat == null) return;
    final present = {for (final m in _allMembers(chatID)) m.id};
    final contacts = {for (final c in _contacts()) c.id: c};
    final added = [
      for (final id in userIDs)
        if (!present.contains(id) && contacts[id] != null) contacts[id]!.copyWith(role: chat.defaultRole),
    ];
    if (added.isEmpty) return;
    _members[chatID] = [..._ownByID(chatID), ...added];
    _update(chatID, (c) => c.copyWith(membersCount: c.membersCount + added.length));
    // В чат сообщества входят только его участники — добавленный становится и
    // участником сообщества.
    final community = _communityOf(chat);
    if (community != null) {
      final inCommunity = {for (final m in _own(community)) m.id};
      final joined = added.where((m) => !inCommunity.contains(m.id)).toList();
      if (joined.isNotEmpty) {
        _members[community.id] = [..._own(community), for (final m in joined) m.copyWith(role: community.defaultRole)];
        _update(community.id, (c) => c.copyWith(membersCount: c.membersCount + joined.length));
      }
    }
    for (final m in added) {
      await unbanMember(chatID, m.id);
    }
    _service(chatID, 'Вы добавили ${added.map((m) => m.name).join(', ')}');
    _membersChanged(community?.id ?? chatID);
  }

  // ─── Админы ───────────────────────────────────────────────────────────────

  /// Владелец и админы сообщества в его чате — их роль и права меняются
  /// только в сообществе.
  Future<bool> _inheritedAdmin(String chatID, String userID) async => _allMembers(chatID).any((m) => m.id == userID && m.fromCommunity);

  @override
  Future<void> setAdmin(String chatID, String userID, {required models.ChatAdminRights rights, String rank = ''}) async {
    if (await _inheritedAdmin(chatID, userID)) return;
    // Свой админ чата сообщества — модератор темы: других админов не назначает
    // (это право админов сообщества).
    final inCommunity = _chats.any((c) => c.id == chatID && c.inCommunity);
    final granted = inCommunity ? rights.copyWith(addAdmins: false) : rights;
    _members[chatID] = [
      for (final m in _ownByID(chatID))
        if (m.id == userID && m.role != models.ChatRole.owner)
          m.copyWith(role: models.ChatRole.admin, rights: granted, rank: rank)
        // Владелец себе — только звание (как на сервере).
        else if (m.id == userID && m.isSelf)
          m.copyWith(rank: rank)
        else
          m,
    ];
    _membersChanged(chatID);
  }

  @override
  Future<void> removeAdmin(String chatID, String userID) async {
    if (await _inheritedAdmin(chatID, userID)) return;
    _members[chatID] = [
      for (final m in _ownByID(chatID))
        m.id == userID && m.role == models.ChatRole.admin
            ? m.copyWith(role: models.ChatRole.writer, rights: const models.ChatAdminRights(), rank: '')
            : m,
    ];
    _membersChanged(chatID);
  }

  @override
  bool get transferNeedsPassword => false;

  @override
  Future<void> transferOwnership(String chatID, String userID, {String password = ''}) async {
    final chat = _chat(chatID);
    // Владелец чата сообщества — всегда владелец сообщества: владение
    // передаётся только у всего сообщества (вместе со всеми его чатами).
    if (chat == null || chat.inCommunity) return;
    final members = _own(chat);
    final target = members.where((m) => m.id == userID).firstOrNull;
    if (target == null) return;
    _members[chatID] = [
      for (final m in members)
        if (m.id == userID)
          m.copyWith(role: models.ChatRole.owner, rights: const models.ChatAdminRights(), rank: '')
        else if (m.role == models.ChatRole.owner)
          m.copyWith(role: models.ChatRole.admin, rights: models.ChatAdminRights.all)
        else
          m,
    ];
    _update(chatID, (c) => c.copyWith(myRole: models.ChatRole.admin));
    if (chat.type != models.ChatType.community) _service(chatID, '${target.name} теперь владелец');
    _membersChanged(chatID);
  }

  // ─── Ссылки iperon.net и вступление ───────────────────────────────────────

  @override
  Future<String> resolveLink(String path) async {
    final name = path.trim().replaceFirst(RegExp(r'^/+'), '').split('/').first;
    if (name.isEmpty) return '';
    if (name.startsWith('+')) {
      // Ссылка-приглашение: основная (`Chat.inviteLink`) или живая доп. ссылка.
      final now = DateTime.now();
      final byMain = _chats.where((c) => c.inviteLink == name && !c.inCommunity).firstOrNull;
      if (byMain != null) return byMain.id;
      for (final entry in _links.entries) {
        if (entry.value.any((l) => l.link == name && l.isActive(now))) return entry.key;
      }
      return '';
    }
    final lower = name.toLowerCase();
    final chat = _chats.where((c) => c.username.toLowerCase() == lower && !c.isThread).firstOrNull;
    if (chat != null) return chat.id;
    // @username участника группы / контакта — личный чат с ним.
    final person = [
      ..._contacts(),
      ..._members.values.expand((list) => list),
    ].where((m) => !m.isSelf && m.username.toLowerCase() == lower).firstOrNull;
    return person == null ? '' : openPrivateChat(person.id);
  }

  /// «Анна Смирнова» → «anna_smirnova» (демо-username участников).
  static String _translit(String name) {
    const map = {
      'а': 'a',
      'б': 'b',
      'в': 'v',
      'г': 'g',
      'д': 'd',
      'е': 'e',
      'ё': 'e',
      'ж': 'zh',
      'з': 'z',
      'и': 'i',
      'й': 'y',
      'к': 'k',
      'л': 'l',
      'м': 'm',
      'н': 'n',
      'о': 'o',
      'п': 'p',
      'р': 'r',
      'с': 's',
      'т': 't',
      'у': 'u',
      'ф': 'f',
      'х': 'h',
      'ц': 'ts',
      'ч': 'ch',
      'ш': 'sh',
      'щ': 'sch',
      'ъ': '',
      'ы': 'y',
      'ь': '',
      'э': 'e',
      'ю': 'yu',
      'я': 'ya',
      ' ': '_',
    };
    return name.toLowerCase().split('').map((c) => map[c] ?? c).join();
  }

  @override
  Future<void> joinChat(String chatID) async {
    final chat = _chat(chatID);
    // В скрытую группу сообщества самому не вступить — добавляют админы.
    if (chat == null || chat.isMember || (chat.inCommunity && chat.joinMode == models.ChatJoinMode.admins)) return;
    if (chat.joinMode == models.ChatJoinMode.request) {
      _update(chatID, (c) => c.copyWith(joinRequested: true));
      // Демо: админ одобряет через несколько секунд.
      Timer(const Duration(seconds: 5), () => _becomeMember(chatID));
      return;
    }
    _becomeMember(chatID);
  }

  void _becomeMember(String chatID) {
    final chat = _chat(chatID);
    if (chat == null || chat.isMember) return;
    // В сообщество — вместе с каналом объявлений (своей ленты у него нет).
    if (chat.type == models.ChatType.community) {
      _update(chatID, (c) => c.copyWith(isMember: true, joinRequested: false, myRole: c.defaultRole, membersCount: c.membersCount + 1));
      for (final news in _communityChats(chatID).where((c) => c.announcements)) {
        _becomeMember(news.id);
      }
      return;
    }
    final role = chat.type == models.ChatType.channel ? models.ChatRole.reader : chat.defaultRole;
    _update(
      chatID,
      (c) => c.copyWith(
        isMember: true,
        joinRequested: false,
        myRole: role,
        membersCount: c.membersCount + 1,
        createdAt: DateTime.now(),
        joinedAt: DateTime.now(),
      ),
    );
    _setSelf(chatID, role);
    _service(chatID, chat.type == models.ChatType.channel ? 'Вы подписались на канал' : 'Вы вступили в группу');
  }

  /// Мы в участниках [chatID] с ролью [role] (`null` — вышли). Остальной
  /// список не пересоздаём — иначе вернулись бы исключённые из демо-списка.
  void _setSelf(String chatID, models.ChatRole? role) {
    final own = _members[chatID];
    if (own == null) return; // ещё не создан — создастся уже с нами
    _members[chatID] = [
      if (role != null) models.ChatMember(id: 'me', name: 'Вы', role: role, online: true, isSelf: true),
      ...own.where((m) => !m.isSelf),
    ];
    _membersChanged(chatID);
  }

  // ─── Опросы ───────────────────────────────────────────────────────────────

  @override
  Future<void> votePoll(String chatID, String messageID, List<int> options) async {
    _updateMessage(chatID, messageID, (m) {
      final poll = m.poll;
      if (poll == null || poll.closed) return m;
      // Ответ викторины не отменяется и не меняется.
      if (poll.quiz && poll.voted) return m;
      final open = !poll.anonymous;
      return m.copyWith(
        poll: poll.copyWith(
          options: [
            for (final (i, o) in poll.options.indexed)
              () {
                final was = o.chosen;
                final now = options.contains(i);
                if (was == now) return o;
                return o.copyWith(
                  chosen: now,
                  votes: max(0, o.votes + (now ? 1 : -1)),
                  voters: open
                      ? (now
                            ? [...o.voters, 'Вы']
                            : [
                                for (final v in o.voters)
                                  if (v != 'Вы') v,
                              ])
                      : o.voters,
                );
              }(),
          ],
        ),
      );
    });
  }

  /// Демо: вся история в памяти — окна «вокруг сообщения» нет.
  @override
  bool historyDetached(String chatID) => false;

  @override
  Future<bool> loadNewerMessages(String chatID) async => false;

  @override
  Future<void> showLatestMessages(String chatID) async {}

  /// «Кто поставил реакцию» в демо: по числу каждой реакции — участники
  /// группы (наша — «Вы»), одной страницей.
  @override
  Future<ReactionsListPage> reactionsList(String chatID, String messageID, {String emoji = '', String cursor = ''}) async {
    final message = _history(chatID).where((m) => m.id == messageID).firstOrNull;
    if (message == null || cursor.isNotEmpty) return const ReactionsListPage(reactors: []);
    final random = Random(message.id.hashCode);
    final others = _allMembers(chatID).where((m) => !m.isSelf).toList()..shuffle(random);
    final reactors = <MessageReactor>[];
    var next = 0;
    for (final r in message.reactions) {
      if (emoji.isNotEmpty && r.emoji != emoji) continue;
      if (r.chosen) reactors.add(MessageReactor(userID: 'me', name: 'Вы', emoji: r.emoji, date: DateTime.now(), isSelf: true));
      for (var i = 0; i < r.count - (r.chosen ? 1 : 0) && others.isNotEmpty; i++) {
        final member = others[next++ % others.length];
        reactors.add(
          MessageReactor(
            userID: member.id,
            name: member.name,
            emoji: r.emoji,
            date: message.date.add(Duration(minutes: 1 + random.nextInt(120))),
          ),
        );
      }
    }
    reactors.sort((a, b) => b.date.compareTo(a.date));
    return ReactionsListPage(reactors: reactors);
  }

  /// Голоса демо уже в опросе (`PollOption.voters`).
  @override
  Future<models.MessagePoll?> pollVoters(String chatID, String messageID) async =>
      _history(chatID).where((m) => m.id == messageID).firstOrNull?.poll;

  @override
  Future<void> closePoll(String chatID, String messageID) async =>
      _updateMessage(chatID, messageID, (m) => m.poll == null ? m : m.copyWith(poll: m.poll!.copyWith(closed: true)));

  /// Демо-опрос группы / канала.
  models.MessagePoll _seedPoll({required bool channel}) {
    if (channel) {
      return const models.MessagePoll(
        question: 'Чем вы пользуетесь чаще?',
        options: [
          models.PollOption(text: 'Личными чатами', votes: 412),
          models.PollOption(text: 'Группами', votes: 268),
          models.PollOption(text: 'Каналами', votes: 133),
        ],
      );
    }
    return const models.MessagePoll(
      question: 'Когда созвон по релизу?',
      anonymous: false,
      options: [
        models.PollOption(text: 'Понедельник, 11:00', votes: 2, voters: ['Анна', 'Ольга']),
        models.PollOption(text: 'Вторник, 15:00', votes: 3, voters: ['Дмитрий', 'Сергей', 'Иван']),
        models.PollOption(text: 'Среда, 10:00', votes: 1, voters: ['Мария']),
      ],
    );
  }

  /// Чужие голоса в открытых опросах (раз в такт, в случайный незавершённый).
  void _tickPolls() {
    final candidates = <(String, models.Message)>[
      for (final entry in _messages.entries)
        for (final m in entry.value)
          if (m.poll case final poll? when !poll.closed && !poll.quiz) (entry.key, m),
    ];
    if (candidates.isEmpty || _random.nextInt(2) == 0) return;
    final (chatID, message) = candidates[_random.nextInt(candidates.length)];
    final poll = message.poll!;
    final pick = _random.nextInt(poll.options.length);
    final voter = _names[_random.nextInt(_names.length)];
    _updateMessage(
      chatID,
      message.id,
      (m) => m.copyWith(
        poll: poll.copyWith(
          options: [
            for (final (i, o) in poll.options.indexed)
              i == pick ? o.copyWith(votes: o.votes + 1, voters: poll.anonymous ? o.voters : [...o.voters, voter]) : o,
          ],
        ),
      ),
    );
  }

  /// Профиль демо-чата: «О себе» / описание, @username, число участников и
  /// наша роль.
  models.Chat _withProfile(models.Chat chat) {
    final withProfile = _profileOf(chat);
    // Публичные (с username) — открытые; в рабочих и дружеских группах
    // вступившие сразу могут писать.
    // Чаты сообществ: своих ссылок нет, вступление — одним нажатием, кроме
    // «закрытых тем» (по заявке).
    if (chat.inCommunity) {
      return withProfile.copyWith(
        joinMode: switch (chat.id) {
          'spices_vip' => models.ChatJoinMode.request,
          // Скрытые: гости их не видят («Персонал» ресторана нам не виден вовсе).
          'coffee_staff' || 'spices_staff' || 'kuksu_staff' => models.ChatJoinMode.admins,
          _ => models.ChatJoinMode.open,
        },
        defaultRole: chat.type == models.ChatType.channel ? models.ChatRole.reader : models.ChatRole.writer,
        commentsEnabled: chat.id == 'devs_jobs',
        membersHidden: chat.type == models.ChatType.channel,
      );
    }
    return withProfile.copyWith(
      joinMode: chat.id == 'designers'
          ? models.ChatJoinMode.request
          : (withProfile.username.isNotEmpty ? models.ChatJoinMode.open : models.ChatJoinMode.link),
      inviteLink: chat.id == 'designers'
          ? '+DesignClubJoin'
          : (withProfile.username.isEmpty && withProfile.type != models.ChatType.private
                ? '+K${(chat.id.hashCode & 0xFFFFFFF).toRadixString(36)}hQ'
                : ''),
      defaultRole: const {'team', 'family', 'football', 'district', 'devs', 'spices', 'coffee', 'kuksu'}.contains(chat.id)
          ? models.ChatRole.writer
          : models.ChatRole.reader,
      commentsEnabled: const {'news', 'flutter', 'tech', 'iperon_dev'}.contains(chat.id),
      // Срок комментирования: у старых постов этих каналов ветки уже закрыты.
      commentsTimeLimit: switch (chat.id) {
        'flutter' => 3 * 86400,
        'tech' => 86400,
        _ => 0,
      },
      // Комментируют только подписчики: «Iperon Dev» (мы не подписаны —
      // «Подписаться, чтобы комментировать»; подпишемся — ждать 1 час).
      commentsWho: chat.id == 'iperon_dev' ? models.ChatCommentsWho.subscribers : models.ChatCommentsWho.all,
      commentsMinSubscription: chat.id == 'iperon_dev' ? 3600 : 0,
      // «Новичкам — без ссылок и медиа» на сутки: вступим в «Flutter Moscow» /
      // подпишемся на «Iperon Dev» — первые сутки только текст.
      newcomerMediaDelay: const {'iperon_dev', 'flutter_msk'}.contains(chat.id) ? 86400 : 0,
      signMessages: const {'news', 'iperon_dev'}.contains(chat.id),
      // Подписчиков канала по умолчанию видят только админы; у ресторана —
      // и участников сообщества (гостям незачем видеть друг друга).
      membersHidden: chat.type == models.ChatType.channel || const {'spices', 'devs', 'district'}.contains(chat.id),
    );
  }

  models.Chat _profileOf(models.Chat chat) {
    final now = DateTime.now();
    return switch (chat.id) {
      'anna' => chat.copyWith(about: 'Дизайнер интерфейсов. Люблю горы 🏔', username: 'anna_smirnova', online: true),
      'dmitry' => chat.copyWith(about: 'Backend, Go, Kubernetes', username: 'dkozlov', lastSeen: now.subtract(const Duration(minutes: 25))),
      'olga' => chat.copyWith(lastSeen: now.subtract(const Duration(hours: 2))),
      'maria' => chat.copyWith(about: 'Юрист', lastSeen: now.subtract(const Duration(days: 1))),
      'sergey' => chat.copyWith(username: 'spetrov', lastSeen: now.subtract(const Duration(hours: 5))),
      'alexey' => chat.copyWith(online: true),
      'team' => chat.copyWith(about: 'Рабочий чат команды Iperon: релизы, баги, планы.', membersCount: 12, myRole: models.ChatRole.admin),
      'family' => chat.copyWith(membersCount: 6, myRole: models.ChatRole.owner),
      'football' => chat.copyWith(about: 'Каждую среду в 20:00, манеж на Ленинградке.', membersCount: 18),
      'school' => chat.copyWith(about: 'Чат родителей 5 «Б» класса школы № 1234.', membersCount: 27, myRole: models.ChatRole.reader),
      'district' => chat.copyWith(
        about: 'Сообщество жителей ЖК «Северный»: новости УК, соседи, объявления.',
        username: 'severny_zhk',
        membersCount: 1340,
      ),
      'district_news' => chat.copyWith(membersCount: 1340),
      'district_neighbors' => chat.copyWith(membersCount: 860),
      'district_parking' => chat.copyWith(membersCount: 410),
      'district_kids' => chat.copyWith(membersCount: 225),
      'devs' => chat.copyWith(about: 'Русскоязычное сообщество Flutter-разработчиков.', username: 'flutter_ru', membersCount: 8420),
      'devs_news' => chat.copyWith(membersCount: 8420),
      // Большой общий чат — с медленным режимом (мы обычный участник).
      'devs_chat' => chat.copyWith(
        about: 'Вопросы, обсуждения, новости.',
        membersCount: 6130,
        slowMode: 30,
        overrides: const [models.ChatInheritedSetting.slowMode],
      ),
      'devs_jobs' => chat.copyWith(about: 'Вакансии и резюме. Публикуют админы.', membersCount: 3900),
      'devs_newbies' => chat.copyWith(about: 'Здесь можно спрашивать что угодно.', membersCount: 1210),
      'spices' => chat.copyWith(
        about: 'Ресторан восточной кухни. Ежедневно 12:00–23:00, ул. Лесная, 5. Бронь столиков — +7 495 123-45-67.',
        username: 'spices_rest',
        membersCount: 2140,
        myRole: models.ChatRole.writer,
      ),
      'spices_news' => chat.copyWith(membersCount: 2140),
      'spices_reviews' => chat.copyWith(about: 'Делитесь впечатлениями — мы читаем всё.', membersCount: 230),
      'spices_vip' => chat.copyWith(about: 'Закрытый клуб гостей: дегустации и ранняя бронь.', membersCount: 48),
      'coffee' => chat.copyWith(
        about: 'Кофейня у метро «Сокол». Каждый день 7:30–21:00.',
        username: 'zerno_coffee',
        membersCount: 312,
        myRole: models.ChatRole.owner,
      ),
      'coffee_news' => chat.copyWith(membersCount: 312),
      'coffee_staff' => chat.copyWith(about: 'Смены, поставки, рабочие вопросы.', membersCount: 6),
      'coffee_guests' => chat.copyWith(membersCount: 154),
      'kuksu' => chat.copyWith(
        about: 'Ресторан корейской кухни. Основан в 2014 году.',
        username: 'domkuksu',
        phone: '+79260906996',
        address: 'Москва, Симферопольский бульвар, 22, корп. 3, стр. 2',
        latitude: 55.650088,
        longitude: 37.606609,
        membersCount: 520,
        myRole: models.ChatRole.owner,
      ),
      'kuksu_news' => chat.copyWith(avatarPath: 'assets/demo/domkuksu_logo.png', membersCount: 520),
      'kuksu_guests' => chat.copyWith(about: 'Отзывы, вопросы, пожелания.', membersCount: 214),
      'kuksu_staff' => chat.copyWith(about: 'Смены и рабочие вопросы.', membersCount: 12),
      'news' => chat.copyWith(
        about: 'Новости мессенджера Iperon.',
        username: 'iperon_news',
        membersCount: 15400,
        myRole: models.ChatRole.reader,
      ),
      'flutter' => chat.copyWith(
        about: 'Всё о Flutter и Dart.',
        username: 'flutter_dev',
        membersCount: 52300,
        myRole: models.ChatRole.reader,
        // Под постом не больше 3 разных реакций — набрано, новые не поставить.
        maxReactions: 3,
      ),
      'tech' => chat.copyWith(
        about: 'Обзоры гаджетов и технологий.',
        username: 'tech_review',
        membersCount: 3100,
        myRole: models.ChatRole.owner,
      ),
      'shop' => chat.copyWith(membersCount: 920, myRole: models.ChatRole.reader),
      'iperon_dev' => chat.copyWith(
        about: 'Как мы делаем Iperon: архитектура, релизы, грабли.',
        username: 'iperon_dev',
        membersCount: 2480,
      ),
      'flutter_msk' => chat.copyWith(
        about: 'Flutter-сообщество Москвы: митапы, вакансии, помощь.',
        username: 'flutter_msk',
        membersCount: 864,
      ),
      'designers' => chat.copyWith(about: 'Закрытый клуб продуктовых дизайнеров. Вступление — по заявке.', membersCount: 312),
      _ => chat,
    };
  }

  @override
  Future<void> delete(String chatID, {bool forEveryone = false}) async {
    final chat = _chat(chatID);
    if (chat == null) return;
    // Из группы / канала сообщества выходим, но чат остаётся в сообществе —
    // можно вступить снова; удаляет его у всех только владелец.
    if (chat.inCommunity && _roleIn(chat) != models.ChatRole.owner) {
      _setSelf(chatID, null);
      _update(
        chatID,
        (c) => c.copyWith(
          isMember: false,
          myRole: models.ChatRole.reader,
          membersCount: max(0, c.membersCount - 1),
          unreadCount: 0,
          unreadMentions: 0,
          markedUnread: false,
          muted: false,
        ),
      );
      return;
    }
    // Сообщество — вместе со всеми его чатами.
    _chats = _chats.where((c) => c.id != chatID && c.communityID != chatID).toList();
    _emit();
  }

  @override
  Future<void> deleteFolder(String folderID) async {
    _folders = _folders.where((f) => f.isAll || f.id != folderID).toList();
    _foldersController.add(_folders);
  }

  @override
  Future<void> saveFolder(models.ChatFolder folder) async {
    final index = _folders.indexWhere((f) => f.id == folder.id);
    if (index >= 0) {
      _folders = [..._folders]..[index] = folder;
    } else {
      if (_folders.length >= models.chatFoldersLimit) return;
      _folders = [..._folders, folder];
    }
    _foldersController.add(_folders);
  }

  @override
  Future<void> reorderFolders(List<String> folderIDs) async {
    final byID = {for (final f in _folders) f.id: f};
    _folders = [
      ..._folders.where((f) => f.isAll),
      for (final id in folderIDs)
        if (byID[id] case final folder? when !folder.isAll) folder,
      // Не названные в folderIDs (не должно быть) — в конец, не теряем.
      ..._folders.where((f) => !f.isAll && !folderIDs.contains(f.id)),
    ];
    _foldersController.add(_folders);
  }

  // ─── Сообщения ────────────────────────────────────────────────────────────

  /// История по чатам (от старых к новым); генерируется при первом открытии.
  final _messages = <String, List<models.Message>>{};
  final _messagesController = StreamController<String>.broadcast();
  var _nextID = 0;

  String _id() => 'm${_nextID++}';

  List<models.Message> _history(String chatID) => _messages.putIfAbsent(chatID, () => _seedMessages(chatID));

  @override
  Future<bool> loadOlderMessages(String chatID) async => false;

  @override
  Future<List<String>> searchMessages(String chatID, String query) async {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const [];
    return [
      for (final m in _history(chatID).reversed)
        if (!m.service && (m.text.toLowerCase().contains(needle) || m.fileName.toLowerCase().contains(needle))) m.id,
    ];
  }

  /// Демо ищет только в памяти — вся «история» и так на устройстве.
  @override
  Future<ServerSearchPage> searchMessagesOnServer(String chatID, String query, {String? offsetID}) async =>
      const ServerSearchPage.status(ServerSearchStatus.skipped);

  @override
  Future<void> revealMessage(String chatID, String messageID) async {}

  @override
  Stream<List<models.Message>> watchMessages(String chatID) async* {
    yield _history(chatID);
    yield* _messagesController.stream.where((id) => id == chatID).map((_) => _history(chatID));
  }

  void _setMessages(String chatID, List<models.Message> messages) {
    _messages[chatID] = messages;
    _messagesController.add(chatID);
    final chat = _chat(chatID);
    if (chat != null && chat.isThread) _syncComments(chat);
  }

  void _updateMessage(String chatID, String messageID, models.Message Function(models.Message) change) {
    _setMessages(chatID, [for (final m in _history(chatID)) m.id == messageID ? change(m) : m]);
  }

  models.ChatLastMessage _lastOf(models.Message m) => models.ChatLastMessage(
    kind: m.kind,
    text: m.kind == models.MessageKind.file && m.text.isEmpty ? m.fileName : m.text,
    senderName: m.outgoing ? '' : m.senderName,
    outgoing: m.outgoing,
    status: m.status,
    date: m.date,
  );

  /// Последнее сообщение чата в списке — по истории (после правки/удаления).
  void _syncLast(String chatID) {
    final history = _history(chatID).where((m) => !m.service);
    _update(chatID, (c) => c.copyWith(lastMessage: history.isEmpty ? null : _lastOf(history.last)));
  }

  @override
  Future<void> sendMessage(
    String chatID, {
    String text = '',
    List<models.MessageEntity> entities = const [],
    models.MessageReply? reply,
    models.MessageKind kind = models.MessageKind.text,
    String localPath = '',
    String fileName = '',
    List<models.MessageMedia> media = const [],
    int duration = 0,
    List<int> waveform = const [],
    bool silent = false,
    DateTime? scheduleDate,
    bool linkPreview = true,
    models.MessagePoll? poll,
  }) async {
    if (scheduleDate != null && scheduleDate.isAfter(DateTime.now())) {
      _schedule(
        models.Message(
          id: _id(),
          chatID: chatID,
          text: text,
          entities: entities,
          outgoing: true,
          status: models.MessageStatus.pending,
          date: DateTime.now(),
          reply: reply,
          silent: silent,
          scheduledDate: scheduleDate,
          linkPreview: linkPreview ? _linkPreviewOf(text, entities) : null,
        ),
      );
      return;
    }
    final fileSize = kind == models.MessageKind.file ? await _fileSize(localPath) : 0;
    // Байты к загрузке: фото/видео альбома или одиночное медиа/файл.
    var uploadTotal = 0;
    if (kind != models.MessageKind.text) {
      final paths = media.isNotEmpty ? [for (final m in media) m.localPath] : [localPath];
      for (final (i, path) in paths.indexed) {
        final known = media.length > i ? media[i].size : 0;
        uploadTotal += known > 0 ? known : await _fileSize(path);
      }
    }
    final now = DateTime.now();
    final message = models.Message(
      id: _id(),
      chatID: chatID,
      kind: kind,
      text: text,
      entities: entities,
      outgoing: true,
      status: models.MessageStatus.pending,
      date: now,
      reply: reply,
      localPath: localPath,
      fileName: fileName,
      media: media,
      duration: duration,
      waveform: waveform,
      // Голосовое — «не прослушано», пока собеседник его не включит.
      mediaUnread: kind == models.MessageKind.voice,
      fileSize: fileSize,
      uploadTotal: uploadTotal,
      silent: silent,
      linkPreview: linkPreview && kind == models.MessageKind.text ? _linkPreviewOf(text, entities) : null,
      poll: poll,
      // Пост канала: сразу 1 просмотр (наш), дальше растут.
      views: _isChannel(chatID) ? 1 : 0,
      authorSignature: _chats.any((c) => c.id == chatID && c.type == models.ChatType.channel && c.signMessages) ? await _selfName() : '',
      commentsCloseDate: _commentsCloseDate(chatID, now),
    );
    _setMessages(chatID, [..._history(chatID), message]);
    _update(chatID, (c) => c.copyWith(lastMessage: _lastOf(message), draft: '', archived: false));
    _slowModeSent(chatID);

    if (uploadTotal > 0) {
      _simulateUpload(chatID, message.id, uploadTotal, onDone: () => _delivered(chatID, message.id));
    } else {
      _delivered(chatID, message.id);
    }
  }

  /// Превью первой ссылки (демо: заготовки для известных сайтов, иначе — имя
  /// хоста). Настоящие соберёт сервер.
  models.MessageLinkPreview? _linkPreviewOf(String text, List<models.MessageEntity> entities) {
    final url = firstLinkUrl(text, entities);
    final host = url == null ? null : Uri.tryParse(url)?.host.replaceFirst(RegExp(r'^www\.'), '');
    if (url == null || host == null || host.isEmpty) return null;
    final (site, title, description) = switch (host) {
      'flutter.dev' || 'docs.flutter.dev' => (
        'Flutter',
        'Flutter documentation',
        'Get started with Flutter. Widgets, examples, updates, and API docs to help you write your first Flutter app.',
      ),
      'github.com' => (
        'GitHub',
        'GitHub · Build and ship software on a single, collaborative platform',
        'Join the world’s most widely adopted developer platform.',
      ),
      'youtube.com' || 'youtu.be' => ('YouTube', 'YouTube', 'Смотрите любимые видео, слушайте музыку и делитесь ими с друзьями.'),
      'iperon.net' => ('Iperon', 'Iperon — мессенджер', 'Звонки, чаты и каналы с шифрованием.'),
      _ => (host, host, ''),
    };
    return models.MessageLinkPreview(url: url, siteName: site, title: title, description: description);
  }

  /// Отложенные по чатам (от ранних к поздним) и их таймеры (id → таймер).
  final _scheduled = <String, List<models.Message>>{};
  final _scheduleTimers = <String, Timer>{};
  final _scheduledController = StreamController<String>.broadcast();

  List<models.Message> _scheduledOf(String chatID) => _scheduled[chatID] ?? const [];

  void _setScheduled(String chatID, List<models.Message> messages) {
    _scheduled[chatID] = [...messages]..sort((a, b) => a.scheduledDate!.compareTo(b.scheduledDate!));
    _scheduledController.add(chatID);
  }

  /// В список отложенных + таймер на отправку.
  void _schedule(models.Message message) {
    final chatID = message.chatID;
    _scheduleTimers.remove(message.id)?.cancel();
    _setScheduled(chatID, [
      for (final m in _scheduledOf(chatID))
        if (m.id != message.id) m,
      message,
    ]);
    final delay = message.scheduledDate!.difference(DateTime.now());
    _scheduleTimers[message.id] = Timer(delay.isNegative ? Duration.zero : delay, () => sendScheduledNow(chatID, message.id));
  }

  @override
  Stream<List<models.Message>> watchScheduled(String chatID) async* {
    yield _scheduledOf(chatID);
    yield* _scheduledController.stream.where((id) => id == chatID).map((_) => _scheduledOf(chatID));
  }

  @override
  Future<void> sendScheduledNow(String chatID, String messageID) async {
    final message = _scheduledOf(chatID).where((m) => m.id == messageID).firstOrNull;
    await deleteScheduled(chatID, messageID);
    if (message == null) return;
    await sendMessage(
      chatID,
      text: message.text,
      entities: message.entities,
      reply: message.reply,
      silent: message.silent,
      linkPreview: message.linkPreview != null,
    );
  }

  @override
  Future<void> rescheduleMessage(String chatID, String messageID, DateTime date) async {
    final message = _scheduledOf(chatID).where((m) => m.id == messageID).firstOrNull;
    if (message != null) _schedule(message.copyWith(scheduledDate: date));
  }

  @override
  Future<void> deleteScheduled(String chatID, String messageID) async {
    _scheduleTimers.remove(messageID)?.cancel();
    _setScheduled(chatID, [
      for (final m in _scheduledOf(chatID))
        if (m.id != messageID) m,
    ]);
  }

  /// Идущие загрузки вложений (id сообщения → таймер), см. [cancelUpload].
  final _uploads = <String, Timer>{};

  /// Имитация загрузки на CDN: ~250–450 КБ/с с колебаниями, шаг 100 мс —
  /// чтобы прогресс было видно даже на сжатом фото.
  void _simulateUpload(String chatID, String messageID, int total, {required void Function() onDone}) {
    var sent = 0;
    _uploads[messageID] = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!_chats.any((c) => c.id == chatID) || !_history(chatID).any((m) => m.id == messageID)) {
        timer.cancel();
        _uploads.remove(messageID);
        return;
      }
      sent = min(total, sent + 25000 + _random.nextInt(20000));
      final done = sent >= total;
      _updateMessage(chatID, messageID, (m) => m.copyWith(uploadedBytes: done ? 0 : sent, uploadTotal: done ? 0 : total));
      if (done) {
        timer.cancel();
        _uploads.remove(messageID);
        onDone();
      }
    });
  }

  Future<int> _fileSize(String path) async {
    if (path.isEmpty) return 0;
    try {
      return await File(path).length();
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<void> setReactions(String chatID, String messageID, List<String> emojis) async {
    _updateMessage(chatID, messageID, (m) => m.copyWith(reactions: applyMyReactions(m.reactions, emojis)));
  }

  /// В демо сервер ничего не отклоняет.
  @override
  Future<void> retrySend(String chatID, String messageID) async {}

  @override
  Future<void> cancelUpload(String chatID, String messageID) async {
    _uploads.remove(messageID)?.cancel();
    await deleteMessage(chatID, messageID);
  }

  /// Сервер принял сообщение (после загрузки вложений, если были): ⏱ → ✓ →
  /// в личном чате собеседник читает, печатает, отвечает.
  void _delivered(String chatID, String messageID) {
    final message = _history(chatID).where((m) => m.id == messageID).firstOrNull;
    if (message == null) return;
    Timer(const Duration(milliseconds: 700), () => _setStatus(chatID, message.id, models.MessageStatus.sent));
    final chat = _chat(chatID);
    if (chat == null || chat.isSelf) {
      Timer(const Duration(milliseconds: 900), () => _setStatus(chatID, message.id, models.MessageStatus.read));
      return;
    }
    if (chat.type == models.ChatType.channel) return;
    Timer(const Duration(milliseconds: 1800), () {
      _setStatus(chatID, message.id, models.MessageStatus.read);
      // Голосовое собеседник прослушивает чуть позже, чем читает.
      if (message.kind == models.MessageKind.voice) {
        Timer(const Duration(seconds: 6), () {
          if (_chats.any((c) => c.id == chatID)) _updateMessage(chatID, message.id, (m) => m.copyWith(mediaUnread: false));
        });
      }
      // Иногда собеседник отвечает реакцией на наше сообщение.
      if (_random.nextInt(3) == 0 && _history(chatID).any((m) => m.id == message.id)) {
        final emoji = ['❤️', '👍', '🔥', '😂'][_random.nextInt(4)];
        _updateMessage(chatID, message.id, (m) => m.copyWith(reactions: addOtherReaction(m.reactions, emoji)));
      }
      final sender = chat.type == models.ChatType.private ? chat.title : _names[_random.nextInt(_names.length)];
      _update(chatID, (c) => c.copyWith(typing: [_typingOf(sender)]));
    });
    Timer(const Duration(milliseconds: 4200), () => _incoming(chatID));
  }

  /// «Печатает» от [name]; изредка — «отправляет фото / записывает аудио».
  models.ChatTyping _typingOf(String name) {
    const rare = [models.ChatActivity.uploadPhoto, models.ChatActivity.recordVoice];
    final activity = _random.nextInt(4) == 0 ? rare[_random.nextInt(rare.length)] : models.ChatActivity.typing;
    return models.ChatTyping(userID: name, name: name, activity: activity);
  }

  void _setStatus(String chatID, String messageID, models.MessageStatus status) {
    if (!_chats.any((c) => c.id == chatID)) return;
    if (status == models.MessageStatus.read) _readAt[messageID] = DateTime.now();
    _updateMessage(chatID, messageID, (m) => m.copyWith(status: status));
    final last = _history(chatID).lastOrNull;
    if (last?.id == messageID) _update(chatID, (c) => c.copyWith(lastMessage: _lastOf(last!)));
  }

  /// Входящее в чат: в историю (если она уже открыта) и в список чатов.
  void _incoming(String chatID, {bool mention = false}) {
    final chat = _chat(chatID);
    if (chat == null) return;
    final sender = chat.typing.isNotEmpty
        ? chat.typing.first.name
        : (chat.type == models.ChatType.private ? chat.title : _names[_random.nextInt(_names.length)]);
    final (text, entities) = parseMarkdownShortcuts(
      mention ? '@you ${_phrases[_random.nextInt(_phrases.length)]}' : _phrases[_random.nextInt(_phrases.length)],
    );
    final message = models.Message(
      id: _id(),
      chatID: chatID,
      text: text,
      entities: entities,
      senderName: chat.type == models.ChatType.private ? '' : sender,
      date: DateTime.now(),
      mentionUnread: mention,
    );
    if (_messages.containsKey(chatID)) _setMessages(chatID, [..._history(chatID), message]);
    _update(
      chatID,
      (c) => c.copyWith(
        typing: const [],
        unreadCount: c.unreadCount + 1,
        unreadMentions: c.unreadMentions + (mention ? 1 : 0),
        lastMessage: _lastOf(message),
      ),
    );
  }

  @override
  Future<void> editMessage(
    String chatID,
    String messageID,
    String text,
    List<models.MessageEntity> entities, {
    models.EditMedia? media,
    void Function(int sent, int total)? onUpload,
    bool Function()? isCancelled,
  }) async {
    _updateMessage(chatID, messageID, (m) {
      final edited = m.copyWith(text: text, entities: entities, edited: true, linkPreview: _linkPreviewOf(text, entities));
      // Вложения — локальные файлы как есть (сервера и CDN в демо нет).
      return media == null || media.isEmpty ? edited : applyEditMedia(edited, media);
    });
    _syncLast(chatID);
  }

  @override
  Future<void> deleteMessage(String chatID, String messageID, {bool forEveryone = true}) async {
    // Демо: собеседника нет — у себя и у всех удаляется одинаково.
    _setMessages(chatID, _history(chatID).where((m) => m.id != messageID).toList());
    _syncLast(chatID);
  }

  @override
  Future<void> setMessagePinned(String chatID, String messageID, bool pinned, {bool forEveryone = true}) async {
    // Только у себя — в личном с собеседником (в «Избранном» и группах выбора нет).
    final chat = _chat(chatID);
    final onlyMe = pinned && !forEveryone && chat != null && chat.type == models.ChatType.private && !chat.isSelf;
    _updateMessage(chatID, messageID, (m) => m.copyWith(pinned: pinned, pinnedOnlyMe: onlyMe));
    if (!pinned || !forEveryone) return;
    _setMessages(chatID, [
      ..._history(chatID),
      models.Message(
        id: _id(),
        chatID: chatID,
        outgoing: true,
        service: true,
        status: models.MessageStatus.read,
        date: DateTime.now(),
        pinnedMessageID: messageID,
      ),
    ]);
  }

  @override
  Stream<List<models.Message>> watchPinnedMessages(String chatID) => watchMessages(chatID).map(
    (messages) => [
      for (final m in messages.reversed)
        if (m.pinned && !m.service) m,
    ],
  );

  @override
  Future<void> unpinAllMessages(String chatID, {bool forEveryone = true}) async {
    _setMessages(chatID, [for (final m in _history(chatID)) m.pinned ? m.copyWith(pinned: false, pinnedOnlyMe: false) : m]);
  }

  @override
  Future<void> forwardMessages(String toChatID, List<models.Message> messages, {bool dropAuthor = false, bool dropCaptions = false}) async {
    final source = {for (final c in _chats) c.id: c};
    dropAuthor = dropAuthor || dropCaptions;
    // «Скрыть подписи» — только у медиа; текст без медиа остаётся.
    bool noCaption(models.Message m) => dropCaptions && messageMediaCount(m) > 0;
    final now = DateTime.now();
    final copies = [
      for (final (i, m) in messages.indexed)
        models.Message(
          id: _id(),
          chatID: toChatID,
          kind: m.kind,
          text: noCaption(m) ? '' : m.text,
          entities: noCaption(m) ? const [] : m.entities,
          outgoing: true,
          status: models.MessageStatus.pending,
          date: now.add(Duration(microseconds: i)),
          localPath: m.localPath,
          fileName: m.fileName,
          duration: m.duration,
          waveform: m.waveform,
          media: m.media,
          fileSize: m.fileSize,
          poll: m.poll,
          commentsCloseDate: _commentsCloseDate(toChatID, now),
          // Пересылка пересланного — автор оригинала остаётся прежним.
          forward: dropAuthor
              ? null
              : m.forward ??
                    (source[m.chatID]?.type == models.ChatType.channel
                        // Пост канала — «Переслано из» канала, с подписью автора.
                        ? models.MessageForward(
                            name: source[m.chatID]!.title,
                            chatID: m.chatID,
                            messageID: m.id,
                            signature: m.authorSignature,
                          )
                        : models.MessageForward(
                            self: m.outgoing,
                            name: m.outgoing ? '' : (m.senderName.isNotEmpty ? m.senderName : source[m.chatID]?.title ?? ''),
                          )),
        ),
    ];
    if (copies.isEmpty) return;
    _setMessages(toChatID, [..._history(toChatID), ...copies]);
    _update(toChatID, (c) => c.copyWith(lastMessage: _lastOf(copies.last), archived: false));
    _slowModeSent(toChatID);
    // Файлы уже на CDN — пересылка без загрузки: сразу «доставлено».
    for (final m in copies.take(copies.length - 1)) {
      Timer(const Duration(milliseconds: 700), () => _setStatus(toChatID, m.id, models.MessageStatus.sent));
    }
    _delivered(toChatID, copies.last.id);
  }

  /// Когда собеседник прочитал наше сообщение (при прочтении в демо);
  /// у истории — псевдослучайно вскоре после отправки.
  final _readAt = <String, DateTime>{};

  /// Собеседники, скрывающие время прочтения (демо — Ольга).
  static const _readTimeHidden = {'olga'};

  @override
  Future<MessageReadInfo> readInfo(String chatID, String messageID) async {
    final chat = _chat(chatID);
    final message = _history(chatID).where((m) => m.id == messageID).firstOrNull;
    if (chat == null || message == null) return const MessageReadInfo(MessageReadStatus.unavailable);
    final now = DateTime.now();
    if (!readReceiptsApply(chat, message, now)) {
      final unread = message.outgoing && message.status != models.MessageStatus.read;
      return MessageReadInfo(unread ? MessageReadStatus.notRead : MessageReadStatus.unavailable);
    }
    final random = Random(message.id.hashCode);
    DateTime after(int maxMinutes) {
      final date = message.date.add(Duration(minutes: 1 + random.nextInt(maxMinutes), seconds: random.nextInt(60)));
      return date.isAfter(now) ? now : date;
    }

    if (chat.type == models.ChatType.private) {
      if (_readTimeHidden.contains(chatID)) return const MessageReadInfo(MessageReadStatus.hidden);
      return MessageReadInfo(MessageReadStatus.read, date: _readAt[messageID] ?? after(40));
    }

    // Группа: прочитала часть участников (минимум один — раз ✓✓), реакции
    // под сообщением — от первых из них.
    final others = _allMembers(chatID).where((m) => !m.isSelf).toList()..shuffle(random);
    if (others.isEmpty) return const MessageReadInfo(MessageReadStatus.notRead);
    final count = max(1, (others.length * (0.4 + random.nextDouble() * 0.5)).round());
    final reactions = [
      for (final r in message.reactions)
        for (var i = 0; i < r.count - (r.chosen ? 1 : 0); i++) r.emoji,
    ];
    final readers = [
      for (final (i, m) in others.take(count).indexed)
        MessageReader(userID: m.id, name: m.name, date: after(180), reaction: i < reactions.length ? reactions[i] : ''),
    ]..sort((a, b) => b.date.compareTo(a.date));
    return MessageReadInfo(MessageReadStatus.read, readers: readers);
  }

  @override
  Future<void> readMessageContents(String chatID, String messageID) async =>
      _updateMessage(chatID, messageID, (m) => m.copyWith(mediaUnread: false));

  // У голосовых демо файла нет — плеер имитирует воспроизведение.
  @override
  Future<String?> voiceFile(models.Message message) async => null;

  @override
  Future<void> readReactions(String chatID, List<String> messageIDs) async {
    final unread = (_messages[chatID] ?? const <models.Message>[]).where((m) => m.reactionsUnread && messageIDs.contains(m.id)).length;
    if (unread == 0) return;
    for (final id in messageIDs) {
      _updateMessage(chatID, id, (m) => m.copyWith(reactionsUnread: false));
    }
    _update(chatID, (c) => c.copyWith(unreadReactions: (c.unreadReactions - unread).clamp(0, c.unreadReactions)));
  }

  @override
  Future<void> readAllReactions(String chatID) async {
    for (final m in [...?_messages[chatID]]) {
      if (m.reactionsUnread) _updateMessage(chatID, m.id, (m) => m.copyWith(reactionsUnread: false));
    }
    _update(chatID, (c) => c.copyWith(unreadReactions: 0));
  }

  @override
  Future<String?> nextUnreadReaction(String chatID) async =>
      (_messages[chatID] ?? const <models.Message>[]).where((m) => m.reactionsUnread).firstOrNull?.id;

  /// Самое старое непрочитанное упоминание; в ленте его нет (счётчик без
  /// сообщения) — счётчик устарел, обнуляем.
  @override
  Future<String?> nextUnreadMention(String chatID) async {
    final id = _history(chatID).where((m) => m.mentionUnread).firstOrNull?.id;
    if (id == null) _update(chatID, (c) => c.copyWith(unreadMentions: 0));
    return id;
  }

  @override
  Future<void> readMentions(String chatID, List<String> messageIDs) async {
    final unread = [
      for (final m in _messages[chatID] ?? const <models.Message>[])
        if (m.mentionUnread && (messageIDs.isEmpty || messageIDs.contains(m.id))) m.id,
    ];
    for (final id in unread) {
      _updateMessage(chatID, id, (m) => m.copyWith(mentionUnread: false));
    }
    if (messageIDs.isEmpty) {
      _update(chatID, (c) => c.copyWith(unreadMentions: 0));
    } else if (unread.isNotEmpty) {
      _update(chatID, (c) => c.copyWith(unreadMentions: (c.unreadMentions - unread.length).clamp(0, c.unreadMentions)));
    }
  }

  @override
  Future<void> setDraft(String chatID, String draft) async {
    final chat = _chat(chatID);
    if (chat == null || chat.draft == draft) return;
    _update(chatID, (c) => c.copyWith(draft: draft));
  }

  void _update(String chatID, models.Chat Function(models.Chat) change) {
    _chats = [for (final c in _chats) c.id == chatID ? change(c) : c];
    _emit();
  }

  // ─── Имитация жизни ───────────────────────────────────────────────────────

  void _startSimulation() {
    _timer ??= Timer.periodic(const Duration(seconds: 9), (_) => _tick());
  }

  void _stopSimulation() {
    _timer?.cancel();
    _timer = null;
  }

  /// Один «такт»: случайный неархивный чат (кроме каналов — там не печатают)
  /// начинает печатать, через 3 с приходит сообщение. Заодно наши отправленные
  /// сообщения становятся прочитанными.
  bool _isChannel(String chatID) => _chats.any((c) => c.id == chatID && c.type == models.ChatType.channel);

  void _tick() {
    _tickPolls();
    // Просмотры свежих постов открытых каналов растут.
    for (final channel in _chats.where((c) => c.type == models.ChatType.channel && _messages.containsKey(c.id))) {
      final history = _history(channel.id);
      final recent = history.where((m) => !m.service).toList().reversed.take(3).map((m) => m.id).toSet();
      if (recent.isEmpty) continue;
      _setMessages(channel.id, [for (final m in history) recent.contains(m.id) ? m.copyWith(views: m.views + 1 + _random.nextInt(12)) : m]);
    }

    // Изредка — новая заявка туда, где их ждут.
    final accepting = _chats.where(_acceptsRequests).toList();
    if (accepting.isNotEmpty && _random.nextInt(3) == 0) {
      final chat = accepting[_random.nextInt(accepting.length)];
      final now = DateTime.now();
      final approvalLinks = (_links[chat.id] ?? const <models.ChatInviteLink>[])
          .where((l) => l.requestApproval && l.isActive(now))
          .toList();
      final viaLink = chat.joinMode != models.ChatJoinMode.request || (approvalLinks.isNotEmpty && _random.nextBool());
      _addRequest(chat.id, link: viaLink && approvalLinks.isNotEmpty ? approvalLinks[_random.nextInt(approvalLinks.length)] : null);
    }

    final candidates = _chats
        .where(
          (c) =>
              c.isMember &&
              !c.archived &&
              !c.isSelf &&
              c.type != models.ChatType.channel &&
              c.type != models.ChatType.community &&
              c.draft.isEmpty &&
              !c.commentsClosed() &&
              // Новая группа, где пока только мы, — писать некому.
              (c.type == models.ChatType.private || c.membersCount > 1),
        )
        .toList();
    if (candidates.isEmpty) return;
    final chat = candidates[_random.nextInt(candidates.length)];
    final sender = chat.type == models.ChatType.private ? chat.title : _names[_random.nextInt(_names.length)];

    _update(chat.id, (c) => c.copyWith(typing: [_typingOf(sender)]));

    Timer(const Duration(seconds: 3), () {
      if (!_chats.any((c) => c.id == chat.id)) return;
      _incoming(chat.id, mention: chat.type != models.ChatType.private && _random.nextInt(5) == 0);
    });

    final readable = _chats.where((c) => c.lastMessage?.outgoing == true && c.lastMessage?.status == models.MessageStatus.sent);
    if (readable.isNotEmpty) {
      final c = readable.first;
      _update(c.id, (c) => c.copyWith(lastMessage: c.lastMessage!.copyWith(status: models.MessageStatus.read)));
      if (_messages.containsKey(c.id)) {
        _setMessages(c.id, [
          for (final m in _history(c.id))
            m.outgoing && m.status == models.MessageStatus.sent ? m.copyWith(status: models.MessageStatus.read) : m,
        ]);
      }
    }
  }

  // ─── Начальные данные ─────────────────────────────────────────────────────

  static const _names = ['Анна', 'Дмитрий', 'Ольга', 'Сергей', 'Мария', 'Алексей', 'Екатерина', 'Иван'];

  static const _phrases = [
    'Ок, договорились 👍',
    'Скинь, пожалуйста, ещё раз ссылку',
    'Буду через 10 минут',
    'Посмотрел, всё отлично',
    'А во сколько встречаемся?',
    'Спасибо!',
    'Созвонимся вечером?',
    'Уже выезжаю',
  ];

  List<models.Chat> _seedChats() {
    final now = DateTime.now();
    DateTime ago({int days = 0, int hours = 0, int minutes = 0}) => now.subtract(Duration(days: days, hours: hours, minutes: minutes));
    models.ChatLastMessage msg(
      String text, {
      required DateTime date,
      String sender = '',
      bool out = false,
      models.MessageStatus status = models.MessageStatus.sent,
      models.MessageKind kind = models.MessageKind.text,
    }) => models.ChatLastMessage(text: text, senderName: sender, outgoing: out, status: status, kind: kind, date: date);

    return [
      models.Chat(
        id: 'saved',
        type: models.ChatType.private,
        title: 'Избранное',
        isContact: true,
        isSelf: true,
        pinned: true,
        lastMessage: msg('Список покупок: молоко, хлеб, кофе', out: true, status: models.MessageStatus.read, date: ago(days: 1)),
      ),
      // Служебные уведомления «Iperon» (docs/plans/system-notices.md).
      models.Chat(
        id: 'iperon',
        type: models.ChatType.private,
        title: models.systemAccountName,
        peerUserID: models.systemUserID,
        unreadCount: 1,
        lastMessage: msg(t.systemNotice.newLoginTitle, date: ago(hours: 2)),
      ),
      models.Chat(
        id: 'anna',
        type: models.ChatType.private,
        title: 'Анна Смирнова',
        isContact: true,
        pinned: true,
        unreadCount: 2,
        lastMessage: msg('Ты сегодня будешь на встрече?', date: ago(minutes: 4)),
      ),
      models.Chat(
        id: 'team',
        type: models.ChatType.group,
        title: 'Команда Iperon',
        unreadCount: 14,
        unreadMentions: 1,
        lastMessage: msg('Релиз 0.0.240 ушёл в TestFlight', sender: 'Дмитрий', date: ago(minutes: 12)),
      ),
      models.Chat(
        id: 'dmitry',
        type: models.ChatType.private,
        title: 'Дмитрий Козлов',
        isContact: true,
        lastMessage: msg('Скинул макеты, глянь', out: true, status: models.MessageStatus.sent, date: ago(minutes: 30)),
      ),
      models.Chat(
        id: 'news',
        type: models.ChatType.channel,
        title: 'Iperon News',
        muted: true,
        unreadCount: 3,
        lastMessage: msg('Встречайте папки в списке чатов!', kind: models.MessageKind.photo, date: ago(hours: 1)),
      ),
      models.Chat(
        id: 'olga',
        type: models.ChatType.private,
        title: 'Ольга',
        isContact: true,
        draft: 'Напомни, пожалуйста, адрес',
        lastMessage: msg('Хорошо, до завтра', date: ago(hours: 2)),
      ),
      // Сообщества: строка в списке — сводка по их чатам (см. `_present`),
      // сами чаты — ниже, в «Чатах сообществ».
      models.Chat(id: 'district', type: models.ChatType.community, title: 'Жители ЖК «Северный»', muted: true),
      models.Chat(
        id: 'family',
        type: models.ChatType.group,
        title: 'Семья ❤️',
        lastMessage: msg('', kind: models.MessageKind.photo, sender: 'Мама', date: ago(hours: 5)),
      ),
      models.Chat(
        id: 'unknown',
        type: models.ChatType.private,
        title: '+7 916 123-45-67',
        unreadCount: 1,
        lastMessage: msg('Здравствуйте! Вы продаёте велосипед?', date: ago(hours: 7)),
      ),
      models.Chat(
        id: 'sergey',
        type: models.ChatType.private,
        title: 'Сергей Петров',
        isContact: true,
        markedUnread: true,
        lastMessage: msg('', kind: models.MessageKind.voice, date: ago(days: 1, hours: 2)),
      ),
      models.Chat(
        id: 'flutter',
        type: models.ChatType.channel,
        title: 'Flutter Dev',
        lastMessage: msg('Вышел Flutter 4.2 — что нового', date: ago(days: 1, hours: 5)),
      ),
      models.Chat(
        id: 'maria',
        type: models.ChatType.private,
        title: 'Мария',
        isContact: true,
        lastMessage: msg('договор.pdf', kind: models.MessageKind.file, out: true, status: models.MessageStatus.read, date: ago(days: 2)),
      ),
      models.Chat(
        id: 'football',
        type: models.ChatType.group,
        title: 'Футбол по средам ⚽',
        muted: true,
        unreadCount: 5,
        lastMessage: msg('Кто сегодня идёт?', sender: 'Иван', date: ago(days: 2, hours: 3)),
      ),
      models.Chat(
        id: 'alexey',
        type: models.ChatType.private,
        title: 'Алексей',
        isContact: true,
        lastMessage: msg('', kind: models.MessageKind.video, date: ago(days: 3)),
      ),
      models.Chat(id: 'devs', type: models.ChatType.community, title: 'Flutter Russia'),
      // Бизнес-страницы: ресторан (мы гость) и своя кофейня (мы владелец —
      // можно создавать группы и каналы внутри).
      models.Chat(id: 'spices', type: models.ChatType.community, title: 'Ресторан «Пряности»'),
      models.Chat(id: 'coffee', type: models.ChatType.community, title: 'Кофейня «Зерно»', pinned: true),
      // С настоящими логотипом и обложкой (ассеты демо) — мы владелец.
      models.Chat(
        id: 'kuksu',
        type: models.ChatType.community,
        title: 'Ресторан «Дом куксу»',
        avatarPath: 'assets/demo/domkuksu_logo.png',
        coverPath: 'assets/demo/domkuksu_cover.jpg',
      ),
      models.Chat(
        id: 'tech',
        type: models.ChatType.channel,
        title: 'Техно-обзор',
        // Админ разрешил только некоторые реакции.
        reactionsMode: models.ChatReactionsMode.some,
        reactions: const ['🔥', '👍', '🤯', '❤️'],
        lastMessage: msg('Обзор нового iPhone', kind: models.MessageKind.video, date: ago(days: 6)),
      ),
      models.Chat(
        id: 'school',
        type: models.ChatType.group,
        title: 'Родители 5 «Б»',
        // Реакции в группе выключены.
        reactionsMode: models.ChatReactionsMode.none,
        archived: true,
        unreadCount: 41,
        muted: true,
        lastMessage: msg('Сдаём на экскурсию до пятницы', sender: 'Ольга', date: ago(hours: 6)),
      ),
      models.Chat(
        id: 'shop',
        type: models.ChatType.channel,
        title: 'Скидки и акции',
        archived: true,
        unreadCount: 8,
        lastMessage: msg('−30% на всё до воскресенья', date: ago(days: 1)),
      ),
      models.Chat(
        id: 'old',
        type: models.ChatType.private,
        title: 'Курьер',
        archived: true,
        lastMessage: msg('Заказ доставлен', date: ago(days: 40)),
      ),
      // Не подписаны — открываются по ссылкам из постов «Iperon News» и чата
      // команды (в списке их нет, внизу «Подписаться» / «Вступить»).
      models.Chat(
        id: 'iperon_dev',
        type: models.ChatType.channel,
        title: 'Iperon Dev',
        isMember: false,
        myRole: models.ChatRole.reader,
        lastMessage: msg('Перевели звонки на LiveKit — групповые на подходе', date: ago(hours: 6)),
      ),
      models.Chat(
        id: 'flutter_msk',
        type: models.ChatType.group,
        title: 'Flutter Moscow',
        isMember: false,
        myRole: models.ChatRole.reader,
        lastMessage: msg('Кто идёт на митап в четверг?', sender: 'Ольга', date: ago(hours: 3)),
      ),
      models.Chat(
        id: 'designers',
        type: models.ChatType.group,
        title: 'Дизайнеры интерфейсов',
        isMember: false,
        myRole: models.ChatRole.reader,
        lastMessage: msg('Скинула гайдлайны по иконкам', sender: 'Мария', date: ago(hours: 9)),
      ),
      // ─── Чаты сообществ ───
      ..._seedCommunityChats(ago, msg),
    ];
  }

  /// Чаты демо-сообществ: канал объявлений + группы по темам (где-то мы
  /// участник, где-то нет; «закрытые темы» — по заявке).
  List<models.Chat> _seedCommunityChats(
    DateTime Function({int days, int hours, int minutes}) ago,
    models.ChatLastMessage Function(
      String text, {
      required DateTime date,
      String sender,
      bool out,
      models.MessageStatus status,
      models.MessageKind kind,
    })
    msg,
  ) {
    models.Chat chat(
      String communityID,
      String id,
      models.ChatType type,
      String title, {
      bool announcements = false,
      bool member = true,
      int unread = 0,
      models.ChatRole role = models.ChatRole.writer,
      required models.ChatLastMessage last,
    }) => models.Chat(
      id: id,
      type: type,
      title: title,
      communityID: communityID,
      announcements: announcements,
      isMember: member,
      unreadCount: unread,
      myRole: member ? role : models.ChatRole.reader,
      lastMessage: last,
    );

    const group = models.ChatType.group;
    const channel = models.ChatType.channel;
    const reader = models.ChatRole.reader;
    const owner = models.ChatRole.owner;
    return [
      chat(
        'district',
        'district_news',
        channel,
        'Жители ЖК «Северный»',
        announcements: true,
        unread: 2,
        role: reader,
        last: msg('Завтра отключат горячую воду с 10:00', date: ago(hours: 3)),
      ),
      chat(
        'district',
        'district_neighbors',
        group,
        'Соседи',
        unread: 25,
        // Мы — модератор темы (не админ сообщества).
        role: models.ChatRole.admin,
        last: msg('Кто-нибудь видел рыжего кота у 2-го подъезда?', sender: 'Ольга', date: ago(hours: 4)),
      ),
      chat(
        'district',
        'district_parking',
        group,
        'Парковка',
        member: false,
        last: msg('Шлагбаум снова не открывается', sender: 'Иван', date: ago(hours: 5)),
      ),
      chat(
        'district',
        'district_kids',
        group,
        'Детская площадка',
        member: false,
        last: msg('Завтра субботник в 11:00', sender: 'Мария', date: ago(days: 1)),
      ),

      chat(
        'devs',
        'devs_news',
        channel,
        'Flutter Russia',
        announcements: true,
        role: reader,
        last: msg('Flutter 4.2: разбор релиза', date: ago(days: 5)),
      ),
      chat(
        'devs',
        'devs_chat',
        group,
        'Общий чат',
        last: msg('Вопрос по go_router и вложенным навигаторам', sender: 'Екатерина', date: ago(days: 4)),
      ),
      chat(
        'devs',
        'devs_jobs',
        channel,
        'Вакансии',
        member: false,
        role: reader,
        last: msg('Senior Flutter, удалёнка, от 350k', date: ago(days: 1)),
      ),
      chat(
        'devs',
        'devs_newbies',
        group,
        'Новичкам',
        member: false,
        last: msg('С чего начать изучение Dart?', sender: 'Алексей', date: ago(hours: 7)),
      ),

      chat(
        'spices',
        'spices_news',
        channel,
        'Ресторан «Пряности»',
        announcements: true,
        unread: 1,
        role: reader,
        last: msg('Новое осеннее меню уже в ресторане 🍂', kind: models.MessageKind.photo, date: ago(days: 1, hours: 3)),
      ),
      chat(
        'spices',
        'spices_reviews',
        group,
        'Отзывы гостей',
        member: false,
        last: msg('Плов — лучший в городе!', sender: 'Сергей', date: ago(hours: 8)),
      ),
      chat(
        'spices',
        'spices_vip',
        group,
        'Для постоянных гостей',
        member: false,
        last: msg('Дегустация вин в пятницу', sender: 'Анна', date: ago(days: 2)),
      ),
      chat(
        'spices',
        'spices_staff',
        group,
        'Персонал',
        member: false,
        last: msg('Смена на субботу утверждена', sender: 'Ольга', date: ago(hours: 2)),
      ),

      chat(
        'coffee',
        'coffee_news',
        channel,
        'Кофейня «Зерно»',
        announcements: true,
        role: owner,
        last: msg('С понедельника открываемся в 7:30 ☕️', out: true, status: models.MessageStatus.read, date: ago(days: 2)),
      ),
      chat(
        'coffee',
        'coffee_staff',
        group,
        'Сотрудники',
        role: owner,
        last: msg('Завтра поставка зерна в 9:00', sender: 'Мария', date: ago(days: 1)),
      ),
      chat(
        'coffee',
        'coffee_guests',
        group,
        'Гости',
        role: owner,
        last: msg('А овсяное молоко есть?', sender: 'Иван', date: ago(hours: 10)),
      ),

      chat(
        'kuksu',
        'kuksu_news',
        channel,
        'Ресторан «Дом куксу»',
        announcements: true,
        role: owner,
        last: msg('Добро пожаловать в сообщество ресторана!', out: true, status: models.MessageStatus.read, date: ago(hours: 1)),
      ),
      chat(
        'kuksu',
        'kuksu_guests',
        group,
        'Гости',
        role: owner,
        last: msg('Спасибо за вечер, всё было очень вкусно!', sender: 'Анна', date: ago(minutes: 40)),
      ),
      chat(
        'kuksu',
        'kuksu_staff',
        group,
        'Персонал',
        role: owner,
        last: msg('График на неделю в закрепе', sender: 'Мария', date: ago(hours: 5)),
      ),
    ];
  }

  /// Диалог личного чата: (наше?, текст с markdown-ярлыками).
  static const _dialog = [
    (false, 'Привет! Как дела?'),
    (true, 'Привет 👋 Всё отлично, сам как?'),
    (false, 'Тоже норм. Слушай, **важно**: встреча переносится на __пятницу__'),
    (true, 'Ок, понял. Во сколько?'),
    (false, 'В 15:00, вот ссылка на док: https://iperon.net/docs'),
    (true, '~~Завтра~~ Сегодня вечером посмотрю'),
    (false, 'Код от домофона `4815`, если что'),
    (false, 'И не читай это: ||в пятницу будет торт 🎂||'),
    (true, '> встреча переносится на пятницу\nТогда я возьму ноутбук'),
    (false, 'Отлично, договорились'),
  ];

  static const _groupDialog = [
    'Всем привет! Кидаю план на неделю',
    '**Понедельник** — созвон, __вторник__ — ревью',
    'А где посмотреть задачи? #планирование',
    'Вот доска: [Задачи](https://iperon.net/board)',
    'Спасибо 🙏',
    'Кто возьмёт ревью ветки `chats`?',
    'Я посмотрю сегодня',
    'Дизайнеры зовут в свой чат: https://iperon.net/+DesignClubJoin',
  ];

  static const _channelPosts = [
    '**Обновление 0.0.240** 🎉\n\n• папки в списке чатов\n• поиск прячется при прокрутке\n• новые табы на «Звонках»\n\nПодробнее: https://iperon.net/blog',
    'Опрос недели: чем вы пользуетесь чаще — __личными чатами__ или __группами__? Пишите в комментариях #опрос',
    '> Хороший мессенджер — тот, который не замечаешь\n\nДелимся планами на осень в нашем блоге.',
    'Подписывайтесь на канал разработчиков: https://iperon.net/iperon_dev\nА обсудить Flutter можно в https://iperon.net/flutter_msk 🚀',
  ];

  /// История чата для демо: несколько дней переписки, кончается тем же
  /// последним сообщением, что видно в списке.
  /// «Iperon»: включили облачный пароль, потом вход с чужого устройства.
  List<models.Message> _seedSystemNotices(models.Chat chat) {
    final end = chat.lastMessage?.date ?? DateTime.now();
    models.Message notice(String id, pb.MessageSystemNotice notice, DateTime date) {
      final (:text, :entities) = systemNoticeText(t, notice, russian: LocaleSettings.currentLocale == AppLocale.ru);
      return models.Message(
        id: id,
        chatID: chat.id,
        text: text,
        entities: entities,
        date: date,
        systemNotice: systemNoticeFromPb(pb.MessageContent(systemNotice: notice)),
      );
    }

    return [
      notice(
        '1',
        pb.MessageSystemNotice(
          kind: pb.MessageSystemNotice_Kind.CLOUD_PASSWORD_SET,
          sessionID: idBytes(idHex(getIt.get<Auth>().session.sessionID)),
          deviceModel: 'iPhone 16 Pro',
        ),
        end.subtract(const Duration(days: 3)),
      ),
      notice(
        '2',
        pb.MessageSystemNotice(
          kind: pb.MessageSystemNotice_Kind.NEW_LOGIN,
          sessionID: idBytes('6716a2f0c1d2e3f4a5b6c7d8'),
          deviceModel: 'Pixel 9',
          os: 2,
          osVersion: '16',
          appVersion: '0.0.240',
          ip: '185.12.34.56',
          locationEnglish: 'Kazan, Russia',
          locationRussian: 'Казань, Россия',
          loginMethod: pb.MessageSystemNotice_LoginMethod.CALL_PASSWORD,
        ),
        end,
      ),
    ];
  }

  List<models.Message> _seedMessages(String chatID) {
    final chat = _chat(chatID);
    // У сообщества своей ленты нет — сообщения в его чатах.
    if (chat == null || chat.type == models.ChatType.community) return [];
    if (chat.isSystem) return _seedSystemNotices(chat);
    final now = DateTime.now();
    final last = chat.lastMessage;
    final end = last?.date ?? now;
    var date = end.subtract(const Duration(days: 2, hours: 3));
    final result = <models.Message>[];

    void add(
      String raw, {
      bool out = false,
      String sender = '',
      models.MessageKind kind = models.MessageKind.text,
      String fileName = '',
      int duration = 0,
      bool service = false,
      models.MessageReply? reply,
      int album = 0,
      bool spoiler = false,
      bool pinned = false,
      String pinnedMessageID = '',
      List<models.MessageReaction> reactions = const [],
      models.MessagePoll? poll,
      bool mention = false,
      Duration step = const Duration(minutes: 7),

      /// Форма видео-сообщения (план 32); `null` — не видео-сообщение.
      models.VideoMessageShape? shape,
    }) {
      date = date.add(step);
      final (text, entities) = poll != null ? (poll.question, const <models.MessageEntity>[]) : parseMarkdownShortcuts(raw);
      result.add(
        models.Message(
          id: _id(),
          chatID: chatID,
          kind: poll != null ? models.MessageKind.poll : kind,
          poll: poll,
          text: text,
          entities: entities,
          outgoing: out,
          senderName: out ? '' : sender,
          status: models.MessageStatus.read,
          date: date,
          fileName: fileName,
          duration: duration,
          service: service,
          reply: reply,
          media: [
            for (var i = 0; i < album; i++)
              models.MessageMedia(kind: i == 2 ? models.MessageKind.video : models.MessageKind.photo, spoiler: spoiler),
            if (album == 0 && spoiler) models.MessageMedia(kind: kind, spoiler: true),
            if (shape != null) models.MessageMedia(kind: models.MessageKind.video, shape: shape, duration: duration),
          ],
          reactions: reactions,
          mentionUnread: mention,
          pinned: pinned,
          pinnedMessageID: pinnedMessageID,
          linkPreview: kind == models.MessageKind.text && !service ? _linkPreviewOf(text, entities) : null,
        ),
      );
    }

    models.MessageReaction r(String emoji, [int count = 1, bool chosen = false]) =>
        models.MessageReaction(emoji: emoji, count: count, chosen: chosen);

    switch (chat.type) {
      case models.ChatType.private when chat.isSelf:
        add('Идея: папки чатов как в Telegram, но с __сообществами__', out: true);
        add('', out: true, kind: models.MessageKind.file, fileName: 'план_релиза.pdf', step: const Duration(hours: 20));
        add('Ссылка на статью https://flutter.dev/docs', out: true, step: const Duration(hours: 5));
      case models.ChatType.private:
        for (final (i, (out, text)) in _dialog.indexed) {
          add(
            text,
            out: out,
            step: Duration(minutes: i == 5 ? 60 * 18 : 3 + i),
          );
        }
        add('Вид из окна 🌇', kind: models.MessageKind.photo, reactions: [r('❤️', 1, true)], step: const Duration(hours: 9));
        add('Угадай, где я 😏', kind: models.MessageKind.photo, spoiler: true);
        add(
          'Поездка на выходных 🏔',
          out: true,
          kind: models.MessageKind.photo,
          album: 4,
          reactions: [r('🔥')],
          step: const Duration(minutes: 40),
        );
        add('', out: true, kind: models.MessageKind.voice, duration: 12);
        final quoted = result[2];
        add(
          'Тогда до пятницы!',
          out: true,
          reply: models.MessageReply(messageID: quoted.id, senderName: chat.title, text: quoted.text),
        );
        // Видео-сообщения — по примеру каждой формы (план 32): смотреть дизайн
        // без записи. Файла в демо-истории нет — пузыри показывают заглушку.
        for (final (i, shape) in models.VideoMessageShape.values.indexed) {
          add('', out: i == 1, kind: models.MessageKind.videoMessage, shape: shape, duration: 5 + i * 3);
        }
      case models.ChatType.group || models.ChatType.community:
        add('Анна добавила Ивана', service: true);
        for (final (i, text) in _groupDialog.indexed) {
          add(
            text,
            out: i == 6,
            sender: _names[i % _names.length],
            step: Duration(minutes: 4 + i * 9),
          );
        }
        add(
          'Фото с митапа',
          sender: 'Мария',
          kind: models.MessageKind.photo,
          album: 6,
          pinned: true,
          reactions: [r('👍', 5), r('❤️', 3, true), r('🔥', 2)],
          step: const Duration(hours: 20),
        );
        add('', sender: 'Мария', service: true, pinnedMessageID: result.last.id, step: const Duration(minutes: 1));
        add('', sender: 'Иван', kind: models.MessageKind.file, fileName: 'отчёт_сентябрь.xlsx', pinned: true);
        add('', sender: 'Иван', service: true, pinnedMessageID: result.last.id, step: const Duration(minutes: 1));
        add('', sender: 'Дмитрий', poll: _seedPoll(channel: false), step: const Duration(minutes: 20));
        // Непрочитанное упоминание (бейдж «@» в списке) — кнопка «@» ведёт к нему.
        if (chat.unreadMentions > 0) add('@you глянь отчёт до пятницы, пожалуйста 🙏', sender: 'Ольга', mention: true);
      case models.ChatType.channel:
        // Реакции канала — только из разрешённых админом.
        final allowed = chat.reactionsMode == models.ChatReactionsMode.some ? chat.reactions : const ['👍', '🔥', '❤️'];
        for (final (i, post) in _channelPosts.indexed) {
          add(
            post,
            // «Опрос недели» — настоящим опросом.
            poll: i == 1 ? _seedPoll(channel: true) : null,
            reactions: chat.reactionsMode == models.ChatReactionsMode.none
                ? const []
                : [for (final (j, emoji) in allowed.take(3).indexed) r(emoji, 140 - j * 45 + i * 13)],
            step: const Duration(hours: 14),
          );
        }
    }

    // История не должна уходить в будущее относительно последнего сообщения.
    if (result.isNotEmpty && !result.last.date.isBefore(end)) {
      final shift = result.last.date.difference(end) + const Duration(minutes: 5);
      for (var i = 0; i < result.length; i++) {
        result[i] = result[i].copyWith(date: result[i].date.subtract(shift));
      }
    }

    if (last != null) {
      final (text, entities) = parseMarkdownShortcuts(last.text);
      result.add(
        models.Message(
          id: _id(),
          chatID: chatID,
          kind: last.kind,
          text: last.kind == models.MessageKind.file ? '' : text,
          entities: entities,
          fileName: last.kind == models.MessageKind.file ? last.text : '',
          duration: last.kind == models.MessageKind.voice ? 23 : 0,
          mediaUnread: last.kind == models.MessageKind.voice && !last.outgoing,
          outgoing: last.outgoing,
          senderName: last.senderName,
          status: last.status,
          date: last.date,
        ),
      );
    }
    if (chat.type == models.ChatType.channel) return _withChannelStats(chat, result);
    return result;
  }

  /// Посты канала: просмотры (старые — больше, до ~60% подписчиков) и, если
  /// комментарии включены, их число и последние комментаторы.
  List<models.Message> _withChannelStats(models.Chat chat, List<models.Message> posts) {
    final audience = max(chat.membersCount, 40);
    return [
      for (final (i, m) in posts.indexed)
        if (m.service)
          m
        else
          m.copyWith(
            views: (audience * (0.25 + 0.35 * (posts.length - i) / posts.length)).round() + i * 7,
            authorSignature: chat.signMessages ? _signatures[i % _signatures.length] : '',
            commentsCount: chat.commentsEnabled ? (i * 7 + 3) % 19 : 0,
            commenters: chat.commentsEnabled ? _seedCommenters(m.id, (i * 7 + 3) % 19) : const [],
            commentsCloseDate: chat.commentsTimeLimit > 0 ? m.date.add(Duration(seconds: chat.commentsTimeLimit)) : null,
          ),
    ];
  }

  /// Подписи авторов постов в демо-каналах с «Подписывать сообщения».
  static const _signatures = ['Анна Смирнова', 'Дмитрий Козлов', 'Мария Иванова'];

  /// Наше имя для подписи постов — из своего профиля (пусто — «Вы»).
  Future<String> _selfName() async {
    try {
      final profile = await getIt.get<Repositories>().myProfile.getByUserID(userID: getIt.get<Auth>().session.userID);
      final name = '${profile.fistName} ${profile.lastName}'.trim();
      return name.isEmpty ? 'Вы' : name;
    } catch (_) {
      return 'Вы';
    }
  }

  // ─── Комментарии к постам канала ──────────────────────────────────────────

  static const _commentPhrases = [
    'Наконец-то! Давно ждал 🔥',
    'А когда будет на Android?',
    'Отличная новость 👍',
    'Подскажите, как включить?',
    'У меня уже работает, спасибо!',
    'Интересно, а что с темами?',
    '+1, очень удобно',
    'Можно подробнее про приватность?',
  ];

  /// Автор [i]-го демо-комментария к посту [postID] (детерминированно — те же
  /// имена и в счётчике под постом, и в самой ветке).
  String _commentAuthor(String postID, int i) => _names[(postID.hashCode.abs() + i * 3) % _names.length];

  /// Последние (до 3) разные комментаторы для [count] комментариев.
  List<String> _seedCommenters(String postID, int count) {
    final result = <String>[];
    for (var i = count - 1; i >= 0 && result.length < 3; i--) {
      final name = _commentAuthor(postID, i);
      if (!result.contains(name)) result.add(name);
    }
    return result;
  }

  static String _threadID(String channelID, String postID) => 'thread-$channelID-$postID';

  @override
  Future<String> openComments(String channelID, String postID) async {
    final threadID = _threadID(channelID, postID);
    if (_chats.any((c) => c.id == threadID)) return threadID;
    final channel = _chat(channelID);
    final post = _history(channelID).where((m) => m.id == postID).firstOrNull;
    if (channel == null || post == null) return '';

    // Первым — сам пост («Переслано из канала»), затем «Начало обсуждения» и
    // комментарии.
    final count = min(post.commentsCount, 30);
    final now = DateTime.now();
    final span = now.difference(post.date);
    final messages = <models.Message>[
      models.Message(
        id: 'post-$postID',
        chatID: threadID,
        kind: post.kind,
        poll: post.poll,
        text: post.text,
        entities: post.entities,
        media: post.media,
        fileName: post.fileName,
        duration: post.duration,
        status: models.MessageStatus.read,
        date: post.date,
        forward: models.MessageForward(name: channel.title, chatID: channel.id, messageID: post.id, signature: post.authorSignature),
        linkPreview: post.linkPreview,
      ),
      models.Message(
        id: _id(),
        chatID: threadID,
        text: 'Начало обсуждения',
        service: true,
        status: models.MessageStatus.read,
        date: post.date.add(const Duration(seconds: 1)),
      ),
      for (var i = 0; i < count; i++)
        models.Message(
          id: _id(),
          chatID: threadID,
          text: _commentPhrases[(postID.hashCode.abs() + i) % _commentPhrases.length],
          senderName: _commentAuthor(postID, i),
          status: models.MessageStatus.read,
          date: post.date.add(span * ((i + 1) / (count + 1))),
        ),
    ];
    _chats = [
      ..._chats,
      models.Chat(
        id: threadID,
        type: models.ChatType.group,
        title: channel.title,
        threadOf: channelID,
        threadPostID: postID,
        commentsCloseDate: post.commentsCloseDate,
        membersCount: max(channel.membersCount, 2),
        reactionsMode: channel.reactionsMode,
        reactions: channel.reactions,
        createdAt: now,
      ),
    ];
    _emit();
    _setMessages(threadID, messages);
    return threadID;
  }

  /// Срок комментариев нового поста в канале [chatID] (по «Сроку
  /// комментирования» на момент публикации); `null` — бессрочно / не канал.
  DateTime? _commentsCloseDate(String chatID, DateTime date) {
    final chat = _chat(chatID);
    if (chat == null || chat.type != models.ChatType.channel || chat.commentsTimeLimit <= 0) return null;
    return date.add(Duration(seconds: chat.commentsTimeLimit));
  }

  @override
  Future<void> setCommentsClosed(String channelID, String postID, bool closed) async {
    final date = closed ? DateTime.now() : null;
    _updateMessage(channelID, postID, (m) => m.copyWith(commentsCloseDate: date));
    final threadID = _threadID(channelID, postID);
    if (_chats.any((c) => c.id == threadID)) _update(threadID, (c) => c.copyWith(commentsCloseDate: date));
  }

  /// Ветка изменилась — у поста в канале обновляются счётчик и комментаторы.
  void _syncComments(models.Chat thread) {
    final comments = _history(thread.id).where((m) => !m.service && m.id != 'post-${thread.threadPostID}').toList();
    final commenters = <String>[];
    for (final m in comments.reversed) {
      final name = m.outgoing ? 'Вы' : m.senderName;
      if (!commenters.contains(name)) commenters.add(name);
      if (commenters.length == 3) break;
    }
    if (!_messages.containsKey(thread.threadOf)) return;
    _updateMessage(thread.threadOf, thread.threadPostID, (m) => m.copyWith(commentsCount: comments.length, commenters: commenters));
  }

  List<models.ChatFolder> _seedFolders() => const [
    models.ChatFolder(id: 'all', isAll: true),
    models.ChatFolder(
      id: 'unread',
      title: 'Непрочитанные',
      includeContacts: true,
      includeNonContacts: true,
      includeGroups: true,
      includeChannels: true,
      includeCommunities: true,
      excludeRead: true,
    ),
    models.ChatFolder(id: 'personal', title: 'Личные', includeContacts: true, includeNonContacts: true),
    models.ChatFolder(id: 'groups', title: 'Группы', includeGroups: true),
    models.ChatFolder(id: 'channels', title: 'Каналы', includeChannels: true),
    models.ChatFolder(id: 'communities', title: 'Сообщества', includeCommunities: true),
    models.ChatFolder(id: 'work', title: 'Работа', includeChatIDs: ['team', 'dmitry', 'devs', 'flutter']),
  ];
}
