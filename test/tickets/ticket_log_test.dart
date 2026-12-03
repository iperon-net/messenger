import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:messenger/tickets/ticket_error.dart';
import 'package:messenger/tickets/ticket_files.dart';
import 'package:messenger/tickets/ticket_log.dart';

// Журнал и вложения обращения (план 15): шапка журнала — первой строкой, со
// сведениями устройства; файл — gzip открытого текста; вложения — лимиты и
// тип по расширению.
void main() {
  final device = Ticket_Device(
    kind: 'phone',
    platform: 'ios',
    model: 'iPhone 15 Pro',
    osVersion: '17.5',
    appVersion: '1.2.3',
    appBuildNumber: '456',
    locale: 'ru',
    isPhysicalDevice: true,
  );
  final now = DateTime(2026, 12, 2, 14, 30, 5);

  group('шапка журнала', () {
    test('первой строкой, со сведениями устройства, заканчивается пустой строкой', () {
      final header = ticketLogHeader(device, now);
      expect(header, startsWith('=== Iperon app log ===\n'));
      expect(header, contains('app: 1.2.3 (456)\n'));
      expect(header, contains('platform: ios 17.5\n'));
      expect(header, contains('device: iPhone 15 Pro\n'));
      expect(header, contains('kind: phone, physical\n'));
      expect(header, contains('locale: ru\n'));
      expect(header, contains('time: 2026-12-02T14:30:05'), reason: 'локальное время');
      expect(header, endsWith('locale: ru\n\n'), reason: 'журнал начинается с новой строки');
    });

    test('пустые поля в шапку не попадают; эмулятор и сборка без номера — своими подписями', () {
      final header = ticketLogHeader(Ticket_Device(kind: 'computer', isPhysicalDevice: false), now);
      expect(header, isNot(contains('app:')));
      expect(header, isNot(contains('platform:')));
      expect(header, isNot(contains('device:')));
      expect(header, contains('kind: computer, emulator\n'));

      expect(ticketLogHeader(Ticket_Device(appVersion: '0.0.700'), now), contains('app: 0.0.700\n'));
    });

    test('имя файла — с датой и временем выгрузки', () {
      expect(ticketLogFileName(now), 'iperon_logs_20261202_143005.txt.gz');
    });
  });

  group('gzip', () {
    test('roundtrip: шапка + журнал одним текстом', () {
      final packed = packTicketLog('шапка\n', 'строка 1\nстрока 2\n');
      expect(utf8.decode(gzip.decode(packed)), 'шапка\nстрока 1\nстрока 2\n');
    });

    test('buildTicketLog пишет файл с шапкой и журналом приложения', () async {
      getIt.registerSingleton<Logger>(Logger()..info('тестовая строка журнала'));
      final dir = await Directory.systemTemp.createTemp('ticket_log');
      final target = File('${dir.path}/${ticketLogFileName(now)}');

      final log = await buildTicketLog(device, target: target, now: now);

      final text = utf8.decode(gzip.decode(await target.readAsBytes()));
      expect(text, startsWith('${ticketLogHeader(device, now)}[info]'), reason: 'шапка, пустая строка, затем журнал');
      expect(text, contains('тестовая строка журнала'));
      expect(log.file.path, target.path);
      // Размер — сжатого файла (уходит в Attachment.size и сверяется на
      // сервере с шифротекстом), не открытого текста.
      expect(log.size, await target.length());
      expect(log.size, lessThan(utf8.encode(text).length));

      await getIt.unregister<Logger>();
      await dir.delete(recursive: true);
    });
  });

  group('вложения', () {
    late Directory dir;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('ticket_files');
    });

    tearDown(() async {
      await dir.delete(recursive: true);
    });

    test('тип по расширению: медиа из общей таблицы, документы и архивы — свои, неизвестное — octet-stream', () {
      expect(ticketContentType('photo.JPG'), 'image/jpeg');
      expect(ticketContentType('clip.mov'), 'video/quicktime');
      expect(ticketContentType('report.pdf'), 'application/pdf');
      expect(ticketContentType('ошибка.txt'), 'text/plain');
      expect(ticketContentType('logs.gz'), 'application/gzip');
      expect(ticketContentType('archive.zip'), 'application/zip');
      expect(ticketContentType('screen.bmp'), 'image/bmp');
      expect(ticketContentType('unknown.xyz'), 'application/octet-stream');
      expect(ticketContentType('noext'), 'application/octet-stream');
    });

    test('имя — только имя файла, без пути', () {
      expect(ticketFileName('/var/mobile/Containers/screenshot.png'), 'screenshot.png');
      expect(ticketFileName(r'C:\Users\kostya\bug.png'), 'bug.png');
    });

    test('accept: размер, тип, имя', () async {
      final file = File('${dir.path}/screenshot.png')..writeAsBytesSync(List.filled(1024, 1));
      final accepted = await TicketFile.accept(XFile(file.path), alreadySelected: 2);
      expect(accepted.error, isNull);
      expect(accepted.file!.size, 1024);
      expect(accepted.file!.contentType, 'image/png');
      expect(accepted.file!.name, 'screenshot.png');
    });

    test('лимиты: шестой файл и файл больше 20 МБ не принимаются', () async {
      final file = File('${dir.path}/big.bin');
      await file.writeAsBytes(List.filled(ticketMaxAttachmentBytes + 1, 0));

      final tooMany = await TicketFile.accept(XFile(file.path), alreadySelected: ticketMaxAttachments);
      expect(tooMany.file, isNull);
      expect(tooMany.error, TicketError.tooManyFiles);

      final tooLarge = await TicketFile.accept(XFile(file.path), alreadySelected: 0);
      expect(tooLarge.file, isNull);
      expect(tooLarge.error, TicketError.fileTooLarge);

      final limit = File('${dir.path}/limit.bin');
      await limit.writeAsBytes(List.filled(ticketMaxAttachmentBytes, 0));
      expect((await TicketFile.accept(XFile(limit.path), alreadySelected: ticketMaxAttachments - 1)).error, isNull);
    });
  });
}
