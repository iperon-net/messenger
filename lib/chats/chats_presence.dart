import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import '../api.dart';
import '../di.dart';
import '../logger.dart';
import '../protobuf.dart';
import '../repositories.dart';
import 'chats_mapping.dart';
import '../account_scope.dart';

/// «В сети» собеседников личных чатов. Сервер шлёт PRESENCE-push только тем,
/// у кого человек в контактах, поэтому для открытого окна чата (собеседник
/// может быть и не в контактах) присутствие спрашиваем сами: при открытии,
/// после переподключения и раз в [_pollInterval], пока окно открыто. То же —
/// для собеседников всех личных чатов, пока открыт список ([setListPeers]):
/// зелёная точка у аватара. Push'и (контакты) тоже ловим. Видимость гейтит сервер («Время захода»): скрыто —
/// item без времени (старый сервер — без item'а), показываем «был(а) недавно»
/// и стираем закэшированное время.
///
/// `online` эфемерный — только в памяти; время захода пишем в кэш профилей
/// (`profiles.lastSeenAt`), оттуда его берёт список чатов (и без сети).
class ChatsPresence implements AccountService {
  /// Аккаунт этого сервиса: зависимости берутся из него, а не из «текущего» —
  /// после переключения аккаунта незавершённые операции не уйдут в чужой.
  final AccountScope _scope = AccountScope.current;

  ChatsPresence._();

  static ChatsPresence get instance => AccountScope.current.resolve(ChatsPresence._);

  static const _pollInterval = Duration(seconds: 30);

  /// Сервер принимает до 1024 userID за запрос.
  static const _batchLimit = 1000;

  API get _api => _scope.api;
  Logger get _logger => getIt.get<Logger>();

  /// Кто сейчас в сети (hex userID). Нет записи — не в сети / неизвестно.
  final _online = <String>{};

  /// Открытые окна: hex userID → (байты, сколько окон смотрят).
  final _watched = <String, ({Uint8List userID, int count})>{};

  /// Собеседники личных чатов из списка чатов (hex userID → байты).
  var _listPeers = <String, Uint8List>{};

  final _changed = StreamController<void>.broadcast();
  StreamSubscription<Uint8List>? _pushSubscription;
  StreamSubscription<ApiConnectionStatus>? _connectionSubscription;
  Timer? _poll;

  /// Изменилось «в сети» у кого-то — список чатов / окно перечитывают.
  Stream<void> get changed => _changed.stream;

  bool isOnline(String userID) => _online.contains(userID);

  /// Окно чата с [userID] открыто — держим его присутствие свежим. Парный
  /// вызов — [unwatch].
  void watch(Uint8List userID) {
    _start();
    final key = idHex(userID);
    final current = _watched[key];
    _watched[key] = (userID: userID, count: (current?.count ?? 0) + 1);
    if (current == null) unawaited(_refresh([userID]));
    _ensurePoll();
  }

  /// Список чатов показан с собеседниками [userIDs] — держим их «в сети»
  /// свежим; новые в списке спрашиваем сразу. Пустой список — перестать.
  void setListPeers(Iterable<Uint8List> userIDs) {
    final next = {for (final userID in userIDs) idHex(userID): userID};
    final added = [
      for (final entry in next.entries)
        if (!_listPeers.containsKey(entry.key) && !_watched.containsKey(entry.key)) entry.value,
    ];
    _listPeers = next;
    if (next.isNotEmpty) {
      _start();
      _ensurePoll();
    } else {
      _stopPollIfIdle();
    }
    if (added.isNotEmpty) unawaited(_refresh(added));
  }

  void _ensurePoll() => _poll ??= Timer.periodic(_pollInterval, (_) => _refreshWatched());

  void _stopPollIfIdle() {
    if (_watched.isNotEmpty || _listPeers.isNotEmpty) return;
    _poll?.cancel();
    _poll = null;
  }

  void unwatch(Uint8List userID) {
    final key = idHex(userID);
    final current = _watched[key];
    if (current == null) return;
    if (current.count > 1) {
      _watched[key] = (userID: current.userID, count: current.count - 1);
      return;
    }
    _watched.remove(key);
    _stopPollIfIdle();
  }

  void _start() {
    _pushSubscription ??= _api.on(MessageType.PRESENCE).listen((payload) {
      unawaited(_apply(Presence_Response.fromBuffer(payload).items));
    });
    // Стрим переподключился (в т.ч. вернулись из фона) — онлайн мог устареть.
    _connectionSubscription ??= _api.connectionStatusStream.listen((status) {
      if (status == ApiConnectionStatus.connected) _refreshWatched();
    });
  }

  /// Минимальная пауза между автоматическими опросами присутствия. Статус
  /// `connected` дёргается на каждый входящий пакет, в том числе на ответ
  /// самого опроса: без паузы ответ порождал бы следующий (инцидент 0.0.748).
  static const autoRefreshInterval = Duration(seconds: 30);
  DateTime _lastAutoRefresh = DateTime.fromMillisecondsSinceEpoch(0);

  void _refreshWatched() {
    // Стрима нет (фон, нет сети) — не дёргаем сервер впустую; после
    // переподключения освежит connectionStatusStream.
    if (_api.connectionStatus != ApiConnectionStatus.connected) return;
    final now = DateTime.now();
    if (now.difference(_lastAutoRefresh) < autoRefreshInterval) return;
    final userIDs = {for (final w in _watched.values) idHex(w.userID): w.userID, ..._listPeers};
    if (userIDs.isEmpty) return;
    _lastAutoRefresh = now;
    unawaited(_refresh(userIDs.values.toList()));
  }

  Future<void> _refresh(List<Uint8List> userIDs) async {
    if (userIDs.isEmpty) return;
    if (userIDs.length > _batchLimit) {
      for (var i = 0; i < userIDs.length; i += _batchLimit) {
        await _refresh(userIDs.sublist(i, min(i + _batchLimit, userIDs.length)));
      }
      return;
    }
    final (status, payload) = await _api.unaryEncodedWithResponse(MessageType.PRESENCE, Presence_Request(userIDs: userIDs).writeToBuffer());
    // Нет сети — остаёмся на прошлом (онлайн снимет следующий удачный опрос).
    if (status.status != APIStatus.success || payload == null) return;
    final items = Presence_Response.fromBuffer(payload).items;
    // Не пришёл — скрыт от нас (старый сервер так и отвечает): как item без
    // присутствия.
    final returned = {for (final item in items) idHex(item.userID)};
    await _apply([
      ...items,
      for (final userID in userIDs)
        if (!returned.contains(idHex(userID))) Presence_Item(userID: userID),
    ]);
  }

  Future<void> _apply(List<Presence_Item> items) async {
    var changed = false;
    final writes = <Future<void>>[];
    final profiles = getIt.get<Repositories>().profiles;
    for (final item in items) {
      final key = idHex(item.userID);
      changed = (item.online ? _online.add(key) : _online.remove(key)) || changed;
      // В сети — lastSeen это срок онлайн-метки (в будущем), не время захода.
      if (item.online) continue;
      final seconds = item.lastSeen.toInt();
      // 0 — время скрыто «Временем захода» (или неизвестно): стираем кэш, иначе
      // так и висело бы время, видимое до того, как его скрыли.
      writes.add(
        (seconds > 0
                ? profiles.updateLastSeen(userID: item.userID, lastSeen: DateTime.fromMillisecondsSinceEpoch(seconds * 1000))
                : profiles.clearLastSeen(userID: item.userID))
            .catchError((Object error, StackTrace stackTrace) => _logger.handle(error, stackTrace)),
      );
    }
    // Профиль перечитывает время захода из кэша по [changed] — сначала запись.
    await Future.wait(writes);
    if (changed || writes.isNotEmpty) _changed.add(null);
  }

  /// Переключение аккаунта: остановить таймеры и подписки этого аккаунта.
  @override
  Future<void> dispose() async {
    await _pushSubscription?.cancel();
    _pushSubscription = null;
    await _connectionSubscription?.cancel();
    _connectionSubscription = null;
    _poll?.cancel();
    _poll = null;
  }
}
