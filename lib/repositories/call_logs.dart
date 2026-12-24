part of 'repositories.dart';

/// Локальный журнал звонков (таблица `callLogs`). Наполняется при завершении
/// каждого звонка из сервиса `Calls` (сервер историю не хранит) и читается
/// вкладкой «Звонки» (`CallsCubit`). Строки упорядочены по времени завершения.
/// Всё — по аккаунту [ownerID] (миграция 41): на одном устройстве журналы
/// разных аккаунтов не смешиваются.
class CallLogs {
  final Logger logger;
  final SqliteDatabase db;

  CallLogs({required this.logger, required this.db});

  static const table = 'callLogs';

  /// Добавляет запись о завершённом звонке. Звонок с тем же callID уже есть
  /// (успело прийти служебное сообщение «звонок» с сервера) — не дублируем, но
  /// дозаполняем его пустые `userID`/`displayName`/`chatID` локально известными
  /// значениями: серверное сообщение могло прийти раньше локального завершения,
  /// и без этого устройство, которое звонило и знает собеседника, осталось бы
  /// со скрытой записью (IPR-7Q82Q1). [chatID] — чат записи; неизвестен —
  /// пусто, дозаполнится при sync-обновлении записи или бэкфиллом резолвнутого
  /// диалога ([ChatsRepository.upsertDialog]).
  Future<void> insert({required List<int> ownerID, required models.CallLog log, List<int>? chatID}) async {
    // UPDATE и INSERT атомарно: между ними sync мог вставить серверную запись с
    // пустым userID, и локально известный собеседник остался бы потерянным
    // (третье ревью №7).
    await db.writeTransaction((tx) async {
      await tx.execute(
        """
        UPDATE callLogs SET
          userID = CASE WHEN length(userID) = 0 AND length(?3) > 0 THEN ?3 ELSE userID END,
          displayName = CASE WHEN displayName = '' AND length(?4) > 0 THEN ?4 ELSE displayName END,
          chatID = COALESCE(chatID, ?10)
        WHERE ownerID = ?2 AND callID = ?1 AND ?1 != '';
        """,
        [
          log.callID,
          ownerID,
          log.userID,
          log.displayName,
          log.direction.name,
          log.video ? 1 : 0,
          log.missed ? 1 : 0,
          log.durationSeconds,
          log.createdAt.millisecondsSinceEpoch,
          chatID,
        ],
      );
      await tx.execute(
        """
        INSERT INTO callLogs
          (callID, ownerID, userID, displayName, direction, video, missed, durationSeconds, createdAt, chatID)
        SELECT ?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10
        WHERE ?1 = '' OR NOT EXISTS (SELECT 1 FROM callLogs WHERE ownerID = ?2 AND callID = ?1);
        """,
        [
          log.callID,
          ownerID,
          log.userID,
          log.displayName,
          log.direction.name,
          log.video ? 1 : 0,
          log.missed ? 1 : 0,
          log.durationSeconds,
          log.createdAt.millisecondsSinceEpoch,
          chatID,
        ],
      );
    });
  }

  /// Все звонки, новые сверху. [limit] ограничивает выборку — журнал локальный
  /// и большего показывать смысла нет. Записи с неразрешённым собеседником
  /// (пустой userID — IPR-7Q82Q1) скрыты до бэкфилла: перезвон/аватар по пустому
  /// адресу невозможен, а фильтр скрытых профилей дал бы ложные совпадения
  /// (факт звонка скрытому контакту стал бы видимым).
  Future<List<models.CallLog>> getAll({required List<int> ownerID, int limit = 500}) async {
    final rows = await db.execute(
      "SELECT * FROM callLogs WHERE ownerID = ? AND hidden = 0 AND length(userID) > 0 ORDER BY createdAt DESC LIMIT ?;",
      [ownerID, limit],
    );
    return rows.map((row) => models.CallLogMapper.fromMap(row)).toList();
  }

  /// Удаляет одну запись по локальному id (скрывает — см. миграцию 20).
  Future<void> deleteByID(int id) async {
    await db.execute("UPDATE callLogs SET hidden = 1 WHERE id = ?;", [id]);
  }

  /// Очищает весь журнал аккаунта.
  Future<void> deleteAll({required List<int> ownerID}) async {
    await db.execute("UPDATE callLogs SET hidden = 1 WHERE ownerID = ?;", [ownerID]);
  }
}
