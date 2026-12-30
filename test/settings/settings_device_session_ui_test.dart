import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:messenger/api.dart';
import 'package:messenger/auth.dart';
import 'package:messenger/constants.dart' show Status;
import 'package:messenger/cubit/connection_cubit.dart';
import 'package:messenger/cubit/connection_state.dart' as cs;
import 'package:messenger/cubit/settings/settings_device_sessions_cubit.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/protobuf.dart';
import 'package:messenger/repositories/repositories.dart' as repo;
import 'package:messenger/screens/settings/settings_device_session_common.dart';
import 'package:messenger/screens/settings/settings_device_session_cupertino.dart';
import 'package:messenger/screens/settings/settings_device_session_material.dart';
import 'package:messenger/utils.dart';
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart';

import '../support/fake_api.dart';

/// Экран «Сеанс» (план 41-device-session-accept): сведения об устройстве,
/// «Принимать на этом устройстве» и «Завершить сеанс» в обоих вариантах.
void main() {
  late Translations t;
  late FakeApi api;
  late FakeUtils utils;
  late FakeDeviceSessions deviceSessions;
  late FakeConnectionCubit connection;
  late SettingsDeviceSessionsCubit cubit;

  const currentHex = '01';
  const otherHex = '02';
  final loggedIn = DateTime.utc(2026, 10, 1, 3, 55, 49);
  final activeAt = DateTime.utc(2026, 12, 30, 6, 12, 6);

  setUpAll(() async {
    await initializeDateFormatting('ru');
    await initializeDateFormatting('en');
    t = await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  DeviceSessions_DeviceSession phone({bool callsDisabled = false}) => DeviceSessions_DeviceSession(
    sessionID: [1],
    deviceModel: 'Google Pixel 9',
    os: 2,
    osVersion: '17',
    appVersion: '1.2.3',
    appBuildNumber: '45',
    locationRussian: 'Хельсинки, Финляндия',
    locationEnglish: 'Helsinki, Finland',
    updateAt: Timestamp(seconds: Int64(activeAt.millisecondsSinceEpoch ~/ 1000)),
    createdAt: Timestamp(seconds: Int64(loggedIn.millisecondsSinceEpoch ~/ 1000)),
    callsDisabled: callsDisabled,
  );

  final mac = DeviceSessions_DeviceSession(
    sessionID: [2],
    deviceModel: 'MacBook Pro',
    os: 3,
    osVersion: '15.1',
    appVersion: '1.2.3',
    appBuildNumber: '45',
    updateAt: Timestamp(seconds: Int64(activeAt.millisecondsSinceEpoch ~/ 1000)),
  );

  setUp(() async {
    api = FakeApi();
    utils = FakeUtils();
    deviceSessions = FakeDeviceSessions();
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    getIt.registerSingleton<API>(api);
    getIt.registerSingleton<Auth>(FakeAuth(models.Session(sessionID: [1])));
    getIt.registerSingleton<repo.Repositories>(FakeRepositories(deviceSessions));
    getIt.registerSingleton<Utils>(utils);
    connection = FakeConnectionCubit();
    cubit = SettingsDeviceSessionsCubit();
    await cubit.initialization();
    // Свежий снимок с сервера: до него экран «Сеанс» ждёт (кэш пуст).
    api.emitMessage(MessageType.DEVICE_SESSIONS, DeviceSessions_Response(results: [phone(), mac]).writeToBuffer());
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.synced, isTrue);
  });

  tearDown(() async {
    await cubit.close();
    await connection.close();
    await api.dispose();
    await getIt.reset();
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    required bool material,
    required String hex,
    bool pushed = false,
    SettingsDeviceSessionsCubit? underTest,
  }) async {
    final screen = material ? SettingsDeviceSessionMaterial(sessionHex: hex) : SettingsDeviceSessionCupertino(sessionHex: hex);
    final page = BlocProvider<ConnectionCubit>.value(
      value: connection,
      child: BlocProvider<SettingsDeviceSessionsCubit>.value(value: underTest ?? cubit, child: screen),
    );
    // pushed — экран открывается маршрутом поверх хоста: есть что закрывать
    // после завершения сеанса.
    final home = pushed ? _OpenButton(page) : page;
    // Высокий вьюпорт: секции внизу (переключатели, кнопка) иначе не строятся.
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TranslationProvider(
        child: material ? m.MaterialApp(home: home) : c.CupertinoApp(home: home),
      ),
    );
    await tester.pumpAndSettle();
    if (pushed) {
      await tester.tap(find.byKey(_OpenButton.openKey));
      await tester.pumpAndSettle();
    }
  }

  String date(DateTime time) => DateFormat('d MMM y, HH:mm', 'ru').format(time.toLocal());

  for (final material in [false, true]) {
    final platform = material ? 'Material' : 'Cupertino';

    testWidgets('$platform: текущий телефон — сведения, оба переключателя, без «Завершить сеанс»', (tester) async {
      await pumpScreen(tester, material: material, hex: currentHex);

      final d = t.screenSettingsDevices;
      expect(find.text('Google Pixel 9'), findsOneWidget);
      // «В сети» — в шапке и в строке «Последняя активность».
      expect(find.text(d.online), findsNWidgets(2));
      expect(find.text(d.application), findsOneWidget);
      expect(find.text('Iperon Android'), findsOneWidget);
      expect(find.text('1.2.3 (45)'), findsOneWidget);
      expect(find.text('Android 17'), findsOneWidget);
      expect(find.text('Хельсинки, Финляндия'), findsOneWidget);
      expect(find.text(date(loggedIn)), findsOneWidget);
      // Текущему устройству активность не показываем — «в сети».
      expect(find.text(date(activeAt)), findsNothing);
      expect(find.text(d.newSecretChats), findsOneWidget);
      expect(find.text(d.incomingCalls), findsOneWidget);
      expect(material ? find.byType(m.Switch) : find.byType(c.CupertinoSwitch), findsNWidgets(2));
      expect(find.text(d.terminateDeviceSession), findsNothing);
    });

    testWidgets('$platform: другой Mac — без «Новые секретные чаты», с «Завершить сеанс»', (tester) async {
      await pumpScreen(tester, material: material, hex: otherHex);

      expect(find.text('MacBook Pro'), findsOneWidget);
      expect(find.text('Iperon macOS'), findsOneWidget);
      // Последняя активность — в шапке и в строке сведений.
      expect(find.text(date(activeAt)), findsNWidgets(2));
      expect(find.text(t.screenSettingsDevices.newSecretChats), findsNothing);
      expect(find.text(t.screenSettingsDevices.incomingCalls), findsOneWidget);
      expect(material ? find.byType(m.Switch) : find.byType(c.CupertinoSwitch), findsOneWidget);
      expect(find.text(t.screenSettingsDevices.terminateDeviceSession), findsOneWidget);
    });

    testWidgets('$platform: переключатель «Входящие звонки» — unary, значение меняет только снимок', (tester) async {
      await pumpScreen(tester, material: material, hex: otherHex);

      expect(t.screenSettingsDevices.incomingCalls, isNotEmpty);
      await tester.tap(material ? find.text(t.screenSettingsDevices.incomingCalls) : find.byType(c.CupertinoSwitch));
      await tester.pump();

      expect(api.unaryCalls, hasLength(1));
      expect(api.unaryCalls.single.type, MessageType.DEVICE_SESSIONS_UPDATE);
      final request = DeviceSessionsUpdate_Request.fromBuffer(api.unaryCalls.single.payload);
      expect(request.sessionID, [2]);
      expect(request.callsDisabled, isTrue);
      expect(request.hasSecretChatsDisabled(), isFalse);

      // Не оптимистично: пока снимок не пришёл, переключатель на месте.
      bool switchValue() => material
          ? tester.widget<m.Switch>(find.byType(m.Switch)).value
          : tester.widget<c.CupertinoSwitch>(find.byType(c.CupertinoSwitch)).value;
      expect(switchValue(), isTrue);
      await tester.pump();
      expect(switchValue(), isTrue);

      final mutedMac = mac.deepCopy()..callsDisabled = true;
      api.emitMessage(MessageType.DEVICE_SESSIONS, DeviceSessions_Response(results: [phone(), mutedMac]).writeToBuffer());
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      expect(switchValue(), isFalse);
    });

    testWidgets('$platform: сессия из кэша видна до свежего снимка (offline)', (tester) async {
      deviceSessions.cached = [models.DeviceSessionsModel.fromDeviceSession(mac)];
      final cachedCubit = SettingsDeviceSessionsCubit();
      addTearDown(cachedCubit.close);
      await cachedCubit.initialization();
      expect(cachedCubit.state.synced, isFalse);

      await pumpScreen(tester, material: material, hex: otherHex, underTest: cachedCubit);

      // Не индикатор до тех пор, пока сеть не появится, — данные из кэша.
      expect(find.text('MacBook Pro'), findsOneWidget);
      expect(find.text(t.screenSettingsDevices.terminateDeviceSession), findsOneWidget);
    });

    testWidgets('$platform: в кэше сессии нет — статус соединения, индикатор, затем «уже завершён»', (tester) async {
      final freshCubit = SettingsDeviceSessionsCubit();
      addTearDown(freshCubit.close);
      await freshCubit.initialization();
      Finder spinner() => material ? find.byType(m.CircularProgressIndicator) : find.byType(c.CupertinoActivityIndicator);
      Finder missing() => find.text(t.screenSettingsDevices.sessionNotFound);

      // Нет сети: крутить индикатор бессмысленно — статус соединения.
      connection.setConnection(cs.ConnectionStatusModel.waitingForNetwork);
      await pumpScreen(tester, material: material, hex: otherHex, underTest: freshCubit);
      expect(find.text(t.componentsConnectionTitle.waitingForNetwork), findsOneWidget);
      expect(spinner(), findsNothing);
      expect(missing(), findsNothing);

      // Сеть появилась — ждём ответа сервера.
      connection.setConnection(cs.ConnectionStatusModel.connected);
      // Событие кубита доставляется микротаском, кадр — следующим pump.
      await tester.pump();
      await tester.pump();
      expect(spinner(), findsOneWidget);
      expect(find.text(t.componentsConnectionTitle.waitingForNetwork), findsNothing);

      // Пришёл снимок, а сессии в нём нет — её завершили с другого устройства.
      api.emitMessage(MessageType.DEVICE_SESSIONS, DeviceSessions_Response(results: [phone()]).writeToBuffer());
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(missing(), findsOneWidget);
      expect(spinner(), findsNothing);
    });

    testWidgets('$platform: снимок не подтвердил смену — ошибка, переключатель разблокирован', (tester) async {
      final slowCubit = SettingsDeviceSessionsCubit(syncTimeout: const Duration(milliseconds: 100));
      addTearDown(slowCubit.close);
      await slowCubit.initialization();
      // Пустой кэш без сети — без индикатора, иначе pumpAndSettle не успокоится.
      connection.setConnection(cs.ConnectionStatusModel.waitingForNetwork);
      await pumpScreen(tester, material: material, hex: otherHex, underTest: slowCubit);
      api.emitMessage(MessageType.DEVICE_SESSIONS, DeviceSessions_Response(results: [phone(), mac]).writeToBuffer());
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.text('MacBook Pro'), findsOneWidget);

      await tester.tap(material ? find.text(t.screenSettingsDevices.incomingCalls) : find.byType(c.CupertinoSwitch));
      await tester.pump();
      expect(api.unaryCalls, hasLength(1));

      // Ответ unary пришёл, снимок — нет: по таймауту переключатели
      // разблокируются, а изменение не считается применённым.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text(t.screenSettingsDevices.changeNotConfirmed), findsOneWidget);
      bool switchValue() => material
          ? tester.widget<m.Switch>(find.byType(m.Switch)).value
          : tester.widget<c.CupertinoSwitch>(find.byType(c.CupertinoSwitch)).value;
      expect(switchValue(), isTrue);
      expect(material ? find.byType(m.Switch) : find.byType(c.CupertinoSwitch), isNotNull);
    });

    testWidgets('$platform: без сети переключатель не уходит на сервер и показывает ошибку', (tester) async {
      utils.online = false;
      await pumpScreen(tester, material: material, hex: otherHex);

      await tester.tap(material ? find.text(t.screenSettingsDevices.incomingCalls) : find.byType(c.CupertinoSwitch));
      await tester.pump();

      expect(api.unaryCalls, isEmpty);
      expect(find.text(t.grpcError.unableConnectServer), findsOneWidget);
      expect(material ? find.byType(m.SnackBar) : find.byType(c.CupertinoAlertDialog), findsOneWidget);
    });

    testWidgets('$platform: «Завершить сеанс» — подтверждение и unary завершения, экран закрывается', (tester) async {
      await pumpScreen(tester, material: material, hex: otherHex, pushed: true);

      await tester.tap(find.text(t.screenSettingsDevices.terminateDeviceSession));
      await tester.pumpAndSettle();
      expect(api.unaryCalls, isEmpty);
      expect(find.text(t.screenSettingsDevices.areYouSureYouLogOutFromThisDevice), findsOneWidget);

      await tester.tap(
        material
            ? find.widgetWithText(m.TextButton, t.screenSettingsDevices.terminateDeviceSession)
            : find.widgetWithText(c.CupertinoDialogAction, t.screenSettingsDevices.terminateDeviceSession),
      );
      await tester.pumpAndSettle();

      expect(api.unaryCalls, hasLength(1));
      expect(api.unaryCalls.single.type, MessageType.DEVICE_SESSIONS_TERMINATE);
      final request = DeviceSessionsTerminate_Request.fromBuffer(api.unaryCalls.single.payload);
      expect(request.sessionID, [
        [2],
      ]);
      // Сессии больше нет — экран закрылся обратно на хост.
      expect(find.byKey(_OpenButton.openKey), findsOneWidget);
      expect(find.text('MacBook Pro'), findsNothing);
    });
  }

  testWidgets('Cupertino: сессии нет в свежем снимке — «Сеанс уже завершён»', (tester) async {
    await pumpScreen(tester, material: false, hex: otherHex);
    expect(find.text('MacBook Pro'), findsOneWidget);

    api.emitMessage(MessageType.DEVICE_SESSIONS, DeviceSessions_Response(results: [phone()]).writeToBuffer());
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();

    expect(find.text(t.screenSettingsDevices.sessionNotFound), findsOneWidget);
    expect(find.text('MacBook Pro'), findsNothing);
    expect(find.text(t.screenSettingsDevices.terminateDeviceSession), findsNothing);
  });

  test('общие: hex-адрес сессии и выборка по нему', () {
    final session = models.DeviceSessionsModel(sessionID: Uint8List.fromList([0xAB, 0x01]));
    expect(deviceSessionHex(session), 'ab01');
    expect(deviceSessionRoute(session), '/settings/device_sessions/ab01');
    expect(deviceSessionByHex([session], 'AB01'), same(session));
    expect(deviceSessionByHex([session], 'ff'), isNull);
  });

  test('общие: «Новые секретные чаты» только у мобильных сессий', () {
    for (final os in [1, 2]) {
      expect(deviceSessionAcceptsSecretChats(models.DeviceSessionsModel(sessionID: Uint8List(1), os: os)), isTrue);
    }
    for (final os in [3, 4, 0]) {
      expect(deviceSessionAcceptsSecretChats(models.DeviceSessionsModel(sessionID: Uint8List(1), os: os)), isFalse);
    }
  });

  test('общие: английский интерфейс — английское название места', () async {
    await LocaleSettings.setLocale(AppLocale.en);
    final details = DeviceSessionDetails.of(models.DeviceSessionsModel.fromDeviceSession(phone()), AppLocale.en.buildSync());

    expect(details.location, 'Helsinki, Finland');
    expect(details.application, 'Iperon Android');
    expect(details.version, '1.2.3 (45)');
    expect(details.os, 'Android 17');
    await LocaleSettings.setLocale(AppLocale.ru);
  });
}

/// Хост с кнопкой: экран «Сеанса» открывается как маршрут — чтобы «Закрыть
/// экран» после завершения сеанса было что закрывать.
class _OpenButton extends StatelessWidget {
  const _OpenButton(this.page);

  static const openKey = ValueKey<String>('open');

  final Widget page;

  @override
  Widget build(BuildContext context) => c.CupertinoPageScaffold(
    child: Center(
      child: c.CupertinoButton(
        key: openKey,
        onPressed: () => Navigator.of(context).push(c.CupertinoPageRoute<void>(builder: (_) => page)),
        child: const Text('open'),
      ),
    ),
  );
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
  FakeRepositories(this.deviceSessions);

  @override
  final FakeDeviceSessions deviceSessions;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeUtils implements Utils {
  bool online = true;

  @override
  Future<bool> hasNetwork() async => online;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Статус соединения экрана «Сеанс»: без сессии в кэше он решает, ждать
/// ответа (индикатор) или показать статус соединения.
final class FakeConnectionCubit extends ConnectionCubit {
  void setConnection(cs.ConnectionStatusModel status) => emit(cs.ConnectionState(status: Status.success, connection: status));
}
