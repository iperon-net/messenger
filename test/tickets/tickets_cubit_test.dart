import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' show StatusCode;
import 'package:messenger/api.dart';
import 'package:messenger/constants.dart';
import 'package:messenger/cubit/tickets/tickets_cubit.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:messenger/protobuf/protos/v1.pb.dart' show MessageType;
import 'package:messenger/repositories/repositories.dart';
import 'package:sqlite_async/sqlite_async.dart';

import '../support/fake_api.dart';
import 'support.dart';

// «Мои обращения» (план 15): список из кэша, свежий — с сервера; без сети кэш
// остаётся; изменения кэша (TICKET_UPDATE) попадают в список сами.
void main() {
  late Directory dir;
  late SqliteDatabase db;
  late TicketRepositories repositories;
  late FakeApi api;
  late TicketsCubit cubit;

  final first = Uint8List.fromList(List.filled(12, 1));
  final second = Uint8List.fromList(List.filled(12, 2));

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('tickets_cubit');
    db = SqliteDatabase(path: '${dir.path}/iperon.db');
    await Repositories.accountMigrations().migrate(db);
    repositories = TicketRepositories(db);
    api = FakeApi();

    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    getIt.registerSingleton<API>(api);
    getIt.registerSingleton<Repositories>(repositories);
    cubit = TicketsCubit();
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

  test('свежий список с сервера заменяет кэш', () async {
    await repositories.tickets.upsertItems([item(first, subject: 'Старая тема')]);
    api.enqueueUnaryResponse(
      MessageType.TICKETS,
      Tickets_Response(
        items: [
          item(first, subject: 'Новая тема'),
          item(second, subject: 'Второе', updatedAt: 3000),
        ],
        total: 2,
      ).writeToBuffer(),
    );

    await open();
    await until(() => cubit.state.items.length == 2);

    expect(cubit.state.status, Status.success);
    expect(cubit.state.items.map((i) => i.subject), ['Второе', 'Новая тема'], reason: 'по последнему изменению, новые сверху');
    expect(cubit.state.refreshing, isFalse);
    expect(cubit.state.failed, isFalse);
    expect(api.unaryCalls.single.type, MessageType.TICKETS);
  });

  test('нет сети: кэш остаётся на экране, failed; повтор обновляет', () async {
    await repositories.tickets.upsertItems([item(first, subject: 'Старая тема')]);
    api.enqueueUnaryResult(
      MessageType.TICKETS,
      const APICallStatus(status: APIStatus.error, statusCode: StatusCode.unavailable, error: 'grpcError.unableConnectServer'),
    );
    await open();

    expect(cubit.state.items.map((i) => i.subject), ['Старая тема']);
    expect(cubit.state.failed, isTrue);
    expect(cubit.state.refreshing, isFalse);

    api.enqueueUnaryResponse(MessageType.TICKETS, Tickets_Response(items: [item(first, subject: 'Свежая тема')], total: 1).writeToBuffer());
    await cubit.refresh();
    await until(() => cubit.state.items.single.subject == 'Свежая тема');

    expect(cubit.state.failed, isFalse);
    expect(cubit.state.items.map((i) => i.subject), ['Свежая тема']);
  });

  test('список — все страницы; после reconnect — свежий список без действия пользователя', () async {
    final third = Uint8List.fromList(List.filled(12, 3));
    api.enqueueUnaryResponse(
      MessageType.TICKETS,
      Tickets_Response(items: [item(first), item(second, updatedAt: 3000)], total: 3).writeToBuffer(),
    );
    api.enqueueUnaryResponse(MessageType.TICKETS, Tickets_Response(items: [item(third, updatedAt: 1000)], total: 3).writeToBuffer());

    await open();
    await until(() => cubit.state.items.length == 3);

    expect(cubit.state.items.map((i) => TicketsRepository.idHex(i.id)), [
      TicketsRepository.idHex(second),
      TicketsRepository.idHex(first),
      TicketsRepository.idHex(third),
    ]);
    expect(api.unaryCalls, hasLength(2));
    expect(Tickets_Request.fromBuffer(api.unaryCalls[1].payload).offset, 2, reason: 'вторая страница — с места, где кончилась первая');

    // Стрим снова открыт: ответы поддержки, пришедшие без сети, догоняются.
    api.emitConnectionStatus(ApiConnectionStatus.connected);
    await until(() => api.unaryCalls.length == 3);
    expect(api.unaryCalls.last.type, MessageType.TICKETS);
  });

  test('изменение в кэше (TICKET_UPDATE) попадает в список без запроса', () async {
    await open();
    expect(cubit.state.items, isEmpty);

    await repositories.tickets.upsertCard(card(first, status: Ticket_Status.STATUS_IN_PROGRESS, updatedAt: 5000));
    await until(() => cubit.state.items.isNotEmpty);
    expect(cubit.state.unread, isEmpty, reason: 'ответа поддержки не было');

    // Ответ поддержки — строка помечается непрочитанной, пока карточку не откроют.
    await repositories.tickets.upsertCard(
      card(first, status: Ticket_Status.STATUS_IN_PROGRESS, updatedAt: 6000, supportActivityAt: at(6000), commentsCount: 1),
    );
    await until(() => cubit.state.unread.isNotEmpty);
    expect(cubit.state.unread, {TicketsRepository.idHex(first)});

    expect(cubit.state.items.single.status, Ticket_Status.STATUS_IN_PROGRESS);
    expect(api.unaryCalls, hasLength(1), reason: 'только первый список');
  });
}
