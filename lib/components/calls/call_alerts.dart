import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show showModalBottomSheet, FilledButton, Icons;

import '../../i18n/translations.g.dart';

/// Уведомление, объясняющее, что исходящий звонок отклонён серверным гейтом
/// приватности (абонент принимает звонки только от контактов, а нас у него в
/// книге нет). Вызывается из [CallGate] по терминальному снимку звонка с
/// [CallEndReason.notAllowed]. Случай «нет сети» — общий [showNoConnectionAlert].
///
/// Платформенное ветвление как во всём scaffolding (см. `main.dart`): iOS —
/// `CupertinoAlertDialog`, Android — нижняя плашка `showModalBottomSheet`.
Future<void> showCallNotAllowed(BuildContext context) {
  final t = context.t.screenCall;
  return _showCallAlert(context, title: t.notAllowedTitle, message: t.notAllowedMessage, androidIcon: Icons.lock_outline);
}

/// Уведомление, что исходящий не начат: у абонента «Входящие звонки» выключены
/// на всех устройствах (план 41-device-session-accept; сервер ответил на RING
/// `FailedPrecondition`). Вызывается из [CallGate] по терминальному снимку с
/// [CallEndReason.callsDisabled].
Future<void> showCallCallsDisabled(BuildContext context) {
  final t = context.t.screenCall;
  return _showCallAlert(context, title: t.callsDisabledTitle, message: t.callsDisabledMessage, androidIcon: Icons.phone_disabled);
}

/// Уведомление, что исходящий звонок не начат, потому что телефон уже занят
/// ДРУГИМ звонком (сотовым/чужим VoIP через CallKit; iOS `CXCallObserver`).
/// Вызывается из [CallGate] по терминальному снимку с [CallEndReason.deviceBusy].
Future<void> showCallDeviceBusy(BuildContext context) {
  final t = context.t.screenCall;
  return _showCallAlert(context, title: t.deviceBusyTitle, message: t.deviceBusyMessage, androidIcon: Icons.phone_in_talk_outlined);
}

/// В групповом звонке нет места (сервер: не больше 8 участников).
Future<void> showCallFull(BuildContext context) {
  final t = context.t.screenCall;
  return _showCallAlert(context, title: t.fullTitle, message: t.fullMessage, androidIcon: Icons.groups_outlined);
}

Future<void> _showCallAlert(BuildContext context, {required String title, required String message, required IconData androidIcon}) {
  if (Platform.isIOS) {
    return showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(padding: const EdgeInsets.only(top: 8), child: Text(message)),
        actions: [CupertinoDialogAction(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(dialogContext.t.common.done))],
      ),
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(androidIcon, size: 40),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton(onPressed: () => Navigator.of(sheetContext).pop(), child: Text(sheetContext.t.common.done)),
          ],
        ),
      ),
    ),
  );
}
