import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart' as tickets;
import 'package:messenger/repositories/repositories.dart';
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart';
import 'package:sqlite_async/sqlite_async.dart';

// Кэш обращений в поддержку (план 15): строка списка не затирает карточку и
// переписку, комментарии сливаются по id, «прочитано» — локальное.
void main() {
  late Directory dir;
  late SqliteDatabase db;
  late TicketsRepository repository;

  final first = Uint8List.fromList(List.filled(12, 1));
  final second = Uint8List.fromList(List.filled(12, 2));
  String hex(List<int> bytes) => bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

  Timestamp at(int seconds) => Timestamp.fromDateTime(DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true));

  tickets.Ticket card(
    List<int> id, {
    String number = 'IPR-K7M2Q9',
    tickets.Ticket_Status status = tickets.Ticket_Status.STATUS_NEW,
    String subject = 'Не приходят уведомления',
    int updatedAt = 2000,
    Timestamp? supportActivityAt,
    int commentsCount = 0,
  }) => tickets.Ticket(
    id: id,
    number: number,
    status: status,
    category: tickets.Ticket_Category.CATEGORY_BUG,
    subject: subject,
    description: 'Описание обращения',
    device: tickets.Ticket_Device(kind: 'phone', platform: 'ios', model: 'iPhone 15 Pro', osVersion: '17.5', appVersion: '0.0.700'),
    createdAt: at(1000),
    updatedAt: at(updatedAt),
    userActivityAt: at(1000),
    supportActivityAt: supportActivityAt,
    commentsCount: commentsCount,
  );

  tickets.Tickets_Item item(
    List<int> id, {
    String subject = 'Не приходят уведомления',
    tickets.Ticket_Status status = tickets.Ticket_Status.STATUS_NEW,
    int updatedAt = 2000,
  }) => tickets.Tickets_Item(
    id: id,
    number: 'IPR-K7M2Q9',
    status: status,
    category: tickets.Ticket_Category.CATEGORY_BUG,
    subject: subject,
    createdAt: at(1000),
    updatedAt: at(updatedAt),
  );

  tickets.Ticket_Comment comment(List<int> id, String text, {bool byAdmin = false, int seconds = 1500}) =>
      tickets.Ticket_Comment(id: id, byAdmin: byAdmin, text: text, createdAt: at(seconds));

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('tickets');
    db = SqliteDatabase(path: '${dir.path}/iperon.db');
    await Repositories.accountMigrations().migrate(db);
    repository = TicketsRepository(logger: Logger(), db: db);
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  test('строка списка не затирает карточку, переписку и отметку «прочитано»', () async {
    final adminReply = comment(Uint8List.fromList(List.filled(12, 7)), 'Уже чиним', byAdmin: true, seconds: 2500);
    await repository.upsertCard(card(first, supportActivityAt: at(2500), commentsCount: 1), comments: [adminReply], replaceComments: true);
    await repository.markRead(hex(first));
    expect(await repository.unreadCount(), 0);

    // Обновление списка: тот же статус с сервера, но без описания и переписки.
    await repository.upsertItems([item(first, status: tickets.Ticket_Status.STATUS_IN_PROGRESS, updatedAt: 3000)]);

    final stored = await repository.ticket(hex(first));
    expect(stored, isNotNull);
    expect(stored!.description, 'Описание обращения');
    expect(stored.device.model, 'iPhone 15 Pro');
    expect((await repository.comments(hex(first))).single.text, 'Уже чиним');
    expect(await repository.unreadCount(), 0, reason: 'readAt не сбрасывается строкой списка');

    final listed = (await repository.list()).single;
    expect(hex(listed.id), hex(first));
    expect(listed.status, tickets.Ticket_Status.STATUS_IN_PROGRESS);
    expect(listed.updatedAt.seconds.toInt(), 3000);
  });

  test('по строке списка карточки нет — кубит перезапросит её', () async {
    await repository.upsertItems([item(first)]);
    expect(await repository.ticket(hex(first)), isNull);
    expect(await repository.list(), hasLength(1));
  });

  test('комментарии сливаются по id; полная переписка убирает лишние', () async {
    final one = Uint8List.fromList(List.filled(12, 1));
    final two = Uint8List.fromList(List.filled(12, 2));
    await repository.upsertCard(card(first), comments: [comment(one, 'Первый')]);
    await repository.upsertCard(card(first), comments: [comment(two, 'Второй', seconds: 1600)]);
    await repository.upsertCard(card(first), comments: [comment(one, 'Первый (обновлённые ссылки)')]);

    final merged = await repository.comments(hex(first));
    expect(merged.map((c) => c.text), ['Первый (обновлённые ссылки)', 'Второй']);

    // TICKET_GET: переписка целиком — второго комментария в ней нет.
    await repository.upsertCard(card(first), comments: [comment(one, 'Первый')], replaceComments: true);
    expect((await repository.comments(hex(first))).map((c) => c.text), ['Первый']);
  });

  test('непрочитанное: ответ поддержки после открытия карточки', () async {
    expect(await repository.unreadCount(), 0);
    await repository.upsertItems([item(first)]);
    expect(await repository.unreadCount(), 0, reason: 'ответов поддержки ещё не было');

    await repository.upsertCard(card(first, supportActivityAt: at(2500), commentsCount: 1));
    expect(await repository.unreadCount(), 1);

    await repository.markRead(hex(first));
    expect(await repository.unreadCount(), 0);

    await repository.upsertCard(card(first, updatedAt: 4000, supportActivityAt: at(4000), commentsCount: 2));
    expect(await repository.unreadCount(), 1, reason: 'новый ответ — снова непрочитанное');

    // Второе обращение не мешает первому.
    await repository.upsertItems([item(second, updatedAt: 5000)]);
    expect(await repository.unreadCount(), 1);
  });

  test('список — по последнему изменению, новые сверху', () async {
    await repository.upsertItems([item(first, updatedAt: 1000), item(second, updatedAt: 3000)]);
    await repository.upsertCard(card(first, updatedAt: 5000));

    expect((await repository.list()).map((i) => hex(i.id)), [hex(first), hex(second)]);
  });

  test('устаревший снимок не откатывает ни строку списка, ни карточку с перепиской', () async {
    // Ответ TICKET_GET начался до ответа поддержки, а пришёл — после его TICKET_UPDATE.
    final adminReply = comment(Uint8List.fromList(List.filled(12, 7)), 'Уже чиним', byAdmin: true, seconds: 2500);
    await repository.upsertCard(card(first, updatedAt: 3000, supportActivityAt: at(2500), commentsCount: 1), comments: [adminReply]);
    await repository.upsertCard(card(first, updatedAt: 2000), comments: [], replaceComments: true);
    await repository.upsertItems([item(first, subject: 'Старая тема', updatedAt: 1000)]);

    final stored = await repository.ticket(hex(first));
    expect(stored!.updatedAt.seconds.toInt(), 3000);
    expect((await repository.comments(hex(first))).single.text, 'Уже чиним', reason: 'ответ поддержки не отброшен');
    expect(await repository.unreadCount(), 1);
    expect((await repository.list()).single.subject, 'Не приходят уведомления');
  });
}
