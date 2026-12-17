import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:messenger/report_context.dart';

void main() {
  tearDown(() => ReportContext.router = null);

  test('без роутера стек пуст', () {
    expect(ReportContext.routes(), '');
    expect(ReportContext.routesKey, 'report_routes');
    expect(ReportContext.keyboardKey, 'report_keyboard');
  });

  testWidgets('стек маршрутов — шаблонами, без значений параметров', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('root')),
        GoRoute(path: '/chats', builder: (_, _) => const Text('chats')),
        GoRoute(path: '/chats/chat/:id', builder: (_, _) => const Text('chat')),
        GoRoute(
          path: '/settings',
          builder: (_, _) => const Text('settings'),
          routes: [GoRoute(path: 'profile', builder: (_, _) => const Text('profile'))],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(CupertinoApp.router(routerConfig: router));
    await tester.pump();
    ReportContext.router = router;
    expect(ReportContext.routes(), '/');

    // Открытый поверх чат — imperативный `push`.
    router.push<void>('/chats/chat/abc123');
    await tester.pumpAndSettle();
    expect(ReportContext.routes(), '/ > /chats/chat/:id');

    // Вложенный маршрут объявлен относительным путём — склеивается с родителем.
    router.go('/settings/profile');
    await tester.pumpAndSettle();
    expect(ReportContext.routes(), '/settings > /settings/profile');

    router.push<void>('/chats/chat/xyz');
    await tester.pumpAndSettle();
    expect(ReportContext.routes(), '/settings > /settings/profile > /chats/chat/:id');
  });

  testWidgets('страница поверх страницы с тем же шаблоном — в стеке дважды', (tester) async {
    final router = GoRouter(
      initialLocation: '/profile/aaa',
      routes: [GoRoute(path: '/profile/:userID', builder: (_, _) => const Text('profile'))],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(CupertinoApp.router(routerConfig: router));
    await tester.pump();
    ReportContext.router = router;
    expect(ReportContext.routes(), '/profile/:userID');

    // Профиль открыт из профиля: глубина стека — в отчёте.
    router.push<void>('/profile/bbb');
    await tester.pumpAndSettle();
    expect(ReportContext.routes(), '/profile/:userID > /profile/:userID');

    router.push<void>('/profile/ccc');
    await tester.pumpAndSettle();
    expect(ReportContext.routes(), '/profile/:userID > /profile/:userID > /profile/:userID');
  });

  // Структура — как в routers.dart: оболочка вкладок, в каждой ветке свой
  // список и вложенные страницы.
  testWidgets('оболочка вкладок: стек — активная ветка и открытое поверх', (tester) async {
    final router = GoRouter(
      initialLocation: '/chats',
      errorBuilder: (_, _) => const Text('error'),
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, child) => child,
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/chats',
                  builder: (_, _) => const Text('chats'),
                  routes: [GoRoute(path: 'chat/:id', builder: (_, _) => const Text('chat'))],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/settings',
                  builder: (_, _) => const Text('settings'),
                  routes: [GoRoute(path: 'profile', builder: (_, _) => const Text('profile'))],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(CupertinoApp.router(routerConfig: router));
    await tester.pump();
    ReportContext.router = router;
    expect(ReportContext.routes(), '/chats');

    router.push<void>('/chats/chat/abc123');
    await tester.pumpAndSettle();
    expect(ReportContext.routes(), '/chats > /chats/chat/:id');

    // Чат поверх чата: корень вкладки у второго списка общий — не повторяется.
    router.push<void>('/chats/chat/xyz');
    await tester.pumpAndSettle();
    expect(ReportContext.routes(), '/chats > /chats/chat/:id > /chats/chat/:id');

    router.push<void>('/settings/profile');
    await tester.pumpAndSettle();
    expect(ReportContext.routes(), '/chats > /chats/chat/:id > /chats/chat/:id > /settings > /settings/profile');

    router.go('/settings/profile');
    await tester.pumpAndSettle();
    expect(ReportContext.routes(), '/settings > /settings/profile');

    // Адрес вне маршрутов — страница ошибки: одна в основании стека или
    // открытая поверх через `push`.
    router.go('/unknown');
    await tester.pumpAndSettle();
    expect(ReportContext.routes(), '/error');
    // Открытие поверх страницы ошибки её не заменяет.
    router.push<void>('/chats/chat/abc123');
    await tester.pumpAndSettle();
    expect(ReportContext.routes(), '/error');

    router.go('/chats');
    await tester.pumpAndSettle();
    router.push<void>('/unknown');
    await tester.pumpAndSettle();
    expect(ReportContext.routes(), '/chats > /error');
  });

  testWidgets('высота клавиатуры — в логических пикселях', (tester) async {
    tester.view.devicePixelRatio = 3.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.reset);
    expect(ReportContext.keyboard(), '100');
    expect(ReportContext.keys().keys.toList(), ['report_routes', 'report_keyboard']);
  });
}
