import 'dart:async';
import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:messenger/repositories.dart';

import '../../constants.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../api.dart';
import '../../protobuf.dart';
import '../../tickets/ticket_list.dart';

import 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit() : super(SettingsState());

  final logger = getIt.get<Logger>();
  final api = getIt.get<API>();
  final repositories = getIt.get<Repositories>();

  StreamSubscription<Uint8List>? _subscription;
  StreamSubscription<void>? _tickets;
  StreamSubscription<ApiConnectionStatus>? _ticketsConnection;

  Future<void> initialization() async {
    emit(state.copyWith(status: Status.loading));

    final deviceSessions = await repositories.deviceSessions.getAll();
    emit(state.copyWith(status: Status.loading, countDeviceSessions: deviceSessions.length));

    _subscription = api.on(MessageType.DEVICE_SESSIONS).listen((payload) {
      if (isClosed) return;

      final response = DeviceSessions_Response.fromBuffer(payload);
      emit(state.copyWith(status: Status.success, countDeviceSessions: response.results.length));
    });

    // «Обратная связь»: бейдж непрочитанных ответов поддержки — из кэша (виден
    // и без сети), обновляется с каждой записью в таблицу обращений.
    _tickets = repositories.db.onChange(const ['tickets']).listen((_) => unawaited(_reloadTicketsUnread()));
    // Стрим снова открыт — список и бейдж догоняют ответы поддержки, пришедшие
    // без нас (без сети, в фоне).
    // Статус дёргается на каждый входящий пакет, в том числе на ответ на сам
    // список: без паузы ответ порождал бы следующий refresh (инцидент 0.0.748).
    _ticketsConnection = api.connectionStatusStream.listen((status) {
      if (status != ApiConnectionStatus.connected) return;
      final now = DateTime.now();
      if (now.difference(_lastAutoTicketsRefresh) < autoTicketsRefreshInterval) return;
      _lastAutoTicketsRefresh = now;
      unawaited(_refreshTickets());
    });
    await _loadTicketsUnread();

    // Свой профиль: ответ MY_PROFILE (API._handleMessage) скачивает аватар и
    // привязывает его к профилю, а оттуда он попадает в список аккаунтов.
    // Иначе аватар с другого устройства (или после переустановки) появлялся
    // только после захода в «Мой профиль». Без сети — что есть в кэше.
    unawaited(api.sendEncoded(MessageType.MY_PROFILE, MyProfile_Request().writeToBuffer()).catchError((_) {}));

    // Список обращений — тихо: ответ обновляет кэш, кэш — бейдж. Не удалось —
    // остаётся кэш.
    unawaited(_refreshTickets());

    // sendEncoded может ждать готовности стрима — за время await кубит мог
    // закрыться, поэтому не эмитим в закрытый кубит.
    await api.sendEncoded(MessageType.DEVICE_SESSIONS, DeviceSessions_Request().writeToBuffer());
    if (isClosed) return;

    emit(state.copyWith(status: Status.success));
  }

  /// По подписке вызывается без ожидания: событие приходит и после закрытия
  /// кубита (окно троттлинга), когда БД уже может закрываться — ошибка только в
  /// журнал.
  Future<void> _reloadTicketsUnread() async {
    try {
      await _loadTicketsUnread();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  Future<void> _loadTicketsUnread() async {
    final count = await repositories.tickets.unreadCount();
    if (!isClosed && count != state.ticketsUnread) emit(state.copyWith(ticketsUnread: count));
  }

  /// Одно обновление списка за раз: запрос во время обновления (reconnect при
  /// открытых настройках) не теряется, а выполняется следом — его ответ может
  /// быть свежее.
  Future<void>? _ticketsRefresh;
  bool _ticketsRefreshQueued = false;

  /// Минимальная пауза между автоматическими обновлениями бейджа обращений.
  static const autoTicketsRefreshInterval = Duration(seconds: 30);
  DateTime _lastAutoTicketsRefresh = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> _refreshTickets() {
    final running = _ticketsRefresh;
    if (running != null) {
      _ticketsRefreshQueued = true;
      return running;
    }
    return _ticketsRefresh = _fetchTickets().whenComplete(() {
      _ticketsRefresh = null;
      if (!_ticketsRefreshQueued || isClosed) return;
      _ticketsRefreshQueued = false;
      unawaited(_refreshTickets());
    });
  }

  Future<void> _fetchTickets() async {
    try {
      if (await fetchTicketList(api: api, tickets: repositories.tickets, logger: logger)) await _loadTicketsUnread();
    } catch (error, stackTrace) {
      // Обращения выключены на сервере (Unimplemented) или сеть не ответила —
      // в кэше остаётся то, что было.
      logger.handle(error, stackTrace);
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    _tickets?.cancel();
    _ticketsConnection?.cancel();
    return super.close();
  }
}
