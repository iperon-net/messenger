import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/cubit/auth/auth_sdk.dart';

// VK ID: client_id из нативной конфигурации. Платформа без плагина (macOS,
// Windows) или сбой канала — пустая строка («VK не настроен»), а не
// исключение: от ответа зависит, показывать ли кнопку входа.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.vk.id/vkid');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('плагина нет — VK не настроен', () async {
    expect(await NativeVkSdk().clientId(), isEmpty);
  });

  test('сбой канала — VK не настроен', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => throw PlatformException(code: 'boom'));

    expect(await NativeVkSdk().clientId(), isEmpty);
  });

  test('client_id из нативной части', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => '1234567');

    expect(await NativeVkSdk().clientId(), '1234567');
  });

  test('нативная часть вернула null — пустая строка', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => null);

    expect(await NativeVkSdk().clientId(), isEmpty);
  });
}
