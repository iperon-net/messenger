import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart' show ScaffoldMessenger, SnackBar;
import 'package:messenger/chats/media_files.dart';
import 'package:messenger/components.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/protobuf.dart';
import 'package:messenger/tickets/ticket_error.dart';
import 'package:messenger/tickets/ticket_files.dart';

/// Общее для экранов обращений (план 15; Cupertino и Material): тексты статуса,
/// типа и отказов, показ отказа, открытие вложений.

String ticketStatusText(Translations t, Ticket_Status status) => switch (status) {
  Ticket_Status.STATUS_NEW => t.screenTickets.statusNew,
  Ticket_Status.STATUS_IN_PROGRESS => t.screenTickets.statusInProgress,
  Ticket_Status.STATUS_CLOSED => t.screenTickets.statusClosed,
  Ticket_Status.STATUS_DONE => t.screenTickets.statusDone,
  Ticket_Status.STATUS_UNKNOWN || _ => '',
};

String ticketCategoryText(Translations t, Ticket_Category category) => switch (category) {
  Ticket_Category.CATEGORY_BUG => t.screenTickets.categoryBug,
  Ticket_Category.CATEGORY_FEATURE => t.screenTickets.categoryFeature,
  Ticket_Category.CATEGORY_QUESTION => t.screenTickets.categoryQuestion,
  Ticket_Category.CATEGORY_UNKNOWN || _ => '',
};

/// Значок и цвет по типу обращения (значок в цветном квадрате строки) — общие
/// для Cupertino и Material: «Ошибка» — жук, «Предложение» — лампочка,
/// «Вопрос» — знак вопроса.
(FaIconData, Color) ticketCategoryStyle(Ticket_Category category) => switch (category) {
  Ticket_Category.CATEGORY_BUG => (FontAwesomeIcons.bug, const Color(0xFFE5214D)),
  Ticket_Category.CATEGORY_FEATURE => (FontAwesomeIcons.solidLightbulb, const Color(0xFFFF9F0A)),
  Ticket_Category.CATEGORY_QUESTION => (FontAwesomeIcons.solidCircleQuestion, const Color(0xFF0A84FF)),
  Ticket_Category.CATEGORY_UNKNOWN || _ => (FontAwesomeIcons.headset, const Color(0xFF8E8E93)),
};

/// Оттенок статуса — цвет подбирает вариант экрана: «Новый» — акцент, «В
/// обработке» — предупреждение, «Выполнено» — успех, «Закрыт» — нейтральный.
enum TicketStatusTone { accent, warning, neutral, success }

TicketStatusTone ticketStatusTone(Ticket_Status status) => switch (status) {
  Ticket_Status.STATUS_NEW => TicketStatusTone.accent,
  Ticket_Status.STATUS_IN_PROGRESS => TicketStatusTone.warning,
  Ticket_Status.STATUS_DONE => TicketStatusTone.success,
  Ticket_Status.STATUS_CLOSED || Ticket_Status.STATUS_UNKNOWN || _ => TicketStatusTone.neutral,
};

/// Сколько ждать при флуде: «45 секунд», «2 минуты», «1 час 20 минут».
String ticketWaitText(Translations t, int seconds) {
  final wait = t.screenTickets.wait;
  if (seconds >= 3600) {
    final hours = seconds ~/ 3600;
    final minutes = seconds % 3600 ~/ 60;
    return minutes == 0 ? wait.hours(n: hours) : '${wait.hours(n: hours)} ${wait.minutes(n: minutes)}';
  }
  if (seconds >= 60) return wait.minutes(n: seconds ~/ 60);
  return wait.seconds(n: seconds);
}

/// Текст отказа по обращению; `offline` — null (стандартное «Нет соединения»,
/// [showNoConnectionAlert]).
String ticketErrorText(Translations t, TicketError error, {int floodSeconds = 0}) {
  final e = t.screenTickets.error;
  return switch (error) {
    TicketError.offline => '',
    TicketError.subject => e.subject(count: ticketSubjectMaxRunes),
    TicketError.description => e.description(count: ticketDescriptionMaxRunes),
    TicketError.commentTooLong => e.commentTooLong(count: ticketCommentMaxRunes),
    TicketError.tooManyFiles => e.tooManyFiles(count: ticketMaxAttachments),
    TicketError.fileTooLarge => e.fileTooLarge(size: ticketMaxAttachmentBytes ~/ (1024 * 1024)),
    TicketError.upload => e.upload,
    TicketError.attachment => e.attachment,
    TicketError.closed => e.closed,
    TicketError.limit => e.limit,
    TicketError.invalid => e.invalid,
    TicketError.notFound => e.notFound,
    TicketError.disabled => e.disabled,
    TicketError.flood => e.flood(time: ticketWaitText(t, floodSeconds)),
    TicketError.unknown => e.unknown,
    TicketError.download => e.download,
  };
}

/// Показать отказ по обращению: без сети — стандартное «Нет соединения»,
/// иначе Cupertino ([cupertino]) — диалог, Material — плашка.
Future<void> showTicketError(BuildContext context, TicketError error, {int floodSeconds = 0, required bool cupertino}) {
  if (error == TicketError.offline) return showNoConnectionAlert(context, cupertino: cupertino);
  final message = ticketErrorText(context.t, error, floodSeconds: floodSeconds);
  if (cupertino) {
    return showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(message),
        actions: [CupertinoDialogAction(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(context.t.common.ok))],
      ),
    );
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
  return Future.value();
}

/// Открыть вложение (или журнал) обращения: [download] — скачанный и
/// расшифрованный файл (`TicketCubit.file`); открыть нечем — системное
/// «Поделиться». Не скачалось — отказ «не удалось открыть»; [cupertino] — каким
/// дизайном его показать (см. [showTicketError]).
Future<void> openTicketFile(
  BuildContext context,
  Ticket_Attachment attachment, {
  required Future<File> Function() download,
  required bool cupertino,
}) async {
  try {
    final file = await download();
    if (!context.mounted) return;
    final opened = MediaFile(file.path, name: attachment.fileName);
    if (!await MediaFiles.open(opened) && context.mounted) await MediaFiles.share([opened], context: context);
  } catch (error, stackTrace) {
    // Файла нет в кэше, а сети нет — стандартное «Нет соединения».
    if (error is! TicketFileOfflineException) getIt.get<Logger>().handle(error, stackTrace);
    if (context.mounted) {
      await showTicketError(
        context,
        error is TicketFileOfflineException ? TicketError.offline : TicketError.download,
        cupertino: cupertino,
      );
    }
  }
}

/// Значок по типу файла: картинка или документ.
FaIconData imageOrFileIcon(String contentType) =>
    contentType.startsWith('image/') ? FontAwesomeIcons.solidImage : FontAwesomeIcons.solidFile;

/// Значок по типу файла — един для всех показов вложения (миниатюра-заглушка,
/// строка файла, черновик). Имени у загруженных файлов нет (хеши), поэтому тип
/// виден по значку: архив, таблица, документ, видео, аудио. Тип — с расширения
/// имени, когда серверному типу не доверяем (`application/octet-stream`).
FaIconData ticketFileIcon(String contentType, [String fileName = '']) {
  if (contentType == 'application/octet-stream' && fileName.contains('.')) contentType = ticketContentType(fileName);
  if (contentType.startsWith('video/')) return FontAwesomeIcons.solidFileVideo;
  if (contentType.startsWith('audio/')) return FontAwesomeIcons.solidFileAudio;
  return switch (contentType) {
    'application/zip' || 'application/vnd.rar' || 'application/x-7z-compressed' || 'application/gzip' => FontAwesomeIcons.solidFileZipper,
    'application/pdf' => FontAwesomeIcons.solidFilePdf,
    'application/msword' || 'application/vnd.openxmlformats-officedocument.wordprocessingml.document' => FontAwesomeIcons.solidFileWord,
    'application/vnd.ms-excel' || 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' => FontAwesomeIcons.solidFileExcel,
    'application/vnd.ms-powerpoint' ||
    'application/vnd.openxmlformats-officedocument.presentationml.presentation' => FontAwesomeIcons.solidFilePowerpoint,
    'text/plain' || 'text/csv' || 'application/json' || 'text/html' || 'application/xml' => FontAwesomeIcons.solidFileLines,
    _ when contentType.startsWith('image/') => FontAwesomeIcons.solidFileImage,
    _ => FontAwesomeIcons.solidFile,
  };
}

/// Фотография показывается миниатюрой (как медиа в чатах); SVG декодером не
/// открывается — строкой файла.
bool isTicketImage(Ticket_Attachment attachment) =>
    attachment.contentType.startsWith('image/') && attachment.contentType != 'image/svg+xml';

/// Подпись вложения без имени: «517 КБ · JPG» — размер открытым текстом и
/// расширение заглавными.
String ticketFileLabel(BuildContext context, Ticket_Attachment attachment) {
  final dot = attachment.fileName.lastIndexOf('.');
  final ext = dot > -1 && dot < attachment.fileName.length - 1 ? attachment.fileName.substring(dot + 1).toUpperCase() : '';
  final size = attachment.size > 0 ? ticketFileSizeText(context, attachment.size.toInt()) : '';
  return [size, ext].where((part) => part.isNotEmpty).join(' · ');
}

/// Тип устройства текстом («Телефон», «Планшет», «Компьютер»).
String ticketDeviceKindText(Translations t, String kind) => switch (kind) {
  'phone' => t.screenTickets.card.devicePhone,
  'tablet' => t.screenTickets.card.deviceTablet,
  'computer' => t.screenTickets.card.deviceComputer,
  _ => kind,
};

/// Значок по типу устройства: телефон, планшет, компьютер.
FaIconData ticketDeviceIcon(String kind) => switch (kind) {
  'computer' => FontAwesomeIcons.display,
  'tablet' => FontAwesomeIcons.tabletScreenButton,
  _ => FontAwesomeIcons.mobileScreen,
};

/// Платформа текстом: «iOS», «Android», «macOS», «Windows».
String ticketPlatformName(String platform) => switch (platform) {
  'ios' => 'iOS',
  'android' => 'Android',
  'macos' => 'macOS',
  'windows' => 'Windows',
  _ => platform,
};

/// «iOS 17.5» — платформа с версией (чего нет — пропускается).
String ticketDeviceOs(Ticket_Device device) =>
    [ticketPlatformName(device.platform), device.osVersion].where((part) => part.isNotEmpty).join(' ');

/// Подпись под чекбоксом журнала в форме: какие сведения об устройстве уйдут
/// с обращением автоматически (модель, ОС, версия и сборка приложения).
String ticketDeviceCaption(Translations t, Ticket_Device device) => t.screenTickets.create.deviceCaption(
  device: device.model.isNotEmpty ? device.model : ticketDeviceKindText(t, device.kind),
  os: ticketDeviceOs(device),
  version: device.appVersion,
  build: device.appBuildNumber,
);

/// Сведения об устройстве в карточке: «Телефон, iOS 17.5, Iperon 0.0.700 (700)»;
/// модель — отдельной строкой на экране.
String ticketDeviceValue(Translations t, Ticket_Device device) => t.screenTickets.card.deviceValue(
  kind: ticketDeviceKindText(t, device.kind),
  os: ticketDeviceOs(device),
  app: device.appBuildNumber.isEmpty || device.appBuildNumber == device.appVersion
      ? device.appVersion
      : '${device.appVersion} (${device.appBuildNumber})',
);

/// Байты — «12 КБ», «1,2 МБ» (как в «Данных и памяти»).
String ticketFileSizeText(BuildContext context, int bytes) => formatBytes(context, bytes);
