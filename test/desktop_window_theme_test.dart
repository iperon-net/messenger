import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/desktop.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';

// Рамка окна на Windows — за темой приложения (план 39, шаг 11):
// `setWindowTheme` шлёт `mode` в канал `desktop` только при смене темы — его
// вызывают из build (`app_material.dart`), то есть на каждом кадре. Тесты
// выполняются на macOS-хосте, то есть на десктопе, где `_invoke` доходит до
// канала.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('net.iperon.messenger/desktop');
  late List<Object?> modes;

  // Сколько раз канал отказывает, прежде чем применить тему.
  var failures = 0;

  // Пока не завершится — первый вызов канала висит.
  Completer<void>? hung;

  setUp(() {
    getIt.registerSingleton<Logger>(Logger());
    Desktop.resetWindowThemeForTest();
    modes = [];
    failures = 0;
    hung = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setWindowTheme') {
        modes.add((call.arguments as Map)['mode']);
        final gate = hung;
        if (gate != null && modes.length == 1) await gate.future;
        if (failures-- > 0) throw PlatformException(code: 'unavailable');
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    getIt.reset();
  });

  test('режим уходит в канал только при смене темы', () async {
    await Desktop.setWindowTheme(DesktopTheme.dark);
    await Desktop.setWindowTheme(DesktopTheme.dark);
    await Desktop.setWindowTheme(DesktopTheme.light);
    await Desktop.setWindowTheme(DesktopTheme.system);
    await Desktop.setWindowTheme(DesktopTheme.dark);

    expect(modes, ['dark', 'light', 'system', 'dark']);
  });

  test('ошибка канала не считается применённой: та же тема уходит снова', () async {
    failures = 1;
    await Desktop.setWindowTheme(DesktopTheme.dark);
    // Первая попытка отказала — вторая с той же темой должна дойти до канала.
    await Desktop.setWindowTheme(DesktopTheme.dark);
    // Применена — дальше не шлётся.
    await Desktop.setWindowTheme(DesktopTheme.dark);

    expect(modes, ['dark', 'dark']);
  });

  test('светлая → тёмная (в полёте) → светлая: последняя тоже уходит', () async {
    // Первый вызов висит, пока тест его не отпустит.
    final gate = Completer<void>();
    hung = gate;
    final first = Desktop.setWindowTheme(DesktopTheme.light);
    await Desktop.setWindowTheme(DesktopTheme.dark);
    // Кеш во время полёта — тёмная (запомнили сразу): светлая не «уже та же».
    await Desktop.setWindowTheme(DesktopTheme.light);
    expect(modes, ['light', 'dark', 'light']);

    gate.complete();
    await first;
    // Применена — дальше не шлётся.
    await Desktop.setWindowTheme(DesktopTheme.light);
    expect(modes, hasLength(3));
  });
}
