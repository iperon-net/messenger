import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/device_performance.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';

void main() {
  // Нативный канал и слушатель жизненного цикла требуют binding; обычный test —
  // без проверки «таймеров не осталось» (её даёт Logger и слушатель).
  TestWidgetsFlutterBinding.ensureInitialized();
  const gb = 1024 * 1024 * 1024;

  setUpAll(() => getIt.registerSingleton<Logger>(Logger()));

  test('Android: память, ядра, частота, media performance class', () {
    PerformanceClass android(Map<String, Object?> info) => DevicePerformance.classify(info, android: true);
    expect(android({'ram': 2 * gb, 'cores': 8, 'maxFreqKHz': 2000000}), PerformanceClass.low);
    expect(android({'ram': 8 * gb, 'cores': 8, 'lowRam': true}), PerformanceClass.low);
    expect(android({'ram': 4 * gb, 'cores': 4, 'maxFreqKHz': 1400000}), PerformanceClass.low);
    expect(android({'ram': 4 * gb, 'cores': 8, 'maxFreqKHz': 2000000}), PerformanceClass.average);
    expect(android({'ram': 8 * gb, 'cores': 8, 'maxFreqKHz': 2000000}), PerformanceClass.average);
    expect(android({'ram': 8 * gb, 'cores': 8, 'maxFreqKHz': 2840000}), PerformanceClass.high);
    expect(android({'ram': 8 * gb, 'cores': 8, 'maxFreqKHz': 0}), PerformanceClass.high);
    expect(android({'ram': 4 * gb, 'cores': 8, 'mediaClass': 33}), PerformanceClass.high);
  });

  test('iOS: по памяти', () {
    PerformanceClass ios(num ram) => DevicePerformance.classify({'ram': ram, 'cores': 6}, android: false);
    expect(ios(2 * gb), PerformanceClass.low);
    expect(ios(3 * gb), PerformanceClass.average);
    expect(ios(4 * gb), PerformanceClass.high);
  });

  test('сервис распознавания речи и SDK Android — из натива (план 31)', () async {
    const channel = MethodChannel('net.iperon.messenger/device_performance');
    Future<void> answer(Map<String, Object?> info) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (_) async => info);
      await DevicePerformance.instance.init();
    }

    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    await answer({'ram': 8 * gb, 'cores': 8, 'sdk': 36, 'speechRecognizer': true});
    expect(DevicePerformance.instance.speechCapability, (recognizer: true, sdk: 36));

    // Без сервиса распознавания переключатель не показывать.
    await answer({'ram': 8 * gb, 'cores': 8, 'sdk': 31, 'speechRecognizer': false});
    expect(DevicePerformance.instance.speechCapability, (recognizer: false, sdk: 31));

    // Натив не прислал ключей — сервис считается есть, версия неизвестна.
    await answer({'ram': 8 * gb, 'cores': 8});
    expect(DevicePerformance.instance.speechCapability, (recognizer: true, sdk: 0));
  });
}
