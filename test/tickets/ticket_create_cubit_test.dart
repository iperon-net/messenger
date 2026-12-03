import 'dart:io';
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' show StatusCode;
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:messenger/api.dart';
import 'package:messenger/cubit/tickets/ticket_create_cubit.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:messenger/protobuf/protos/v1.pb.dart' show MessageType;
import 'package:messenger/repositories/repositories.dart';
import 'package:messenger/tickets/ticket_error.dart';
import 'package:messenger/tickets/ticket_files.dart' show ticketMaxAttachmentBytes;
import 'package:sqlite_async/sqlite_async.dart';

import '../support/fake_api.dart';
import 'support.dart';

// Заведение обращения (план 15): проверка формы, лимиты вложений, без сети
// обращение не заводится и форма не сбрасывается; отправка — вложения и журнал
// в CDN, затем TICKET_CREATE с randomID; отказ оставляет форму на месте.
void main() {
  late Directory dir;
  late SqliteDatabase db;
  late TicketRepositories repositories;
  late FakeApi api;
  late FakeUtils utils;
  late FakeUploadSource uploads;
  late TicketCreateCubit cubit;

  final second = Uint8List.fromList(List.filled(12, 2));
  String hex(List<int> bytes) => TicketsRepository.idHex(bytes);

  APICallStatus refusal(String error, {int code = StatusCode.failedPrecondition}) =>
      APICallStatus(status: APIStatus.error, statusCode: code, error: error);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('ticket_create_cubit');
    db = SqliteDatabase(path: '${dir.path}/iperon.db');
    await Repositories.accountMigrations().migrate(db);
    repositories = TicketRepositories(db);
    api = FakeApi();
    utils = FakeUtils();
    uploads = FakeUploadSource(tempDir: dir);

    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    cubit = TicketCreateCubit(api: api, repositories: repositories, logger: getIt.get<Logger>(), utils: utils, uploads: uploads);
    await cubit.initialization(locale: 'ru');
  });

  tearDown(() async {
    await cubit.close();
    await api.dispose();
    await db.close();
    await dir.delete(recursive: true);
    await getIt.reset();
  });

  List<XFile> files(int count) {
    final result = <XFile>[];
    for (var i = 0; i < count; i++) {
      final file = File('${dir.path}/file$i.png')..writeAsBytesSync(List.filled(16, i));
      result.add(XFile(file.path));
    }
    return result;
  }

  test('сведения об устройстве собираются один раз — с языком приложения', () async {
    expect(cubit.state.device!.model, 'iPhone 15 Pro');
    expect(cubit.state.device!.locale, 'ru');
    expect(cubit.state.attachLog, isTrue, reason: 'журнал прикрепляется по умолчанию');
    expect(cubit.state.category, Ticket_Category.CATEGORY_BUG);
  });

  test('проверка формы: тема и описание — без запроса', () async {
    await cubit.submit(subject: '  ', description: 'Описание');
    expect(cubit.state.error, TicketError.subject);
    await cubit.submit(subject: 'т' * 101, description: 'Описание');
    expect(cubit.state.error, TicketError.subject);

    await cubit.submit(subject: 'Тема', description: ' \n ');
    expect(cubit.state.error, TicketError.description);
    await cubit.submit(subject: 'Тема', description: 'о' * 5001);
    expect(cubit.state.error, TicketError.description);

    expect(cubit.state.errorNotice, 4);
    expect(cubit.state.sending, isFalse);
    expect(uploads.uploaded, isEmpty);
    expect(api.unaryCalls, isEmpty);
  });

  test('вложения: до 5 файлов, шестой не принимается; удаление освобождает место', () async {
    final picked = files(6);
    await cubit.addFiles(picked.sublist(0, 3));
    await cubit.addFiles(picked.sublist(3, 5));
    expect(cubit.state.files.map((f) => f.name), ['file0.png', 'file1.png', 'file2.png', 'file3.png', 'file4.png']);
    expect(cubit.state.error, isNull);

    await cubit.addFiles([picked[5]]);
    expect(cubit.state.error, TicketError.tooManyFiles);
    expect(cubit.state.files, hasLength(5));

    cubit.removeFile(cubit.state.files.first);
    await cubit.addFiles([picked[5]]);
    expect(cubit.state.files.map((f) => f.name), ['file1.png', 'file2.png', 'file3.png', 'file4.png', 'file5.png']);
  });

  test('файл больше 20 МБ не принимается', () async {
    final big = File('${dir.path}/big.bin')..writeAsBytesSync(List.filled(ticketMaxAttachmentBytes + 1, 0));
    await cubit.addFiles([XFile(big.path)]);
    expect(cubit.state.error, TicketError.fileTooLarge);
    expect(cubit.state.files, isEmpty);
  });

  test('без сети обращение не заводится: форма не сбрасывается', () async {
    await cubit.addFiles(files(1));
    utils.online = false;

    await cubit.submit(subject: 'Тема', description: 'Описание');

    expect(cubit.state.error, TicketError.offline);
    expect(cubit.state.sending, isFalse);
    expect(cubit.state.createdID, isNull);
    expect(uploads.uploaded, isEmpty, reason: 'ничего не грузится');
    expect(uploads.logs, isEmpty);
    expect(api.unaryCalls, isEmpty, reason: 'запроса нет');
    expect(cubit.state.files, hasLength(1), reason: 'вложения остаются');
    expect(await repositories.tickets.list(), isEmpty);
  });

  test('успех: вложения и журнал в CDN, запрос с устройством и randomID, карточка в кэше', () async {
    final pdf = File('${dir.path}/report.pdf')..writeAsBytesSync(List.filled(100, 7));
    await cubit.addFiles([files(1).single, XFile(pdf.path)]);
    cubit.setCategory(Ticket_Category.CATEGORY_FEATURE);
    api.enqueueUnaryResponse(
      MessageType.TICKET_CREATE,
      TicketCreate_Response(ticket: card(second, subject: 'Тёмная тема')).writeToBuffer(),
    );

    await cubit.submit(subject: ' Не приходят пуши ', description: ' Описание ');

    expect(cubit.state.error, isNull);
    expect(cubit.state.sending, isFalse);
    expect(cubit.state.progress, 1);
    expect(uploads.uploaded.map((u) => u.contentType), [
      'image/png',
      'application/pdf',
      'application/gzip',
    ], reason: 'вложения, затем журнал');
    expect(uploads.logs.single.existsSync(), isFalse, reason: 'временный файл журнала удалён');

    final call = api.unaryCalls.single;
    expect(call.type, MessageType.TICKET_CREATE);
    final request = TicketCreate_Request.fromBuffer(call.payload);
    expect(request.category, Ticket_Category.CATEGORY_FEATURE);
    expect(request.subject, 'Не приходят пуши');
    expect(request.description, 'Описание');
    expect(request.device.model, 'iPhone 15 Pro');
    expect(request.device.locale, 'ru');
    expect(request.attachments.map((a) => a.fileName), ['file0.png', 'report.pdf']);
    expect(request.attachments.map((a) => a.cdnID), [fakeCDN(1).cdnID, fakeCDN(2).cdnID]);
    expect(request.attachments.map((a) => a.encryptionKey), [fakeCDN(1).encryptionKey, fakeCDN(2).encryptionKey]);
    expect(request.attachments.map((a) => a.hkdfSalt), [fakeCDN(1).hkdfSalt, fakeCDN(2).hkdfSalt]);
    expect(request.attachments.map((a) => a.size.toInt()), [16, 100]);
    expect(request.log.fileName, 'iperon_logs_20261202_143000.txt.gz');
    expect(request.log.contentType, 'application/gzip');
    // Размер файла журнала в фейке («журнал», 12 байт UTF-8) — временный файл
    // к этому моменту уже удалён.
    expect(request.log.size.toInt(), 12, reason: 'размер файла журнала, не открытого текста');
    expect(request.log.cdnID, fakeCDN(3).cdnID);
    expect(request.randomID, isNot(Int64.ZERO));

    expect(cubit.state.createdID, hex(second));
    expect((await repositories.tickets.ticket(hex(second)))!.subject, 'Тёмная тема');
    expect((await repositories.tickets.list()).single.number, 'IPR-K7M2Q9');
  });

  test('без журнала: только вложения', () async {
    await cubit.addFiles(files(1));
    cubit.setAttachLog(false);
    api.enqueueUnaryResponse(MessageType.TICKET_CREATE, TicketCreate_Response(ticket: card(second)).writeToBuffer());

    await cubit.submit(subject: 'Тема', description: 'Описание');

    expect(uploads.uploaded.map((u) => u.contentType), ['image/png']);
    expect(uploads.logs, isEmpty);
    final request = TicketCreate_Request.fromBuffer(api.unaryCalls.single.payload);
    expect(request.hasLog(), isFalse);
  });

  test('лимит открытых обращений и флуд: форма остаётся', () async {
    await cubit.addFiles(files(1));
    api.enqueueUnaryResult(MessageType.TICKET_CREATE, refusal('ticket.limit'));
    await cubit.submit(subject: 'Тема', description: 'Описание');
    expect(cubit.state.error, TicketError.limit);
    expect(cubit.state.sending, isFalse);
    expect(cubit.state.files, hasLength(1));
    expect(cubit.state.createdID, isNull);

    api.enqueueUnaryResult(MessageType.TICKET_CREATE, refusal('floodWait:60', code: StatusCode.resourceExhausted));
    await cubit.submit(subject: 'Тема', description: 'Описание');
    expect(cubit.state.error, TicketError.flood);
    expect(cubit.state.floodSeconds, 60);
    expect(cubit.state.errorNotice, 2);
    expect(await repositories.tickets.list(), isEmpty);
  });

  test('сервер не принял файлы (ticket.attachment): отдельный отказ, не unknown', () async {
    api.enqueueUnaryResult(MessageType.TICKET_CREATE, refusal('ticket.attachment', code: StatusCode.permissionDenied));
    await cubit.submit(subject: 'Тема', description: 'Описание');
    expect(cubit.state.error, TicketError.attachment);
    expect(cubit.state.sending, isFalse);
    expect(cubit.state.createdID, isNull);
    expect(await repositories.tickets.list(), isEmpty);
  });

  test('файл не загрузился: upload, запроса нет', () async {
    await cubit.addFiles(files(1));
    uploads.failUploads = true;

    await cubit.submit(subject: 'Тема', description: 'Описание');

    expect(cubit.state.error, TicketError.upload);
    expect(cubit.state.sending, isFalse);
    expect(api.unaryCalls, isEmpty);
  });

  test('сведения об устройстве не собрались: форма работает, отказ — сообщением, а не исключением', () async {
    uploads.failDevice = true;
    final fresh = TicketCreateCubit(api: api, repositories: repositories, logger: getIt.get<Logger>(), utils: utils, uploads: uploads);
    addTearDown(fresh.close);

    await fresh.initialization(locale: 'ru');
    expect(fresh.state.device, isNull, reason: 'подпись скрыта, форма не упала');

    await fresh.submit(subject: 'Тема', description: 'Описание');

    expect(fresh.state.error, TicketError.unknown);
    expect(fresh.state.sending, isFalse);
    expect(api.unaryCalls, isEmpty);
  });

  test('выбранный файл не читается — отказ, а не исключение', () async {
    final file = files(1).single;
    File(file.path).deleteSync();

    await cubit.addFiles([file]);

    expect(cubit.state.error, TicketError.unknown);
    expect(cubit.state.files, isEmpty);
  });

  test('повтор отправки: те же загруженные файлы и тот же randomID', () async {
    await cubit.addFiles(files(2));
    // Рваная сеть: файлы ушли, ответ на запрос не дошёл.
    api.enqueueUnaryResult(MessageType.TICKET_CREATE, refusal('grpcError.unableConnectServer', code: StatusCode.deadlineExceeded));
    await cubit.submit(subject: 'Тема', description: 'Описание');
    expect(cubit.state.error, TicketError.offline);
    final uploadsBefore = uploads.uploaded.length;
    expect(uploadsBefore, 3);
    final first = TicketCreate_Request.fromBuffer(api.unaryCalls.single.payload).randomID;

    api.enqueueUnaryResponse(MessageType.TICKET_CREATE, TicketCreate_Response(ticket: card(second)).writeToBuffer());
    await cubit.submit(subject: 'Тема', description: 'Описание');

    expect(cubit.state.error, isNull);
    expect(uploads.uploaded.length, uploadsBefore, reason: 'повтор не грузит заново');
    final secondRequest = TicketCreate_Request.fromBuffer(api.unaryCalls.last.payload);
    expect(secondRequest.randomID, first, reason: 'сервер вернёт уже созданное обращение');
    expect(secondRequest.attachments.map((a) => a.cdnID), [fakeCDN(1).cdnID, fakeCDN(2).cdnID]);
    expect(secondRequest.log.cdnID, fakeCDN(3).cdnID);
    expect(cubit.state.createdID, hex(second));
  });
}
