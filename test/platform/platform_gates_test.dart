import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/platform.dart';

// Таблица платформ гейтов звонков (план 39, шаги 19–20): состав считают
// AppPlatform.callsOn / screenShareOn без чтения ОС хоста, поэтому проверяется
// на любой машине.
void main() {
  group('AppPlatform.callsOn', () {
    test('mobile, macOS and Windows have calls, Linux does not', () {
      expect(AppPlatform.callsOn(mobile: true, macos: false, windows: false), isTrue);
      expect(AppPlatform.callsOn(mobile: false, macos: true, windows: false), isTrue);
      expect(AppPlatform.callsOn(mobile: false, macos: false, windows: true), isTrue);
      expect(AppPlatform.callsOn(mobile: false, macos: false, windows: false), isFalse);
    });
  });

  group('AppPlatform.screenShareOn', () {
    test('mobile, macOS and Windows share the screen, Linux does not', () {
      expect(AppPlatform.screenShareOn(mobile: true, macos: false, windows: false), isTrue);
      expect(AppPlatform.screenShareOn(mobile: false, macos: true, windows: false), isTrue);
      expect(AppPlatform.screenShareOn(mobile: false, macos: false, windows: true), isTrue);
      expect(AppPlatform.screenShareOn(mobile: false, macos: false, windows: false), isFalse);
    });

    test('Windows shares the screen in the same places it has calls (plan 39, step 20)', () {
      expect(AppPlatform.callsOn(mobile: false, macos: false, windows: true), isTrue);
      expect(AppPlatform.screenShareOn(mobile: false, macos: false, windows: true), isTrue);
    });
  });
}
