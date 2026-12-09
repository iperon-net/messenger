import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/helpers.dart';
import 'package:fixnum/fixnum.dart';
import 'package:grpc/grpc.dart';
import 'package:path/path.dart' as p;

import 'api.dart';
import 'chats/chats_media.dart' show chatMediaFolder;
import 'auth.dart';
import 'crypto.dart';
import 'di.dart';
import 'logger.dart';
import 'network_usage.dart';
import 'models.dart' as models;
import 'protobuf.dart';
import 'repositories.dart';
import 'utils.dart';
import 'account_scope.dart';

/// Ошибка загрузки/подтверждения файла, не сведённая к обычному
/// [APICallStatus] (например, обрыв сырого стрима `Upload` до `CompleteAck`,
/// который на gRPC-уровне не всегда даёт осмысленный `GrpcError`).
class UploadException implements Exception {
  final String message;
  const UploadException(this.message);

  @override
  String toString() => 'UploadException: $message';
}

/// Загрузку отменил вызывающий код (`isCancelled` у [CDNManager.uploadFile]) —
/// не ретраится.
class UploadCancelledException implements Exception {
  const UploadCancelledException();

  @override
  String toString() => 'UploadCancelledException';
}

/// Сигнал вызывающего кода «прервать текущую попытку стрима `Upload`» —
/// например, при смене сетевого пути (LTE↔Wi-Fi): старый сокет мог остаться
/// «полумёртвым». В отличие от [UploadCancelledException] (отмена
/// пользователем: без ретраев и с удалением локального состояния загрузки)
/// аборт — обычная сетевая неудача попытки: [CDNManager.uploadFile] ретраит её
/// как обычно и докачивает с offset уже на новом сетевом пути.
class UploadAbort {
  Completer<void> _completer = Completer<void>();

  /// Прервать текущую попытку (повторные вызовы без эффекта до [reset]).
  void abort() {
    if (!_completer.isCompleted) _completer.complete();
  }

  /// Прервана ли текущая попытка.
  bool get isAborted => _completer.isCompleted;

  /// Сбросить сигнал: ретрай стартует «на новом сетевом пути» чистым, новая
  /// смена сети прервёт его заново. Вызывает [CDNManager] между попытками.
  void reset() {
    if (_completer.isCompleted) _completer = Completer<void>();
  }

  Future<void> get _future => _completer.future;
}

/// Сервер больше не знает `uploadID` (рестарт сервера — реестр загрузок в
/// памяти — или истёк TTL недокачанной): начинать заново.
class _UploadExpiredException implements Exception {
  const _UploadExpiredException();
}

/// Фатальная (не-транзиентная) ошибка скачивания/расшифровки файла: сервер
/// вернул осмысленный отказ (4xx), не сошёлся хеш ciphertext или провалилась
/// AEAD-проверка при расшифровке. В отличие от сетевого обрыва повтор тут не
/// поможет, поэтому [CDNManager.download] такие ошибки не ретраит, а пробрасывает
/// сразу.
class DownloadException implements Exception {
  final String message;

  /// HTTP-код отказа CDN (4xx), если ошибка — ответ сервера.
  final int? statusCode;
  const DownloadException(this.message, {this.statusCode});

  @override
  String toString() => 'DownloadException: $message';
}

/// `CDNManager` — этапы 1+2 загрузки больших зашифрованных на клиенте
/// медиафайлов (см. `docs/plans/client-media-upload-stage-1-2.md` и, на
/// сервере, `docs/plans/breezy-uploading-courier.md` /
/// `docs/plans/shimmying-tumbling-owl.md` в репозитории `iperon`).
///
/// Намеренно отдельный класс, а не часть [API]: у `Upload` свой gRPC-метод и
/// свой жизненный цикл на файл (открывается/закрывается на каждую попытку
/// загрузки), в отличие от одного долгоживущего персистентного стрима,
/// которым управляет `API`.
///
/// Домено-нейтрален: отдаёт наружу только `CDN` (`cdn_id`/`url`/обёрнутый
/// ключ) — привязку к конкретной сущности (аватарка, вложение в чат и т.п.)
/// делает вызывающий код, когда такая сущность появится (см. "Заметки на
/// будущее" в `shimmying-tumbling-owl.md`).
/// Папка непрозрачных загрузок (файлы секретных чатов): [CDNManager.uploadFile]
/// с этой папкой не отдаёт ключ серверу (`UploadConfirm.opaque`), а
/// возвращённый [models.CDN] несёт ключ и соль локально.
const secretMediaFolder = 'secret';

class CDNManager {
  /// Аккаунт этого сервиса (создаётся в его scope) — для счётчиков трафика.
  final AccountScope _scope = AccountScope.current;
  final logger = getIt.get<Logger>();
  final api = getIt.get<API>();
  final crypto = getIt.get<Crypto>();
  final auth = getIt.get<Auth>();
  final repositories = getIt.get<Repositories>();
  final utils = getIt.get<Utils>();

  /// Максимум подряд идущих попыток переоткрыть стрим `Upload` **без прогресса**
  /// (оффсет докачки не сдвинулся), прежде чем пробросить ошибку вызывающему
  /// коду. Попытки, в которых оффсет вырос, счётчик сбрасывают — заливка,
  /// которую сеть/прокси рвёт регулярно, но которая каждый раз продвигается,
  /// дойдёт до конца перезапусками стрима (см. [uploadFile]). У скачивания
  /// [download] тот же лимит применяется как обычное число сетевых ретраев.
  static const int _maxStreamAttempts = 3;

  /// Сколько ждать очередного ответа сервера (`InitAck`/`ChunkAck`/
  /// `CompleteAck`), прежде чем считать попытку зависшей. «Полумёртвый» сокет
  /// (типично — iOS сменил сетевой путь, LTE↔Wi-Fi) может бесконечно не
  /// отвечать и не бросать исключений: без таймаута стрим висит, а UI стоит на
  /// «0 из N КБ» (план `09-photo-upload-speed`). С запасом под медленный
  /// аплинк: 256 КБ чанк на EDGE едет секунд двадцать. Переопределяется в
  /// тестах.
  Duration ackTimeout = const Duration(seconds: 60);

  /// Пауза между попытками стрима и повторами confirm. Переопределяется в
  /// тестах.
  Duration retryDelay = const Duration(seconds: 2);

  /// Таймауты скачивания: соединение с CDN, заголовки ответа и пауза между
  /// порциями тела. Тот же «полумёртвый» сокет, что и у загрузки (см.
  /// [ackTimeout]): не отвечает и не рвётся сам, а без таймаута проход висел бы
  /// вечно — автозагрузка вложений идёт по три файла, и три таких останавливают
  /// её до перезапуска приложения. По таймауту — обычная сетевая неудача
  /// попытки: [download] ретраит и докачивает с полученного места. Как у gRPC
  /// (`API`): 30 с. Переопределяются в тестах.
  Duration connectTimeout = const Duration(seconds: 30);
  Duration responseTimeout = const Duration(seconds: 30);
  Duration stallTimeout = const Duration(seconds: 30);

  /// Число автоматических повторов `UPLOAD_CONFIRM` при транзиентном обрыве
  /// соединения — сервер temp-файл не трогает до успешного confirm (см.
  /// `shimmying-tumbling-owl.md`), поэтому повтор безопасен и не требует
  /// повторной заливки файла.
  static const int _maxConfirmAttempts = 3;

  /// gRPC-коды, при которых имеет смысл повторить `UPLOAD_CONFIRM` — обрыв
  /// соединения/таймаут, а не осмысленный отказ сервера (тот же confirm с теми
  /// же данными не станет валиднее от повтора, например `InvalidArgument`,
  /// `NotFound`, `PermissionDenied`).
  static const Set<int> _transientStatusCodes = {StatusCode.unavailable, StatusCode.unknown, StatusCode.deadlineExceeded};

  /// Шифрует [file] на клиенте, заливает с докачкой (этап 1) и подтверждает
  /// загрузку (этап 2). Резюмирует уже поставленную в очередь, но не
  /// подтверждённую загрузку того же [file.path] — при повторном вызове (тот
  /// же локальный файл) новые `fileKey`/`hkdfSalt` не генерируются.
  ///
  /// [onProgress] — необязательный колбэк (уже посланные/подтверждённые
  /// сервером байты шифротекста, полный размер шифротекста) для UI-прогресса.
  /// Пишет [bytes] во временный файл и заливает его через [uploadFile] — для
  /// вызывающего кода, у которого данные уже в памяти (обрезанный аватар и
  /// т.п.), а не на диске. Расширение [extension] (без точки) идёт в имя temp-
  /// файла.
  Future<models.CDN> uploadBytes({
    required Uint8List bytes,
    required String folder,
    required String contentType,
    CdnKind kind = CdnKind.CDN_KIND_UNSPECIFIED,
    String extension = 'bin',
    void Function(int sentBytes, int totalBytes)? onProgress,
  }) async {
    final tmpFile = await File(
      p.join(Directory.systemTemp.path, 'upload_${DateTime.now().millisecondsSinceEpoch}.$extension'),
    ).writeAsBytes(bytes, flush: true);

    try {
      return await uploadFile(file: tmpFile, folder: folder, contentType: contentType, kind: kind, onProgress: onProgress);
    } finally {
      // Temp-файл нужен только на время заливки (uploadFile читает его с диска
      // при докачке), поэтому чистим и после успеха, и после ошибки.
      try {
        await tmpFile.delete();
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
    }
  }

  ///
  /// [isCancelled] — опрашивается между чанками: `true` — бросить
  /// [UploadCancelledException] (без ретраев; серверный temp-файл истечёт по TTL).
  ///
  /// [chatID] — чат вложения (id списка): засеянный файл кэша сразу
  /// привязан к нему («Использование памяти»).
  ///
  /// [kind] — назначение файла для записи на сервере (вложение / превью /
  /// аватар; отчёты по месту). В состоянии загрузки не хранится: докачку
  /// после перезапуска снова запускает тот же вызывающий код.
  Future<models.CDN> uploadFile({
    required File file,
    required String folder,
    required String contentType,
    CdnKind kind = CdnKind.CDN_KIND_UNSPECIFIED,
    void Function(int sentBytes, int totalBytes)? onProgress,
    bool Function()? isCancelled,
    String chatID = '',
    UploadAbort? abort,
  }) async {
    try {
      return await _uploadFile(
        file: file,
        folder: folder,
        contentType: contentType,
        kind: kind,
        onProgress: onProgress,
        isCancelled: isCancelled,
        chatID: chatID,
        abort: abort,
      );
    } on _UploadExpiredException {
      // Сервер потерял недокачанную/неподтверждённую загрузку — один раз
      // начинаем с нуля (новые ключ и uploadID).
      final stale = await repositories.uploads.getByFilePath(file.path);
      if (stale != null) await repositories.uploads.delete(stale.localID);
      try {
        return await _uploadFile(
          file: file,
          folder: folder,
          contentType: contentType,
          kind: kind,
          onProgress: onProgress,
          isCancelled: isCancelled,
          chatID: chatID,
          abort: abort,
        );
      } on _UploadExpiredException {
        throw const UploadException('upload: server lost the upload twice');
      }
    } on UploadCancelledException {
      final stale = await repositories.uploads.getByFilePath(file.path);
      if (stale != null) await repositories.uploads.delete(stale.localID);
      rethrow;
    }
  }

  Future<models.CDN> _uploadFile({
    required File file,
    required String folder,
    required String contentType,
    required CdnKind kind,
    void Function(int sentBytes, int totalBytes)? onProgress,
    bool Function()? isCancelled,
    String chatID = '',
    UploadAbort? abort,
  }) async {
    final watch = Stopwatch()..start();
    var state = await _resolveUploadState(file: file, folder: folder, contentType: contentType);

    // Считаем не общее число попыток, а число подряд идущих попыток БЕЗ
    // прогресса: некоторые сети/прокси рвут стрим `Upload` регулярно (например,
    // лимит на стриминговый body каждые ~N КБ), но докачка при этом каждый раз
    // продвигается вперёд. Пока оффсет растёт — продолжаем (заливка дойдёт до
    // конца перезапусками стрима); сдаёмся, только если стрим падает
    // [_maxStreamAttempts] раз подряд, не сдвинув оффсет ни на байт.
    var maxReceived = 0;
    var stalledAttempts = 0;

    for (;;) {
      // Аборт одноразовый: каждая попытка стартует чистой, новая смена сети
      // прервёт её заново (см. [UploadAbort.reset]) — в том числе первая
      // попытка следующего файла, если смена сети случилась во время confirm
      // предыдущего.
      abort?.reset();
      final receivedBefore = maxReceived;
      try {
        state = await _runUploadStream(
          state,
          isCancelled: isCancelled,
          abort: abort,
          onProgress: (sentBytes, totalBytes) {
            if (sentBytes > maxReceived) maxReceived = sentBytes;
            onProgress?.call(sentBytes, totalBytes);
          },
        );
        break;
      } on UploadCancelledException {
        rethrow;
      } catch (error, stackTrace) {
        if (error is GrpcError && error.code == StatusCode.notFound && state.uploadID != null) {
          throw const _UploadExpiredException();
        }
        logger.handle(error, stackTrace);

        if (maxReceived > receivedBefore) {
          // Стрим оборвался, но докачка продвинулась — обрыв не считаем
          // «застреванием», сбрасываем счётчик и продолжаем.
          stalledAttempts = 0;
        } else {
          stalledAttempts++;
          if (stalledAttempts >= _maxStreamAttempts) {
            rethrow;
          }
        }

        await Future.delayed(retryDelay * (stalledAttempts + 1));

        // Между попытками мог сохраниться uploadID (первая попытка успела
        // получить InitAck перед обрывом) — перечитываем состояние, чтобы
        // докачка стартовала не с нуля.
        final reloaded = await repositories.uploads.getByLocalID(state.localID);
        if (reloaded == null) {
          throw const UploadException('upload: local state disappeared between retries');
        }
        state = reloaded;
      }
    }

    final cdn = await _confirm(state, kind);

    logger.info(
      'upload: file ${p.basename(file.path)} ${state.fileSize ~/ 1024}KB in ${(watch.elapsedMilliseconds / 1000).toStringAsFixed(1)}s',
    );

    // Plaintext уже лежит на устройстве — засеиваем им media-кэш, чтобы
    // последующий download(cdn) для только что залитого файла (аватарка и т.п.)
    // был cache-hit без сети и без расшифровки.
    await _seedDownloadCache(file: file, cdn: cdn, chatID: chatID);

    return cdn;
  }

  /// Кладёт plaintext только что залитого [file] в media-кэш как готовый
  /// результат скачивания [cdn] (строка `downloads` со статусом `ready`).
  /// Best-effort: ошибка кэширования не должна валить успешный аплоад, поэтому
  /// глотается в лог.
  Future<void> _seedDownloadCache({required File file, required models.CDN cdn, String chatID = ''}) async {
    try {
      if (await _downloadState(cdn.cdnID) != null) {
        return;
      }

      final target = File(await _targetPath(cdn));
      await file.copy(target.path);

      final cdnHex = utils.bytesToHex(cdn.cdnID);
      final mediaDir = await _mediaDir();
      final plaintextSize = await file.length();

      await repositories.downloads.create(
        models.DownloadState(
          cdnID: cdn.cdnID,
          url: cdn.url,
          // Времянник ciphertext для сида не нужен, но путь держим консистентным
          // с download-флоу — вдруг файл кэша потом удалят и потребуется перекачка.
          tmpPath: p.join(mediaDir.path, '.part', '$cdnHex.part'),
          targetPath: target.path,
          encryptionKey: cdn.encryptionKey,
          hkdfSalt: cdn.hkdfSalt,
          contentType: cdn.contentType,
          hashSumEncrypted: cdn.hashSumEncrypted,
          // Полный размер ciphertext известен и без сети — чтобы cache-hit
          // отдавал корректный total в onProgress.
          cipherSize: crypto.fileEncryptor.totalCipherSize(plaintextSize),
          receivedBytes: 0,
          status: models.DownloadStatus.ready,
          createdAt: DateTime.now(),
        ),
        chatID: chatID,
      );
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  Future<models.UploadState> _resolveUploadState({required File file, required String folder, required String contentType}) async {
    final existing = await repositories.uploads.getByFilePath(file.path);
    if (existing != null) {
      return existing;
    }

    final fileSize = await file.length();

    final state = models.UploadState(
      localID: randomBytesAsHexString(16),
      uploadID: null,
      filePath: file.path,
      fileSize: fileSize,
      fileKey: Uint8List.fromList(crypto.fileEncryptor.generateFileKey()),
      hkdfSalt: Uint8List.fromList(crypto.fileEncryptor.generateHkdfSalt()),
      folder: folder,
      contentType: contentType,
      createdAt: DateTime.now(),
    );

    await repositories.uploads.create(state);
    return state;
  }

  /// Дождаться очередного ответа стрима `Upload`: с таймаутом [timeout]
  /// («полумёртвый» сокет больше не держит заливку вечно — попытка
  /// перезапускается с offset) и с сигналом [abort] (смена сетевого пути —
  /// прервать ожидание сразу, не дожидаясь смерти TCP). Вынесен из
  /// [_runUploadStream] в статический метод без зависимости от gRPC-типов —
  /// чтобы гонять в юнит-тестах.
  static Future<bool> awaitAck(Future<bool> Function() next, {required Duration timeout, required String stage, UploadAbort? abort}) async {
    final move = next().timeout(timeout, onTimeout: () => throw UploadException('upload: stalled waiting $stage ack'));
    if (abort == null) return move;
    await Future.any<void>([move, abort._future]);
    if (abort.isAborted) throw const UploadException('upload: aborted: connectivity changed');
    return move;
  }

  /// Один проход по сырому bidi-стриму `Upload`: `Init` (новая загрузка или
  /// докачка по `state.uploadID`) → чанки → `Done`. Кидает исключение при
  /// любом обрыве до `CompleteAck` (в том числе по таймауту [ackTimeout] или
  /// сигналу [UploadAbort]) — вызывающий код (см. [uploadFile]) решает,
  /// переоткрывать стрим или нет; сама функция стрим не переоткрывает.
  Future<models.UploadState> _runUploadStream(
    models.UploadState state, {
    void Function(int sentBytes, int totalBytes)? onProgress,
    bool Function()? isCancelled,
    UploadAbort? abort,
  }) async {
    final outgoing = StreamController<Upload_Request>();
    final responses = StreamIterator(api.uploadClient.upload(outgoing.stream));
    var completedCleanly = false;

    // Очередной ответ сервера — под watchdog и abort: зависший сокет больше
    // не держит заливку вечно.
    Future<bool> next(String stage) => awaitAck(responses.moveNext, timeout: ackTimeout, stage: stage, abort: abort);

    final watch = Stopwatch()..start();
    try {
      final sessionIDHex = utils.bytesToHex(Uint8List.fromList(auth.session.session));

      outgoing.add(
        Upload_Request(
          init: Upload_Init(
            sessionId: sessionIDHex,
            // Сервер меряет байты потока (шифротекст), а не plaintext —
            // state.fileSize исходного файла тут занизит лимит на 16 байт
            // (AEAD-тег) на каждый чанк и ChunkAck на последнем чанке
            // отклонится как "upload size exceeded".
            fileSize: Int64(crypto.fileEncryptor.totalCipherSize(state.fileSize)),
            resumeUploadId: state.uploadID,
          ),
        ),
      );

      if (!await next('init')) {
        throw const UploadException('upload: stream closed before InitAck');
      }

      final initAck = responses.current.initAck;
      final initMs = watch.elapsedMilliseconds;

      var uploadState = state;
      if (uploadState.uploadID == null) {
        await repositories.uploads.setUploadID(localID: uploadState.localID, uploadID: initAck.uploadId);
        uploadState = uploadState.copyWithUploadID(initAck.uploadId);
      }

      var sentBytes = initAck.receivedBytes.toInt();
      onProgress?.call(sentBytes, uploadState.fileSize);
      final resumedKB = sentBytes ~/ 1024;

      // Трафик: вложения чатов — по типу файла, аватары и прочее — «Прочее».
      final traffic = trafficCategoryFor(
        uploadState.contentType,
        fromChat: uploadState.folder == chatMediaFolder || uploadState.folder == secretMediaFolder,
      );
      final usage = NetworkUsage.of(_scope);

      final startChunkIndex = crypto.fileEncryptor.chunkIndexForReceivedBytes(uploadState.fileSize, sentBytes);

      final chunks = crypto.fileEncryptor.encryptFile(
        file: File(uploadState.filePath),
        fileKey: uploadState.fileKey,
        hkdfSalt: uploadState.hkdfSalt,
        startChunkIndex: startChunkIndex,
      );

      var chunksSent = 0;
      // Строго последовательно: следующий чанк уходит только после ack на
      // предыдущий (сервер пайплайнинг не поддерживает, см. серверный план).
      await for (final cipherChunk in chunks) {
        if (isCancelled?.call() ?? false) throw const UploadCancelledException();
        outgoing.add(Upload_Request(chunk: Upload_Chunk(data: cipherChunk)));
        usage.add(traffic, sent: cipherChunk.length);

        if (!await next('chunk')) {
          throw const UploadException('upload: stream closed mid-chunk');
        }

        sentBytes = responses.current.chunkAck.receivedBytes.toInt();
        chunksSent++;
        onProgress?.call(sentBytes, uploadState.fileSize);
      }

      outgoing.add(Upload_Request(done: Upload_Done()));

      if (!await next('complete')) {
        throw const UploadException('upload: stream closed before CompleteAck');
      }
      // completeAck.receivedBytes == fileSize уже проверен сервером
      // (иначе стрим завершился бы ошибкой InvalidArgument) — дублировать
      // проверку на клиенте незачем.

      completedCleanly = true;
      final cipherKB = crypto.fileEncryptor.totalCipherSize(uploadState.fileSize) ~/ 1024;
      final seconds = watch.elapsedMilliseconds / 1000;
      // Скорость — по байтам этой попытки: докачанные resume-ом байты в сеть
      // текущего прохода не идут и скорость бы завышали.
      final sentKB = cipherKB - resumedKB;
      logger.info(
        'upload: stream ok cipher=${cipherKB}KB resumed=${resumedKB}KB chunks=$chunksSent '
        'init=${initMs}ms total=${watch.elapsedMilliseconds}ms '
        'speed=${seconds > 0 ? (sentKB / seconds).round() : sentKB}KB/s',
      );
      return uploadState;
    } finally {
      await outgoing.close();

      // cancel() шлёт RST_STREAM — уместно только если стрим прервали сами
      // (исключение выше). Звать его и после штатного CompleteAck (сервер уже
      // сам закрыл стрим) — попытка отменить то, что уже полностью завершено
      // по HTTP/2, что как минимум одна реализация трактует как protocol
      // error и рвёт всё gRPC-соединение целиком (включая персистентный
      // Stream API) — именно это било по последующему UPLOAD_CONFIRM.
      if (!completedCleanly) {
        await responses.cancel();
      }
    }
  }

  Future<models.CDN> _confirm(models.UploadState state, CdnKind kind) async {
    final uploadID = state.uploadID;
    if (uploadID == null) {
      throw const UploadException('upload: confirm called before InitAck ever succeeded');
    }

    // Непрозрачная загрузка (секретные чаты): ключ серверу не отдаём — он
    // уйдёт собеседнику внутри зашифрованного сообщения.
    final opaque = state.folder == secretMediaFolder;
    final request = opaque
        ? UploadConfirm_Request(uploadId: uploadID, contentType: state.contentType, opaque: true)
        : UploadConfirm_Request(
            uploadId: uploadID,
            encryptionKey: state.fileKey,
            hkdfSalt: state.hkdfSalt,
            contentType: state.contentType,
            folder: state.folder,
            kind: kind,
          );
    final payload = request.writeToBuffer();

    for (var attempt = 1; ; attempt++) {
      // Confirm — это ещё и синхронная заливка готового файла на S3 на
      // сервере, так что длительность здесь характеризует обе стороны.
      final confirmWatch = Stopwatch()..start();
      final (status, response) = await api.unaryEncodedWithResponse(MessageType.UPLOAD_CONFIRM, payload);

      if (status.status == APIStatus.success && response != null) {
        logger.info('upload: confirm in ${confirmWatch.elapsedMilliseconds}ms');
        var cdn = models.CDN.fromProto(UploadConfirm_Response.fromBuffer(response).cdn);
        // Сервер ключ в ответе не возвращает (в Mongo он уходит обёрнутым) —
        // подставляем свой, локально сгенерированный: он нужен тому, кто
        // отправляет файл дальше (вложения обращений сверяют его на сервере,
        // `internal/services/tickets.go` attach), а для непрозрачных —
        // собеседнику внутри зашифрованного сообщения.
        cdn = cdn.copyWith(encryptionKey: state.fileKey, hkdfSalt: state.hkdfSalt);
        await repositories.uploads.delete(state.localID);
        return cdn;
      }

      // Temp-файл на сервере не тронут (см. shimmying-tumbling-owl.md) —
      // локальную строку не удаляем в любом случае, чтобы вызывающий код мог
      // повторить именно confirm (без повторной заливки файла) даже после
      // исчерпания автоматических попыток здесь.
      if (status.isGrpc && status.statusCode == StatusCode.notFound) throw const _UploadExpiredException();
      final retryable = status.isGrpc && _transientStatusCodes.contains(status.statusCode);
      if (!retryable || attempt >= _maxConfirmAttempts) {
        throw UploadException('upload: confirm failed: $status');
      }

      logger.debug('upload: confirm attempt $attempt failed ($status), retrying');
      await Future.delayed(retryDelay * attempt);
    }
  }

  // --- Скачивание (этап 3) --------------------------------------------------

  /// Как часто (в байтах ciphertext) сбрасывать прогресс докачки в БД: слишком
  /// часто — лишние записи на каждый сетевой чанк, слишком редко — при обрыве
  /// докачаем меньше. 1 MiB — разумный компромисс.
  static const int _downloadPersistInterval = 1024 * 1024;

  /// Активные (ещё не завершённые) закачки по `cdnID` (hex) — дедупликация
  /// одновременных [download] одного и того же файла. Один и тот же аватар при
  /// открытии профиля качают сразу два независимых потребителя стрима: слушатель
  /// `ProfileCubit` (для показа) и `API._handleMessage` (для персиста в БД). Без
  /// дедупликации оба доходят до [_resolveDownloadState] с пустой строкой и оба
  /// делают `INSERT` в `downloads` (PK = `cdnID`) — второй падает на UNIQUE, и
  /// `_handleMessage` не успевает привязать `avatarCdnID` к профилю, из-за чего
  /// cache-hit при следующем открытии больше никогда не срабатывает (аватар
  /// каждый раз тянется по сети заново). Разделяя один `Future`, оба получают
  /// один и тот же результат без гонки и без двойной сетевой закачки.
  final Map<String, Future<File>> _inFlightDownloads = {};

  /// Готовый файл переехал из media-кэша в avatars/ (persistent-скачивание
  /// попало на строку, заведённую без флага): прежний путь недействителен.
  /// Синхронный — держащие пути в памяти (`ChatsRemoteDataSource`) заменяют
  /// их раньше, чем успеет перечитаться список.
  final _relocated = StreamController<({Uint8List cdnID, String path})>.broadcast(sync: true);

  /// Оповещение о переносе готового файла: cdnID и его новый путь.
  Stream<({Uint8List cdnID, String path})> get relocated => _relocated.stream;

  /// Скачивает ciphertext файла [cdn] с CDN (докачка после обрыва + сетевые
  /// ретраи), проверяет целостность по `hashSumEncrypted`, расшифровывает
  /// локально ([Crypto.fileEncryptor]) и возвращает файл plaintext в кэше
  /// приложения (`<cache>/accounts/<accountID>/media/<cdnID>`). Повторный вызов для уже скачанного
  /// [cdn] отдаёт файл из кэша без сети.
  ///
  /// Одновременные вызовы для одного [cdn] дедуплицируются ([_inFlightDownloads]):
  /// разделяют один сетевой проход и один результат. Прогресс при этом получает
  /// только первый вызвавший (его [onProgress]); остальным вернётся готовый файл.
  ///
  /// [onProgress] — необязательный колбэк (скачанные/полные **байты
  /// ciphertext**), симметрично `onProgress` аплоада; фаза расшифровки прогресс
  /// не двигает.
  ///
  /// Бросает [DownloadException] при фатальной ошибке (отказ сервера, битый хеш,
  /// провал расшифровки); сетевые обрывы обрабатывает докачкой и ретраями.
  ///
  /// [refresh] — как получить свежее описание файла у сервера, когда ссылка
  /// больше не открывается ([_staleLinkStatuses]: 403 — истёк срок ссылки с
  /// токеном, 404 / 410 — файл переехал в другое хранилище). Вызывается один
  /// раз за скачивание; `null` — файла больше нет (или нет доступа), тогда
  /// [DownloadException]. Объект в хранилище тот же (тот же `cdnID` и хеш),
  /// поэтому докачка продолжается с того же места.
  ///
  /// [chatID] — чат вложения (id списка; пусто — не из сообщения: аватар и
  /// т.п.): для разбивки «Использования памяти» по чатам и категории трафика.
  Future<File> download({
    required models.CDN cdn,
    void Function(int receivedBytes, int totalBytes)? onProgress,
    Future<models.CDN?> Function()? refresh,
    String chatID = '',
    bool persistent = false,
  }) async {
    final key = utils.bytesToHex(cdn.cdnID);
    final existing = _inFlightDownloads[key];
    if (existing != null) return existing;

    final future = _download(cdn: cdn, onProgress: onProgress, refresh: refresh, chatID: chatID, persistent: persistent);
    _inFlightDownloads[key] = future;
    try {
      return await future;
    } finally {
      _inFlightDownloads.remove(key);
    }
  }

  /// HTTP-коды, при которых ссылка на файл устарела, а не файл пропал:
  /// [download] берёт свежую через `refresh` и повторяет.
  static const Set<int> _staleLinkStatuses = {HttpStatus.forbidden, HttpStatus.notFound, HttpStatus.gone};

  Future<File> _download({
    required models.CDN cdn,
    void Function(int receivedBytes, int totalBytes)? onProgress,
    Future<models.CDN?> Function()? refresh,
    String chatID = '',
    bool persistent = false,
  }) async {
    var state = await _resolveDownloadState(cdn, chatID: chatID, persistent: persistent);

    // Cache-hit: файл уже скачан и расшифрован.
    if (state.status == models.DownloadStatus.ready && state.targetPath != null) {
      final ready = File(state.targetPath!);
      if (await ready.exists()) {
        // Файл старой установки лежит в purgeable media-кэше, а качаем
        // persistent (аватар) — переносим в avatars/ (план 07): системная
        // чистка кэша не должна его терять.
        if (persistent && !state.persistent) {
          state = await _toPersistent(state);
          onProgress?.call(state.cipherSize ?? 0, state.cipherSize ?? 0);
          await repositories.downloads.touch(cdn.cdnID);
          return File(state.targetPath!);
        }
        await repositories.downloads.touch(cdn.cdnID);
        final size = state.cipherSize ?? 0;
        onProgress?.call(size, size);
        return ready;
      }
      // Расшифрованный файл кто-то удалил (система почистила кэш) — качаем
      // заново с нуля. Строку не удаляем, а сбрасываем: на неё ссылается
      // внешний ключ аватаров с каскадом — вместе со строкой удалило бы профиль.
      // Ссылку берём свежую — у сохранённой мог истечь токен.
      await repositories.downloads.restart(cdnID: cdn.cdnID, url: cdn.url, persistent: persistent);
      state = await _resolveDownloadState(cdn, chatID: chatID, persistent: persistent);
    } else if (persistent && !state.persistent) {
      // Строка заведена без флага (недокачанный обрыв до обновления) — дальше
      // ведём как persistent; времянник в media больше не нужен (докачка с нуля).
      await _removeFile(state.tmpPath);
      await repositories.downloads.setPersistent(cdnID: cdn.cdnID, persistent: true);
      state = await _resolveDownloadState(cdn, chatID: chatID, persistent: persistent);
    }
    // После сброса/смены каталога времянник мог переехать в ещё не созданный .part.
    await Directory(p.dirname(state.tmpPath)).create(recursive: true);
    final traffic = trafficCategoryFor(cdn.contentType, fromChat: chatID.isNotEmpty);

    // 1. Закачка ciphertext с докачкой; сетевые обрывы — ретраим, устаревшую
    //    ссылку — один раз меняем на свежую.
    var refreshed = false;
    for (var attempt = 1; ; attempt++) {
      try {
        await _runDownloadPass(state, traffic: traffic, onProgress: onProgress);
        break;
      } catch (error, stackTrace) {
        if (error is DownloadException) {
          if (refresh == null || refreshed || !_staleLinkStatuses.contains(error.statusCode)) rethrow;
          refreshed = true;
          final fresh = await refresh();
          if (fresh == null || utils.bytesToHex(fresh.cdnID) != utils.bytesToHex(cdn.cdnID)) {
            throw DownloadException('download: file is gone (${error.statusCode})', statusCode: error.statusCode);
          }
          logger.info('download: stale link (${error.statusCode}), retrying with a fresh one');
          await repositories.downloads.setUrl(cdnID: cdn.cdnID, url: fresh.url);
          final reloaded = await _downloadState(cdn.cdnID);
          if (reloaded == null) {
            throw const DownloadException('download: local state disappeared after link refresh');
          }
          state = reloaded;
          attempt--;
          continue;
        }

        logger.handle(error, stackTrace);
        if (attempt >= _maxStreamAttempts) {
          throw DownloadException('download: network failure after $attempt attempts: $error');
        }

        await Future.delayed(retryDelay * attempt);

        final reloaded = await _downloadState(cdn.cdnID);
        if (reloaded == null) {
          throw const DownloadException('download: local state disappeared between retries');
        }
        state = reloaded;
      }
    }

    // 2. Целостность ciphertext (URL сам по себе бесполезен без ключа, но хеш
    //    ловит порчу при передаче/хранении до расшифровки).
    final tmp = File(state.tmpPath);
    await _verifyHash(tmp, cdn.hashSumEncrypted);

    // 3. Расшифровка на диск.
    final target = File(await _targetPath(cdn, persistent: state.persistent));
    try {
      await crypto.fileEncryptor.decryptFile(cipherFile: tmp, outFile: target, fileKey: cdn.encryptionKey, hkdfSalt: cdn.hkdfSalt);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      throw DownloadException('download: decryption failed: $error');
    }

    // 4. Финал: времянник больше не нужен, строка остаётся реестром кэша.
    try {
      await tmp.delete();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
    await repositories.downloads.markReady(cdnID: cdn.cdnID, targetPath: target.path);

    return target;
  }

  /// Отдаёт уже скачанный и расшифрованный файл [cdnID] из media-кэша, если он
  /// там есть и лежит на диске (cache-hit **без сети**). Иначе `null` — в
  /// отличие от [download] сюда не ходит в сеть и ничего не качает, поэтому
  /// годится для «показать, если уже есть» (аватар из локального профиля и т.п.).
  Future<File?> cachedFile(Uint8List cdnID) async {
    final state = await _downloadState(cdnID);
    if (state == null || state.status != models.DownloadStatus.ready || state.targetPath == null) {
      return null;
    }
    final file = File(state.targetPath!);
    if (!await file.exists()) return null;
    await repositories.downloads.touch(cdnID);
    return file;
  }

  /// Удаляет файл из кэша скачиваний (строку `downloads`, расшифрованный файл
  /// и недокачанный шифротекст) — на него больше ничто не ссылается
  /// (`ChatsMediaCleanup`). Идущее скачивание не трогаем. `true` — удалён.
  Future<bool> evict(Uint8List cdnID) async {
    if (_inFlightDownloads.containsKey(utils.bytesToHex(cdnID))) return false;
    final state = await _downloadState(cdnID);
    if (state == null) return false;
    await repositories.downloads.delete(cdnID);
    // Только свои файлы кэша — не трогаем ничего вне папок media и avatars.
    final mediaDir = (await _mediaDir()).path;
    final avatarsDir = (await _filesDir(true)).path;
    for (final path in [state.targetPath, state.tmpPath]) {
      if (path == null || path.isEmpty || (!p.isWithin(mediaDir, path) && !p.isWithin(avatarsDir, path))) continue;
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
    }
    return true;
  }

  Future<models.DownloadState> _resolveDownloadState(models.CDN cdn, {String chatID = '', bool persistent = false}) async {
    final existing = await _downloadState(cdn.cdnID);
    if (existing != null) {
      await repositories.downloads.setChatID(cdnID: cdn.cdnID, chatID: chatID);
      return existing;
    }

    final cdnHex = utils.bytesToHex(cdn.cdnID);
    final dir = await _filesDir(persistent);
    final tmpPath = p.join(dir.path, '.part', '$cdnHex.part');
    await Directory(p.dirname(tmpPath)).create(recursive: true);

    final state = models.DownloadState(
      cdnID: cdn.cdnID,
      url: cdn.url,
      tmpPath: tmpPath,
      targetPath: null,
      encryptionKey: cdn.encryptionKey,
      hkdfSalt: cdn.hkdfSalt,
      contentType: cdn.contentType,
      hashSumEncrypted: cdn.hashSumEncrypted,
      cipherSize: null,
      receivedBytes: 0,
      status: models.DownloadStatus.downloading,
      createdAt: DateTime.now(),
      persistent: persistent,
    );

    await repositories.downloads.create(state, chatID: chatID);
    return state;
  }

  /// Один проход закачки ciphertext в `state.tmpPath`. Стартовый оффсет берём из
  /// фактической длины времянника (устойчиво к рассинхрону БД/диска после
  /// обрыва), докачиваем через `Range`. Сетевые обрывы пробрасывает как обычные
  /// исключения (не [DownloadException]) — их ретраит [download]; осмысленный
  /// отказ сервера (4xx) — как [DownloadException] (ретрай бесполезен).
  Future<void> _runDownloadPass(
    models.DownloadState state, {
    required models.TrafficCategory traffic,
    void Function(int receivedBytes, int totalBytes)? onProgress,
  }) async {
    final usage = NetworkUsage.of(_scope);
    final tmp = File(state.tmpPath);
    final uri = Uri.parse(state.url);
    var received = await tmp.exists() ? await tmp.length() : 0;

    final client = HttpClient()..connectionTimeout = connectTimeout;
    try {
      final request = await client.getUrl(uri);
      if (received > 0) {
        request.headers.add(HttpHeaders.rangeHeader, 'bytes=$received-');
      }
      final response = await request.close().timeout(
        responseTimeout,
        onTimeout: () {
          // Соединение рвём сразу: опоздавший ответ уже никому не нужен.
          request.abort();
          throw HttpException('download: no response in $responseTimeout', uri: uri);
        },
      );

      int? total;
      IOSink sink;
      switch (response.statusCode) {
        case HttpStatus.partialContent:
          total = response.contentLength >= 0 ? received + response.contentLength : null;
          sink = tmp.openWrite(mode: FileMode.append);
        case HttpStatus.ok:
          // Сервер проигнорировал Range и отдаёт файл целиком — пишем с нуля.
          received = 0;
          total = response.contentLength >= 0 ? response.contentLength : null;
          sink = tmp.openWrite(mode: FileMode.write);
        default:
          if (response.statusCode >= 500) {
            // 5xx — транзиентно, пусть ретраит download.
            throw HttpException('download: server error ${response.statusCode}', uri: uri);
          }
          throw DownloadException('download: unexpected HTTP status ${response.statusCode}', statusCode: response.statusCode);
      }

      if (total != null) {
        await repositories.downloads.setCipherSize(cdnID: state.cdnID, cipherSize: total);
      }
      onProgress?.call(received, total ?? received);

      // Пауза между порциями тела дольше [stallTimeout] — сокет «полумёртв»:
      // рвём ожидание как сетевой обрыв (докачка с полученного места).
      Stream<List<int>> body = response;
      if (stallTimeout > Duration.zero) {
        body = response.timeout(
          stallTimeout,
          onTimeout: (events) => events.addError(HttpException('download: no data for $stallTimeout', uri: uri)),
        );
      }

      var sincePersist = 0;
      try {
        await for (final chunk in body) {
          sink.add(chunk);
          usage.add(traffic, received: chunk.length);
          received += chunk.length;
          sincePersist += chunk.length;
          if (sincePersist >= _downloadPersistInterval) {
            await sink.flush();
            await repositories.downloads.setReceivedBytes(cdnID: state.cdnID, receivedBytes: received);
            sincePersist = 0;
          }
          onProgress?.call(received, total ?? received);
        }
      } finally {
        await sink.close();
      }

      await repositories.downloads.setReceivedBytes(cdnID: state.cdnID, receivedBytes: received);

      if (total != null && received != total) {
        // Поток закрылся чисто, но короче обещанного — не финальная ошибка,
        // докачаем на следующем проходе (не DownloadException → ретраится).
        throw HttpException('download: incomplete stream ($received/$total bytes)', uri: uri);
      }
    } finally {
      // Соединение больше не нужно (проход — один файл, клиент — свой) — рвём
      // сразу, и «полумёртвый» сокет неудачного прохода не держим. Плавное
      // закрытие на Android оставляло сокет в CLOSE_WAIT до конца процесса —
      // по дескриптору на каждый скачанный файл.
      client.close(force: true);
    }
  }

  /// Стриминговый sha256 по ciphertext-времяннику — сверяем с `hashSumEncrypted`
  /// из `CDN`, не держа файл в памяти целиком.
  Future<void> _verifyHash(File file, Uint8List expected) async {
    final sink = Sha256().newHashSink();
    await for (final chunk in file.openRead()) {
      sink.add(chunk);
    }
    sink.close();
    final hash = await sink.hash();

    if (!_bytesEqual(hash.bytes, expected)) {
      throw const DownloadException('download: ciphertext hash mismatch');
    }
  }

  bool _bytesEqual(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Строка кэша скачиваний [cdnID] с путями в **текущем** каталоге media.
  /// В БД пути абсолютные, а iOS при обновлении приложения (TestFlight / App
  /// Store) переносит контейнер — путь меняется, файлы остаются. Без пересчёта
  /// весь кэш (аватары, вложения) после обновления выглядел бы пустым, а
  /// недокачанное писалось бы в несуществующий каталог.
  Future<models.DownloadState?> _downloadState(Uint8List cdnID) async {
    final state = await repositories.downloads.getByCdnID(cdnID);
    if (state == null) return null;
    final dir = (await _filesDir(state.persistent)).path;
    final tmpPath = p.join(dir, '.part', p.basename(state.tmpPath));
    final target = state.targetPath;
    final targetPath = target == null || target.isEmpty ? target : p.join(dir, p.basename(target));
    if (tmpPath == state.tmpPath && targetPath == state.targetPath) return state;
    await repositories.downloads.setPaths(cdnID: cdnID, tmpPath: tmpPath, targetPath: targetPath);
    return state.withPaths(tmpPath: tmpPath, targetPath: targetPath);
  }

  /// Кэш скачанного — в кэше аккаунта.
  Future<Directory> _mediaDir() => AccountScope.current.cacheSubdir('media');

  /// Каталог расшифрованных файлов: обычные скачивания — в purgeable кэше,
  /// persistent (аватары, план 07) — в данных аккаунта, которые система не
  /// чистит.
  Future<Directory> _filesDir(bool persistent) async => persistent ? AccountScope.current.dataSubdir('avatars') : _mediaDir();

  Future<String> _targetPath(models.CDN cdn, {bool persistent = false}) async {
    final dir = await _filesDir(persistent);
    final cdnHex = utils.bytesToHex(cdn.cdnID);
    return p.join(dir.path, '$cdnHex${_extensionForContentType(cdn.contentType)}');
  }

  /// Готовый файл из media-кэша — в avatars/ (persistent-скачивание попало на
  /// cache-hit старой, non-persistent строки). Переносит файл, поднимает флаг и
  /// пути в БД, оповещает [relocated]; возвращает обновлённое состояние.
  Future<models.DownloadState> _toPersistent(models.DownloadState state) async {
    final avatarsDir = await _filesDir(true);
    final target = File(p.join(avatarsDir.path, p.basename(state.targetPath!)));
    await target.parent.create(recursive: true);
    try {
      await File(state.targetPath!).rename(target.path);
    } on FileSystemException {
      // rename не проходит между каталогами/устройствами — копия + удаление.
      await File(state.targetPath!).copy(target.path);
      await File(state.targetPath!).delete();
    }
    final tmpPath = p.join(avatarsDir.path, '.part', p.basename(state.tmpPath));
    await repositories.downloads.setPaths(cdnID: state.cdnID, tmpPath: tmpPath, targetPath: target.path);
    await repositories.downloads.setPersistent(cdnID: state.cdnID, persistent: true);
    final migrated = await _downloadState(state.cdnID);
    _relocated.add((cdnID: state.cdnID, path: target.path));
    return migrated ?? state;
  }

  /// Удалить файл, если он есть (ошибка — в лог: уборка не должна ломать
  /// скачивание).
  Future<void> _removeFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// Расширение файла (с точкой) по MIME contentType — чтобы системные
  /// вьюеры/шаринг узнавали тип. Неизвестный тип → без расширения.
  String _extensionForContentType(String contentType) {
    switch (contentType.split(';').first.trim().toLowerCase()) {
      case 'image/jpeg':
        return '.jpg';
      case 'image/png':
        return '.png';
      case 'image/gif':
        return '.gif';
      case 'image/webp':
        return '.webp';
      case 'image/heic':
        return '.heic';
      case 'video/mp4':
        return '.mp4';
      case 'video/quicktime':
        return '.mov';
      case 'audio/mpeg':
        return '.mp3';
      case 'audio/aac':
        return '.aac';
      case 'audio/mp4':
      case 'audio/x-m4a':
        return '.m4a';
      case 'application/pdf':
        return '.pdf';
      default:
        return '';
    }
  }
}
