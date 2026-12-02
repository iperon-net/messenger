import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/api.dart';
import 'package:messenger/cubit/settings/settings_cubit.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:messenger/protobuf/protos/v1.pb.dart' show MessageType;
import 'package:messenger/repositories/repositories.dart';
import 'package:sqlite_async/sqlite_async.dart';

import '../support/fake_api.dart';
import 'support.dart';

// Бейдж «Обратная связь» (план 15): непрочитанные из кэша, обновляются с
// таблицей обращений; список с сервера при открытии настроек — тихо.
void main() {
  late Directory dir;
  late SqliteDatabase db;
  late TicketRepositories repositories;
  late FakeApi api;
  late SettingsCubit cubit;

  final first = Uint8List.fromList(List.filled(12, 1));
  final second = Uint8List.fromList(List.filled(12, 2));

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('settings_tickets');
    db = SqliteDatabase(path: '${dir.path}/iperon.db');
    await Repositories.accountMigrations().migrate(db);
    repositories = TicketRepositories(db);
    api = FakeApi();

    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    getIt.registerSingleton<API>(api);
    getIt.registerSingleton<Repositories>(repositories);
    cubit = SettingsCubit();
  });

  tearDown(() async {
    await cubit.close();
    await api.dispose();
    await db.close();
    await dir.delete(recursive: true);
    await getIt.reset();
  });

  test('из кэша, затем после тихого списка с сервера и по изменению таблицы', () async {
    await repositories.tickets.upsertCard(card(first, supportActivityAt: at(2500)));
    api.enqueueUnaryResponse(
      MessageType.TICKETS,
      Tickets_Response(
        items: [
          item(first, supportActivityAt: at(2500)),
          item(second, updatedAt: 3000, supportActivityAt: at(3000)),
        ],
        total: 2,
      ).writeToBuffer(),
    );

    await cubit.initialization();
    expect(cubit.state.ticketsUnread, 1, reason: 'сначала кэш');

    await until(() => cubit.state.ticketsUnread == 2);
    expect(api.unaryCalls.single.type, MessageType.TICKETS);

    await repositories.tickets.markRead(TicketsRepository.idHex(first));
    await until(() => cubit.state.ticketsUnread == 1);
  });

  test('после reconnect — свежий список: бейдж догоняет ответы поддержки', () async {
    await cubit.initialization();
    expect(cubit.state.ticketsUnread, 0);

    api.enqueueUnaryResponse(
      MessageType.TICKETS,
      Tickets_Response(items: [item(first, updatedAt: 3000, supportActivityAt: at(3000))], total: 1).writeToBuffer(),
    );
    api.emitConnectionStatus(ApiConnectionStatus.connected);

    await until(() => cubit.state.ticketsUnread == 1);
    expect(api.unaryCalls.where((c) => c.type == MessageType.TICKETS), hasLength(2), reason: 'открытие настроек и reconnect');
  });

  test('без сети остаётся кэш', () async {
    await repositories.tickets.upsertCard(card(first, supportActivityAt: at(2500)));
    api.enqueueUnaryResult(
      MessageType.TICKETS,
      const APICallStatus(status: APIStatus.error, statusCode: 12, error: 'grpcError.internalServerError'),
    );

    await cubit.initialization();

    expect(cubit.state.ticketsUnread, 1);
  });
}
