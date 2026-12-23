import 'dart:async';

import 'dart:typed_data';

import 'package:grpc/grpc.dart' show CallOptions;
import 'package:pqcrypto/pqcrypto.dart';

import '../api.dart';
import '../cubit/auth/server_key.dart';
import '../di.dart';
import '../logger.dart';
import '../models.dart' as models;
import '../protobuf.dart';

// Общая часть обмена ключом сессии (вход, модерация магазина, пересоздание —
// протокол один и тот же, план 33):
//
// 1. `META_DATA_INFO` и сверка отпечатка ML-DSA-ключа сервера с закреплённым
//    (serverKeyTrusted) — посредник с подставным ключом дальше не идёт.
// 2. Две свежие пары ML-KEM-768 (ключ и соль).
// 3. Проверка обеих подписей ML-DSA-65 шифротекстов и декапсуляция.
//
// До этого шага она продублирована в AuthLoginCompleter и в кубите модерации
// магазина; пересоздание ключа (SessionKeyRotation) использует те же шаги
// с `SESSION_KEY_ROTATE` вместо `AUTH_CONFIRMATION`.

/// Ошибки общего обмена. Вызывающий переводит их в свой канал ошибок (вход —
/// в итог-кортеж, кубиты — в emit), поэтому [error] — готовый i18n-ключ или
/// текст gRPC-ошибки, как их показывают сегодня.
class SessionKeyExchangeError implements Exception {
  const SessionKeyExchangeError(this.error);

  final String error;

  @override
  String toString() => "session key: exchange error: $error";
}

/// Отпечаток ключа сервера не сошёлся с закреплённым.
class ServerKeyMismatchError implements Exception {
  const ServerKeyMismatchError();

  @override
  String toString() => "session key: server key mismatch";
}

/// Подписи шифротекстов не сошлись с ключом из `META_DATA_INFO`.
class SessionKeySignatureError implements Exception {
  const SessionKeySignatureError();

  @override
  String toString() => "session key: signature verification failed";
}

/// Свежие пары ML-KEM-768: приватные остаются у клиента до декапсуляции,
/// публичные едут серверу.
typedef SessionKeyPairs = ({
  List<int> publicKeySharedKey,
  List<int> publicKeySalt,
  List<int> privateKeySharedKey,
  List<int> privateKeySalt,
});

/// Шаг 1: `META_DATA_INFO` и сверка отпечатка. Возвращает публичный
/// ML-DSA-ключ сервера, которым он подписывает шифротексты ответа.
/// Бросает [SessionKeyExchangeError] (сервер недоступен) и
/// [ServerKeyMismatchError].
Future<Uint8List> sessionServerPublicKey() async {
  final api = getIt.get<API>();

  late Message metaDataResponse;
  final metaDataGrpcError = await api.call(() async {
    // Явный дедлайн: без него зависший запрос блокировал бы Subscribe и все
    // отправки за барьером пересоздания.
    metaDataResponse = await api.client.unary(
      Message(messageType: MessageType.META_DATA_INFO),
      options: CallOptions(timeout: const Duration(seconds: 30)),
    );
  }, retryTransient: true);

  if (metaDataGrpcError.status == APIStatus.error) {
    throw SessionKeyExchangeError(metaDataGrpcError.error);
  }

  final metaData = MetadataInfo_Response.fromBuffer(metaDataResponse.message);
  // Чужой ключ — дальше не идём: сессия входа не уходит посреднику.
  if (!await serverKeyTrusted(metaData.mldsa.publicKey)) {
    throw const ServerKeyMismatchError();
  }

  return Uint8List.fromList(metaData.mldsa.publicKey);
}

/// Шаг 2: две свежие пары ML-KEM-768 (ключ и соль).
SessionKeyPairs generateSessionKeyPairs() {
  final kem = PqcKem.kyber768;
  final (publicKeySharedKey, privateKeySharedKey) = kem.generateKeyPair();
  final (publicKeySalt, privateKeySalt) = kem.generateKeyPair();

  return (
    publicKeySharedKey: publicKeySharedKey,
    publicKeySalt: publicKeySalt,
    privateKeySharedKey: privateKeySharedKey,
    privateKeySalt: privateKeySalt,
  );
}

/// Шаг 3: проверяет обе подписи ML-DSA-65 шифротекстов ключом из шага 1 и
/// декапсулирует. `MlDsa.verify` не бросает — false на любом мусорном входе.
/// Бросает [SessionKeySignatureError].
({List<int> sharedKey, List<int> sharedSalt}) completeSessionKeyExchange({
  required Uint8List serverPublicKey,
  required SessionKeyPairs pairs,
  required List<int> ciphertextSharedKey,
  required List<int> signatureSharedKey,
  required List<int> ciphertextSalt,
  required List<int> signatureSalt,
}) {
  final logger = getIt.get<Logger>();
  final kem = PqcKem.kyber768;
  final mlDsa65 = DilithiumParams.mlDsa65;

  final checkSharedKey = MlDsa.verify(
    serverPublicKey,
    Uint8List.fromList(ciphertextSharedKey),
    Uint8List.fromList(signatureSharedKey),
    mlDsa65,
  );

  final checkSalt = MlDsa.verify(serverPublicKey, Uint8List.fromList(ciphertextSalt), Uint8List.fromList(signatureSalt), mlDsa65);

  if (!checkSharedKey || !checkSalt) {
    logger.error('mlkem ciphertext signature verification failed');
    throw const SessionKeySignatureError();
  }

  return (
    sharedKey: kem.decapsulate(Uint8List.fromList(pairs.privateKeySharedKey), Uint8List.fromList(ciphertextSharedKey)),
    sharedSalt: kem.decapsulate(Uint8List.fromList(pairs.privateKeySalt), Uint8List.fromList(ciphertextSalt)),
  );
}

/// Источник времени — заменяется в тестах.
typedef SessionKeyClock = DateTime Function();

/// Чистая логика пересоздания ключа сессии (план 33): решает, пора ли
/// ([shouldRotate]), и ведёт не больше одной попытки одновременно ([run]).
/// Сам обмен — [rotate]; null в ответе — неудача (нет сети, ошибка сервера,
/// плохая подпись): клиент остаётся на текущем ключе и повторяет при
/// следующем открытии стрима, разлогина не бывает. Между попытками — не
/// меньше [pause] (час).
///
/// Пока попытка идёт, отправка ждёт её завершения (барьер): запрос, ушедший
/// под старым ключом по стриму, чей `Subscribe` уйдёт уже новым ключом,
/// получит ответ, который клиент после переключения не откроет — [busy]
/// отдаёт завершающееся future, пока попытка не кончилась.
class SessionKeyRotation {
  SessionKeyRotation({required this.rotate, required this.days, this.clock = DateTime.now, this.pause = const Duration(hours: 1)});

  /// Сам обмен: запрос `SESSION_KEY_ROTATE`, запись ключа, возвращение сессии
  /// с новым ключом; null — неудача (клиент остаётся на текущем ключе).
  final Future<models.Session?> Function() rotate;

  /// Срок жизни ключа в днях ([Settings.sessionKeyRotationDays]); 0 и меньше —
  /// пересоздание по сроку выключено (остаётся debug-переключатель). Меняется
  /// с сервером ([ClientConfigSync]) — владелец объекта перечитывает и
  /// присваивает при каждой попытке.
  int days;

  final SessionKeyClock clock;
  final Duration pause;

  DateTime? _lastAttempt;
  bool _running = false;
  Completer<void>? _barrier;

  /// Ключ старше [days] дней — пора. Время создания ключа —
  /// [models.Session.keyCreatedAt] (`keyCreateAt`, для ключа от входа —
  /// `createAt`).
  bool due(models.Session? session) {
    if (days <= 0) return false;
    final createdAt = session?.keyCreatedAt;
    if (createdAt == null) return false;
    return clock().difference(createdAt) >= Duration(days: days);
  }

  /// Пора ли пересоздавать: срок наступил ([due]) или [force] (debug-
  /// переключатель принудительного пересоздания — срок не ждёт, но пауза и
  /// одиночность честные); попытка не идёт и с прошлой прошло не меньше
  /// [pause].
  bool shouldRotate(models.Session? session, {bool force = false}) {
    if (_running) return false;
    if (_lastAttempt != null && clock().difference(_lastAttempt!) < pause) return false;
    return force || due(session);
  }

  /// Сколько осталось до конца паузы после последней попытки; null — паузы
  /// нет (попыток не было или пауза прошла). Владелец ставит на этот срок
  /// таймер, чтобы не дёргать стрим впустую после неудачной попытки.
  Duration? cooldownRemaining() {
    final last = _lastAttempt;
    if (last == null) return null;
    final left = pause - clock().difference(last);
    return left > Duration.zero ? left : null;
  }

  /// Проводит попытку, если пора; иначе молча возвращается. Пока попытка
  /// идёт, повторный [run] присоединяется к ней (второе открытие стрима
  /// подписывается уже новым ключом, а не отправляет Subscribe старым).
  /// Никогда не бросает: неудача — [rotate] вернул null или бросил,
  /// состояние не меняется, повтор — после [pause].
  Future<void> run(models.Session? session, {bool force = false}) async {
    if (_running) return _barrier?.future ?? Future.value();
    if (!shouldRotate(session, force: force)) return;

    _running = true;
    final barrier = Completer<void>();
    _barrier = barrier;
    _lastAttempt = clock();
    try {
      await rotate();
    } catch (error, stackTrace) {
      getIt.get<Logger>().handle(error, stackTrace, "session key: rotation attempt failed");
    } finally {
      _running = false;
      barrier.complete();
    }
  }

  /// Барьер отправки: пока попытка идёт — незавершённое future; когда не идёт
  /// — уже завершённое.
  Future<void> get busy => _barrier?.future ?? Future.value();
}
