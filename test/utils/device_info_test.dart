import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart';
import 'package:messenger/utils.dart';

// Сведения о сборке и устройстве не бросают: сбой плагина — пустые значения,
// ОС верная (известна и без плагина). Нужно там, где нельзя ронять вход:
// `AuthLoginCompleter` вызывается из колбэка стрима.
//
// Ветка плагина выбирает сам код по ОС хоста (`Platform.isMacOS` и т.д.), а
// тесты идут и на macOS, и на Linux (CI): ответ плагина и ожидаемая ОС — от
// платформы хоста.
void main() {
  // Utils() в конструкторе подписывается на connectivity (платформенный канал).
  TestWidgetsFlutterBinding.ensureInitialized();

  // Код ОС не зависит от плагина — только от платформы хоста. Linux код
  // относит к Android — для приложения эта ОС нерелевантна.
  final (OS, int) hostOS = Platform.isMacOS
      ? (OS.macOS, 3)
      : Platform.isWindows
      ? (OS.windows, 4)
      : (OS.android, 2);

  const packageInfoChannel = MethodChannel('dev.fluttercommunity.plus/package_info');
  const deviceInfoChannel = MethodChannel('dev.fluttercommunity.plus/device_info');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Utils utils;

  setUp(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    utils = Utils();
  });

  tearDown(() async {
    await utils.dispose();
    await getIt.reset();
    messenger.setMockMethodCallHandler(packageInfoChannel, null);
    messenger.setMockMethodCallHandler(deviceInfoChannel, null);
  });

  test('packageInfo: сбой плагина — пустая версия, не исключение', () async {
    messenger.setMockMethodCallHandler(packageInfoChannel, (call) async => throw PlatformException(code: 'boom'));

    final info = await utils.packageInfo();

    expect(info.appVersion, '');
    expect(info.appBuildNumber, '');
  });

  test('packageInfo: данные плагина как есть', () async {
    messenger.setMockMethodCallHandler(
      packageInfoChannel,
      (call) async => {'appName': 'Iperon', 'packageName': 'net.iperon.messenger', 'version': '1.2.3', 'buildNumber': '42'},
    );

    final info = await utils.packageInfo();

    expect(info.appVersion, '1.2.3');
    expect(info.appBuildNumber, '42');
  });

  test('deviceInfo: сбой плагина — пустые модель и версия, ОС платформы', () async {
    messenger.setMockMethodCallHandler(deviceInfoChannel, (call) async => throw PlatformException(code: 'boom'));

    final info = await utils.deviceInfo();

    expect(info.deviceModel, '');
    expect(info.osVersion, '');
    expect(info.isPhysicalDevice, isTrue);
    expect((info.os, info.osCode), hostOS);
  });

  test('deviceInfo: данные плагина как есть', () async {
    // Ответ macOS-ветки плагина — тест имеет смысл только на macOS-хосте; на
    // Linux (CI) код идёт по Android-ветке, на Windows плагин работает через
    // FFI, а не через канал.
    messenger.setMockMethodCallHandler(
      deviceInfoChannel,
      (call) async => {
        'computerName': 'Mac',
        'hostName': 'mac.local',
        'arch': 'arm64',
        'model': 'Mac14,2',
        'modelName': 'MacBook Pro',
        'kernelVersion': '25.6.0',
        'osRelease': 'Version 26.0 (Build 25A354)',
        'majorVersion': 26,
        'minorVersion': 0,
        'patchVersion': 1,
        'activeCPUs': 10,
        'memorySize': 34359738368,
        'cpuFrequency': 3500000000,
        'systemGUID': 'test-guid',
      },
    );

    final info = await utils.deviceInfo();

    expect(info.deviceModel, 'MacBook Pro');
    expect(info.osVersion, '26.0.1');
    expect((info.os, info.osCode), hostOS);
    expect(info.isPhysicalDevice, isTrue);
  }, skip: !Platform.isMacOS);
}
