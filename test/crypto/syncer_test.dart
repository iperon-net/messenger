import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart' show SecretKeyData;
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/crypto.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models/sessions.dart';
import 'package:messenger/utils.dart';

/// Общие с сервером тест-векторы заголовка (эталон — сервер
/// internal/crypto/testdata/syncer_vectors.json): клиент читает конверты,
/// снятые настоящим `Syncer.Encrypt` сервера.
class _SyncerVector {
  final String sharedKey;
  final String sharedSalt;
  final String session;
  final int epoch;
  final int version;
  final String plaintext;
  final String header;
  final String envelope;

  _SyncerVector({
    required this.sharedKey,
    required this.sharedSalt,
    required this.session,
    required this.epoch,
    required this.version,
    required this.plaintext,
    required this.header,
    required this.envelope,
  });

  factory _SyncerVector.fromJson(Map<String, dynamic> json) => _SyncerVector(
    sharedKey: json['sharedKey'] as String,
    sharedSalt: json['sharedSalt'] as String,
    session: json['session'] as String,
    epoch: (json['epoch'] as num).toInt(),
    version: (json['version'] as num).toInt(),
    plaintext: json['plaintext'] as String,
    header: json['header'] as String,
    envelope: json['envelope'] as String,
  );
}

List<_SyncerVector> _loadVectors() {
  final raw = File('test/fixtures/syncer_vectors.json').readAsStringSync();
  final file = jsonDecode(raw) as Map<String, dynamic>;
  return [for (final vector in file['vectors'] as List<dynamic>) _SyncerVector.fromJson(vector as Map<String, dynamic>)];
}

Uint8List _hex(String value) {
  final result = Uint8List(value.length ~/ 2);
  for (var i = 0; i < result.length; i++) {
    result[i] = int.parse(value.substring(i * 2, i * 2 + 2), radix: 16);
  }

  return result;
}

Session _sessionFor(_SyncerVector vector) {
  return Session(session: _hex(vector.session), sharedKey: _hex(vector.sharedKey), salt: _hex(vector.sharedSalt), keyEpoch: vector.epoch);
}

void main() {
  // Utils() в конструкторе Syncer подписывается на connectivity (платформенный
  // канал) — привязка должна быть инициализирована.
  TestWidgetsFlutterBinding.ensureInitialized();

  final syncer = Syncer(logger: Logger(), utils: Utils());

  test('decrypts server envelopes of versions 1 and 2 and parses headers', () async {
    for (final vector in _loadVectors()) {
      final envelope = _hex(vector.envelope);

      final plaintext = await syncer.decode(session: _sessionFor(vector), message: envelope);
      expect(utf8.decode(plaintext), vector.plaintext);

      final header = await syncer.headerParse(envelope.sublist(0, syncerHeaderBlockSize));
      expect(header.version, vector.version);
      expect(header.keyEpoch, vector.epoch);
      expect(header.length, vector.plaintext.length);
      expect(header.session, _hex(vector.session));
      expect(header.header, envelope.sublist(0, syncerHeaderBlockSize));
    }
  });

  test('encodes version 2 with the key epoch and round-trips it', () async {
    for (final epoch in [0, 1, 7]) {
      final session = Session(
        session: Uint8List.fromList(List.filled(32, 0xa0 + epoch)),
        sharedKey: Uint8List.fromList(List.filled(32, 0x10 + epoch)),
        salt: Uint8List.fromList(List.filled(16, 0x20 + epoch)),
        keyEpoch: epoch,
      );
      const plaintext = 'iperon syncer round trip';

      final envelope = await syncer.encode(session: session, message: Uint8List.fromList(plaintext.codeUnits));
      expect(envelope.length, greaterThan(syncerHeaderBlockSize));

      final header = await syncer.headerParse(Uint8List.fromList(envelope.sublist(0, syncerHeaderBlockSize)));
      expect(header.version, epoch > 0 ? syncerVersion2 : syncerVersion);
      expect(header.keyEpoch, epoch);
      expect(header.length, plaintext.length);

      final decrypted = await syncer.decode(session: session, message: Uint8List.fromList(envelope));
      expect(utf8.decode(decrypted), plaintext);
    }
  });

  test('epoch in the header changes the message key', () async {
    final sharedKey = SecretKeyData(Uint8List.fromList(List.filled(32, 0x11)));
    final salt = Uint8List.fromList(List.filled(16, 0x22));

    Future<List<int>> derive(List<int> header) async {
      final key = await syncer.algorithmHkdf.deriveKey(secretKey: sharedKey, nonce: salt, info: Uint8List.fromList(header));
      return key.extractBytes();
    }

    // Заголовки версии 2, совпадающие во всём, кроме эпохи на смещении 89:
    // ключи HKDF (info = header) обязаны быть разными — конверт одной эпохи
    // не открывается ключом другой.
    List<int> header(int epoch) {
      final data = ByteData(syncerHeaderBlockSize);
      data.setUint8(0, syncerVersion2);
      for (var i = 1; i < syncerHeaderBlockSize; i++) {
        data.setUint8(i, i);
      }
      data.setUint32(89, epoch, Endian.big);
      return data.buffer.asUint8List();
    }

    final keyOne = await derive(header(1));
    final keyTwo = await derive(header(2));
    expect(keyOne, isNot(keyTwo));
  });

  test('rejects an envelope shorter than header plus MAC', () async {
    final session = Session(
      session: Uint8List.fromList(List.filled(32, 0x42)),
      sharedKey: Uint8List.fromList(List.filled(32, 0x11)),
      salt: Uint8List.fromList(List.filled(16, 0x22)),
    );

    // 128–143 байта: заголовок есть, шифротекста с MAC не хватает — честный
    // отказ вместо RangeError на границах.
    for (final length in [syncerHeaderBlockSize, syncerHeaderBlockSize + 10, syncerHeaderBlockSize + 15]) {
      final short = Uint8List.fromList(List.filled(length, 0x33));
      await expectLater(syncer.decode(session: session, message: short), throwsA(anything));
    }
  });

  test('rejects a truncated header', () async {
    final vectors = _loadVectors();
    final truncated = vectors.first.header;
    final raw = _hex(truncated.substring(0, truncated.length - 2));
    expect(raw.length, lessThan(syncerHeaderBlockSize));

    await expectLater(syncer.headerParse(raw), throwsA(anything));

    final session = Session(
      session: Uint8List.fromList(List.filled(32, 0x42)),
      sharedKey: Uint8List.fromList(List.filled(32, 0x11)),
      salt: Uint8List.fromList(List.filled(16, 0x22)),
    );
    await expectLater(syncer.decode(session: session, message: Uint8List.fromList([...raw, ...List.filled(64, 0)])), throwsA(anything));
  });
}
