import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/desktop.dart';

// Рамка окна на Windows — за темой приложения (план 39, шаг 11):
// `setWindowTheme` шлёт `mode` в канал `desktop` только при смене темы — его
// вызывают из build (`app_material.dart`), то есть на каждом кадре. Тесты
// выполняются на macOS-хосте, то есть на десктопе, где `_invoke` доходит до
// канала.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('net.iperon.messenger/desktop');
  late List<Object?> modes;

  setUp(() {
    modes = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setWindowTheme') {
        modes.add((call.arguments as Map)['mode']);
      }
      return null;
    });
  });

  tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

  test('режим уходит в канал только при смене темы', () async {
    await Desktop.setWindowTheme(DesktopTheme.dark);
    await Desktop.setWindowTheme(DesktopTheme.dark);
    await Desktop.setWindowTheme(DesktopTheme.light);
    await Desktop.setWindowTheme(DesktopTheme.system);
    await Desktop.setWindowTheme(DesktopTheme.dark);

    expect(modes, ['dark', 'light', 'system', 'dark']);
  });
}
