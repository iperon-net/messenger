import 'dart:io';

import 'package:messenger/cdn.dart';
import 'package:messenger/di.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/protobuf.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'ticket_device.dart';
import 'ticket_files.dart';
import 'ticket_log.dart';

/// Что форма обращения берёт у приложения для отправки: сведения об
/// устройстве, журнал и загрузку файлов в CDN. Кубит зависит только от
/// интерфейса — тест подставляет подделку.
abstract class TicketUploadSource {
  Future<Ticket_Device> collectDevice({required String locale});

  /// Журнал приложения во временном файле ([TicketLog.file]).
  Future<TicketLog> buildLog(Ticket_Device device);

  /// Файл обращения в CDN: папка `tickets`, `CdnKind.CDN_KIND_TICKET`.
  Future<models.CDN> upload(File file, {required String contentType, void Function(int sentBytes, int totalBytes)? onProgress});
}

class AppTicketUploadSource implements TicketUploadSource {
  AppTicketUploadSource({CDNManager? cdn, Future<Directory> Function()? temporaryDirectory})
    : _cdn = cdn ?? getIt.get<CDNManager>(),
      _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  final CDNManager _cdn;
  final Future<Directory> Function() _temporaryDirectory;

  @override
  Future<Ticket_Device> collectDevice({required String locale}) => collectTicketDevice(locale: locale);

  @override
  Future<TicketLog> buildLog(Ticket_Device device) async {
    final dir = await _temporaryDirectory();
    return buildTicketLog(device, target: File(p.join(dir.path, ticketLogFileName(DateTime.now()))));
  }

  @override
  Future<models.CDN> upload(File file, {required String contentType, void Function(int sentBytes, int totalBytes)? onProgress}) {
    return _cdn.uploadFile(
      file: file,
      folder: ticketFilesFolder,
      contentType: contentType,
      kind: CdnKind.CDN_KIND_TICKET,
      onProgress: onProgress,
    );
  }
}
