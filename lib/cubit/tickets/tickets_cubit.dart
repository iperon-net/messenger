import 'dart:async';

import 'package:bloc/bloc.dart';

import '../../api.dart';
import '../../constants.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../repositories.dart';
import '../../tickets/ticket_list.dart';
import 'tickets_state.dart';

/// «Мои обращения»: список из кэша (виден и без сети), при открытии — свежий
/// с сервера. Любое изменение обращений (ответ поддержки, действие на другом
/// устройстве — `TICKET_UPDATE` через `API._handleMessage`) попадает в кэш, а
/// оттуда — в список по подписке на таблицу.
class TicketsCubit extends Cubit<TicketsState> {
  TicketsCubit({API? api, Repositories? repositories, Logger? logger})
    : api = api ?? getIt.get<API>(),
      repositories = repositories ?? getIt.get<Repositories>(),
      logger = logger ?? getIt.get<Logger>(),
      super(const TicketsState());

  final API api;
  final Repositories repositories;
  final Logger logger;

  StreamSubscription<void>? _changes;
  StreamSubscription<ApiConnectionStatus>? _connection;

  /// Минимальная пауза между автоматическими обновлениями списка.
  static const autoRefreshInterval = Duration(seconds: 30);
  DateTime _lastAutoRefresh = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> initialization() async {
    emit(state.copyWith(status: Status.loading));
    _changes = repositories.db.onChange(const ['tickets'], triggerImmediately: false).listen((_) => unawaited(_reload()));
    // Стрим снова открыт — свежий список: изменения, пришедшие без нас (без
    // сети, в фоне), иначе ждали бы ручного обновления. Статус дёргается на
    // каждый входящий пакет, в том числе на ответ на сам список: без паузы
    // ответ порождал бы следующий refresh (инцидент 0.0.748).
    _connection = api.connectionStatusStream.listen((status) {
      if (status != ApiConnectionStatus.connected) return;
      final now = DateTime.now();
      if (now.difference(_lastAutoRefresh) < autoRefreshInterval) return;
      _lastAutoRefresh = now;
      unawaited(refresh());
    });
    await _load();
    if (isClosed) return;
    await refresh();
  }

  /// Перечитывание по подписке на таблицу: событие приходит и после закрытия
  /// кубита (окно троттлинга), когда БД уже может закрываться — ошибка только в
  /// журнал.
  Future<void> _reload() async {
    try {
      await _load();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  Future<void> _load() async {
    final (items, unread) = await (repositories.tickets.list(), repositories.tickets.unreadIds()).wait;
    if (isClosed) return;
    emit(state.copyWith(status: Status.success, items: items, unread: unread));
  }

  /// Свежий список с сервера. Не удался — [TicketsState.failed] (кэш остаётся
  /// на экране), повтор — снова сюда.
  Future<void> refresh() async {
    if (isClosed || state.refreshing) return;
    emit(state.copyWith(refreshing: true, failed: false));
    var failed = false;
    try {
      failed = !await fetchTicketList(api: api, tickets: repositories.tickets, logger: logger);
      // Подписка на таблицу перечитает список сама, но её сообщения идут из
      // изолята БД — читаем сразу, не дожидаясь.
      if (!failed) await _load();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      failed = true;
    }
    if (!isClosed) emit(state.copyWith(refreshing: false, failed: failed));
  }

  @override
  Future<void> close() {
    _changes?.cancel();
    _connection?.cancel();
    return super.close();
  }
}
