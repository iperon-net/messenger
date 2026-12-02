import 'dart:io';

import 'package:fixnum/fixnum.dart';
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:messenger/chats/chats_media.dart' show chatMediaContentType;
import 'package:messenger/components/toolbar_attachments/toolbar_attachments.dart';
import 'package:messenger/tickets/ticket_error.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:path/path.dart' as p;

/// Папка CDN для файлов обращений (вложения и журнал) — та, что сервер
/// принимает с `CdnKind.CDN_KIND_TICKET` и прикрепляет к обращению.
const ticketFilesFolder = 'tickets';

/// Лимиты вложений обращения — те же, что сервер проверяет в сервисе
/// (`internal/services/tickets.go`): до 5 файлов по 20 МБ, любых типов.
const ticketMaxAttachments = 5;
const ticketMaxAttachmentBytes = 20 * 1024 * 1024;

/// Лимиты текста обращения (символы, не байты) — как на сервере.
const ticketSubjectMaxRunes = 100;
const ticketDescriptionMaxRunes = 5000;
const ticketCommentMaxRunes = 2000;

/// Файл, выбранный для отправки, до загрузки в CDN.
class TicketFile {
  const TicketFile({required this.file, required this.name, required this.size, required this.contentType});

  /// Локальный файл (пикеры отдают копии во временном каталоге).
  final File file;

  /// Имя для карточки обращения — только имя, без пути.
  final String name;

  /// Размер открытого файла, байты — уходит в `Attachment.size`.
  final int size;

  final String contentType;

  /// Один и тот же выбранный файл — по пути (кубит хранит список в состоянии).
  @override
  bool operator ==(Object other) => other is TicketFile && other.file.path == file.path;

  @override
  int get hashCode => file.path.hashCode;

  /// Проверяет лимиты ([ticketMaxAttachments] — вместе с уже выбранными
  /// [alreadySelected], [ticketMaxAttachmentBytes]) и читает размер файла.
  static Future<({TicketFile? file, TicketError? error})> accept(XFile picked, {required int alreadySelected}) async {
    if (alreadySelected >= ticketMaxAttachments) return (file: null, error: TicketError.tooManyFiles);
    final file = File(picked.path);
    final size = await file.length();
    if (size > ticketMaxAttachmentBytes) return (file: null, error: TicketError.fileTooLarge);

    // У `XFile` из пикеров имя — всегда последний сегмент пути.
    final name = picked.name.isNotEmpty ? picked.name : p.basename(picked.path);
    return (file: TicketFile(file: file, name: ticketFileName(name), size: size, contentType: ticketContentType(name)), error: null);
  }
}

/// Имя файла вложения — только имя (без пути, в том числе с обратными
/// слэшами), как его нормализует сервер.
String ticketFileName(String name) => p.posix.basename(name.replaceAll('\\', '/'));

/// Описание загруженного файла для запроса: cdnID и ключ с солью из ответа
/// CDN (папка `tickets` не opaque — сервер принимает ключ и отдаёт его админке
/// для расшифровки), имя и размер открытого файла.
Ticket_Attachment ticketAttachment({required String fileName, required String contentType, required int size, required models.CDN cdn}) =>
    Ticket_Attachment(
      cdnID: cdn.cdnID,
      fileName: fileName,
      contentType: contentType,
      size: Int64(size),
      encryptionKey: cdn.encryptionKey,
      hkdfSalt: cdn.hkdfSalt,
    );

/// MIME-тип по расширению: у пикеров тип не спросить, а админка решает по нему,
/// показывать файл в карточке или отдавать скачиванием. Вложения — любых
/// типов, поэтому к медиа-таблице [chatMediaContentType] добавлены документы и
/// архивы; неизвестное — `application/octet-stream`.
String ticketContentType(String name) {
  final media = chatMediaContentType(name);
  if (media != 'application/octet-stream') return media;
  return switch (p.extension(name).toLowerCase()) {
    '.txt' || '.log' => 'text/plain',
    '.csv' => 'text/csv',
    '.html' || '.htm' => 'text/html',
    '.json' => 'application/json',
    '.xml' => 'application/xml',
    '.doc' => 'application/msword',
    '.docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    '.xls' => 'application/vnd.ms-excel',
    '.xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    '.ppt' => 'application/vnd.ms-powerpoint',
    '.pptx' => 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    '.zip' => 'application/zip',
    '.rar' => 'application/vnd.rar',
    '.7z' => 'application/x-7z-compressed',
    '.gz' || '.tgz' => 'application/gzip',
    '.wav' => 'audio/wav',
    '.ogg' || '.oga' => 'audio/ogg',
    '.opus' => 'audio/opus',
    '.flac' => 'audio/flac',
    '.avi' => 'video/x-msvideo',
    '.mkv' => 'video/x-matroska',
    '.webm' => 'video/webm',
    '.svg' => 'image/svg+xml',
    '.bmp' => 'image/bmp',
    '.tif' || '.tiff' => 'image/tiff',
    '.ics' => 'text/calendar',
    _ => 'application/octet-stream',
  };
}

/// Лист выбора вложений обращения — тот же, что в чатах: галерея (фото и видео
/// как есть, без сжатия) и системный выбор файлов любых типов, по несколько
/// сразу. На десктопе галереи нет — лист сам заменяется системным диалогом.
Future<List<XFile>> pickTicketAttachments(BuildContext context) async {
  final result = await showToolbarAttachments(
    context,
    tabs: const [ToolbarAttachmentTabKind.gallery, ToolbarAttachmentTabKind.file],
    media: ToolbarAttachmentMediaType.all,
    multiSelect: true,
  );
  return switch (result) {
    ToolbarAttachmentImageResult(:final file) => [file],
    ToolbarAttachmentMultiImageResult(:final files) => files,
    _ => const [],
  };
}

/// «Новый» и «В обработке» — по ним пользователь ещё пишет поддержке; «Закрыт»
/// и «Выполнено» окончательны.
extension TicketStatusOpen on Ticket_Status {
  bool get isOpen => this == Ticket_Status.STATUS_NEW || this == Ticket_Status.STATUS_IN_PROGRESS;
}
