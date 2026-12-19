import 'dart:io' show Platform;

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart' show ListTile;

import '../../calls.dart';
import '../../cubit/call/call_state.dart';
import '../../i18n/translations.g.dart';
import '../actions_sheet_material.dart';

/// Пункт меню «Ещё» на экране звонка (план 27). Демонстрация экрана — тремя
/// состояниями: запустить, отменить ожидание, прекратить.
enum CallMoreAction { shareScreen, cancelScreenShare, stopScreenShare, invite }

/// Предлагается ли демонстрация экрана в этом состоянии звонка. Флаг сервера
/// ([screenShareEnabled], `calls.screenShareEnabled`) держит только запуск:
/// он возможен в разговоре и вне переподключения (без комнаты публикацию не
/// начать). Идущую демонстрацию и её ожидание можно прекратить всегда — иначе
/// при выключении флага показывающий оставался бы без кнопки.
bool screenShareOffered(CallState state, {required bool screenShareEnabled}) =>
    state.localScreenShare ||
    state.screenSharePending ||
    (screenShareEnabled && state.callStatus == CallStatus.active && !state.reconnecting);

/// Состояние пункта о демонстрации по снимку звонка.
CallMoreAction screenShareAction(CallState state) => state.localScreenShare
    ? CallMoreAction.stopScreenShare
    : state.screenSharePending
    ? CallMoreAction.cancelScreenShare
    : CallMoreAction.shareScreen;

/// Какие пункты входят в меню «Ещё» по состоянию звонка и флагам сервера
/// (`calls.screenShareEnabled`, групповые звонки). Пустой список — кнопки «…» нет.
List<CallMoreAction> callMoreActions(CallState state, {required bool screenShareEnabled, required bool groupCallsEnabled}) => [
  if (screenShareOffered(state, screenShareEnabled: screenShareEnabled)) screenShareAction(state),
  if (groupCallsEnabled && state.callStatus == CallStatus.active) CallMoreAction.invite,
];

/// Как выглядит переключатель демонстрации экрана — прямая кнопка ряда на
/// десктопе и пункт меню на телефоне: «Поделиться экраном» → «Отменить» →
/// «Прекратить демонстрацию».
({List<List<dynamic>> icon, String label}) screenShareControl(CallState state, Translations t) {
  final action = screenShareAction(state);
  return (icon: callMoreIcon(action), label: callMoreLabel(action, t));
}

List<List<dynamic>> callMoreIcon(CallMoreAction action) => switch (action) {
  CallMoreAction.shareScreen => HugeIcons.strokeRoundedScreenShare,
  CallMoreAction.cancelScreenShare => HugeIcons.strokeRoundedCancel01,
  CallMoreAction.stopScreenShare => HugeIcons.strokeRoundedScreenShareOff,
  CallMoreAction.invite => HugeIcons.strokeRoundedUserAdd01,
};

String callMoreLabel(CallMoreAction action, Translations t) {
  final strings = t.screenCall;
  return switch (action) {
    CallMoreAction.shareScreen => strings.shareScreen,
    CallMoreAction.cancelScreenShare => strings.sharingCancel,
    CallMoreAction.stopScreenShare => strings.stopSharing,
    CallMoreAction.invite => strings.addParticipant,
  };
}

/// Кнопка «…» в ряду управления на телефоне (план 27) и меню поверх неё: iOS —
/// [c.CupertinoMenuAnchor], Android — нижний лист ([showActionsMaterial]).
/// Вызывается только с непустым [actions]. [cupertino] вынесен в параметр, а не
/// читается с платформы, — ради widget-тестов (они идут на macOS).
class CallMoreMenu extends StatelessWidget {
  final List<CallMoreAction> actions;
  final ValueChanged<CallMoreAction> onAction;

  /// Идёт демонстрация — кнопка подсвечена.
  final bool active;
  final Color backgroundColor;
  final Color activeColor;
  final Color iconColor;
  final double size;
  final double iconSize;

  /// `null` — по платформе.
  final bool? cupertino;

  const CallMoreMenu({
    super.key,
    required this.actions,
    required this.onAction,
    this.active = false,
    required this.backgroundColor,
    required this.activeColor,
    required this.iconColor,
    this.size = 58,
    this.iconSize = 24,
    this.cupertino,
  });

  @override
  Widget build(BuildContext context) {
    final label = context.t.screenCall.more;
    Widget button(VoidCallback onTap) => CallMoreButton(
      label: label,
      icon: HugeIcons.strokeRoundedMoreHorizontal,
      color: active ? activeColor : backgroundColor,
      iconColor: iconColor,
      size: size,
      iconSize: iconSize,
      onTap: onTap,
    );
    if (cupertino ?? Platform.isIOS) {
      return c.CupertinoMenuAnchor(
        consumeOutsideTaps: true,
        useRootOverlay: true,
        menuChildren: [
          for (final action in actions)
            c.CupertinoMenuItem(
              leading: HugeIcon(icon: callMoreIcon(action), size: 20),
              onPressed: () => onAction(action),
              child: Text(callMoreLabel(action, context.t)),
            ),
        ],
        builder: (context, controller, _) => button(controller.open),
      );
    }
    return button(
      () => showActionsMaterial<void>(
        context: context,
        builder: (sheetContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final action in actions)
              ListTile(
                leading: HugeIcon(icon: callMoreIcon(action), size: 22),
                title: Text(callMoreLabel(action, context.t)),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onAction(action);
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Круглая кнопка ряда управления того же размера, что и остальные (см.
/// `_CircleButton` в call_view.dart), с доступным названием.
class CallMoreButton extends StatelessWidget {
  final String label;
  final List<List<dynamic>> icon;
  final Color color;
  final Color iconColor;
  final double size;
  final double iconSize;
  final VoidCallback onTap;

  const CallMoreButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.size,
    required this.iconSize,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: ExcludeSemantics(
            child: HugeIcon(icon: icon, color: iconColor, size: iconSize),
          ),
        ),
      ),
    );
  }
}
