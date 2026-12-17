import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/scheduler.dart';

import '../../di.dart';
import '../../logger.dart';

/// Строка списка с нативным контекстным меню iOS по удержанию (строка
/// «приподнимается», фон размывается, под превью — [actions]), как у строки
/// чата (`ChatContextMenuCupertino`). Без действий — просто [child].
class RowContextMenuCupertino extends StatelessWidget {
  final Widget child;
  final List<Widget> actions;

  /// Фон открытого превью (строка в списке обычно прозрачная).
  final Color background;

  const RowContextMenuCupertino({super.key, required this.child, required this.actions, required this.background});

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return child;
    return RowMenuAnchorCupertino(
      actions: actions,
      builder: (context, animation) {
        // До animationOpensAt — «нажатие» (строка как в списке), после —
        // открытое превью: непрозрачная карточка со скруглением.
        if (animation.value < CupertinoContextMenu.animationOpensAt) return child;
        final radius = BorderRadiusTween(
          begin: BorderRadius.zero,
          end: BorderRadius.circular(CupertinoContextMenu.kOpenBorderRadius),
        ).animate(CurvedAnimation(parent: animation, curve: Interval(CupertinoContextMenu.animationOpensAt, 1))).value;
        return ClipRRect(
          borderRadius: radius ?? BorderRadius.zero,
          child: ColoredBox(
            color: background,
            // Превью чуть ниже естественной высоты строки — раскладываем по
            // ширине со свободной высотой и ужимаем (как у строки чата).
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (!constraints.hasBoundedWidth) return child;
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: SizedBox(width: constraints.maxWidth, child: child),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// Якорь меню строки — `CupertinoContextMenu.builder`, который закрывает своё
/// меню, когда строка уходит из дерева.
///
/// Меню — маршрут корневого навигатора, и он переживает строку: ленивая лента
/// выбрасывает строку под пришедшие сообщения, пока меню открыто; сообщение
/// удалили; экран закрылся. Пакет в `dispose` снимает только копию нажатия,
/// маршрут остаётся — с пунктами, ведущими на ушедшую строку ([RowMenu]):
/// «Удалить» закрывал меню, ничего не удаляя. Поэтому якорь запоминает маршрут,
/// когда его строит само меню, и закрывает его вслед за строкой. Строят меню
/// только через него — у меню без якоря защита [RowMenu.close] остаётся
/// единственной.
class RowMenuAnchorCupertino extends StatefulWidget {
  const RowMenuAnchorCupertino({super.key, required this.actions, required this.builder});

  final List<Widget> actions;
  final CupertinoContextMenuBuilder builder;

  @override
  State<RowMenuAnchorCupertino> createState() => _RowMenuAnchorCupertinoState();
}

class _RowMenuAnchorCupertinoState extends State<RowMenuAnchorCupertino> {
  ModalRoute<Object?>? _menuRoute;

  @override
  Widget build(BuildContext context) {
    return CupertinoContextMenu.builder(
      enableHapticFeedback: true,
      actions: widget.actions,
      builder: (context, animation) {
        // С контроллером билдер зовётся для строки и копии нажатия в overlay,
        // с анимацией маршрута — для открытого меню. Берём только `PopupRoute`:
        // так маршрут экрана под строкой якорем никогда не закроется.
        if (animation is! AnimationController) {
          final route = ModalRoute.of(context);
          if (route is PopupRoute) _menuRoute = route;
        }
        return widget.builder(context, animation);
      },
    );
  }

  @override
  void dispose() {
    final route = _menuRoute;
    if (route != null && _open(route)) _closeLater(route);
    super.dispose();
  }

  /// `dispose` идёт на размонтировании — дерево заблокировано, `pop` из него
  /// бросает; кадром позже навигатор свободен. Вне кадра (дерево разобрано
  /// целиком) кадр для колбэка не запланирован — планируем сами.
  void _closeLater(ModalRoute<Object?> route) {
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.idle) scheduler.scheduleFrame();
    scheduler.addPostFrameCallback((_) {
      // За кадр меню мог закрыться сам — пунктом или тапом мимо.
      if (!_open(route)) return;
      final navigator = route.navigator;
      if (navigator == null || !navigator.mounted) return;
      // С маршрутом выше меню `pop` снял бы чужой маршрут.
      if (route.isCurrent) {
        navigator.pop();
      } else {
        navigator.removeRoute(route);
      }
    }, debugLabel: 'rowMenuClose');
  }

  /// Меню открыто и ещё не закрывается. Пункт, закрывший меню и удаливший
  /// строку, повторного закрытия не вызывает.
  static bool _open(ModalRoute<Object?> route) {
    if (!route.isActive) return false;
    final status = route.animation?.status;
    return status != null && status != AnimationStatus.reverse && status != AnimationStatus.dismissed;
  }
}

/// Меню строки — `CupertinoContextMenu` у [RowContextMenuCupertino], пузырей
/// сообщений, строк списков и табов: один на долгое нажатие.
///
/// Меню — маршрут корневого навигатора, и он переживает свою строку: сообщение
/// удалили с другого устройства, строка ушла из ленты, экран закрылся. Поэтому
/// меню строится через [RowMenuAnchorCupertino] — он закрывает меню, как только
/// строка уходит из дерева. Навигатор всё равно берётся один раз — при сборке
/// пунктов, пока контекст строки жив: `Navigator.of` по ушедшему из дерева
/// контексту падает (в release — null check, каждый тап — новое событие).
/// К нажатию строки нет (нажатие успело обогнать закрытие) — меню
/// закрывается, действие не выполняется, уходит диагностика
/// ([RowMenuDiagnostics]): [place] — какое меню, [details] — состояние экрана.
class RowMenu {
  RowMenu(BuildContext context, {this.place = 'row menu', this.details})
    : _context = context,
      _navigator = Navigator.of(context, rootNavigator: true);

  final BuildContext _context;
  final NavigatorState _navigator;

  /// Какое меню — для диагностики.
  final String place;

  /// Состояние экрана в момент нажатия — для диагностики; читается, только
  /// когда защита сработала.
  final String Function()? details;

  /// Закрывает меню; `false` — строки уже нет, действие выполнять не нужно.
  /// Для пунктов, которые собираются не через [action]: реакции, «Кто
  /// прочитал», «Цитировать». [action] — какой пункт, для диагностики.
  bool close(String action) {
    if (_navigator.mounted) _navigator.pop();
    if (_context.mounted) return true;
    final more = details?.call();
    RowMenuDiagnostics.report(
      'context menu "$place": action "$action" pressed after its context was unmounted${more == null || more.isEmpty ? '' : '; $more'}',
      StackTrace.current,
    );
    return false;
  }

  /// Пункт меню: сначала закрывает меню, потом выполняет [run] — иначе превью
  /// «мигнёт» уже изменённой строкой, а диалоги откроются под меню. Строки уже
  /// нет — [run] пропускается.
  CupertinoContextMenuAction action(String label, IconData icon, VoidCallback run, {bool destructive = false}) {
    return CupertinoContextMenuAction(
      trailingIcon: icon,
      isDestructiveAction: destructive,
      onPressed: () {
        if (close(label)) run();
      },
      child: Text(label),
    );
  }
}

/// Диагностика срабатывания защиты [RowMenu.close]: пункт нажат, а строки уже
/// нет. Защита редкая и триггер неизвестен, поэтому каждое срабатывание —
/// non-fatal в Crashlytics (по отчётам видно, что убирает строку под открытым
/// меню) и запись в журнал приложения.
abstract final class RowMenuDiagnostics {
  /// Обработчик: причина и стек в момент нажатия. В тестах подменяется.
  @visibleForTesting
  static void Function(String reason, StackTrace stackTrace) report = _record;

  static void _record(String reason, StackTrace stackTrace) {
    final error = StateError('context menu action pressed after its context was unmounted');
    if (getIt.isRegistered<Logger>()) getIt.get<Logger>().handle(error, stackTrace, reason);
    // Без инициализированного Firebase (тесты, десктоп) — только журнал.
    if (Firebase.apps.isNotEmpty) {
      unawaited(FirebaseCrashlytics.instance.recordError(error, stackTrace, reason: reason, fatal: false));
    }
  }
}
