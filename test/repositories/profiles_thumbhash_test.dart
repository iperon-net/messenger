import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/repositories/repositories.dart';
import 'package:sqlite_async/sqlite_async.dart';

// Превью аватара, загруженного без ThumbHash (план 07-avatar-persistent-storage):
// пустое значение с сервера не затирает локально посчитанное превью того же
// аватара; локальное пишется только для привязанного аватара и только если
// превью ещё нет.
void main() {
  late Directory dir;
  late SqliteDatabase db;
  late Downloads downloads;
  late Profiles profiles;

  final userID = Uint8List.fromList(List.filled(12, 1));
  final first = Uint8List.fromList(List.filled(12, 10));
  final second = Uint8List.fromList(List.filled(12, 20));

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('profiles_thumbhash');
    db = SqliteDatabase(path: '${dir.path}/iperon.db');
    await Repositories.accountMigrations().migrate(db);
    downloads = Downloads(logger: Logger(), db: db);
    profiles = Profiles(logger: Logger(), db: db);
    for (final cdnID in [first, second]) {
      await downloads.create(
        models.DownloadState(
          cdnID: cdnID,
          url: 'https://cdn/avatar',
          tmpPath: '/media/.part/avatar.part',
          targetPath: null,
          encryptionKey: Uint8List(32),
          hkdfSalt: Uint8List(16),
          contentType: 'image/jpeg',
          hashSumEncrypted: Uint8List(32),
          cipherSize: null,
          receivedBytes: 0,
          status: models.DownloadStatus.downloading,
          createdAt: DateTime(2026),
        ),
      );
    }
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  Future<String> thumbhashOf() async => (await profiles.getByUserID(userID: userID)).avatarThumbhash;

  test('пустой ThumbHash с сервера не затирает локальное превью того же аватара', () async {
    await profiles.updateAvatarByCdnID(userID: userID, cdnID: first);
    await profiles.backfillAvatarThumbhash(userID: userID, cdnID: first, thumbhash: 'local');

    await profiles.setAvatarThumbhash(userID: userID, thumbhash: '', cdnID: first);

    expect(await thumbhashOf(), 'local');
  });

  test('сменился аватар — пустое превью нового затирает локальное прежнего', () async {
    await profiles.updateAvatarByCdnID(userID: userID, cdnID: first);
    await profiles.backfillAvatarThumbhash(userID: userID, cdnID: first, thumbhash: 'local');

    await profiles.setAvatarThumbhash(userID: userID, thumbhash: '', cdnID: second);

    expect(await thumbhashOf(), '');
  });

  test('без cdnID (аватара нет) пустое превью затирает локальное', () async {
    await profiles.updateAvatarByCdnID(userID: userID, cdnID: first);
    await profiles.backfillAvatarThumbhash(userID: userID, cdnID: first, thumbhash: 'local');

    await profiles.setAvatarThumbhash(userID: userID, thumbhash: '');

    expect(await thumbhashOf(), '');
  });

  test('локальное превью пишется только для привязанного аватара и только если его нет', () async {
    // Профиль ещё без аватара — превью чужого аватара не пишем.
    await profiles.backfillAvatarThumbhash(userID: userID, cdnID: second, thumbhash: 'local2');
    expect(await thumbhashOf(), '');

    // Привязан другой аватар.
    await profiles.updateAvatarByCdnID(userID: userID, cdnID: first);
    await profiles.backfillAvatarThumbhash(userID: userID, cdnID: second, thumbhash: 'local2');
    expect(await thumbhashOf(), '');

    // Привязан тот же — пишем.
    await profiles.updateAvatarByCdnID(userID: userID, cdnID: second);
    await profiles.backfillAvatarThumbhash(userID: userID, cdnID: second, thumbhash: 'local2');
    expect(await thumbhashOf(), 'local2');

    // Серверное превью главнее: локальное его не затирает.
    await profiles.setAvatarThumbhash(userID: userID, thumbhash: 'server', cdnID: second);
    await profiles.backfillAvatarThumbhash(userID: userID, cdnID: second, thumbhash: 'local3');
    expect(await thumbhashOf(), 'server');
  });

  test('avatarChanges — только когда превью действительно поменялось', () async {
    await profiles.updateAvatarByCdnID(userID: userID, cdnID: first);
    final changes = <Uint8List>[];
    final subscription = profiles.avatarChanges.listen(changes.add);

    await profiles.backfillAvatarThumbhash(userID: userID, cdnID: first, thumbhash: 'local');
    await profiles.setAvatarThumbhash(userID: userID, thumbhash: '', cdnID: first);
    await profiles.backfillAvatarThumbhash(userID: userID, cdnID: first, thumbhash: 'other');
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();

    // Один раз — записью локального превью: сохранённое пустым не тронуло, повтор — пропущен.
    expect(changes, [userID]);
  });
}
