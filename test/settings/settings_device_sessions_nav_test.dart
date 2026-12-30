import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:messenger/api.dart';
import 'package:messenger/auth.dart';
import 'package:messenger/cubit/settings/settings_device_sessions_cubit.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/repositories/repositories.dart' as repo;
import 'package:messenger/screens/settings/settings_device_sessions_cupertino.dart';
import 'package:messenger/split_layout.dart';
import 'package:messenger/utils.dart';

import '../support/fake_api.dart';

/// Навигация со списка «Устройств» на экран «Сеанс» (план 41): тап по плитке
/// текущего устройства и по плитке внутри Slidable открывает
/// `/settings/device_sessions/:id` — узким окном push-ем, широким — go-ем
/// (выбор строки на планшете, как тикет из списка обращений).
void main() {
  late FakeApi api;
  late SettingsDeviceSessionsCubit cubit;

  setUpAll(() async {
    await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  // getIt/Logger — вне testWidgets: таймер дебаунса FileLogger не должен
  // попадать в fake-async зону теста.
  setUp(() async {
    api = FakeApi();
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    getIt.registerSingleton<API>(api);
    getIt.registerSingleton<Auth>(const _Auth(models.Session(sessionID: [1])));
    getIt.registerSingleton<repo.Repositories>(
      _Repositories(
        _DeviceSessions([
          models.DeviceSessionsModel(sessionID: Uint8List.fromList([1]), deviceModel: 'Pixel 9', os: 2),
          models.DeviceSessionsModel(sessionID: Uint8List.fromList([2]), deviceModel: 'MacBook Pro', os: 3),
        ]),
      ),
    );
    getIt.registerSingleton<Utils>(_Utils());
    cubit = SettingsDeviceSessionsCubit();
    await cubit.initialization();
  });

  Future<void> pump(WidgetTester tester, {required bool wide}) async {
    tester.view.physicalSize = wide ? const Size(1600, 1000) : const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/settings/device_sessions',
      routes: [
        GoRoute(
          path: '/settings/device_sessions',
          pageBuilder: (context, state) => NoTransitionPage(
            child: BlocProvider.value(value: cubit, child: const SettingsDeviceSessionsCupertino()),
          ),
          routes: [
            GoRoute(
              path: ':id',
              pageBuilder: (context, state) => NoTransitionPage(child: _Probe('session_${state.pathParameters['id'] ?? ''}')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(TranslationProvider(child: c.CupertinoApp.router(routerConfig: router)));
    await tester.pumpAndSettle();
  }

  tearDown(() async {
    await cubit.close();
    await api.dispose();
    await getIt.reset();
  });

  testWidgets('узкое окно: тап по текущему устройству открывает «Сеанс»', (tester) async {
    await pump(tester, wide: false);
    expect(find.text('Pixel 9'), findsOneWidget);

    await tester.tap(find.text('Pixel 9'));
    await tester.pumpAndSettle();

    expect(find.text('session_01'), findsOneWidget, reason: 'hex id сессии в маршруте');
  });

  testWidgets('узкое окно: тап по другому устройству (внутри Slidable) открывает «Сеанс»', (tester) async {
    await pump(tester, wide: false);
    expect(find.text('MacBook Pro'), findsOneWidget);

    await tester.tap(find.text('MacBook Pro'));
    await tester.pumpAndSettle();

    expect(find.text('session_02'), findsOneWidget);
  });

  testWidgets('широкое окно: тап открывает сеанс go-ем (выбор строки, без стека)', (tester) async {
    SplitLayout.enabled = true;
    SplitLayout.minWidth = 700;
    addTearDown(() => SplitLayout.enabled = false);
    await pump(tester, wide: true);

    await tester.tap(find.text('MacBook Pro'));
    await tester.pumpAndSettle();

    expect(find.text('session_02'), findsOneWidget);
  });
}

class _Probe extends StatelessWidget {
  const _Probe(this.id);

  final String id;

  @override
  Widget build(BuildContext context) => Center(child: Text(id));
}

final class _Auth implements Auth {
  const _Auth(this.session);

  @override
  final models.Session session;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _DeviceSessions implements repo.DeviceSessions {
  _DeviceSessions(this.cached);

  final List<models.DeviceSessionsModel> cached;

  @override
  Future<List<models.DeviceSessionsModel>> getAll() async => cached;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Repositories implements repo.Repositories {
  _Repositories(this.deviceSessions);

  @override
  final _DeviceSessions deviceSessions;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Utils implements Utils {
  @override
  Future<bool> hasNetwork() async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
