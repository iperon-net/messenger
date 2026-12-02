part of 'repositories.dart';

/// Обращения в поддержку («Обратная связь», план 15; миграция 56).
///
/// Модель — сам прото ([tickets.Ticket]): колонки списка (номер, статус, тема,
/// даты) лежат открытыми полями — по ним строится список и считается бейдж
/// непрочитанных; полная карточка — сериализованным BLOB (`ticket`, NULL, пока
/// не получена с сервера); переписка — по строке на комментарий
/// (`ticketComments`). Строка списка обновляет только колонки списка и не
/// трогает карточку с перепиской; карточка — и то, и другое. «Прочитано»
/// ([TicketsRepository.markRead]) — локально, на сервер не уходит:
/// непрочитанный ответ поддержки ⇔ `supportActivityAt > readAt`.
class TicketsRepository {
  final Logger logger;
  final SqliteDatabase db;

  TicketsRepository({required this.logger, required this.db});

  /// Колонки строки списка (без карточки и `readAt`).
  static const _columns = 'id, number, status, category, subject, commentsCount, hasLog, createdAt, updatedAt, supportActivityAt';

  /// Строка списка: при конфликте обновляются только колонки списка — карточка
  /// (`ticket`), переписка и `readAt` остаются. Устаревший снимок (ответ
  /// `TICKETS` пришёл позже уже применённого `TICKET_UPDATE`) строку не
  /// откатывает: обновление — только если снимок не старее кэша.
  static const _upsertItem =
      """
    INSERT INTO tickets ($_columns) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ON CONFLICT(id) DO UPDATE SET
      number = excluded.number,
      status = excluded.status,
      category = excluded.category,
      subject = excluded.subject,
      commentsCount = excluded.commentsCount,
      hasLog = excluded.hasLog,
      createdAt = excluded.createdAt,
      updatedAt = excluded.updatedAt,
      supportActivityAt = excluded.supportActivityAt
    WHERE excluded.updatedAt >= tickets.updatedAt;
  """;

  /// Карточка: колонки списка и сама карточка (`ticket`); `readAt` остаётся.
  /// Устаревший снимок отсеивает [upsertCard] (вместе с перепиской).
  static const _upsertCard =
      """
    INSERT INTO tickets ($_columns, ticket) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ON CONFLICT(id) DO UPDATE SET
      number = excluded.number,
      status = excluded.status,
      category = excluded.category,
      subject = excluded.subject,
      commentsCount = excluded.commentsCount,
      hasLog = excluded.hasLog,
      createdAt = excluded.createdAt,
      updatedAt = excluded.updatedAt,
      supportActivityAt = excluded.supportActivityAt,
      ticket = excluded.ticket;
  """;

  /// ObjectID обращения из протокола (12 байт) ↔ hex-строка — ключ кэша и
  /// параметр маршрута `/settings/tickets/:id`. Некорректная строка — пусто.
  static String idHex(List<int> bytes) => bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

  static Uint8List idBytes(String hex) {
    if (!RegExp(r'^([0-9a-fA-F]{2})+$').hasMatch(hex)) return Uint8List(0);
    return Uint8List.fromList([for (var i = 0; i < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16)]);
  }

  /// Список обращений — по последнему изменению, новые сверху.
  Future<List<tickets.Tickets_Item>> list() async {
    final rows = await db.execute('SELECT $_columns FROM tickets ORDER BY updatedAt DESC, id;');
    return [for (final row in rows) _ticketItem(row)];
  }

  /// Обращения с ответом поддержки, который пользователь ещё не открывал.
  Future<int> unreadCount() async =>
      (await db.get('SELECT COUNT(*) AS count FROM tickets WHERE supportActivityAt > readAt;'))['count'] as int;

  /// То же, что [unreadCount], но id (hex) — метка непрочитанного в строке
  /// списка.
  Future<Set<String>> unreadIds() async {
    final rows = await db.execute('SELECT id FROM tickets WHERE supportActivityAt > readAt;');
    return {for (final row in rows) row['id'] as String};
  }

  /// Карточка обращения; null — карточка ещё не получена (в кэше только строка
  /// списка или обращения нет).
  Future<tickets.Ticket?> ticket(String id) async {
    final row = await db.getOptional('SELECT ticket FROM tickets WHERE id = ?;', [id]);
    final blob = row?['ticket'] as Uint8List?;
    if (blob == null) return null;
    try {
      return tickets.Ticket.fromBuffer(blob);
    } catch (error, stackTrace) {
      // Битый BLOB — как отсутствие карточки: кубит перезапросит её.
      logger.handle(error, stackTrace);
      return null;
    }
  }

  /// Переписка обращения — по времени, старые сверху.
  Future<List<tickets.Ticket_Comment>> comments(String ticketID) async {
    final rows = await db.execute('SELECT comment FROM ticketComments WHERE ticketID = ? ORDER BY createdAt, id;', [ticketID]);
    return [for (final row in rows) tickets.Ticket_Comment.fromBuffer(row['comment'] as Uint8List)];
  }

  /// Строки списка (ответ `TICKETS`): карточку и переписку не трогают.
  Future<void> upsertItems(Iterable<tickets.Tickets_Item> items) => db.writeTransaction((tx) async {
    for (final item in items) {
      await tx.execute(
        _upsertItem,
        _ticketValues(
          id: item.id,
          number: item.number,
          status: item.status,
          category: item.category,
          subject: item.subject,
          commentsCount: item.commentsCount,
          hasLog: item.hasLog,
          createdAt: item.createdAt,
          updatedAt: item.updatedAt,
          supportActivityAt: item.hasSupportActivityAt() ? item.supportActivityAt : null,
        ),
      );
    }
  });

  /// Карточка (`TICKET_GET`, `TICKET_CREATE`, `TICKET_UPDATE`, …) с
  /// комментариями. [replaceComments] — переписка пришла целиком
  /// (`TICKET_GET`): комментариев, которых в ней нет, в кэше больше нет.
  ///
  /// Снимок старее кэша не пишется целиком — ни карточка, ни переписка:
  /// ответ `TICKET_GET` может прийти позже уже применённого `TICKET_UPDATE`
  /// (ответ поддержки) и иначе отбросил бы его комментарий.
  Future<void> upsertCard(tickets.Ticket ticket, {Iterable<tickets.Ticket_Comment> comments = const [], bool replaceComments = false}) {
    return db.writeTransaction((tx) async {
      final id = _ticketID(ticket.id);
      final updated = _ticketMillis(ticket.updatedAt);
      final cached = await tx.getOptional('SELECT updatedAt FROM tickets WHERE id = ?;', [id]);
      if (cached != null && (cached['updatedAt'] as int) > updated) return;
      await tx.execute(_upsertCard, [
        ..._ticketValues(
          id: ticket.id,
          number: ticket.number,
          status: ticket.status,
          category: ticket.category,
          subject: ticket.subject,
          commentsCount: ticket.commentsCount,
          hasLog: ticket.hasLog(),
          createdAt: ticket.createdAt,
          updatedAt: ticket.updatedAt,
          supportActivityAt: ticket.hasSupportActivityAt() ? ticket.supportActivityAt : null,
        ),
        ticket.writeToBuffer(),
      ]);
      final listed = <String>[];
      for (final comment in comments) {
        listed.add(_ticketID(comment.id));
        await tx.execute('INSERT OR REPLACE INTO ticketComments (id, ticketID, byAdmin, createdAt, comment) VALUES (?, ?, ?, ?, ?);', [
          listed.last,
          id,
          comment.byAdmin ? 1 : 0,
          _ticketMillis(comment.createdAt),
          comment.writeToBuffer(),
        ]);
      }
      if (replaceComments) {
        final keep = List.filled(listed.length, '?').join(',');
        await tx.execute('DELETE FROM ticketComments WHERE ticketID = ?${keep.isEmpty ? '' : ' AND id NOT IN ($keep)'};', [id, ...listed]);
      }
    });
  }

  /// Пользователь открыл карточку: отметка «прочитано» догоняет последнюю
  /// активность поддержки (следующий ответ снова станет непрочитанным).
  Future<void> markRead(String id) =>
      db.execute('UPDATE tickets SET readAt = supportActivityAt WHERE id = ? AND readAt < supportActivityAt;', [id]);
}

/// Строка списка из колонок строки таблицы.
tickets.Tickets_Item _ticketItem(Map<String, Object?> row) => tickets.Tickets_Item(
  id: _ticketIDBytes(row['id'] as String),
  number: row['number'] as String,
  status: tickets.Ticket_Status.valueOf(row['status'] as int) ?? tickets.Ticket_Status.STATUS_UNKNOWN,
  category: tickets.Ticket_Category.valueOf(row['category'] as int) ?? tickets.Ticket_Category.CATEGORY_UNKNOWN,
  subject: row['subject'] as String,
  hasLog: row['hasLog'] == 1,
  commentsCount: row['commentsCount'] as int,
  createdAt: _ticketTimestamp(row['createdAt'] as int),
  updatedAt: _ticketTimestamp(row['updatedAt'] as int),
  supportActivityAt: row['supportActivityAt'] == 0 ? null : _ticketTimestamp(row['supportActivityAt'] as int),
);

/// Колонки строки: список и карточка пишутся одними и теми же значениями
/// (строка списка — карточка без описания и переписки).
List<Object?> _ticketValues({
  required List<int> id,
  required String number,
  required tickets.Ticket_Status status,
  required tickets.Ticket_Category category,
  required String subject,
  required int commentsCount,
  required bool hasLog,
  required timestamp.Timestamp createdAt,
  required timestamp.Timestamp updatedAt,
  required timestamp.Timestamp? supportActivityAt,
}) => [
  _ticketID(id),
  number,
  status.value,
  category.value,
  subject,
  commentsCount,
  hasLog ? 1 : 0,
  _ticketMillis(createdAt),
  _ticketMillis(updatedAt),
  supportActivityAt == null ? 0 : _ticketMillis(supportActivityAt),
];

/// Миллисекунды эпохи из Timestamp (SQLite хранит даты целыми).
int _ticketMillis(timestamp.Timestamp value) => value.toDateTime().millisecondsSinceEpoch;

timestamp.Timestamp _ticketTimestamp(int millis) =>
    timestamp.Timestamp.fromDateTime(DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true));

String _ticketID(List<int> bytes) => TicketsRepository.idHex(bytes);

Uint8List _ticketIDBytes(String hex) => TicketsRepository.idBytes(hex);
