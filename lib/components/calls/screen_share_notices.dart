import 'dart:async' show unawaited;
import 'dart:io' show Platform;

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:url_launcher/url_launcher.dart';

import '../../calls.dart';
import '../../di.dart';
import '../../i18n/translations.g.dart';
import '../../logger.dart';
import '../../platform.dart';

/// Показывает результат запуска демонстрации экрана (план 27), если он требует
/// внимания: отказ в разрешении, «нужно перезапустить» и «нет источников» — с
/// пояснением, сбой публикации — коротко. Остальное (отмена, ожидание,
/// недоступно) не поясняем. iOS — диалог, Android и десктоп — `SnackBar`.
void showScreenShareResult(BuildContext context, CallScreenShareResult result) {
  final message = screenShareMessage(result, context.t, desktop: AppPlatform.isDesktop);
  if (message == null) return;
  if (Platform.isIOS) {
    showScreenShareDialog(context, title: message.title, hint: message.hint);
    return;
  }
  final messenger = m.ScaffoldMessenger.maybeOf(context);
  // Экран звонка поверх код-пароля рисуется в обход дерева приложения —
  // мессенджера там нет; пояснение теряется, звонок продолжается.
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      m.SnackBar(
        content: ScreenShareResultText(title: message.title, hint: message.hint),
        duration: const Duration(seconds: 8),
        action: message.settings
            ? m.SnackBarAction(
                label: context.t.screenCall.sharingPermissionSettings,
                onPressed: () => unawaited(openScreenRecordingSettings()),
              )
            : null,
      ),
    );
}

/// Пояснение для результата [result]: заголовок, уточнение и нужна ли кнопка
/// «Открыть настройки»; `null` — ничего не показываем. [desktop] — macOS: там
/// отказ в разрешении лечится только Системными настройками. На Android отказ в
/// согласии на трансляцию — обычное «передумал», сообщения не нужно.
/// [CallScreenShareResult.noSources] приходит только с Windows — там нет ни
/// разрешения, ни перезапуска, один совет: повторить.
({String title, String? hint, bool settings})? screenShareMessage(CallScreenShareResult result, Translations t, {required bool desktop}) {
  final strings = t.screenCall;
  return switch (result) {
    CallScreenShareResult.permissionDenied when desktop => (
      title: strings.sharingPermissionTitle,
      hint: strings.sharingPermissionHint,
      settings: true,
    ),
    CallScreenShareResult.restartRequired => (title: strings.sharingPermissionTitle, hint: strings.sharingRestartHint, settings: false),
    CallScreenShareResult.noSources => (title: strings.sharingNoSourcesTitle, hint: strings.sharingNoSourcesHint, settings: false),
    CallScreenShareResult.failed => (title: strings.sharingFailed, hint: null, settings: false),
    CallScreenShareResult.started ||
    CallScreenShareResult.stopped ||
    CallScreenShareResult.pending ||
    CallScreenShareResult.unavailable ||
    CallScreenShareResult.cancelled ||
    CallScreenShareResult.permissionDenied => null,
  };
}

/// Диалог с пояснением (iOS).
void showScreenShareDialog(BuildContext context, {required String title, String? hint}) {
  c.showCupertinoDialog<void>(
    context: context,
    builder: (dialogContext) => c.CupertinoAlertDialog(
      title: Text(title),
      content: hint == null ? null : Text(hint),
      actions: [c.CupertinoDialogAction(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(dialogContext.t.common.ok))],
    ),
  );
}

/// Текст плашки: заголовок и, если есть, уточнение. Открыт для widget-теста.
class ScreenShareResultText extends StatelessWidget {
  final String title;
  final String? hint;

  const ScreenShareResultText({super.key, required this.title, this.hint});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        if (hint != null) Text(hint!),
      ],
    );
  }
}

/// Открывает «Запись экрана» в Системных настройках macOS. Адрес секции с
/// переходом на «Системные настройки» (macOS 13) менялся — пробуем сперва
/// новый, затем прежний.
Future<void> openScreenRecordingSettings() async {
  const addresses = [
    'x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_ScreenCapture',
    'x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture',
  ];
  for (final address in addresses) {
    try {
      if (await launchUrl(Uri.parse(address), mode: LaunchMode.externalApplication)) return;
    } catch (error, stackTrace) {
      getIt.get<Logger>().handle(error, stackTrace);
    }
  }
}
