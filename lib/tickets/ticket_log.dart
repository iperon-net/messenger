import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:path/path.dart' as p;

/// Журнал приложения для обращения в поддержку: готовый к отправке `.txt.gz`.
class TicketLog {
  const TicketLog({required this.file, required this.size});

  /// Сжатый файл (временный; папка CDN — [ticketFilesFolder], как у вложений).
  final File file;

  /// Размер сжатого файла, байты — уходит в `Attachment.size`: сервер сверяет
  /// его с загруженным шифротекстом (`internal/services/tickets.go` attach),
  /// а gzip меньше исходного текста — несжатый размер туда не подходит.
  final int size;

  /// Имя вложения — имя файла.
  String get name => p.basename(file.path);
}

/// Имя файла журнала: `iperon_logs_<дата_время>.txt.gz` (локальное время).
String ticketLogFileName(DateTime now) {
  String two(int value) => value.toString().padLeft(2, '0');
  return 'iperon_logs_${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}.txt.gz';
}

/// Шапка журнала — те же сведения, что в `Ticket.Device` (по ним поддержка
/// сортирует обращения), время выгрузки и часовой пояс. Заканчивается пустой
/// строкой, чтобы журнал начинался с новой.
String ticketLogHeader(Ticket_Device device, DateTime now) {
  String field(String name, String value) => value.isEmpty ? '' : '$name: $value\n';
  final offset = now.timeZoneOffset;
  final sign = offset.isNegative ? '-' : '+';
  final hours = offset.inHours.abs().toString().padLeft(2, '0');
  final minutes = offset.inMinutes.abs().remainder(60).toString().padLeft(2, '0');

  final buffer = StringBuffer()
    ..write('=== Iperon app log ===\n')
    ..write('time: ${now.toIso8601String()} ($sign$hours:$minutes ${now.timeZoneName})\n')
    ..write(field('app', device.appBuildNumber.isEmpty ? device.appVersion : '${device.appVersion} (${device.appBuildNumber})'))
    ..write(field('platform', '${device.platform} ${device.osVersion}'.trim()))
    ..write(field('device', device.model))
    ..write(field('kind', device.isPhysicalDevice ? '${device.kind}, physical' : '${device.kind}, emulator'))
    ..write(field('locale', device.locale))
    ..write('\n');
  return buffer.toString();
}

/// Шапка и журнал одним gzip-файлом (открытый текст — UTF-8).
Uint8List packTicketLog(String header, String log) => Uint8List.fromList(gzip.encode(utf8.encode('$header$log')));

/// Собирает журнал обращения: журнал приложения ([Logger.logText] — файловый,
/// две смены по 5 МБ, переживает перезапуск; пустой — история talker за сессию,
/// до 5000 записей; иным лимит размера не нужен) с шапкой, в gzip по пути
/// [target]. Сжатие и запись — в isolate: 10 МБ текста не должны
/// подтормаживать интерфейс.
Future<TicketLog> buildTicketLog(Ticket_Device device, {required File target, DateTime? now}) async {
  final log = await getIt.get<Logger>().logText();
  final header = ticketLogHeader(device, now ?? DateTime.now());
  final path = target.path;

  await Isolate.run(() async {
    await File(path).writeAsBytes(packTicketLog(header, log), flush: true);
  });
  return TicketLog(file: target, size: await target.length());
}
