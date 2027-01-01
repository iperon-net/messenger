import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/desktop.dart';
import 'package:messenger/i18n/translations.g.dart';

// Системные уведомления на Windows (план 39, шаг 13): подпись кнопки «Ответить»
// раннер берёт из аргумента `replyTitle` — своих локалей у него нет (на macOS
// подпись даёт NSLocalizedString). Статус разрешения (`notificationSettings`,
// `requestNotifications`) — без системного диалога, как и на macOS.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('net.iperon.messenger/desktop');
  late Map<Object?, Object?>? shown;
  String? access;
  bool? requested;

  setUpAll(() async {
    await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  setUp(() {
    shown = null;
    access = 'granted';
    requested = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'showNotification':
          shown = (call.arguments as Map).cast<Object?, Object?>();
        case 'notificationSettings':
          return access;
        case 'requestNotifications':
          return requested;
      }
      return null;
    });
  });

  tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

  test('с «Ответить»: кнопка на языке приложения, остальные аргументы как есть', () async {
    await Desktop.showNotification(
      id: 'abc:1700000000000',
      title: 'Анна',
      body: 'Привет',
      route: '/chats/abc',
      thread: 'abc',
      sound: false,
      reply: true,
    );

    expect(shown, {
      'id': 'abc:1700000000000',
      'title': 'Анна',
      'body': 'Привет',
      'route': '/chats/abc',
      'thread': 'abc',
      'sound': false,
      'reply': true,
      'replyTitle': 'Ответить',
    });
  });

  test('без «Ответить» кнопки нет — подпись не передаётся', () async {
    await Desktop.showNotification(id: 'call:1', title: 'Анна', body: 'Входящий звонок');

    expect(shown, {'id': 'call:1', 'title': 'Анна', 'body': 'Входящий звонок', 'sound': true, 'reply': false});
  });

  test('разрешение на уведомления: ответы Windows без системного диалога', () async {
    access = 'granted';
    expect(await Desktop.notificationAccess(), MediaAccess.granted);
    expect(await Desktop.requestNotifications(), isTrue);

    access = 'denied';
    expect(await Desktop.notificationAccess(), MediaAccess.denied);

    // Канал не ответил — не «разрешено».
    access = null;
    requested = null;
    expect(await Desktop.notificationAccess(), MediaAccess.denied);
    expect(await Desktop.requestNotifications(), isFalse);
  });
}
