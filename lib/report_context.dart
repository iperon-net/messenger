import 'dart:math' as math;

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
    final stack = _Stack()..open();
    _walk(configuration.matches, '', stack);
    final out = stack.templates;
    return (out.length > _maxRoutes ? out.sublist(out.length - _maxRoutes) : out).join(' > ');
  }

  static const _errorRoute = '/error';

  /// Список соответствий — шаблонами. Вложенные маршруты объявлены относительным
  /// путём (`profile` под `/settings`), поэтому путь склеивается с предыдущим.
  static void _walk(List<RouteMatchBase> matches, String parent, _Stack stack) {
    for (final match in matches) {
      switch (match) {
        // Стек `push`: страница приносит свой список от корня маршрута. У списка
        // с ошибкой вместо шаблонов сам адрес — значения параметров в отчёт не
        // отдаём.
        case ImperativeRouteMatch(:final matches):
          stack.open();
          if (matches.isError) stack.push(_errorRoute);
          _walk(matches.matches, '', stack);
        case ShellRouteMatch(:final matches):
          _walk(matches, parent, stack);
        case RouteMatch(:final route):
          final path = route.path;
          final full = path.startsWith('/') ? path : '$parent/$path';
          stack.push(full);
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

/// Стек шаблонов. Основание и каждая открытая через `push` страница приносят
/// свой список от корня маршрута: общий с уже записанными префикс не
/// повторяется, а последняя запись списка — сама открытая страница — остаётся
/// всегда (профиль поверх профиля — два `/profile/:userID`).
class _Stack {
  final _lists = <List<String>>[];

  /// Начинает список — основание или открытая через `push` страница.
  void open() => _lists.add([]);

  void push(String template) => _lists.last.add(template);

  List<String> get templates {
    final out = <String>[];
    for (var i = 0; i < _lists.length; i++) {
      final list = _lists[i];
      if (list.isEmpty) continue;
      var shared = 0;
      for (var j = 0; j < i; j++) {
        shared = math.max(shared, _sharedWith(list, _lists[j]));
      }
      out.addAll(list.sublist(math.min(shared, list.length - 1)));
    }
    return out;
  }

  /// Длина общего начала двух списков.
  static int _sharedWith(List<String> a, List<String> b) {
    var i = 0;
    while (i < a.length && i < b.length && a[i] == b[i]) {
      i++;
    }
    return i;
  }
}
