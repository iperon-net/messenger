import 'package:bloc/bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/api.dart';
import 'package:messenger/auth.dart';
import 'package:messenger/cubit/settings/settings_notifications_cubit.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/repositories/repositories.dart';
import 'package:messenger/utils.dart';

import '../support/fake_api.dart';

// Разрешение на уведомления в «Уведомлениях и звуках» (план 39, шаг 7): на
// десктопе статус и запрос идут через нативный канал `desktop` (как в
// ChatsCubit), а не через permission_handler, у которого на Windows реализации
// нет. Тесты выполняются на macOS-хосте, то есть на десктопе.

final class _FakeAuth implements Auth {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeUtils implements Utils {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeRepositories implements Repositories {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Наблюдатель без журналирования: [Logger] ставит глобальный TalkerBlocObserver,
/// а переходы кубита этим тестам в выводе не нужны.
class _SilentObserver extends BlocObserver {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final previousObserver = Bloc.observer;
  tearDownAll(() => Bloc.observer = previousObserver);

  const desktopChannel = MethodChannel('net.iperon.messenger/desktop');
  const permissionChannel = MethodChannel('flutter.baseflow.com/permissions/methods');

  late FakeApi api;
  late SettingsNotificationsCubit cubit;
  late List<String> desktopCalls;
  late List<String> permissionCalls;

  /// Ответ `notificationSettings`; меняется, если «система» выдала разрешение.
  var access = 'granted';
  var grantOnRequest = false;

  setUp(() async {
    api = FakeApi();
    Bloc.observer = _SilentObserver();
    desktopCalls = [];
    permissionCalls = [];
    access = 'granted';
    grantOnRequest = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(desktopChannel, (call) async {
      desktopCalls.add(call.method);
      switch (call.method) {
        case 'notificationSettings':
          return access;
        case 'requestNotifications':
          if (grantOnRequest) access = 'granted';
          return grantOnRequest;
      }
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(permissionChannel, (call) async {
      permissionCalls.add(call.method);
      return 1; // PermissionStatus.denied
    });
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    getIt.registerSingleton<API>(api);
    getIt.registerSingleton<Auth>(_FakeAuth());
    getIt.registerSingleton<Utils>(_FakeUtils());
    getIt.registerSingleton<Repositories>(_FakeRepositories());
    cubit = SettingsNotificationsCubit();
  });

  tearDown(() async {
    await cubit.close();
    await api.dispose();
    await getIt.reset();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(desktopChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(permissionChannel, null);
  });

  test('отказ в системе — предупреждение, статус прочитан из канала desktop', () async {
    access = 'denied';
    await cubit.checkPermission();
    expect(cubit.state.permissionMissing, isTrue);
    expect(desktopCalls, ['notificationSettings']);
    expect(permissionCalls, isEmpty);
  });

  test('ещё не спрашивали — предупреждение', () async {
    access = 'notDetermined';
    await cubit.checkPermission();
    expect(cubit.state.permissionMissing, isTrue);
  });

  test('разрешено — без предупреждения', () async {
    await cubit.checkPermission();
    expect(cubit.state.permissionMissing, isFalse);
  });

  test('«Включить» после отказа открывает системные настройки, а не запрос', () async {
    access = 'denied';
    await cubit.requestPermission();
    expect(desktopCalls, ['notificationSettings', 'openPrivacySettings', 'notificationSettings']);
    expect(cubit.state.permissionMissing, isTrue);
    expect(permissionCalls, isEmpty);
  });

  test('«Включить» до первого ответа — системный запрос, затем статус перечитан', () async {
    access = 'notDetermined';
    grantOnRequest = true;
    await cubit.requestPermission();
    expect(desktopCalls, ['notificationSettings', 'requestNotifications', 'notificationSettings']);
    expect(cubit.state.permissionMissing, isFalse);
    expect(permissionCalls, isEmpty);
  });

  test('«Включить» при уже выданном разрешении ничего не спрашивает', () async {
    await cubit.requestPermission();
    expect(desktopCalls, ['notificationSettings', 'notificationSettings']);
    expect(cubit.state.permissionMissing, isFalse);
  });
}
