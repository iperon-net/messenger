part of 'crypto.dart';

/// Версии заголовка конверта. Версия 1 — ключ от входа (эпоха 0); версия 2 —
/// сессия с пересозданным ключом: байт версии 2 и эпоха ключа (u32
/// big-endian) в бывшей зоне паддинга на смещении 89 (паддинг сокращается до
/// 35 байт). Эпоха целиком лежит в заголовке — защищена GCM (заголовок —
/// associated data) и входит в info HKDF, так что конверты разных эпох дают
/// разные ключи сообщений. Общие с сервером тест-векторы —
/// test/fixtures/syncer_vectors.json.
const syncerVersion = 1;
const syncerVersion2 = 2;
const syncerHeaderBlockSize = 128;

class Header {
  final int version;
  final int length;
  final DateTime dateTime;
  final List<int> session;
  final List<int> sha256;
  final List<int> nonce;
  final List<int> header;

  /// Эпоха ключа, заполнена только для версии 2 (версия 1 эпоху не несёт:
  /// 0 — ключ от входа).
  final int keyEpoch;

  Header({
    required this.version,
    required this.length,
    required this.dateTime,
    required this.session,
    required this.sha256,
    required this.nonce,
    required this.header,
    this.keyEpoch = 0,
  });

  @override
  String toString() => "version=$version, keyEpoch=$keyEpoch, length=$length, dateTime=${dateTime.toIso8601String()}";
}

class Syncer {
  final Logger logger;
  final Utils utils;

  Syncer({required this.logger, required this.utils});

  final algorithmSha256 = Sha256();
  final algorithmAesGcm = AesGcm.with256bits();
  final algorithmHkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);

  Future<List<int>> encode({required Session session, required Uint8List message}) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    final lengthByte = ByteData(4)..setUint32(0, message.length, Endian.big);
    final timestampByte = ByteData(8)..setUint64(0, timestamp, Endian.big);

    final hashSha256 = await algorithmSha256.hash(message);

    final nonce = algorithmAesGcm.newNonce();

    // Эпоха выше 0 переводит конверты сессии на версию 2: байт версии 2 и
    // эпоха u32 big-endian в бывшей зоне паддинга (см. класс [Header]).
    final version = session.keyEpoch > 0 ? syncerVersion2 : syncerVersion;
    final epochByte = ByteData(4)..setUint32(0, session.keyEpoch, Endian.big);

    final bytesBuilder = BytesBuilder();
    bytesBuilder.add([version]);
    bytesBuilder.add(lengthByte.buffer.asUint8List());
    bytesBuilder.add(timestampByte.buffer.asUint8List());
    bytesBuilder.add(session.session);
    bytesBuilder.add(hashSha256.bytes);
    bytesBuilder.add(nonce);
    if (session.keyEpoch > 0) {
      bytesBuilder.add(epochByte.buffer.asUint8List());
    }

    final headerPadding = await padToSize(bytesBuilder.toBytes(), syncerHeaderBlockSize);

    final sharedKeyHkdf = await algorithmHkdf.deriveKey(secretKey: SecretKey(session.sharedKey), nonce: session.salt, info: headerPadding);

    final secretBox = await algorithmAesGcm.encrypt(message, secretKey: sharedKeyHkdf, nonce: nonce, aad: headerPadding);

    final bytesBuilderCrypt = BytesBuilder();
    bytesBuilderCrypt.add(headerPadding);
    bytesBuilderCrypt.add(secretBox.concatenation(nonce: false));
    return bytesBuilderCrypt.toBytes();
  }

  Future<List<int>> decode({required Session session, required Uint8List message}) async {
    // Заголовок и минимум шифротекста (пустой plaintext несёт 16 байт MAC):
    // короче — границами ниже было бы RangeError вместо честного отказа.
    if (message.length < syncerHeaderBlockSize + 16) {
      throw Exception('syncer: input too short: ${message.length} bytes');
    }

    final headerPadding = message.sublist(0, syncerHeaderBlockSize);
    final header = await headerParse(message);

    final sharedKeyHkdf = await algorithmHkdf.deriveKey(secretKey: SecretKey(session.sharedKey), nonce: session.salt, info: headerPadding);

    final encryptedData = message.sublist(syncerHeaderBlockSize);
    final cipherText = encryptedData.sublist(0, encryptedData.length - 16);
    final macBytes = encryptedData.sublist(encryptedData.length - 16);

    final secretBox = SecretBox(cipherText, nonce: header.nonce, mac: Mac(macBytes));

    final decrypted = await algorithmAesGcm.decrypt(secretBox, secretKey: sharedKeyHkdf, aad: headerPadding);

    final hashSha256 = await algorithmSha256.hash(Uint8List.fromList(decrypted));
    if (!constantTimeBytesEquality.equals(hashSha256.bytes, header.sha256)) {
      throw Exception('syncer: sha256 mismatch');
    }

    return decrypted;
  }

  Future<Header> headerParse(Uint8List dataBytes) async {
    if (dataBytes.length < syncerHeaderBlockSize) {
      throw Exception('syncer: header too short: ${dataBytes.length} bytes');
    }

    final version = dataBytes[0];
    final length = ByteData.sublistView(dataBytes, 1, 5).getUint32(0, Endian.big);
    final dateTime = DateTime.fromMillisecondsSinceEpoch(ByteData.sublistView(dataBytes, 5, 13).getUint64(0, Endian.big)).toUtc();

    // Эпоха — только у версии 2 (бывшая зона паддинга, смещение 89).
    final keyEpoch = version == syncerVersion2 ? ByteData.sublistView(dataBytes, 89, 93).getUint32(0, Endian.big) : 0;

    return Header(
      version: version,
      length: length,
      dateTime: dateTime,
      session: dataBytes.sublist(13, 45),
      sha256: dataBytes.sublist(45, 77),
      nonce: dataBytes.sublist(77, 89),
      header: dataBytes,
      keyEpoch: keyEpoch,
    );
  }

  Future<Uint8List> padToSize(Uint8List data, int blockSize) async {
    if (data.length >= blockSize) {
      return data.sublist(0, blockSize);
    }

    final padded = Uint8List(blockSize);
    padded.setRange(0, data.length, data);

    final remaining = padded.sublist(data.length);

    try {
      final random = Random.secure();
      for (int i = 0; i < remaining.length; i++) {
        remaining[i] = random.nextInt(256);
      }

      padded.setRange(data.length, blockSize, remaining);

      return padded;
    } catch (e) {
      throw Exception('syncer: pad to size $e');
    }
  }
}
