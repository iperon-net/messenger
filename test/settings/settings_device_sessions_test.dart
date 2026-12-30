import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' show StatusCode;
import 'package:messenger/api.dart';
import 'package:messenger/auth.dart';
import 'package:messenger/constants.dart';
import 'package:messenger/cubit/settings/settings_device_sessions_cubit.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/protobuf.dart';
import 'package:messenger/repositories/repositories.dart' as repo;
import 'package:messenger/utils.dart';
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart';

import '../support/fake_api.dart';

void main() {
  late FakeApi api;
  late FakeUtils utils;
  late FakeDeviceSessions deviceSessions;
  late SettingsDeviceSessionsCubit cubit;

  setUp(() async {
    api = FakeApi();
    utils = FakeUtils();
    deviceSessions = FakeDeviceSessions();
    deviceSessions.cached = [
      models.DeviceSessionsModel(sessionID: Uint8List.fromList([1]), deviceModel: 'Current Phone', os: 2, osVersion: '16'),
      models.DeviceSessionsModel(sessionID: Uint8List.fromList([2]), deviceModel: 'Other Mac', os: 3),
    ];

    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    getIt.registerSingleton<API>(api);
    getIt.registerSingleton<Auth>(FakeAuth(models.Session(sessionID: [1])));
    getIt.registerSingleton<repo.Repositories>(FakeRepositories(deviceSessions));
    getIt.registerSingleton<Utils>(utils);
    cubit = SettingsDeviceSessionsCubit();
  });

  tearDown(() async {
    await cubit.close();
    await api.dispose();
    await getIt.reset();
  });

  test('сначала показывает кэш и отмечает текущее устройство', () async {
    await cubit.initialization();

    expect(cubit.state.status, Status.success);
    expect(cubit.state.deviceSessions, hasLength(2));
    expect(cubit.state.deviceSessions[0].isCurrent, isTrue);
    expect(cubit.state.deviceSessions[1].isCurrent, isFalse);
    expect(api.sentMessages.single.type, MessageType.DEVICE_SESSIONS);
  });

  test('stream заменяет список свежими устройствами', () async {
    await cubit.initialization();

    api.emitMessage(
      MessageType.DEVICE_SESSIONS,
      DeviceSessions_Response(
        results: [
          DeviceSessions_DeviceSession(
            sessionID: [3],
            deviceModel: 'New iPhone',
            os: 1,
            osVersion: '19.0',
            appVersion: '2.0.0',
            appBuildNumber: '100',
            locationEnglish: 'Berlin',
            locationRussian: 'Берлин',
            updateAt: Timestamp(seconds: Int64(1700000000)),
          ),
        ],
      ).writeToBuffer(),
    );
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.deviceSessions, hasLength(1));
    final session = cubit.state.deviceSessions.single;
    expect(session.sessionID, [3]);
    expect(session.isCurrent, isFalse);
    expect(session.deviceModel, 'New iPhone');
    expect(session.appVersion, '2.0.0');
    expect(session.locationRussian, 'Берлин');
    expect(session.updateAt.millisecondsSinceEpoch, 1700000000000);
  });

  test('завершение сессии отправляет sessionID и завершает loading', () async {
    await cubit.terminate([
      Uint8List.fromList([7, 8, 255]),
    ]);

    expect(cubit.state.requestStatus, Status.success);
    expect(api.unaryCalls.single.type, MessageType.DEVICE_SESSIONS_TERMINATE);
    final request = DeviceSessionsTerminate_Request.fromBuffer(api.unaryCalls.single.payload);
    expect(request.sessionID, [
      [7, 8, 255],
    ]);
    // Завершённая сессия уходит из списка со свежим снимком: push мог потеряться.
    expect(api.sentMessages.last.type, MessageType.DEVICE_SESSIONS);
  });

  test('ошибка завершения не выдаётся за успех и сохраняет список', () async {
    await cubit.initialization();
    final cachedSessions = cubit.state.deviceSessions;
    api.enqueueUnaryResult(
      MessageType.DEVICE_SESSIONS_TERMINATE,
      const APICallStatus(status: APIStatus.error, statusCode: StatusCode.unavailable, error: 'grpcError.unableConnectServer'),
    );

    await cubit.terminate([
      Uint8List.fromList([2]),
    ]);

    expect(cubit.state.requestStatus, Status.success);
    expect(cubit.state.error, 'grpcError.unableConnectServer');
    expect(cubit.state.deviceSessions, cachedSessions);
  });

  // --- «Принимать на этом устройстве» (план 41) ---

  test('снимок с сервера ставит synced и читает флаги и дату первого входа', () async {
    expect(cubit.state.synced, isFalse);
    await cubit.initialization();
    expect(cubit.state.synced, isFalse, reason: 'кэш SQLite — ещё не снимок');

    api.emitMessage(
      MessageType.DEVICE_SESSIONS,
      DeviceSessions_Response(
        results: [
          DeviceSessions_DeviceSession(
            sessionID: [2],
            deviceModel: 'Other Mac',
            os: 3,
            callsDisabled: true,
            secretChatsDisabled: true,
            createdAt: Timestamp(seconds: Int64(1700000000)),
          ),
        ],
      ).writeToBuffer(),
    );
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.synced, isTrue);
    final session = cubit.state.deviceSessions.single;
    expect(session.callsDisabled, isTrue);
    expect(session.secretChatsDisabled, isTrue);
    expect(session.createdAt.millisecondsSinceEpoch, 1700000000000);
  });

  test('старый сервер без createdAt: дата неизвестна', () async {
    await cubit.initialization();
    api.emitMessage(
      MessageType.DEVICE_SESSIONS,
      DeviceSessions_Response(
        results: [
          DeviceSessions_DeviceSession(sessionID: [2]),
        ],
      ).writeToBuffer(),
    );
    await Future<void>.delayed(Duration.zero);

    final session = cubit.state.deviceSessions.single;
    expect(session.hasCreatedAt, isFalse);
    expect(session.callsDisabled, isFalse);
    expect(session.secretChatsDisabled, isFalse);
  });

  test('update уходит unary только с заданным флагом; значение меняет и разблокирует только снимок', () async {
    await cubit.initialization();
    final before = cubit.state.deviceSessions;

    final changing = cubit.update(Uint8List.fromList([2]), callsDisabled: true);
    await Future<void>.delayed(Duration.zero);

    // Unary ушёл и отвечен, но переключатели ещё заблокированы и состояние не
    // подменено — ждём снимок с новым значением.
    expect(cubit.state.requestStatus, Status.loading);
    expect(cubit.state.deviceSessions, before);
    expect(api.unaryCalls.single.type, MessageType.DEVICE_SESSIONS_UPDATE);
    final request = DeviceSessionsUpdate_Request.fromBuffer(api.unaryCalls.single.payload);
    expect(request.sessionID, [2]);
    expect(request.callsDisabled, isTrue);
    expect(request.hasSecretChatsDisabled(), isFalse, reason: 'незаданное поле сервер не меняет');

    // Устаревший снимок (ответ на загрузку или чужая смена) — не подтверждение:
    // флаг не равен запрошенному.
    api.emitMessage(
      MessageType.DEVICE_SESSIONS,
      DeviceSessions_Response(
        results: [
          DeviceSessions_DeviceSession(sessionID: [2], deviceModel: 'Other Mac', os: 3),
        ],
      ).writeToBuffer(),
    );
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.requestStatus, Status.loading, reason: 'снимок без запрошенного значения не подтверждает');

    api.emitMessage(
      MessageType.DEVICE_SESSIONS,
      DeviceSessions_Response(
        results: [
          DeviceSessions_DeviceSession(sessionID: [2], deviceModel: 'Other Mac', os: 3, callsDisabled: true),
        ],
      ).writeToBuffer(),
    );
    await changing;

    expect(cubit.state.requestStatus, Status.success);
    expect(cubit.state.error, isEmpty);
    expect(cubit.state.deviceSessions.single.callsDisabled, isTrue);
    // Push — best-effort: после смены снимок переспрашен (кэш → запрос + перезапрос).
    expect(api.sentMessages.where((message) => message.type == MessageType.DEVICE_SESSIONS), hasLength(2));
  });

  test('снимок не пришёл за таймаут — переключатели разблокируются с ошибкой', () async {
    final slow = SettingsDeviceSessionsCubit(syncTimeout: const Duration(milliseconds: 40));
    await slow.initialization();
    final cachedSessions = slow.state.deviceSessions;

    await slow.update(Uint8List.fromList([2]), callsDisabled: true);

    expect(slow.state.requestStatus, Status.success);
    expect(slow.state.error, 'screenSettingsDevices.changeNotConfirmed');
    expect(slow.state.deviceSessions, cachedSessions);
    expect(api.unaryCalls, hasLength(1));
    await slow.close();
  });

  test('пока запрос идёт, второй переключатель не уходит; ошибка офлайн показывается повторно', () async {
    // initialization — подписка на снимок: им завершается ожидание после unary.
    await cubit.initialization();
    final errors = <String>[];
    final subscription = cubit.stream.listen((state) => errors.add(state.error));
    addTearDown(subscription.cancel);
    utils.online = false;

    await cubit.update(Uint8List.fromList([2]), callsDisabled: true);
    await cubit.update(Uint8List.fromList([2]), secretChatsDisabled: true);

    // События broadcast-стрима доставляются микротаском после emit.
    await Future<void>.delayed(Duration.zero);
    expect(api.unaryCalls, isEmpty);
    expect(cubit.state.requestStatus, isNot(Status.loading));
    // Каждая попытка начинается с пустой ошибки — повторная видна как новой.
    expect(errors.where((error) => error == 'grpcError.unableConnectServer'), hasLength(2));

    utils.online = true;
    final first = cubit.update(Uint8List.fromList([2]), callsDisabled: true);
    // loading ставится до первого await: проверка сети ещё не прошла, а второй
    // запрос уже не уйдёт.
    expect(cubit.state.requestStatus, Status.loading);
    await cubit.update(Uint8List.fromList([2]), secretChatsDisabled: true);
    await Future<void>.delayed(Duration.zero);
    expect(api.unaryCalls, hasLength(1));
    api.emitMessage(
      MessageType.DEVICE_SESSIONS,
      DeviceSessions_Response(
        results: [
          DeviceSessions_DeviceSession(sessionID: [2], callsDisabled: true),
        ],
      ).writeToBuffer(),
    );
    await first;
  });

  test('переподключение к стриму — свежий снимок', () async {
    // Без паузы: reconnect обычно случается много позже последнего запроса,
    // здесь проверяем только сам факт запроса на connected.
    final instant = SettingsDeviceSessionsCubit(snapshotInterval: Duration.zero);
    addTearDown(instant.close);
    await instant.initialization();
    int snapshotRequests() => api.sentMessages.where((message) => message.type == MessageType.DEVICE_SESSIONS).length;
    final before = snapshotRequests();

    api.emitConnectionStatus(ApiConnectionStatus.connected);
    await Future<void>.delayed(Duration.zero);

    expect(snapshotRequests(), before + 1);
  });

  test('частые connected не зацикливают запросы снимка (инцидент 0.0.748)', () async {
    final quick = SettingsDeviceSessionsCubit(snapshotInterval: const Duration(milliseconds: 100));
    addTearDown(quick.close);
    await quick.initialization();
    int snapshotRequests() => api.sentMessages.where((message) => message.type == MessageType.DEVICE_SESSIONS).length;
    expect(snapshotRequests(), 1, reason: 'стартовый запрос');

    // Каждый входящий пакет дёргает connected; ответ на снимок — тоже пакет:
    // пять «connected» подряд в пределах паузы дают один запрос, не пять.
    for (var i = 0; i < 5; i++) {
      api.emitConnectionStatus(ApiConnectionStatus.connected);
      await Future<void>.delayed(Duration.zero);
    }
    expect(snapshotRequests(), 1, reason: 'ответ не должен порождать новый запрос');

    await Future<void>.delayed(const Duration(milliseconds: 150));
    api.emitConnectionStatus(ApiConnectionStatus.connected);
    await Future<void>.delayed(Duration.zero);
    expect(snapshotRequests(), 2, reason: 'после паузы reconnect-запрос снова работает');
  });

  test('завершение сеанса без сети не идёт на сервер и сразу сообщает ошибку', () async {
    utils.online = false;

    await cubit.terminate([
      Uint8List.fromList([2]),
    ]);

    expect(api.unaryCalls, isEmpty);
    expect(cubit.state.error, 'grpcError.unableConnectServer');
    expect(cubit.state.requestStatus, isNot(Status.loading));
  });

  test('ошибка update: сессии нет — понятный текст, иная — как есть; список сохраняется', () async {
    await cubit.initialization();
    final cachedSessions = cubit.state.deviceSessions;

    api.enqueueUnaryResult(
      MessageType.DEVICE_SESSIONS_UPDATE,
      const APICallStatus(status: APIStatus.error, statusCode: StatusCode.notFound, error: 'deviceSessions.notFound'),
    );
    await cubit.update(Uint8List.fromList([2]), callsDisabled: true);
    expect(cubit.state.error, 'screenSettingsDevices.sessionNotFound');
    expect(cubit.state.requestStatus, Status.success);
    // Даже после ошибки переспрашиваем срез: запись могла примениться до сбоя
    // рассылки, а не найденная сессия и правда исчезнет из списка.
    expect(api.sentMessages.last.type, MessageType.DEVICE_SESSIONS);

    api.enqueueUnaryResult(
      MessageType.DEVICE_SESSIONS_UPDATE,
      const APICallStatus(status: APIStatus.error, statusCode: StatusCode.internal, error: 'grpcError.internalServerError'),
    );
    await cubit.update(Uint8List.fromList([2]), callsDisabled: true);
    expect(cubit.state.error, 'grpcError.internalServerError');
    expect(cubit.state.deviceSessions, cachedSessions);
  });
}

final class FakeUtils implements Utils {
  bool online = true;

  @override
  Future<bool> hasNetwork() async => online;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeAuth implements Auth {
  @override
  final models.Session session;

  const FakeAuth(this.session);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeDeviceSessions implements repo.DeviceSessions {
  List<models.DeviceSessionsModel> cached = [];

  @override
  Future<List<models.DeviceSessionsModel>> getAll() async => cached;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeRepositories implements repo.Repositories {
  @override
  final FakeDeviceSessions deviceSessions;

  const FakeRepositories(this.deviceSessions);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
