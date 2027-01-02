import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' as ui;
import 'package:messenger/api.dart';
import 'package:messenger/auth.dart';
import 'package:messenger/calls.dart';
import 'package:messenger/cdn.dart';
import 'package:messenger/components/calls/incoming_call_card.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/repositories/repositories.dart';
import 'package:messenger/utils.dart';

import '../support/fake_api.dart';

// Карточка входящего звонка на десктопе (docs/plans/44-desktop-incoming-call-card.md).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const desktopChannel = MethodChannel('net.iperon.messenger/desktop');
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  final me = List<int>.filled(12, 1);

  late FakeApi api;
  late FakeCalls calls;
  late List<String> desktopMethods;
  late Directory temp;

  setUpAll(() async {
    await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
    // Рингтон извлекает ассет файлом во временную директорию (path_provider).
    temp = await Directory.systemTemp.createTemp('iperon_incoming_call_card_test');
  });

  tearDownAll(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  setUp(() async {
    api = FakeApi();
    calls = FakeCalls();
    desktopMethods = [];
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    getIt.registerSingleton<API>(api);
    getIt.registerSingleton<Auth>(FakeAuth(models.Session(userID: me)));
    getIt.registerSingleton<Utils>(FakeUtils());
    getIt.registerSingleton<Repositories>(FakeRepositories());
    getIt.registerSingleton<CDNManager>(FakeCDNManager());
    getIt.registerSingleton<DeviceRepositories>(FakeDeviceRepositories());
    getIt.registerSingleton<Calls>(calls);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(desktopChannel, (call) async {
      desktopMethods.add(call.method);
      return null;
    });
    messenger.setMockMethodCallHandler(pathProviderChannel, (_) async => temp.path);
  });

  tearDown(() async {
    await calls.dispose();
    await api.dispose();
    await getIt.reset();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(desktopChannel, null);
    messenger.setMockMethodCallHandler(pathProviderChannel, null);
  });

  // Сборка и снимки звонка — внутри runAsync (реальная зона): подписка карточки
  // на Calls.snapshots запоминает зону, где её создали, и цепочка await'ов
  // рингтона (каналы, запись файла), запущенная из fake-async зоны, повисает.
  //
  // Структура — как в приложении (app_material.dart): карточка в `builder`
  // MaterialApp.router, выше навигатора, где нет своего Overlay.
  Future<void> pumpCard(WidgetTester tester) async {
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const Text('home screen'))],
    );
    await tester.runAsync(() async {
      await tester.pumpWidget(
        TranslationProvider(
          child: ui.MaterialApp.router(
            routerConfig: router,
            builder: (context, child) => Stack(fit: StackFit.expand, children: [child!, const IncomingCallCard()]),
          ),
        ),
      );
      await tester.pump();
    });
  }

  Iterable<String> sounds() => desktopMethods.where((method) => method == 'playTestSound' || method == 'stopSound');

  bool playing() => sounds().contains('playTestSound');

  // Ждём конкретное событие (вызов в канале desktop), а не фиксированную
  // задержку — скорость диска и нагрузка CI на тест не влияют.
  Future<void> waitUntil(bool Function() condition) async {
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) throw TimeoutException('ringtone did not reach the desktop channel');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  // Снимки звонка — в реальной зоне (см. pumpCard); затем докрутить анимации.
  Future<void> emitAndSettle(WidgetTester tester, List<CallSnapshot> snapshots, {required bool Function() until}) async {
    await tester.runAsync(() async {
      for (final snapshot in snapshots) {
        calls.emit(snapshot);
      }
      await waitUntil(until);
    });
    await tester.pumpAndSettle();
  }

  const incoming = CallSnapshot(status: CallStatus.incoming, callId: 'call-1', remoteUserID: [2]);
  const ended = CallSnapshot(status: CallStatus.ended, callId: 'call-1', remoteUserID: [2]);

  testWidgets('без входящего звонка ничего не показывает', (tester) async {
    await pumpCard(tester);

    expect(find.text('Принять'), findsNothing);
    expect(find.text('home screen'), findsOneWidget);
    expect(sounds(), isEmpty);
  });

  testWidgets('входящий показывает карточку поверх чатов и заводит рингтон', (tester) async {
    await pumpCard(tester);

    await emitAndSettle(tester, [incoming], until: playing);

    expect(find.text('home screen'), findsOneWidget);
    expect(find.text('Принять'), findsOneWidget);
    expect(find.text('Отклонить'), findsOneWidget);
    expect(find.text('Входящий звонок'), findsOneWidget);
    // Имя — из контакта, тем же правилом, что на экране звонка.
    expect(find.text('Peer'), findsOneWidget);
    expect(sounds(), ['playTestSound']);
  });

  testWidgets('видеозвонок подписан «Входящий видеозвонок»', (tester) async {
    await pumpCard(tester);

    await emitAndSettle(tester, [incoming.copyWith(video: true)], until: playing);

    expect(find.text('Входящий видеозвонок'), findsOneWidget);
  });

  testWidgets('групповой звонок: состав — в подписи карточки и в полоске', (tester) async {
    await pumpCard(tester);

    await emitAndSettle(tester, [
      incoming.copyWith(
        participants: [
          CallParticipant(userID: [3]),
        ],
      ),
    ], until: playing);

    expect(find.text('Групповой звонок: Peer'), findsOneWidget);
    expect(find.text('Входящий звонок'), findsNothing);

    await tester.tap(find.byType(ui.IconButton));
    await tester.pumpAndSettle();

    // Свёрнутый групповой не превращается в обычный входящий.
    expect(find.text('Групповой звонок: Peer'), findsOneWidget);
  });

  testWidgets('«Принять» уходит в Calls.accept', (tester) async {
    await pumpCard(tester);
    await emitAndSettle(tester, [incoming], until: playing);

    await tester.tap(find.text('Принять'));
    await tester.pump();

    expect(calls.actions, ['accept']);
  });

  testWidgets('«Отклонить» уходит в Calls.reject', (tester) async {
    await pumpCard(tester);
    await emitAndSettle(tester, [incoming], until: playing);

    await tester.tap(find.text('Отклонить'));
    await tester.pump();

    expect(calls.actions, ['reject']);
  });

  // Как в приложении, карточка лежит выше навигатора — своего Overlay там нет.
  testWidgets('подсказка ✕ показывается при наведении мыши без Overlay навигатора', (tester) async {
    await pumpCard(tester);
    await emitAndSettle(tester, [incoming], until: playing);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await tester.pump();
    await mouse.moveTo(tester.getCenter(find.byType(ui.IconButton)));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    expect(find.text('Свернуть'), findsOneWidget);
  });

  testWidgets('✕ сворачивает карточку в полоску, тап по полоске возвращает; рингтон играет', (tester) async {
    await pumpCard(tester);
    await emitAndSettle(tester, [incoming], until: playing);

    // ✕ — единственная IconButton карточки.
    await tester.tap(find.byType(ui.IconButton));
    await tester.pumpAndSettle();

    expect(find.text('Принять'), findsNothing);
    expect(find.text('Входящий звонок: Peer'), findsOneWidget);
    // Свернули, не отклонили: рингтон не гаснет.
    expect(sounds(), ['playTestSound']);

    await tester.tap(find.text('Входящий звонок: Peer'));
    await tester.pumpAndSettle();

    expect(find.text('Принять'), findsOneWidget);
    expect(find.text('Входящий звонок: Peer'), findsNothing);
    expect(sounds(), ['playTestSound']);
  });

  testWidgets('конец звонка убирает карточку и гасит рингтон', (tester) async {
    await pumpCard(tester);
    await emitAndSettle(tester, [incoming], until: playing);

    await emitAndSettle(tester, [ended], until: () => sounds().contains('stopSound'));

    expect(find.text('Принять'), findsNothing);
    expect(find.text('home screen'), findsOneWidget);
    expect(sounds(), ['playTestSound', 'stopSound']);
  });

  testWidgets('свернули, звонок закончился — новый звонок снова карточкой', (tester) async {
    await pumpCard(tester);
    await emitAndSettle(tester, [incoming], until: playing);
    await tester.tap(find.byType(ui.IconButton));
    await tester.pumpAndSettle();
    expect(find.text('Входящий звонок: Peer'), findsOneWidget);

    calls.emit(ended);
    await tester.pump();
    await emitAndSettle(tester, [
      const CallSnapshot(status: CallStatus.incoming, callId: 'call-2', remoteUserID: [2]),
    ], until: () => sounds().where((method) => method == 'playTestSound').length == 2);

    expect(find.text('Принять'), findsOneWidget);
    expect(find.text('Входящий звонок: Peer'), findsNothing);
  });

  testWidgets('звонок закончился, пока рингтон заводился — нативный плеер не трогаем', (tester) async {
    await pumpCard(tester);

    // Цепочка старта дошла до списка динамиков — дальше только микрозадачи.
    await emitAndSettle(tester, [incoming, ended], until: () => desktopMethods.contains('audioOutputs'));

    expect(find.text('Принять'), findsNothing);
    expect(sounds(), isEmpty);
  });

  testWidgets('смонтирована с уже идущим входящим — карточка и рингтон сразу', (tester) async {
    calls.snapshot = incoming;

    // Рингтон заводится из initState — ждём его в канале.
    await pumpCard(tester);
    await tester.runAsync(() => waitUntil(playing));
    await tester.pumpAndSettle();

    expect(find.text('Принять'), findsOneWidget);
    expect(sounds(), ['playTestSound']);
  });
}

final class FakeCalls implements Calls {
  final _snapshots = StreamController<CallSnapshot>.broadcast(sync: true);
  final actions = <String>[];

  @override
  CallSnapshot snapshot = const CallSnapshot();

  @override
  Stream<CallSnapshot> get snapshots => _snapshots.stream;

  void emit(CallSnapshot value) {
    snapshot = value;
    _snapshots.add(value);
  }

  @override
  Future<void> accept() async => actions.add('accept');

  @override
  Future<void> reject() async => actions.add('reject');

  @override
  Future<void> setIosNowPlaying({required String title, String? subtitle, Uint8List? artwork}) async {}

  @override
  Future<void> dispose() => _snapshots.close();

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

final class FakeUtils implements Utils {
  @override
  String bytesToHex(Uint8List bytes) => bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

  @override
  models.PhoneNumberModel phoneNormalization({required String phoneNumber}) =>
      const models.PhoneNumberModel(international: '', national: '', e164: '', rfc3966: '', raw: '');

  @override
  List<String> composeNameLines({
    String contactName = '',
    required String firstName,
    required String lastName,
    required String phoneNumber,
    required String username,
  }) => [if (contactName.isNotEmpty) contactName];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeRepositories implements Repositories {
  @override
  late final FakeContacts contacts = FakeContacts();

  @override
  late final FakeProfiles profiles = FakeProfiles();

  @override
  late final FakeMyProfile myProfile = FakeMyProfile();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeContacts implements Contacts {
  @override
  Future<Map<String, String>> namesByUserID({required String Function(List<int>) toHex, List<List<int>>? userIDs}) async => {
    for (final userID in userIDs ?? const <List<int>>[]) toHex(userID): 'Peer',
  };

  @override
  Future<String?> phoneByUserID(List<int> userID) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeProfiles implements Profiles {
  @override
  Future<models.Profile> getByUserID({required List<int> userID}) async => models.Profile(userID: userID);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeMyProfile implements MyProfile {
  @override
  Future<models.MyProfile> getByUserID({required List<int> userID}) async => const models.MyProfile();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeCDNManager implements CDNManager {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Рингтон выбирает динамик из настроек устройства (пустые — системный вывод).
final class FakeDeviceRepositories implements DeviceRepositories {
  @override
  late final SettingsDevice settingsDevice = FakeSettingsDevice();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeSettingsDevice implements SettingsDevice {
  @override
  Future<models.SettingsDeviceModel> getAll() async => const models.SettingsDeviceModel();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
