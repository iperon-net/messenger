import 'dart:io';
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/protobuf/protos/chats_v1.pb.dart' as pb;
import 'package:messenger/repositories/repositories.dart';
import 'package:sqlite_async/sqlite_async.dart';

// Журнал звонков (план 34-call-mic-journal, IPR-7Q82Q1): исходящие MISSED-
// записи сервера не терялись бы при пустом peerUserID диалога (второй телефон,
// где звонок не вели); записи с неразрешённым собеседником скрыты до бэкфилла;
// переход диалога «пустой → известный peer» их дозаполняет; локальная и
// серверная записи уточняют друг друга в любом порядке прихода; очистка
// журнала переживает повторный приход той же записи.
void main() {
  final me = List<int>.filled(12, 1);
  final anna = List<int>.filled(12, 2);
  final chat = List<int>.filled(12, 5);

  late Directory dir;
  late SqliteDatabase db;
  late ChatsRepository store;
  late CallLogs callLogs;

  Uint8List bytes(List<int> value) => Uint8List.fromList(value);

  pb.ChatMessage callMessage({
    required pb.MessageCall_Outcome outcome,
    required List<int> from,
    required int dateMs,
    required int messageID,
    bool video = false,
  }) => pb.ChatMessage(
    chatID: chat,
    messageID: Int64(messageID),
    fromUserID: from,
    date: Int64(dateMs),
    content: pb.MessageContent(
      call: pb.MessageCall(
        callID: 'call-$messageID',
        video: video,
        outcome: outcome,
        duration: outcome == pb.MessageCall_Outcome.ENDED ? 42 : 0,
      ),
    ),
  );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('call_logs');
    db = SqliteDatabase(path: '${dir.path}/test.db');
    // Схемы таблиц — как после миграции 58 (chatLogs.callID/ownerID/userID —
    // NOT NULL, hidden из миграции 20, chatID из миграции 58).
    await db.execute('''
      CREATE TABLE chatDialogs (
        userID BLOB NOT NULL,
        chatID BLOB NOT NULL,
        type INTEGER NOT NULL DEFAULT 0,
        peerUserID BLOB NULL,
        topMessageID INTEGER NOT NULL DEFAULT 0,
        topMessageDate INTEGER NOT NULL DEFAULT 0,
        topMessage BLOB NULL,
        readInboxMaxID INTEGER NOT NULL DEFAULT 0,
        readOutboxMaxID INTEGER NOT NULL DEFAULT 0,
        unreadCount INTEGER NOT NULL DEFAULT 0,
        unreadReactions INTEGER NOT NULL DEFAULT 0,
        unreadMentions INTEGER NOT NULL DEFAULT 0,
        pinned INTEGER NOT NULL DEFAULT 0,
        archived INTEGER NOT NULL DEFAULT 0,
        markedUnread INTEGER NOT NULL DEFAULT 0,
        mutedUntil INTEGER NOT NULL DEFAULT 0,
        draft TEXT NOT NULL DEFAULT '',
        draftPending INTEGER NOT NULL DEFAULT 0,
        historyStaleBelow INTEGER NOT NULL DEFAULT 0,
        ttlPeriod INTEGER NOT NULL DEFAULT 0,
        noForwards INTEGER NOT NULL DEFAULT 0,
        createdAt INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (userID, chatID)
      );
    ''');
    await db.execute('''
      CREATE TABLE chatMessages (
        userID BLOB NOT NULL,
        chatID BLOB NOT NULL,
        messageID INTEGER NOT NULL,
        fromUserID BLOB NOT NULL,
        date INTEGER NOT NULL,
        editDate INTEGER NOT NULL DEFAULT 0,
        randomID INTEGER NOT NULL DEFAULT 0,
        mediaUnread INTEGER NOT NULL DEFAULT 0,
        silent INTEGER NOT NULL DEFAULT 0,
        content BLOB NOT NULL,
        searchText TEXT NOT NULL DEFAULT '',
        reactions BLOB NULL,
        reactionsUnread INTEGER NOT NULL DEFAULT 0,
        expireAt INTEGER NOT NULL DEFAULT 0,
        poll BLOB NULL,
        searchHit INTEGER NOT NULL DEFAULT 0,
        authorSignature TEXT NOT NULL DEFAULT '',
        postOut INTEGER NOT NULL DEFAULT 0,
        views INTEGER NOT NULL DEFAULT 0,
        viewed INTEGER NOT NULL DEFAULT 0,
        comments BLOB NULL,
        PRIMARY KEY (userID, chatID, messageID)
      );
    ''');
    await db.execute('''
      CREATE TABLE chatPinned (
        userID BLOB NOT NULL,
        chatID BLOB NOT NULL,
        messageID INTEGER NOT NULL,
        message BLOB NOT NULL,
        PRIMARY KEY (userID, chatID, messageID)
      );
    ''');
    await db.execute('''
      CREATE TABLE callLogs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        callID TEXT NOT NULL,
        ownerID BLOB NOT NULL DEFAULT X'',
        userID BLOB NOT NULL,
        displayName TEXT NOT NULL DEFAULT '',
        direction TEXT NOT NULL,
        video INTEGER NOT NULL DEFAULT 0,
        missed INTEGER NOT NULL DEFAULT 0,
        durationSeconds INTEGER NOT NULL DEFAULT 0,
        createdAt INTEGER NOT NULL,
        hidden INTEGER NOT NULL DEFAULT 0,
        chatID BLOB NULL
      );
    ''');
    store = ChatsRepository(logger: Logger(), db: db);
    callLogs = CallLogs(logger: Logger(), db: db);
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  test('входящий ENDED — peer из сообщения, виден сразу', () async {
    await store.upsertMessage(
      userID: me,
      message: callMessage(outcome: pb.MessageCall_Outcome.ENDED, from: anna, dateMs: 1000, messageID: 1),
    );
    final rows = await callLogs.getAll(ownerID: me);
    expect(rows, hasLength(1));
    expect(rows.single.direction, models.CallDirection.incoming);
    expect(rows.single.userID, equals(bytes(anna)));
    expect(rows.single.missed, isFalse);
    expect(rows.single.durationSeconds, 42);
  });

  test('исходящий MISSED при диалоге без peer — фолбэк по последнему входящему сообщению чата', () async {
    // Диалог-заглушка без peer (как ensureDialog у исходящего сообщения).
    await db.execute('INSERT INTO chatDialogs (userID, chatID) VALUES (?, ?);', [me, chat]);
    // В чате уже были входящие от Анны.
    await db.execute('INSERT INTO chatMessages (userID, chatID, messageID, fromUserID, date, content) VALUES (?, ?, ?, ?, ?, ?);', [
      me,
      chat,
      1,
      anna,
      500,
      pb.MessageContent(text: 'привет').writeToBuffer(),
    ]);
    await store.upsertMessage(
      userID: me,
      message: callMessage(outcome: pb.MessageCall_Outcome.MISSED, from: me, dateMs: 2000, messageID: 2),
    );
    final rows = await callLogs.getAll(ownerID: me);
    expect(rows, hasLength(1));
    expect(rows.single.direction, models.CallDirection.outgoing);
    expect(rows.single.userID, equals(bytes(anna)), reason: 'peer резолвится из входящего сообщения чата');
    // Исходящий неотвеченный — не «пропущенный»: в фильтре «Пропущенные» его нет.
    expect(rows.single.missed, isFalse);
    expect(rows.single.durationSeconds, 0);
  });

  test('исходящий MISSED без диалога и без входящих — сохранён, скрыт до бэкфилла', () async {
    await store.upsertMessage(
      userID: me,
      message: callMessage(outcome: pb.MessageCall_Outcome.MISSED, from: me, dateMs: 2000, messageID: 2),
    );
    // Скрыта (пустой userID), но не потеряна.
    expect(await callLogs.getAll(ownerID: me), isEmpty);
    final raw = await db.execute('SELECT length(userID) AS l FROM callLogs;');
    expect(raw.single['l'], 0);

    // Резолв диалога «пустой → известный peer» — бэкфилл.
    await store.upsertDialog(
      userID: me,
      dialog: pb.Dialog(chatID: chat, peerUserID: anna),
    );
    final rows = await callLogs.getAll(ownerID: me);
    expect(rows, hasLength(1));
    expect(rows.single.userID, equals(bytes(anna)));
  });

  test('серверная запись раньше локальной: дубля нет, локальная дозаполняет пустые поля', () async {
    // Серверная запись с пустым peer (диалога нет, входящих нет).
    await store.upsertMessage(
      userID: me,
      message: callMessage(outcome: pb.MessageCall_Outcome.MISSED, from: me, dateMs: 2000, messageID: 2),
    );
    // Локальная строка при завершении звонка: peer известен точнее — INSERT не
    // создаёт дубль по callID, но дозаполняет пустые userID/displayName/chatID
    // (устройство само звонило и знает собеседника).
    await callLogs.insert(
      ownerID: me,
      chatID: chat,
      log: models.CallLog(
        callID: 'call-2',
        userID: bytes(anna),
        displayName: 'Anna',
        direction: models.CallDirection.outgoing,
        missed: false,
        createdAt: DateTime.fromMillisecondsSinceEpoch(2500),
      ),
    );
    expect((await db.execute('SELECT count(*) AS c FROM callLogs;')).single['c'], 1);
    final rows = await callLogs.getAll(ownerID: me);
    expect(rows, hasLength(1));
    expect(rows.single.userID, equals(bytes(anna)));
    expect(rows.single.displayName, 'Anna');
    expect(rows.single.missed, isFalse);
    // Серверные данные в существующей строке не перезаписываются локальными.
    expect(rows.single.createdAt, DateTime.fromMillisecondsSinceEpoch(2000));
  });

  test('пере-синхронизация той же записи не дублирует и не затирает непустые данные', () async {
    await callLogs.insert(
      ownerID: me,
      chatID: chat,
      log: models.CallLog(
        callID: 'call-3',
        userID: bytes(anna),
        displayName: 'Anna',
        direction: models.CallDirection.outgoing,
        missed: false,
        createdAt: DateTime.fromMillisecondsSinceEpoch(1000),
      ),
    );
    await store.upsertMessage(
      userID: me,
      message: callMessage(outcome: pb.MessageCall_Outcome.ENDED, from: me, dateMs: 1500, messageID: 3),
    );
    final rows = await callLogs.getAll(ownerID: me);
    expect(rows, hasLength(1));
    expect(rows.single.userID, equals(bytes(anna)), reason: 'непустой userID не затирается');
    expect(rows.single.displayName, 'Anna');
    expect(rows.single.missed, isFalse);
    expect(rows.single.durationSeconds, 42, reason: 'данные сервера уточнили строку');
  });

  test('upsertDialog не стирает известный peer пустым серверным значением', () async {
    await store.upsertDialog(
      userID: me,
      dialog: pb.Dialog(chatID: chat, peerUserID: anna),
    );
    await store.upsertDialog(
      userID: me,
      dialog: pb.Dialog(chatID: chat),
    );
    final row = await db.execute('SELECT peerUserID FROM chatDialogs WHERE userID = ? AND chatID = ?;', [me, chat]);
    expect(row.single['peerUserID'], equals(bytes(anna)));
  });

  test('скрытие переживает повторный приход той же записи (deleteByID)', () async {
    await store.upsertDialog(
      userID: me,
      dialog: pb.Dialog(chatID: chat, peerUserID: anna),
    );
    await store.upsertMessage(
      userID: me,
      message: callMessage(outcome: pb.MessageCall_Outcome.ENDED, from: anna, dateMs: 1000, messageID: 1),
    );
    final id = (await db.execute('SELECT id FROM callLogs;')).single['id'] as int;
    await callLogs.deleteByID(id);
    await store.upsertMessage(
      userID: me,
      message: callMessage(outcome: pb.MessageCall_Outcome.ENDED, from: anna, dateMs: 1000, messageID: 1),
    );
    expect(await callLogs.getAll(ownerID: me), isEmpty);
  });

  test('очистка журнала переживает повторный приход той же записи (deleteAll)', () async {
    await store.upsertDialog(
      userID: me,
      dialog: pb.Dialog(chatID: chat, peerUserID: anna),
    );
    await store.upsertMessage(
      userID: me,
      message: callMessage(outcome: pb.MessageCall_Outcome.ENDED, from: anna, dateMs: 1000, messageID: 1),
    );
    await callLogs.deleteAll(ownerID: me);
    await store.upsertMessage(
      userID: me,
      message: callMessage(outcome: pb.MessageCall_Outcome.ENDED, from: anna, dateMs: 1000, messageID: 1),
    );
    expect(await callLogs.getAll(ownerID: me), isEmpty);
  });

  test('журналы разных владельцев не смешиваются', () async {
    final other = List<int>.filled(12, 9);
    final otherChat = List<int>.filled(12, 6);
    await store.upsertDialog(
      userID: other,
      dialog: pb.Dialog(chatID: otherChat, peerUserID: anna),
    );
    await store.upsertMessage(
      userID: other,
      message: callMessage(outcome: pb.MessageCall_Outcome.ENDED, from: anna, dateMs: 1000, messageID: 1),
    );
    expect(await callLogs.getAll(ownerID: me), isEmpty);
    expect(await callLogs.getAll(ownerID: other), hasLength(1));

    // Запись в «моём» чате не видна другому владельцу.
    await store.upsertDialog(
      userID: me,
      dialog: pb.Dialog(chatID: chat, peerUserID: anna),
    );
    await store.upsertMessage(
      userID: me,
      message: callMessage(outcome: pb.MessageCall_Outcome.ENDED, from: anna, dateMs: 2000, messageID: 2),
    );
    expect((await callLogs.getAll(ownerID: other)).where((log) => log.callID == 'call-2'), isEmpty);
  });

  test('локальная запись без chatID и серверная с ним — chatID дозаполняется', () async {
    await callLogs.insert(
      ownerID: me,
      log: models.CallLog(
        callID: 'call-4',
        userID: bytes(anna),
        direction: models.CallDirection.outgoing,
        missed: false,
        createdAt: DateTime.fromMillisecondsSinceEpoch(1000),
      ),
    );
    await store.upsertMessage(
      userID: me,
      message: callMessage(outcome: pb.MessageCall_Outcome.ENDED, from: me, dateMs: 1500, messageID: 4),
    );
    final row = await db.execute('SELECT chatID FROM callLogs WHERE callID = ?;', ['call-4']);
    expect(row.single['chatID'], equals(bytes(chat)));
  });
}
