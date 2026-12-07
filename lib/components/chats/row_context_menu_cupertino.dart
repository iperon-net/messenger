import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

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
    return CupertinoContextMenu.builder(
      enableHapticFeedback: true,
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

/// Меню строки — `CupertinoContextMenu` у [RowContextMenuCupertino], пузырей
/// сообщений, строк списков и табов: один на долгое нажатие.
///
/// Меню переживает свою строку: сообщение удалили с другого устройства, строка
/// ушла из ленты, экран закрылся. Навигатор берётся один раз — при сборке
/// пунктов, пока контекст строки жив: `Navigator.of` по ушедшему из дерева
/// контексту падает (в release — null check, каждый тап — новое событие).
/// К нажатию строки нет — меню закрывается, действие не выполняется, уходит
/// диагностика ([RowMenuDiagnostics]): [place] — какое меню, [details] —
/// состояние экрана.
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
