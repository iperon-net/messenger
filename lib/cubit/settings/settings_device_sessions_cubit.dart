import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:messenger/auth.dart';
import 'package:messenger/repositories.dart';
import 'package:messenger/utils.dart';

import '../../constants.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../models.dart';
import '../../api.dart';
import '../../protobuf.dart';

import 'settings_device_sessions_state.dart';

class SettingsDeviceSessionsCubit extends Cubit<SettingsDeviceSessionsState> {
  SettingsDeviceSessionsCubit({this.syncTimeout = defaultSyncTimeout, this.snapshotInterval = defaultSnapshotInterval})
    : super(SettingsDeviceSessionsState(deviceSessions: []));

  /// Сколько после смены флага «Принимать на этом устройстве» ждать снимок,
  /// подтверждающий её.
  static const defaultSyncTimeout = Duration(seconds: 5);
  final Duration syncTimeout;

  /// Минимальная пауза между автоматическими перезапросами снимка. Статус
  /// `connected` дёргается на каждый входящий пакет — и на ответ на сам
  /// снимок тоже, — а этот кубит живёт в ветке таба, пока пользователь не
  /// закроет её. Без паузы ответ на снимок порождал бы следующий запрос:
  /// экран «Устройств» зацикливал трафик (~200 unary/с, инцидент 0.0.748).
  static const defaultSnapshotInterval = Duration(seconds: 5);
  final Duration snapshotInterval;

  DateTime _lastSnapshotRequest = DateTime.fromMillisecondsSinceEpoch(0);

  final logger = getIt.get<Logger>();
  final api = getIt.get<API>();
  final auth = getIt.get<Auth>();
  final repositories = getIt.get<Repositories>();
  final utils = getIt.get<Utils>();

  StreamSubscription<Uint8List>? _subscription;
  StreamSubscription<ApiConnectionStatus>? _connection;

  /// Ждущий подтверждения смены флага «Принимать на этом устройстве»: его
  /// завершает снимок `DEVICE_SESSIONS`.
  Completer<void>? _snapshotWaiter;

  /// Какую смену ждём (сессия и запрошенные значения, null — флаг не меняли):
  /// подтверждает только снимок, в котором у целевой сессии флаги равны
  /// запрошенным, — устаревший ответ (загрузка, чужая смена) не разблокирует
  /// переключатели, их разблокирует таймаут с ошибкой.
  ({Uint8List sessionID, bool? secretChatsDisabled, bool? callsDisabled})? _pendingChange;

  /// Запросить свежий снимок; ошибка отправки — только в журнал: снимок придёт
  /// и push-ем, а при переподключении стрима запрос повторится сам (не раньше,
  /// чем через [snapshotInterval] — см. слушателя ниже).
  void _requestSnapshotLogged() {
    _lastSnapshotRequest = DateTime.now();
    unawaited(_requestSnapshot().then((_) {}, onError: (Object error, StackTrace stackTrace) => logger.handle(error, stackTrace)));
  }

  Future<void> initialization() async {
    emit(state.copyWith(status: Status.loading));

    final deviceSessions = await repositories.deviceSessions.getAll();
    if (isClosed) return;
    final currentSessionID = auth.session.sessionID;

    emit(
      state.copyWith(
        status: Status.success,
        deviceSessions: deviceSessions
            .map((session) => session.copyWith(isCurrent: listEquals(session.sessionID, currentSessionID)))
            .toList(),
      ),
    );

    // Подписываемся до отправки запроса, чтобы не пропустить ответ, если он
    // придёт быстро.
    _subscription = api.on(MessageType.DEVICE_SESSIONS).listen(_onSnapshot);
    // Стрим снова открыт — свежий снимок: флаги могли сменить с другого
    // устройства, пока сети не было (push до нас не дошёл).
    _connection = api.connectionStatusStream.listen((status) {
      if (status != ApiConnectionStatus.connected) return;
      // В том числе на ответ на сам снимок: без паузы ответ порождал бы
      // следующий запрос (см. [defaultSnapshotInterval]).
      if (DateTime.now().difference(_lastSnapshotRequest) < snapshotInterval) return;
      _requestSnapshotLogged();
    });

    _lastSnapshotRequest = DateTime.now();
    await _requestSnapshot();
  }

  Future<void> _requestSnapshot() => api.sendEncoded(MessageType.DEVICE_SESSIONS, DeviceSessions_Request().writeToBuffer());

  void _onSnapshot(Uint8List payload) {
    if (isClosed) return;

    final response = DeviceSessions_Response.fromBuffer(payload);
    final currentSessionID = auth.session.sessionID;
    final deviceSessions = <DeviceSessionsModel>[
      for (final item in response.results)
        DeviceSessionsModel.fromDeviceSession(item, isCurrent: listEquals(item.sessionID, currentSessionID)),
    ];
    emit(state.copyWith(status: Status.success, deviceSessions: deviceSessions, synced: true));

    // Смена подтверждена, если у целевой сессии флаги равны запрошенным.
    final pending = _pendingChange;
    if (pending != null) {
      final applied = deviceSessions.any(
        (session) =>
            listEquals(session.sessionID, pending.sessionID) &&
            (pending.callsDisabled == null || session.callsDisabled == pending.callsDisabled) &&
            (pending.secretChatsDisabled == null || session.secretChatsDisabled == pending.secretChatsDisabled),
      );
      if (applied) {
        _pendingChange = null;
        _snapshotWaiter?.complete();
        _snapshotWaiter = null;
      }
    }
  }

  Future<void> terminate(List<Uint8List> sessionID) async {
    if (state.requestStatus == Status.loading) return;
    // loading и пустая ошибка — до первого await: пока идёт проверка сети,
    // повторное нажатие не уйдёт вторым запросом, а повторная ошибка снова
    // покажется (неотличимое состояние кубит не эмитит).
    emit(state.copyWith(requestStatus: Status.loading, error: ''));
    final online = await utils.hasNetwork();
    if (isClosed) return;
    if (!online) {
      emit(state.copyWith(requestStatus: Status.success, error: 'grpcError.unableConnectServer'));
      return;
    }

    final status = await api.unaryEncoded(
      MessageType.DEVICE_SESSIONS_TERMINATE,
      DeviceSessionsTerminate_Request(sessionID: sessionID).writeToBuffer(),
    );
    if (isClosed) return;
    if (status.status == APIStatus.error) {
      emit(state.copyWith(requestStatus: Status.success, error: status.error.isEmpty ? 'grpcError.internalServerError' : status.error));
      return;
    }
    emit(state.copyWith(requestStatus: Status.success));
    // Завершённая сессия уходит из списка со свежим снимком: push мог потеряться.
    _requestSnapshotLogged();
  }

  /// «Принимать на этом устройстве» (план 41): сменить у своей [sessionID]
  /// приём новых секретных чатов / входящих звонков (null — не менять).
  /// Значение в состоянии не подменяем: его принесёт свежий снимок
  /// `DEVICE_SESSIONS`, который сервер рассылает после смены (его же получат
  /// соседние устройства). Без сети на сервер не идём — ошибка сразу, а не
  /// после дедлайна unary.
  Future<void> update(Uint8List sessionID, {bool? secretChatsDisabled, bool? callsDisabled}) async {
    if (state.requestStatus == Status.loading) return;
    emit(state.copyWith(requestStatus: Status.loading, error: ''));
    final online = await utils.hasNetwork();
    if (isClosed) return;
    if (!online) {
      emit(state.copyWith(requestStatus: Status.success, error: 'grpcError.unableConnectServer'));
      return;
    }

    // Переключатели разблокируем не по ответу unary, а по снимку с новым
    // значением: иначе при утерянном push и оборванном стриме старое значение
    // осталось бы на экране как будто ничего не случилось. Снимок может прийти
    // и до ответа — ждущий заводим до запроса. Сам запрос снимка не ждём:
    // зависшая отправка (барьер пересоздания ключа) не должна держать
    // переключатели, снимок придёт и push-ем.
    final waiter = Completer<void>();
    _snapshotWaiter = waiter;
    _pendingChange = (sessionID: sessionID, secretChatsDisabled: secretChatsDisabled, callsDisabled: callsDisabled);
    _requestSnapshotLogged();
    final status = await api.unaryEncoded(
      MessageType.DEVICE_SESSIONS_UPDATE,
      DeviceSessionsUpdate_Request(
        sessionID: sessionID,
        secretChatsDisabled: secretChatsDisabled,
        callsDisabled: callsDisabled,
      ).writeToBuffer(),
    );
    if (isClosed) return;
    if (status.status == APIStatus.error) {
      _snapshotWaiter = null;
      _pendingChange = null;
      // Сервер ответил ошибкой, но запись могла примениться до сбоя рассылки —
      // переспрашиваем срез, чтобы экран увидел правду (не найдена — она и
      // правда исчезнет из списка).
      _requestSnapshotLogged();
      // Сессии уже нет (завершена с другого устройства, а снимок ещё не дошёл).
      final notFound = status.error == 'deviceSessions.notFound';
      emit(
        state.copyWith(
          requestStatus: Status.success,
          error: notFound
              ? 'screenSettingsDevices.sessionNotFound'
              : status.error.isEmpty
              ? 'grpcError.internalServerError'
              : status.error,
        ),
      );
      return;
    }

    var error = '';
    try {
      await waiter.future.timeout(syncTimeout);
    } on TimeoutException {
      error = 'screenSettingsDevices.changeNotConfirmed';
    }
    if (isClosed) return;
    if (identical(_snapshotWaiter, waiter)) {
      _snapshotWaiter = null;
      _pendingChange = null;
    }
    emit(state.copyWith(requestStatus: Status.success, error: error));
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    _connection?.cancel();
    return super.close();
  }
}
