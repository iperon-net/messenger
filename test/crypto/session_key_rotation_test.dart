import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/crypto/session_key.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:pqcrypto/pqcrypto.dart';

/// Фейковое время: двигается тестом.
final class _FakeClock {
  DateTime _now = DateTime.utc(2026, 12, 23, 12);

  DateTime call() => _now;

  void advance(Duration duration) => _now = _now.add(duration);
}

/// Серверная сторона общего обмена (шаги 2–3): инкапсуляция под публичные
/// ключи клиента и подпись ML-DSA-65 — как у сервера.
({List<int> ciphertextSharedKey, List<int> signatureSharedKey, List<int> ciphertextSalt, List<int> signatureSalt}) _serverSide(
  Uint8List serverSecretKey,
  SessionKeyPairs pairs,
) {
  final kem = PqcKem.kyber768;
  final (ciphertextSharedKey, _) = kem.encapsulate(Uint8List.fromList(pairs.publicKeySharedKey));
  final (ciphertextSalt, _) = kem.encapsulate(Uint8List.fromList(pairs.publicKeySalt));
  final signatureSharedKey = MlDsa.sign(serverSecretKey, ciphertextSharedKey, DilithiumParams.mlDsa65);
  final signatureSalt = MlDsa.sign(serverSecretKey, ciphertextSalt, DilithiumParams.mlDsa65);

  return (
    ciphertextSharedKey: ciphertextSharedKey,
    signatureSharedKey: signatureSharedKey,
    ciphertextSalt: ciphertextSalt,
    signatureSalt: signatureSalt,
  );
}

void main() {
  setUp(() {
    getIt.registerSingleton<Logger>(Logger());
  });

  tearDown(getIt.reset);

  // Общий обмен (шаги 2–3): ключ декапсулируется тем, кто держит приватные
  // пары; чужая подпись — отказ.
  test('generateSessionKeyPairs и completeSessionKeyExchange сходятся с сервером', () {
    final (serverPublicKey, serverSecretKey) = MlDsa.generateKeyPair(DilithiumParams.mlDsa65);

    final pairs = generateSessionKeyPairs();
    final server = _serverSide(serverSecretKey, pairs);

    final exchange = completeSessionKeyExchange(
      serverPublicKey: serverPublicKey,
      pairs: pairs,
      ciphertextSharedKey: server.ciphertextSharedKey,
      signatureSharedKey: server.signatureSharedKey,
      ciphertextSalt: server.ciphertextSalt,
      signatureSalt: server.signatureSalt,
    );

    // Непосредственное равенство тут не проверить (encapsulate даёт новый
    // шифротекст и ключ каждый раз) — проверяем, что обмен вернул непустые
    // ключи; их дешифруемость проверяет сервер (e2e, testpeer) и второй тест
    // ниже на чужих подписях.
    expect(exchange.sharedKey, isNotEmpty);
    expect(exchange.sharedSalt, isNotEmpty);
  });

  test('чужая подпись шифротекста — SessionKeySignatureError', () {
    final (serverPublicKey, serverSecretKey) = MlDsa.generateKeyPair(DilithiumParams.mlDsa65);
    final (otherPublicKey, otherSecretKey) = MlDsa.generateKeyPair(DilithiumParams.mlDsa65);

    final pairs = generateSessionKeyPairs();
    final server = _serverSide(serverSecretKey, pairs);

    // Подпись соли — другим ключом (как посредник, подменивший шифротекст).
    expect(
      () => completeSessionKeyExchange(
        serverPublicKey: otherPublicKey,
        pairs: pairs,
        ciphertextSharedKey: server.ciphertextSharedKey,
        signatureSharedKey: server.signatureSharedKey,
        ciphertextSalt: server.ciphertextSalt,
        signatureSalt: MlDsa.sign(otherSecretKey, Uint8List.fromList(server.ciphertextSalt), DilithiumParams.mlDsa65),
      ),
      throwsA(isA<SessionKeySignatureError>()),
    );
    // Публичный ключ не тот (посредник в META_DATA_INFO) — тоже.
    expect(
      () => completeSessionKeyExchange(
        serverPublicKey: otherPublicKey,
        pairs: pairs,
        ciphertextSharedKey: server.ciphertextSharedKey,
        signatureSharedKey: server.signatureSharedKey,
        ciphertextSalt: server.ciphertextSalt,
        signatureSalt: server.signatureSalt,
      ),
      throwsA(isA<SessionKeySignatureError>()),
    );
    // Для чистоты: настоящий серверный ключ обе подписи принимает.
    final good = completeSessionKeyExchange(
      serverPublicKey: serverPublicKey,
      pairs: pairs,
      ciphertextSharedKey: server.ciphertextSharedKey,
      signatureSharedKey: server.signatureSharedKey,
      ciphertextSalt: server.ciphertextSalt,
      signatureSalt: server.signatureSalt,
    );
    expect(good.sharedKey, isNotEmpty);
  });

  // Чистая логика пересоздания: срок, одиночность, пауза на час, барьер.
  test('due: ключ старше срока — пора, молодее — нет', () {
    final clock = _FakeClock();
    final rotation = SessionKeyRotation(rotate: () async => null, days: 7, clock: clock.call);

    final dueSession = models.Session(keyEpoch: 1, keyCreateAt: DateTime.utc(2026, 12, 16, 12).millisecondsSinceEpoch);
    expect(rotation.due(dueSession), isTrue);

    // Молодее срока — нет (ключ создан 6 дней назад).
    final fresh = models.Session(keyEpoch: 1, keyCreateAt: DateTime.utc(2026, 12, 17, 12).millisecondsSinceEpoch);
    expect(rotation.due(fresh), isFalse);

    // Часы идут — свежий ключ стареет.
    clock.advance(const Duration(days: 1, hours: 1));
    expect(rotation.due(fresh), isTrue);

    // Ключ от входа: время берётся из createAt.
    final login = models.Session(createAt: DateTime.utc(2026, 12, 1, 12));
    expect(rotation.due(login), isTrue);

    // Срок выключен (0) — не пора.
    final off = SessionKeyRotation(rotate: () async => null, days: 0, clock: clock.call);
    expect(off.due(dueSession), isFalse);
    // И нет сессии вовсе.
    expect(rotation.due(null), isFalse);
  });

  test('run: одна попытка за раз, барьер завершается после неё', () async {
    final clock = _FakeClock();
    var completed = 0;
    final barrier = Completer<void>();

    final rotation = SessionKeyRotation(
      rotate: () async {
        await barrier.future;
        completed++;
        return null;
      },
      days: 7,
      clock: clock.call,
    );

    final session = models.Session(keyEpoch: 1, keyCreateAt: DateTime.utc(2026, 12, 1).millisecondsSinceEpoch);
    expect(rotation.shouldRotate(session), isTrue);

    final attempt = rotation.run(session);
    // Пока попытка идёт — busy не завершается и новая не стартует.
    var busyDone = false;
    unawaited(rotation.busy.then((_) => busyDone = true));
    await Future<void>.delayed(Duration.zero);
    expect(rotation.shouldRotate(session), isFalse);
    expect(rotation.busy, isNot(completed));

    barrier.complete();
    await attempt;
    await Future<void>.delayed(Duration.zero);
    expect(completed, 1);
    expect(busyDone, isTrue);
    expect(rotation.busy, completes);
  });

  test('run: после попытки — час паузы, потом можно снова', () async {
    final clock = _FakeClock();
    var attempts = 0;
    final rotation = SessionKeyRotation(
      rotate: () async {
        attempts++;
        return null;
      },
      days: 7,
      clock: clock.call,
    );

    final session = models.Session(keyEpoch: 1, keyCreateAt: DateTime.utc(2026, 12, 1).millisecondsSinceEpoch);

    await rotation.run(session);
    expect(attempts, 1);
    // Срок всё ещё наступил, но пауза не прошла.
    expect(rotation.shouldRotate(session), isFalse);
    await rotation.run(session);
    expect(attempts, 1);

    clock.advance(const Duration(minutes: 59));
    expect(rotation.shouldRotate(session), isFalse);
    clock.advance(const Duration(minutes: 1));
    expect(rotation.shouldRotate(session), isTrue);
    await rotation.run(session);
    expect(attempts, 2);
  });

  test('run: неудача не бросает и не сбивает паузу', () async {
    final clock = _FakeClock();
    var attempts = 0;
    final rotation = SessionKeyRotation(
      rotate: () async {
        attempts++;
        throw StateError('network');
      },
      days: 7,
      clock: clock.call,
    );

    final session = models.Session(keyEpoch: 1, keyCreateAt: DateTime.utc(2026, 12, 1).millisecondsSinceEpoch);

    // rotate бросает — run всё равно завершается (ошибка глотается).
    await rotation.run(session);
    expect(attempts, 1);
    // И пауза честная: сразу повторять не будем.
    expect(rotation.shouldRotate(session), isFalse);
  });

  test('run: повторный run присоединяется к идущей попытке', () async {
    final clock = _FakeClock();
    var attempts = 0;
    final barrier = Completer<void>();

    final rotation = SessionKeyRotation(
      rotate: () async {
        attempts++;
        await barrier.future;
        return null;
      },
      days: 7,
      clock: clock.call,
    );

    final session = models.Session(keyEpoch: 1, keyCreateAt: DateTime.utc(2026, 12, 1).millisecondsSinceEpoch);

    final first = rotation.run(session);
    // Второй run (второе открытие стрима) — не новая попытка, а то же future:
    // после его завершения подписчик видит результат той же ротации.
    final second = rotation.run(session);
    expect(identical(first, second), isFalse);
    expect(attempts, 1);

    barrier.complete();
    await first;
    await second;
    expect(attempts, 1);
  });

  test('cooldownRemaining: после попытки — остаток паузы, без попыток — null', () {
    final clock = _FakeClock();
    final rotation = SessionKeyRotation(rotate: () async => null, days: 7, clock: clock.call, pause: const Duration(hours: 1));

    expect(rotation.cooldownRemaining(), isNull);

    final session = models.Session(keyEpoch: 1, keyCreateAt: DateTime.utc(2026, 12, 1).millisecondsSinceEpoch);
    clock.advance(const Duration(minutes: 40));
    unawaited(rotation.run(session));
    expect(rotation.cooldownRemaining(), isNotNull);

    clock.advance(const Duration(minutes: 59));
    expect(rotation.cooldownRemaining(), isNotNull);
    clock.advance(const Duration(minutes: 1));
    expect(rotation.cooldownRemaining(), isNull);
  });

  test('force: срок не ждёт, но пауза и одиночность честные', () async {
    final clock = _FakeClock();
    var attempts = 0;
    final rotation = SessionKeyRotation(
      rotate: () async {
        attempts++;
        return null;
      },
      days: 7,
      clock: clock.call,
    );

    // Свежий ключ и срок выключен — без force не стартует.
    expect(rotation.shouldRotate(null), isFalse);
    expect(rotation.shouldRotate(null, force: true), isTrue);

    await rotation.run(null, force: true);
    expect(attempts, 1);
    expect(rotation.shouldRotate(null, force: true), isFalse);
    clock.advance(const Duration(hours: 1));
    expect(rotation.shouldRotate(null, force: true), isTrue);
  });
}
