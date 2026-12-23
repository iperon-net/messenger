import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/repositories/repositories.dart';
import 'package:sqlite_async/sqlite_async.dart';

/// Заглушка индекса аккаунтов: [Sessions.rotateKey] и [Sessions.getActive]
/// его не трогают, а [Sessions.deleteAndCreate] в тесте не вызывается.
final class _FakeAccounts implements Accounts {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Миграция 57 (план 33-session-key-rotation): колонки `keyEpoch`/`keyCreateAt`
/// в `sessions`, [Sessions.rotateKey] одной транзакцией и [Sessions.getActive],
/// читающий колонки ключа и `createAt`.
void main() {
  late Directory dir;
  late SqliteDatabase db;
  late Sessions sessions;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('sessions_rotate_key');
    db = SqliteDatabase(path: '${dir.path}/iperon.db');
    // Настоящая цепочка миграций аккаунта 1→57: колонки появляются в схеме.
    await Repositories.accountMigrations().migrate(db);
    sessions = Sessions(logger: Logger(), db: db, accounts: _FakeAccounts());
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  Future<void> insertSession({int keyEpoch = 0, int keyCreateAt = 0}) async {
    await db.execute(
      """
      INSERT INTO sessions (sessionID, userID, session, sharedKey, salt, isActive, createAt, keyEpoch, keyCreateAt)
      VALUES (x'0102', x'0304', x'0506', x'0708', x'090a', 1, 1766000000000, ?, ?);
    """,
      [keyEpoch, keyCreateAt],
    );
  }

  test('миграция 57 даёт колонки с нулевыми умолчаниями', () async {
    await insertSession();
    final row = await db.get('SELECT keyEpoch, keyCreateAt FROM sessions WHERE isActive = 1;');
    expect(row['keyEpoch'], 0);
    expect(row['keyCreateAt'], 0);
  });

  test('getActive читает ключ сессии, createAt и колонки эпохи', () async {
    await insertSession();

    final session = await sessions.getActive();
    expect(session.sessionID, [1, 2]);
    expect(session.session, [5, 6]);
    expect(session.sharedKey, [7, 8]);
    expect(session.salt, [9, 10]);
    expect(session.isActive, isTrue);
    expect(session.createAt, DateTime.fromMillisecondsSinceEpoch(1766000000000));
    expect(session.keyEpoch, 0);
    expect(session.keyCreateAt, 0);
    // Ключ от входа: время создания — createAt.
    expect(session.keyCreatedAt, session.createAt);
  });

  test('rotateKey одной транзакцией пишет ключ, эпоху и время создания', () async {
    await insertSession();

    final keyCreateAt = DateTime.fromMillisecondsSinceEpoch(1766500000000);
    await sessions.rotateKey(sessionID: [1, 2], sharedKey: [0x11, 0x12], sharedSalt: [0x13, 0x14], keyEpoch: 1, keyCreateAt: keyCreateAt);

    final session = await sessions.getActive();
    expect(session.sharedKey, [0x11, 0x12]);
    expect(session.salt, [0x13, 0x14]);
    expect(session.keyEpoch, 1);
    expect(session.keyCreateAt, 1766500000000);
    expect(session.keyCreatedAt, keyCreateAt);

    // Новая эпоха — конверты версии 2, время ключа из keyCreateAt.
    expect(session.keyEpoch > 0, isTrue);
    expect(session.keyCreatedAt, isNot(session.createAt));
  });

  test('rotateKey по sessionID не задевает другие сессии', () async {
    await insertSession();
    await db.execute("""
      INSERT INTO sessions (sessionID, userID, session, sharedKey, salt, isActive, createAt)
      VALUES (x'0b0c', x'0304', x'0d0e', x'0f10', x'1112', 1, 1766000000000);
    """);

    await sessions.rotateKey(
      sessionID: [1, 2],
      sharedKey: [0x11, 0x12],
      sharedSalt: [0x13, 0x14],
      keyEpoch: 3,
      keyCreateAt: DateTime.fromMillisecondsSinceEpoch(1766500000000),
    );

    final other = await db.get('SELECT keyEpoch, sharedKey FROM sessions WHERE sessionID = x\'0b0c\';');
    expect(other['keyEpoch'], 0);
    expect(other['sharedKey'], [0x0f, 0x10]);
  });

  test('модель: пустая сессия — ключ от входа без времени', () {
    const session = models.Session();
    expect(session.keyEpoch, 0);
    expect(session.keyCreateAt, 0);
    expect(session.keyCreatedAt, isNull);
  });
}
