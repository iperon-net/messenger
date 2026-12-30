import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/repositories/repositories.dart';
import 'package:sqlite_async/sqlite_async.dart';

/// Кэш offline-снимка «Устройств» (план 41-device-session-accept, миграция 59):
/// дата первого входа и флаги «Принимать на этом устройстве» проходят круг
/// записи-чтения через колонки эпохи и 0/1.
void main() {
  late Directory dir;
  late SqliteDatabase db;
  late DeviceSessions repository;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('device_sessions');
    db = SqliteDatabase(path: '${dir.path}/iperon.db');
    await Repositories.accountMigrations().migrate(db);
    repository = DeviceSessions(logger: Logger(), db: db);
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  test('снимок с датой первого входа и флагами читается обратно', () async {
    final loggedIn = DateTime.utc(2026, 10, 1, 3, 55, 49);
    final snapshot = [
      models.DeviceSessionsModel(
        sessionID: Uint8List.fromList([1]),
        deviceModel: 'Pixel 9',
        os: 2,
        osVersion: '17',
        appVersion: '1.2.3',
        createdAt: loggedIn,
        secretChatsDisabled: true,
        callsDisabled: true,
      ),
      // Старый сервер: дату не прислал, флаги по умолчанию.
      models.DeviceSessionsModel(sessionID: Uint8List.fromList([2]), deviceModel: 'Mac', os: 3),
    ];

    await repository.deleteAndCreate(deviceSessionsModel: snapshot, userID: [9, 9]);
    final cached = await repository.getAll();

    expect(cached, hasLength(2));
    expect(cached[0].createdAt, loggedIn.toLocal());
    expect(cached[0].hasCreatedAt, isTrue);
    expect(cached[0].secretChatsDisabled, isTrue);
    expect(cached[0].callsDisabled, isTrue);
    expect(cached[0].appVersion, '1.2.3');
    expect(cached[1].hasCreatedAt, isFalse);
    expect(cached[1].secretChatsDisabled, isFalse);
    expect(cached[1].callsDisabled, isFalse);

    // Включили обратно — свежий снимок перезаписывает кэш целиком.
    await repository.deleteAndCreate(deviceSessionsModel: [snapshot[0].copyWith(callsDisabled: false)], userID: [9, 9]);
    final updated = await repository.getAll();
    expect(updated, hasLength(1));
    expect(updated.single.callsDisabled, isFalse);
    expect(updated.single.secretChatsDisabled, isTrue);
  });
}
