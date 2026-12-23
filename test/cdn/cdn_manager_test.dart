import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:messenger/account_scope.dart';
import 'package:messenger/api.dart';
import 'package:messenger/auth.dart';
import 'package:messenger/cdn.dart';
import 'package:messenger/crypto.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/protobuf.dart' as pb;
import 'package:messenger/protobuf/protos/v1.pb.dart' show MessageType;
import 'package:messenger/protobuf/protos/v1.pbgrpc.dart' show IperonClient;
import 'package:messenger/repositories/repositories.dart';
import 'package:messenger/utils.dart';
import 'package:sqlite_async/sqlite_async.dart';

import '../support/fake_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final me = List<int>.filled(12, 1);
  final cdnID = List<int>.filled(12, 9);

  late Directory dir;
  late AccountScope scope;
  late SqliteDatabase db;
  late Downloads downloads;
  late Uploads uploads;
  late CdnFakeApi api;
  late FakeUploadClient uploadClient;
  late CDNManager manager;
  late FileEncryptor encryptor;
  late HttpServer server;
  late FutureOr<void> Function(HttpRequest request) handler;
  var scopeID = 0;

  setUp(() async {
    HttpOverrides.global = LoopbackHttpOverrides();
    dir = await Directory.systemTemp.createTemp('cdn_manager_test');
    scope = AccountScope('cdn-${scopeID++}')..files = (data: dir, cache: dir);
    AccountScope.activate(scope);
    db = SqliteDatabase(path: '${dir.path}/test.db');
    await db.execute('''
      CREATE TABLE downloads (
        cdnID BLOB PRIMARY KEY, url TEXT NOT NULL, tmpPath TEXT NOT NULL, targetPath TEXT NULL,
        encryptionKey BLOB NOT NULL, hkdfSalt BLOB NOT NULL, contentType TEXT NOT NULL,
        hashSumEncrypted BLOB NOT NULL, cipherSize INTEGER NULL, receivedBytes INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL, createdAt INTEGER NOT NULL, chatID TEXT NOT NULL DEFAULT '', accessedAt INTEGER NOT NULL DEFAULT 0,
        persistent INTEGER NOT NULL DEFAULT 0
      );
    ''');
    await db.execute('''
      CREATE TABLE uploads (
        localID TEXT PRIMARY KEY, uploadID TEXT NULL, filePath TEXT NOT NULL, fileSize INTEGER NOT NULL,
        fileKey BLOB NOT NULL, hkdfSalt BLOB NOT NULL, folder TEXT NOT NULL,
        contentType TEXT NOT NULL, createdAt INTEGER NOT NULL
      );
    ''');
    final logger = Logger();
    downloads = Downloads(logger: logger, db: db);
    uploads = Uploads(logger: logger, db: db);
    uploadClient = FakeUploadClient();
    api = CdnFakeApi(uploadClient);
    encryptor = FileEncryptor(logger: logger);
    await getIt.reset();
    getIt.registerSingleton<Logger>(logger);
    getIt.registerSingleton<API>(api);
    getIt.registerSingleton<Auth>(CdnAuth(models.Session(userID: me, session: me)));
    getIt.registerSingleton<Crypto>(CdnCrypto(encryptor));
    getIt.registerSingleton<Repositories>(CdnRepositories(downloads, uploads));
    getIt.registerSingleton<Utils>(CdnUtils());
    manager = CDNManager();
    handler = (request) async {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
    };
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async => await handler(request));
  });

  tearDown(() async {
    await server.close(force: true);
    await scope.dispose();
    await api.dispose();
    await getIt.reset();
    AccountScope.activate(AccountScope(''));
    await db.close();
    await dir.delete(recursive: true);
    HttpOverrides.global = null;
  });

  String url([String path = '/file']) => 'http://${server.address.address}:${server.port}$path';

  /// Файлы каталога (нет каталога — пусто).
  List<File> filesIn(String path) =>
      Directory(path).existsSync() ? Directory(path).listSync(recursive: true).whereType<File>().toList() : const <File>[];

  Future<({models.CDN cdn, Uint8List cipher, Uint8List plain, Uint8List key})> encrypted({
    String? fileURL,
    String contentType = 'application/pdf',
  }) async {
    final plain = Uint8List.fromList(List.generate(4096, (index) => index % 251));
    final key = Uint8List.fromList(encryptor.generateFileKey());
    final salt = Uint8List.fromList(encryptor.generateHkdfSalt());
    final source = File('${dir.path}/plain.bin');
    await source.writeAsBytes(plain);
    final cipherFile = File('${dir.path}/cipher.bin');
    final sink = cipherFile.openWrite();
    await for (final chunk in encryptor.encryptFile(file: source, fileKey: key, hkdfSalt: salt)) {
      sink.add(chunk);
    }
    await sink.close();
    final cipher = await cipherFile.readAsBytes();
    final hash = await Sha256().hash(cipher);
    return (
      cdn: models.CDN(
        cdnID: Uint8List.fromList(cdnID),
        url: fileURL ?? url(),
        hashSumEncrypted: Uint8List.fromList(hash.bytes),
        contentType: contentType,
        encryptionKey: key,
        hkdfSalt: salt,
        createAt: DateTime(2026),
      ),
      cipher: cipher,
      plain: plain,
      key: key,
    );
  }

  test('download дешифрует файл, а повтор и cachedFile работают из кэша без HTTP', () async {
    final data = await encrypted();
    var requests = 0;
    handler = (request) async {
      requests++;
      request.response.headers.contentType = ContentType.binary;
      request.response.add(data.cipher);
      await request.response.close();
    };
    final progress = <(int, int)>[];

    final file = await manager.download(cdn: data.cdn, chatID: 'chat-1', onProgress: (received, total) => progress.add((received, total)));

    expect(await file.readAsBytes(), data.plain);
    expect(file.path, endsWith('.pdf'));
    expect(progress.last, (data.cipher.length, data.cipher.length));
    expect(requests, 1);
    expect((await downloads.stored()).single.chatID, 'chat-1');

    final cached = await manager.cachedFile(data.cdn.cdnID);
    expect(cached?.path, file.path);
    expect((await manager.download(cdn: data.cdn)).path, file.path);
    expect(requests, 1);
  });

  test('несовпадение хеша фатально и не создаёт готовый plaintext', () async {
    final data = await encrypted();
    handler = (request) async {
      final damaged = Uint8List.fromList(data.cipher)..[10] ^= 1;
      request.response.add(damaged);
      await request.response.close();
    };

    await expectLater(manager.download(cdn: data.cdn), throwsA(isA<DownloadException>()));

    expect(await manager.cachedFile(data.cdn.cdnID), isNull);
    expect((await downloads.getByCdnID(data.cdn.cdnID))?.status, models.DownloadStatus.downloading);
    expect(Directory('${dir.path}/media').listSync().whereType<File>().where((file) => file.path.endsWith('.pdf')), isEmpty);
  });

  test('неверный ключ с корректным ciphertext не проходит AEAD', () async {
    final data = await encrypted();
    handler = (request) async {
      request.response.add(data.cipher);
      await request.response.close();
    };
    final wrong = models.CDN(
      cdnID: data.cdn.cdnID,
      url: data.cdn.url,
      hashSumEncrypted: data.cdn.hashSumEncrypted,
      contentType: data.cdn.contentType,
      encryptionKey: Uint8List.fromList(encryptor.generateFileKey()),
      hkdfSalt: data.cdn.hkdfSalt,
      createAt: data.cdn.createAt,
    );

    await expectLater(manager.download(cdn: wrong), throwsA(isA<DownloadException>()));
    expect(await manager.cachedFile(data.cdn.cdnID), isNull);
  });

  test('одновременные download одного CDN делят один HTTP-запрос', () async {
    final data = await encrypted();
    final gate = Completer<void>();
    var requests = 0;
    handler = (request) async {
      requests++;
      await gate.future;
      request.response.add(data.cipher);
      await request.response.close();
    };

    final first = manager.download(cdn: data.cdn);
    final second = manager.download(cdn: data.cdn);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(requests, 1);
    gate.complete();
    final files = await Future.wait([first, second]);

    expect(files[0].path, files[1].path);
    expect(await files[0].readAsBytes(), data.plain);
    expect(requests, 1);
  });

  test('evict удаляет кэш и разрешает скачивание заново', () async {
    final data = await encrypted();
    var requests = 0;
    handler = (request) async {
      requests++;
      request.response.add(data.cipher);
      await request.response.close();
    };
    final file = await manager.download(cdn: data.cdn);

    expect(await manager.evict(data.cdn.cdnID), isTrue);
    expect(await file.exists(), isFalse);
    expect(await downloads.getByCdnID(data.cdn.cdnID), isNull);
    expect(await manager.evict(data.cdn.cdnID), isFalse);

    await manager.download(cdn: data.cdn);
    expect(requests, 2);
  });

  test('persistent скачивание кладёт файл в avatars/, а не в media-кэш', () async {
    final data = await encrypted(contentType: 'image/jpeg');
    var requests = 0;
    handler = (request) async {
      requests++;
      request.response.add(data.cipher);
      await request.response.close();
    };

    final file = await manager.download(cdn: data.cdn, persistent: true);

    expect(await file.readAsBytes(), data.plain);
    expect(file.path, startsWith('${dir.path}/avatars'));
    expect(file.path, endsWith('.jpg'));
    expect(filesIn('${dir.path}/media'), isEmpty);
    final row = await downloads.getByCdnID(data.cdn.cdnID);
    expect(row?.persistent, isTrue);
    expect((await manager.cachedFile(data.cdn.cdnID))?.path, file.path);
    expect(requests, 1);
  });

  test('cache-hit non-persistent строки при persistent-скачивании переносит файл в avatars/', () async {
    final data = await encrypted(contentType: 'image/jpeg');
    var requests = 0;
    handler = (request) async {
      requests++;
      request.response.add(data.cipher);
      await request.response.close();
    };
    final cached = await manager.download(cdn: data.cdn);
    expect(cached.path, startsWith('${dir.path}/media'));
    expect(requests, 1);

    // Держащие пути в памяти узнают о переносе.
    final moved = <({Uint8List cdnID, String path})>[];
    final subscription = manager.relocated.listen(moved.add);
    final migrated = await manager.download(cdn: data.cdn, persistent: true);
    await subscription.cancel();

    // Перенос без сети: медиа-файл переехал, строка стала persistent.
    expect(requests, 1);
    expect(migrated.path, startsWith('${dir.path}/avatars'));
    expect(await migrated.readAsBytes(), data.plain);
    expect(await cached.exists(), isFalse);
    final row = await downloads.getByCdnID(data.cdn.cdnID);
    expect(row?.persistent, isTrue);
    expect(row?.targetPath, migrated.path);
    expect((await manager.cachedFile(data.cdn.cdnID))?.path, migrated.path);
    expect(moved.single.cdnID, data.cdn.cdnID);
    expect(moved.single.path, migrated.path);
  });

  test('пропавший из кэша файл качается заново сбросом строки, а не её удалением (иначе каскад FK стёр бы профиль)', () async {
    // На строку `downloads` аватара профиль ссылается внешним ключом с
    // каскадом (реальная схема, `Repositories`): удалив строку, старый код
    // удалял бы вместе с ней профиль.
    final data = await encrypted(contentType: 'image/jpeg');
    var requests = 0;
    handler = (request) async {
      requests++;
      request.response.add(data.cipher);
      await request.response.close();
    };
    final file = await manager.download(cdn: data.cdn, persistent: true);
    final createdAt = (await downloads.getByCdnID(data.cdn.cdnID))!.createdAt;

    // Система почистила кэш — файла на диске больше нет.
    await file.delete();

    final again = await manager.download(cdn: data.cdn, persistent: true);

    expect(await again.readAsBytes(), data.plain);
    expect(again.path, file.path);
    expect(requests, 2);
    // Та же строка (не удалена и не создана заново) — снова готова.
    final row = (await downloads.getByCdnID(data.cdn.cdnID))!;
    expect(row.createdAt, createdAt);
    expect(row.status, models.DownloadStatus.ready);
    expect(row.persistent, isTrue);
  });

  test('недокачанная строка без флага при persistent-скачивании ведётся в avatars/ и с нуля', () async {
    final data = await encrypted(contentType: 'image/jpeg');
    final hex = data.cdn.cdnID.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    final partDir = await Directory('${dir.path}/media/.part').create(recursive: true);
    final stale = File('${partDir.path}/$hex.part');
    await stale.writeAsBytes(data.cipher.sublist(0, 100));
    await downloads.create(
      models.DownloadState(
        cdnID: data.cdn.cdnID,
        url: data.cdn.url,
        tmpPath: stale.path,
        targetPath: null,
        encryptionKey: data.cdn.encryptionKey,
        hkdfSalt: data.cdn.hkdfSalt,
        contentType: data.cdn.contentType,
        hashSumEncrypted: data.cdn.hashSumEncrypted,
        cipherSize: data.cipher.length,
        receivedBytes: 100,
        status: models.DownloadStatus.downloading,
        createdAt: DateTime(2026),
      ),
    );
    String? range;
    handler = (request) async {
      range = request.headers.value(HttpHeaders.rangeHeader);
      request.response.statusCode = HttpStatus.ok;
      request.response.add(data.cipher);
      await request.response.close();
    };

    final file = await manager.download(cdn: data.cdn, persistent: true);

    expect(await file.readAsBytes(), data.plain);
    expect(file.path, startsWith('${dir.path}/avatars'));
    // Времянник из media не подхвачен: качали целиком и убрали его.
    expect(range, isNull);
    expect(await stale.exists(), isFalse);
    expect((await downloads.getByCdnID(data.cdn.cdnID))?.persistent, isTrue);
  });

  test('evict удаляет persistent-файл из avatars/', () async {
    final data = await encrypted(contentType: 'image/png');
    handler = (request) async {
      request.response.add(data.cipher);
      await request.response.close();
    };
    final file = await manager.download(cdn: data.cdn, persistent: true);

    expect(await manager.evict(data.cdn.cdnID), isTrue);
    expect(await file.exists(), isFalse);
    expect(await downloads.getByCdnID(data.cdn.cdnID), isNull);
    expect(filesIn('${dir.path}/avatars'), isEmpty);
  });

  test('устаревшая ссылка обновляется один раз через refresh', () async {
    final data = await encrypted(fileURL: url('/old'));
    var refreshed = 0;
    handler = (request) async {
      if (request.uri.path == '/old') {
        request.response.statusCode = HttpStatus.forbidden;
      } else {
        request.response.add(data.cipher);
      }
      await request.response.close();
    };

    final file = await manager.download(
      cdn: data.cdn,
      refresh: () async {
        refreshed++;
        return data.cdn.copyWith(url: url('/fresh'));
      },
    );

    expect(await file.readAsBytes(), data.plain);
    expect(refreshed, 1);
    expect((await downloads.getByCdnID(data.cdn.cdnID))?.url, url('/fresh'));
  });

  test('частичный ciphertext после перезапуска докачивается через Range', () async {
    final data = await encrypted();
    final hex = data.cdn.cdnID.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    final partDir = await Directory('${dir.path}/media/.part').create(recursive: true);
    final part = File('${partDir.path}/$hex.part');
    await part.writeAsBytes(data.cipher.sublist(0, 100));
    await downloads.create(
      models.DownloadState(
        cdnID: data.cdn.cdnID,
        url: data.cdn.url,
        tmpPath: part.path,
        targetPath: null,
        encryptionKey: data.cdn.encryptionKey,
        hkdfSalt: data.cdn.hkdfSalt,
        contentType: data.cdn.contentType,
        hashSumEncrypted: data.cdn.hashSumEncrypted,
        cipherSize: data.cipher.length,
        receivedBytes: 100,
        status: models.DownloadStatus.downloading,
        createdAt: DateTime(2026),
      ),
    );
    String? range;
    handler = (request) async {
      range = request.headers.value(HttpHeaders.rangeHeader);
      request.response.statusCode = HttpStatus.partialContent;
      request.response.contentLength = data.cipher.length - 100;
      request.response.add(data.cipher.sublist(100));
      await request.response.close();
    };

    final file = await manager.download(cdn: data.cdn);

    expect(await file.readAsBytes(), data.plain);
    expect(range, 'bytes=100-');
    expect(await part.exists(), isFalse);
  });

  test('watchdog скачивания: тело встало — попытка рвётся по таймауту, докачка идёт с полученного места', () async {
    final data = await encrypted();
    manager.stallTimeout = const Duration(milliseconds: 80);
    manager.retryDelay = const Duration(milliseconds: 1);
    final ranges = <String?>[];
    handler = (request) async {
      final range = request.headers.value(HttpHeaders.rangeHeader);
      ranges.add(range);
      if (range == null) {
        // Первая попытка: полфайла — и «полумёртвый» сокет (ответ не закрываем).
        // bufferOutput = false: иначе тестовый сервер держит тело в буфере.
        request.response.bufferOutput = false;
        request.response.contentLength = data.cipher.length;
        request.response.add(data.cipher.sublist(0, data.cipher.length ~/ 2));
        await request.response.flush();
        await Completer<void>().future;
        return;
      }
      final from = int.parse(range.substring('bytes='.length, range.length - 1));
      request.response.statusCode = HttpStatus.partialContent;
      request.response.contentLength = data.cipher.length - from;
      request.response.add(data.cipher.sublist(from));
      await request.response.close();
    };

    final watch = Stopwatch()..start();
    final file = await manager.download(cdn: data.cdn);

    // Без watchdog'а скачивание висело бы вечно; здесь оно дошло за время,
    // сильно меньшее таймаут-окну на все попытки.
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    expect(await file.readAsBytes(), data.plain);
    expect(ranges, [null, 'bytes=${data.cipher.length ~/ 2}-']);
  });

  test('watchdog скачивания: сервер не отвечает — попытки исчерпаны, кэш не подменён', () async {
    final data = await encrypted();
    manager.responseTimeout = const Duration(milliseconds: 40);
    manager.retryDelay = const Duration(milliseconds: 1);
    var requests = 0;
    handler = (request) async {
      requests++;
      await Completer<void>().future; // заголовков не будет
    };

    await expectLater(
      manager.download(cdn: data.cdn),
      throwsA(isA<DownloadException>().having((error) => error.message, 'message', contains('network failure after 3 attempts'))),
    );

    expect(requests, 3);
    expect(await manager.cachedFile(data.cdn.cdnID), isNull);
  });

  test('uploadBytes шифрует, подтверждает, засеивает кэш и удаляет temp', () async {
    final plain = Uint8List.fromList(List.generate(1024, (index) => index % 31));
    final cdn = await manager.uploadBytes(bytes: plain, folder: 'chats', contentType: 'image/png', extension: 'png');

    expect(uploadClient.chunks, isNotEmpty);
    expect(uploadClient.initSize, greaterThan(plain.length));
    expect(cdn.encryptionKey, isNotEmpty);
    expect(await uploads.getAllPending(), isEmpty);
    expect(await manager.cachedFile(cdn.cdnID), isNotNull);
    expect(await (await manager.cachedFile(cdn.cdnID))!.readAsBytes(), plain);
    expect(Directory.systemTemp.listSync().where((entry) => entry.path.contains('upload_') && entry.path.endsWith('.png')), isEmpty);
  });

  test('отмена uploadFile очищает локальное состояние без UPLOAD_CONFIRM', () async {
    final file = File('${dir.path}/cancel.bin');
    await file.writeAsBytes(List.filled(1024, 1));

    await expectLater(
      manager.uploadFile(file: file, folder: 'chats', contentType: 'application/octet-stream', isCancelled: () => true),
      throwsA(isA<UploadCancelledException>()),
    );

    expect(await uploads.getAllPending(), isEmpty);
    expect(api.unaryCalls.where((call) => call.type == MessageType.UPLOAD_CONFIRM), isEmpty);
  });

  test('secret upload не отправляет ключ серверу, но возвращает его локально', () async {
    final file = File('${dir.path}/secret.bin');
    await file.writeAsBytes(List.filled(128, 2));
    final cdn = await manager.uploadFile(file: file, folder: secretMediaFolder, contentType: 'application/octet-stream');

    final confirm = pb.UploadConfirm_Request.fromBuffer(api.unaryCalls.single.payload);
    expect(confirm.opaque, isTrue);
    expect(confirm.encryptionKey, isEmpty);
    expect(confirm.hkdfSalt, isEmpty);
    expect(cdn.encryptionKey, isNotEmpty);
    expect(cdn.hkdfSalt, isNotEmpty);
  });

  test('watchdog: потерянный ChunkAck рвётся по таймауту, докачка идёт с серверного offset', () async {
    manager.ackTimeout = const Duration(milliseconds: 80);
    manager.retryDelay = const Duration(milliseconds: 1);
    // Файл в 2 чанка: первая попытка получила ack на первый чанк, ack на
    // второй потерялся («полумёртвый» сокет из видео) — сервер при этом чанк
    // уже принял.
    final plain = Uint8List.fromList(List.generate(300 * 1024, (index) => index % 251));
    uploadClient.skipChunkAckAtIndex = 1;
    final watch = Stopwatch()..start();

    final cdn = await manager.uploadBytes(bytes: plain, folder: 'chats', contentType: 'image/jpeg');

    // Без watchdog'а заливка висела бы вечно («0 из N КБ»); здесь она
    // завершилась перезапуском стрима за время, сильно меньшее таймаут-окну
    // на все попытки.
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    // Вторая попытка стартовала с серверного offset (первый чанк принят) и
    // отправила только остаток — дубликатов чанков нет.
    expect(uploadClient.initAckOffsets, [0, 256 * 1024 + 16]);
    expect(uploadClient.chunksByAttempt, [
      [256 * 1024 + 16],
      [300 * 1024 - 256 * 1024 + 16],
    ]);
    expect(cdn.encryptionKey, isNotEmpty);
    expect(await uploads.getAllPending(), isEmpty);
    final cached = await manager.cachedFile(cdn.cdnID);
    expect(cached, isNotNull);
    expect(await cached!.readAsBytes(), plain);
  });

  test('watchdog: стрим так и не ответил — попытки исчерпаны, локальное состояние сохранено', () async {
    manager.ackTimeout = const Duration(milliseconds: 20);
    manager.retryDelay = const Duration(milliseconds: 1);
    uploadClient.holdChunkAcks = true;
    final file = File('${dir.path}/stall.bin');
    await file.writeAsBytes(List.filled(1024, 1));

    await expectLater(
      manager.uploadFile(file: file, folder: 'chats', contentType: 'application/octet-stream'),
      throwsA(isA<UploadException>().having((error) => error.message, 'message', contains('stalled'))),
    );

    // Строку не удаляем — вызывающий код повторит именно заливку (с offset).
    expect(await uploads.getAllPending(), isNotEmpty);
    expect(api.unaryCalls.where((call) => call.type == MessageType.UPLOAD_CONFIRM), isEmpty);
  });

  test('abort (смена сети) прерывает попытку до таймаута, заливка доходит на новой', () async {
    manager.ackTimeout = const Duration(seconds: 30); // watchdog не должен успеть
    manager.retryDelay = const Duration(milliseconds: 1);
    uploadClient.ackGates['chunk0'] = Completer<void>();
    final file = File('${dir.path}/abort.bin');
    await file.writeAsBytes(List.filled(1024, 1));

    final abort = UploadAbort();
    final future = manager.uploadFile(file: file, folder: 'chats', contentType: 'application/octet-stream', abort: abort);

    // Попытка висит на chunkAck — смена сетевого пути прерывает её сразу,
    // не дожидаясь таймаута; повторная попытка доходит после «включения сети».
    await Future<void>.delayed(const Duration(milliseconds: 50));
    abort.abort();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    uploadClient.ackGates['chunk0']!.complete();

    final cdn = await future;
    expect(cdn.cdnID, isNotEmpty);
    expect(await uploads.getAllPending(), isEmpty);
  });

  group('CDNManager.awaitAck', () {
    test('ответ приходит — возвращается как есть (включая закрытие стрима)', () async {
      expect(await CDNManager.awaitAck(() async => true, timeout: const Duration(milliseconds: 100), stage: 'chunk'), isTrue);
      expect(await CDNManager.awaitAck(() async => false, timeout: const Duration(milliseconds: 100), stage: 'chunk'), isFalse);
    });

    test('ответ не приходит — таймаут рвёт ожидание', () async {
      await expectLater(
        CDNManager.awaitAck(() => Completer<bool>().future, timeout: const Duration(milliseconds: 20), stage: 'chunk'),
        throwsA(isA<UploadException>().having((error) => error.message, 'message', contains('stalled waiting chunk'))),
      );
    });

    test('abort прерывает ожидание ответа до таймаута', () async {
      final abort = UploadAbort();
      final future = CDNManager.awaitAck(
        () => Completer<bool>().future,
        timeout: const Duration(seconds: 30),
        stage: 'chunk',
        abort: abort,
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      abort.abort();
      await expectLater(future, throwsA(isA<UploadException>().having((error) => error.message, 'message', contains('aborted'))));
    });
  });
}

final class CdnFakeApi extends FakeApi {
  CdnFakeApi(this._uploadClient);
  final FakeUploadClient _uploadClient;
  @override
  IperonClient get uploadClient => _uploadClient;

  @override
  Future<(APICallStatus, Uint8List?)> unaryEncodedWithResponse(
    MessageType type,
    Uint8List payload, {
    Duration? timeout,
    models.Session? session,
  }) async {
    unaryCalls.add(FakeApiCall(type, payload));
    if (type == MessageType.UPLOAD_CONFIRM) {
      final request = pb.UploadConfirm_Request.fromBuffer(payload);
      // Как настоящий сервер (internal/api/v1.go → uploadedModel): ключ в
      // ответе не возвращается — модель собирает его локально (см. cdn.dart).
      final response = pb.UploadConfirm_Response(
        cdn: pb.CDN(
          cdnID: List<int>.filled(12, 9),
          url: 'http://cdn.test/file',
          hashSumEncrypted: List.filled(32, 1),
          contentType: request.contentType,
          hkdfSalt: request.hkdfSalt,
        ),
      );
      return (const APICallStatus(status: APIStatus.success, statusCode: 0), response.writeToBuffer());
    }
    return super.unaryEncodedWithResponse(type, payload, timeout: timeout);
  }
}

final class FakeUploadClient implements IperonClient {
  final chunks = <int>[];
  int initSize = 0;

  /// Гейты ответов по стадиям (`init`, `chunk0`, `chunk1`, …, `complete`):
  /// ответ ждёт завершения completer — тесты watchdog'а и abort'а.
  final ackGates = <String, Completer<void>>{};

  /// Не ответить на chunkAck с таким индексом (первый раз): ack «потерялся»
  /// в сети, сервер при этом чанк уже принял.
  int? skipChunkAckAtIndex;

  /// Никогда не отвечать chunkAck — тест исчерпания попыток watchdog'а.
  var holdChunkAcks = false;

  /// Оффсеты, отвеченные в InitAck, по попыткам стрима (0 — новая загрузка,
  /// дальше — серверный offset докачки).
  final initAckOffsets = <int>[];

  /// Подтверждённые ack-ом чанки по попыткам стрима: докачка должна
  /// отправлять только остаток, без дубликатов.
  final chunksByAttempt = <List<int>>[];

  /// Серверные байты текущей загрузки (`upload-1`): инкремент на ack-нутых
  /// чанках, отдаётся в InitAck как offset и в CompleteAck как итог.
  int _received = 0;

  @override
  ResponseStream<pb.Upload_Response> upload(Stream<pb.Upload_Request> request, {CallOptions? options}) {
    final responses = StreamController<pb.Upload_Response>();
    var chunkIndex = 0;
    final attemptChunks = <int>[];

    Future<void> gate(String stage) async {
      final waiter = ackGates[stage];
      if (waiter != null) await waiter.future;
    }

    request.listen(
      (item) {
        if (item.hasInit()) {
          initSize = item.init.fileSize.toInt();
          final offset = item.init.resumeUploadId.isEmpty ? 0 : _received;
          initAckOffsets.add(offset);
          responses.add(
            pb.Upload_Response(
              initAck: pb.Upload_InitAck(uploadId: 'upload-1', receivedBytes: Int64(offset)),
            ),
          );
        } else if (item.hasChunk()) {
          final index = chunkIndex++;
          final size = item.chunk.data.length;
          if (holdChunkAcks) return;
          if (skipChunkAckAtIndex == index) {
            skipChunkAckAtIndex = null;
            return;
          }
          () async {
            await gate('chunk$index');
            _received += size;
            chunks.add(size);
            attemptChunks.add(size);
            if (!responses.isClosed) responses.add(pb.Upload_Response(chunkAck: pb.Upload_ChunkAck(receivedBytes: Int64(_received))));
          }();
        } else if (item.hasDone()) {
          responses.add(pb.Upload_Response(completeAck: pb.Upload_CompleteAck(receivedBytes: Int64(_received))));
          responses.close();
        }
      },
      onDone: () {
        chunksByAttempt.add(attemptChunks);
        responses.close();
      },
    );
    return FakeUploadResponseStream(responses.stream);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeUploadResponseStream implements ResponseStream<pb.Upload_Response> {
  final Stream<pb.Upload_Response> _stream;
  const FakeUploadResponseStream(this._stream);

  @override
  StreamSubscription<pb.Upload_Response> listen(
    void Function(pb.Upload_Response event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => _stream.listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class CdnAuth implements Auth {
  @override
  final models.Session session;
  const CdnAuth(this.session);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class CdnCrypto implements Crypto {
  @override
  final FileEncryptor fileEncryptor;
  const CdnCrypto(this.fileEncryptor);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class CdnRepositories implements Repositories {
  @override
  final Downloads downloads;
  @override
  final Uploads uploads;
  @override
  late final DataUsageRepository dataUsage = CdnDataUsage();
  CdnRepositories(this.downloads, this.uploads);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class CdnDataUsage implements DataUsageRepository {
  @override
  Future<void> addTraffic(Map<(models.NetworkKind, models.TrafficCategory), models.TrafficCounter> usage) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class LoopbackHttpOverrides extends HttpOverrides {}

final class CdnUtils implements Utils {
  @override
  String bytesToHex(Uint8List bytes) => bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
