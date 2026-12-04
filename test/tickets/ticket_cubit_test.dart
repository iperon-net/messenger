import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' show StatusCode;
import 'package:messenger/api.dart';
import 'package:messenger/constants.dart';
import 'package:messenger/cubit/tickets/ticket_cubit.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:messenger/protobuf/protos/v1.pb.dart' show MessageType;
import 'package:messenger/repositories/repositories.dart';
import 'package:messenger/tickets/ticket_error.dart';
import 'package:sqlite_async/sqlite_async.dart';

import '../support/fake_api.dart';
import 'support.dart';

// Карточка обращения (план 15): кэш → свежая карточка; комментарий — с
// вложениями в CDN; без сети ничего не отправляется; закрытое не принимает
// комментарий; открытие снимает непрочитанное.
void main() {
  late Directory dir;
  late SqliteDatabase db;
  late TicketRepositories repositories;
  late FakeApi api;
  late FakeUtils utils;
  late FakeUploadSource uploads;
  late TicketCubit cubit;

  final first = Uint8List.fromList(List.filled(12, 1));
  final one = Uint8List.fromList(List.filled(12, 0xa1));
  final two = Uint8List.fromList(List.filled(12, 0xa2));
  final three = Uint8List.fromList(List.filled(12, 0xa3));
  String hex(List<int> bytes) => TicketsRepository.idHex(bytes);

  APICallStatus refusal(String error, {int code = StatusCode.failedPrecondition}) =>
      APICallStatus(status: APIStatus.error, statusCode: code, error: error);

  TicketCubit create({TicketFileLoader? loadFile}) => TicketCubit(
    id: hex(first),
    api: api,
    repositories: repositories,
    logger: getIt.get<Logger>(),
    utils: utils,
    uploads: uploads,
    loadFile: loadFile,
  );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('ticket_cubit');
    db = SqliteDatabase(path: '${dir.path}/iperon.db');
    await Repositories.accountMigrations().migrate(db);
    repositories = TicketRepositories(db);
    api = FakeApi();
    utils = FakeUtils();
    uploads = FakeUploadSource(tempDir: dir);

    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    cubit = create();
  });

  tearDown(() async {
    await cubit.close();
    await api.dispose();
    await db.close();
    await dir.delete(recursive: true);
    await getIt.reset();
  });

  Future<void> open() async {
    await cubit.initialization();
  }

  test('кэш → свежая карточка: переписка заменяется целиком, непрочитанное снимается', () async {
    await repositories.tickets.upsertCard(
      card(first, supportActivityAt: at(2500), commentsCount: 2),
      comments: [comment(one, 'Первый'), comment(two, 'Второй')],
    );
    expect(await repositories.tickets.unreadCount(), 1);
    api.enqueueUnaryResponse(
      MessageType.TICKET_GET,
      TicketGet_Response(
        ticket: card(first, commentsCount: 1, supportActivityAt: at(2500)),
        comments: [comment(one, 'Первый (обновлён)')],
      ).writeToBuffer(),
    );

    await open();

    expect(cubit.state.status, Status.success);
    expect(cubit.state.ticket!.description, 'Описание обращения');
    expect(cubit.state.comments.map((c) => c.text), ['Первый (обновлён)']);
    expect(cubit.state.refreshing, isFalse);
    expect(cubit.state.failed, isFalse);
    expect(await repositories.tickets.unreadCount(), 0, reason: 'открытая карточка прочитана');
    final request = TicketGet_Request.fromBuffer(api.unaryCalls.single.payload);
    expect(request.id, first);
  });

  test('карточки нет в кэше и нет сети: failed и повтор; ответ поддержки обновляет открытую карточку', () async {
    api.enqueueUnaryResult(MessageType.TICKET_GET, refusal('grpcError.unableConnectServer', code: StatusCode.deadlineExceeded));
    await open();
    expect(cubit.state.ticket, isNull);
    expect(cubit.state.failed, isTrue);

    api.enqueueUnaryResponse(MessageType.TICKET_GET, TicketGet_Response(ticket: card(first), comments: const []).writeToBuffer());
    await cubit.refresh();
    expect(cubit.state.ticket, isNotNull);
    expect(cubit.state.failed, isFalse);

    // TICKET_UPDATE (API._handleMessage) записал ответ поддержки в кэш.
    await repositories.tickets.upsertCard(
      card(first, status: Ticket_Status.STATUS_IN_PROGRESS, updatedAt: 3000, commentsCount: 1),
      comments: [comment(two, 'Уже чиним', byAdmin: true, seconds: 3000)],
    );
    await until(() => cubit.state.comments.length == 1);
    expect(cubit.state.ticket!.status, Ticket_Status.STATUS_IN_PROGRESS);
    expect(cubit.state.comments.single.byAdmin, isTrue);
    expect(await repositories.tickets.unreadCount(), 0, reason: 'открытая карточка читается сама');
  });

  test('без сети комментарий не отправляется: offline, без запроса и загрузок', () async {
    await repositories.tickets.upsertCard(card(first));
    await open();
    utils.online = false;
    final file = localTicketFile(File('${dir.path}/shot.png')..writeAsBytesSync(List.filled(10, 1)));

    await cubit.sendComment('Привет', files: [file]);

    expect(cubit.state.error, TicketError.offline);
    expect(cubit.state.errorNotice, 1);
    expect(cubit.state.sending, isFalse);
    expect(uploads.uploaded, isEmpty);
    expect(api.unaryCalls.where((c) => c.type == MessageType.TICKET_COMMENT_ADD), isEmpty);
    expect(await repositories.tickets.comments(hex(first)), isEmpty);
  });

  test('комментарий: вложения в CDN, затем запрос; карточка и комментарий в кэше', () async {
    await repositories.tickets.upsertCard(card(first));
    await open();
    final file = localTicketFile(File('${dir.path}/shot.png')..writeAsBytesSync(List.filled(10, 1)));
    api.enqueueUnaryResponse(
      MessageType.TICKET_COMMENT_ADD,
      TicketCommentAdd_Response(
        ticket: card(first, updatedAt: 3000, commentsCount: 1),
        comment: comment(three, 'Привет', seconds: 3000),
      ).writeToBuffer(),
    );

    await cubit.sendComment('  Привет  ', files: [file]);

    expect(uploads.uploaded.single.contentType, 'image/png');
    expect(cubit.state.error, isNull);
    expect(cubit.state.sending, isFalse);
    expect(cubit.state.progress, 1);
    final call = api.unaryCalls.last;
    expect(call.type, MessageType.TICKET_COMMENT_ADD);
    final request = TicketCommentAdd_Request.fromBuffer(call.payload);
    expect(request.id, first);
    expect(request.text, 'Привет', reason: 'без пробелов по краям');
    expect(request.attachments.single.fileName, 'shot.png');
    expect(request.attachments.single.cdnID, fakeCDN(1).cdnID);
    expect(request.attachments.single.encryptionKey, fakeCDN(1).encryptionKey);
    expect(request.attachments.single.hkdfSalt, fakeCDN(1).hkdfSalt);
    expect(request.attachments.single.size.toInt(), 10);
    expect((await repositories.tickets.comments(hex(first))).map((c) => c.text), ['Привет']);
  });

  test('комментарий только с вложением, без текста — уходит с пустым текстом', () async {
    await repositories.tickets.upsertCard(card(first));
    await open();
    final file = localTicketFile(File('${dir.path}/shot.png')..writeAsBytesSync(List.filled(10, 1)));
    api.enqueueUnaryResponse(
      MessageType.TICKET_COMMENT_ADD,
      TicketCommentAdd_Response(
        ticket: card(first, updatedAt: 3000, commentsCount: 1),
        comment: comment(three, '', seconds: 3000, attachments: [attachment(three, 'shot.png', 'image/png', 10)]),
      ).writeToBuffer(),
    );

    await cubit.sendComment('   ', files: [file]);

    // Стенд 2026-12-04: сервер отклонял такой комментарий («проверьте тему,
    // описание и вложения») — с сервера v. после фикса приходит карточка.
    expect(cubit.state.error, isNull);
    final request = TicketCommentAdd_Request.fromBuffer(api.unaryCalls.last.payload);
    expect(request.text, isEmpty);
    expect(request.attachments.single.fileName, 'shot.png');
    expect((await repositories.tickets.comments(hex(first))).single.text, isEmpty);
  });

  test('файл вложения — из загрузчика; без описания CDN открыть нечем', () async {
    final shot = File('${dir.path}/shot.png')..writeAsBytesSync(List.filled(10, 1));
    await cubit.close();
    final loaded = <List<int>>[];
    cubit = create(
      loadFile: (file) async {
        loaded.add(file.cdnID);
        return shot;
      },
    );

    await expectLater(cubit.file(Ticket_Attachment(cdnID: one, fileName: 'shot.png')), throwsStateError);
    expect(await cubit.file(attachment(one, 'shot.png', 'image/png', 10)), shot);
    expect(loaded, [one]);
  });

  test('файл не загрузился: upload, запроса нет', () async {
    await repositories.tickets.upsertCard(card(first));
    await open();
    uploads.failUploads = true;
    final file = localTicketFile(File('${dir.path}/shot.png')..writeAsBytesSync(List.filled(10, 1)));

    await cubit.sendComment('Привет', files: [file]);

    expect(cubit.state.error, TicketError.upload);
    expect(cubit.state.sending, isFalse);
    expect(api.unaryCalls.where((c) => c.type == MessageType.TICKET_COMMENT_ADD), isEmpty);
  });

  test('обращение закрыли в админке: ticket.closed, карточка перечитывается', () async {
    await repositories.tickets.upsertCard(card(first));
    await open();
    api.enqueueUnaryResult(MessageType.TICKET_COMMENT_ADD, refusal('ticket.closed'));
    api.enqueueUnaryResponse(
      MessageType.TICKET_GET,
      TicketGet_Response(ticket: card(first, status: Ticket_Status.STATUS_DONE)).writeToBuffer(),
    );

    await cubit.sendComment('Привет');
    await until(() => cubit.state.ticket!.status == Ticket_Status.STATUS_DONE);

    expect(cubit.state.error, TicketError.closed);
    expect(cubit.state.sending, isFalse);
    expect(api.unaryCalls.map((c) => c.type), [MessageType.TICKET_GET, MessageType.TICKET_COMMENT_ADD, MessageType.TICKET_GET]);
  });

  test('флуд: через сколько повторять', () async {
    await repositories.tickets.upsertCard(card(first));
    await open();
    api.enqueueUnaryResult(MessageType.TICKET_COMMENT_ADD, refusal('floodWait:30', code: StatusCode.resourceExhausted));

    await cubit.sendComment('Привет');

    expect(cubit.state.error, TicketError.flood);
    expect(cubit.state.floodSeconds, 30);
    expect(cubit.state.sending, isFalse);
  });

  test('закрыть обращение; закрытое повторно не закрывается', () async {
    await repositories.tickets.upsertCard(card(first));
    await open();
    api.enqueueUnaryResponse(
      MessageType.TICKET_CLOSE,
      TicketClose_Response(ticket: card(first, status: Ticket_Status.STATUS_CLOSED, updatedAt: 4000)).writeToBuffer(),
    );

    await cubit.closeTicket();

    expect(cubit.state.closing, isFalse);
    expect(cubit.state.error, isNull);
    expect(cubit.state.ticket!.status, Ticket_Status.STATUS_CLOSED);
    final request = TicketClose_Request.fromBuffer(api.unaryCalls.last.payload);
    expect(request.id, first);

    final calls = api.unaryCalls.length;
    await cubit.closeTicket();
    expect(api.unaryCalls.length, calls, reason: '«Закрыт» окончателен');
  });

  test('без сети обращение не закрывается', () async {
    await repositories.tickets.upsertCard(card(first));
    await open();
    utils.online = false;

    await cubit.closeTicket();

    expect(cubit.state.error, TicketError.offline);
    expect(cubit.state.ticket!.status, Ticket_Status.STATUS_NEW);
    expect(api.unaryCalls.where((c) => c.type == MessageType.TICKET_CLOSE), isEmpty);
  });
}
