import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Контекст отчёта об ошибке: где в приложении и с какой клавиатурой она
/// случилась (план 24).
///
/// В событиях краша навбара (№5 плана 16) не было ничего, кроме стека, и
/// сценарий пришлось восстанавливать по коду. Отчёты `FlutterError.onError`
/// получают два ключа Crashlytics — [routesKey] и [keyboardKey] — со стеком
/// маршрутов и высотой клавиатуры. Маршруты — именами-шаблонами: id чатов и
/// пользователей в Crashlytics не уходят.
abstract final class ReportContext {
  /// Роутер активного корня приложения. Ставится корнем (`app_cupertino`,
  /// `app_material`) и снимается при его удалении.
  static GoRouter? router;

  static const routesKey = 'report_routes';
  static const keyboardKey = 'report_keyboard';

  /// Столько верхних маршрутов стека помещается в ключ.
  static const _maxRoutes = 12;

  /// Стек маршрутов — шаблоны путей через « > », снизу вверх. Пусто, если
  /// роутер ещё не создан. Адрес вне маршрутов — страницей ошибки
  /// ([_errorRoute]): ошибка в основании показывает только её, открытая
  /// через `push` — стоит в стеке на своём месте.
  static String routes() {
    final configuration = router?.routerDelegate.currentConfiguration;
    if (configuration == null) return '';
    if (configuration.isError) return _errorRoute;
    final out = <String>[];
    _walk(configuration.matches, '', out);
    return (out.length > _maxRoutes ? out.sublist(out.length - _maxRoutes) : out).join(' > ');
  }

  static const _errorRoute = '/error';

  /// Список соответствий — шаблонами. Вложенные маршруты объявлены относительным
  /// путём (`profile` под `/settings`), поэтому путь склеивается с предыдущим.
  static void _walk(List<RouteMatchBase> matches, String parent, List<String> out) {
    for (final match in matches) {
      switch (match) {
        // Стек `push`: у списка с ошибкой вместо шаблонов сам адрес — значения
        // параметров в отчёт не отдаём.
        case ImperativeRouteMatch(:final matches):
          if (matches.isError) {
            out.add(_errorRoute);
          } else {
            _walk(matches.matches, '', out);
          }
        case ShellRouteMatch(:final matches):
          _walk(matches, parent, out);
        case RouteMatch(:final route):
          final path = route.path;
          final full = path.startsWith('/') ? path : '$parent/$path';
          if (out.isEmpty || out.last != full) out.add(full);
          parent = full;
      }
    }
  }

  /// Высота клавиатуры в логических пикселях (нижний `viewInsets` первого
  /// представления).
  static String keyboard() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return '0';
    final view = views.first;
    return (view.viewInsets.bottom / view.devicePixelRatio).round().toString();
  }

  /// Ключи для `FirebaseCrashlytics.setCustomKey` перед записью отчёта.
  static Map<String, String> keys() => {routesKey: routes(), keyboardKey: keyboard()};
}
