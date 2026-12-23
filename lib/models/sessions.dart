import 'dart:typed_data';

import 'package:dart_mappable/dart_mappable.dart';
import 'package:objectid/objectid.dart';

import 'mapper.dart';

part 'sessions.mapper.dart';

@MappableClass(includeCustomMappers: [BoolMapper(), EpochDateTimeMapper()])
class Session with SessionMappable {
  final List<int> sessionID;
  final List<int> session;
  final List<int> userID;
  final List<int> sharedKey;
  final List<int> salt;
  final bool isActive;
  final DateTime? createAt;

  /// Эпоха ключа сессии: 0 — ключ от входа, +1 на каждое пересоздание
  /// (`SessionKeyRotate`). Выше 0 — заголовки конвертов этой сессии версии 2
  /// (`Syncer`).
  final int keyEpoch;

  /// Время создания текущего ключа (эпоха-миллисекунды; 0 — ключ от входа,
  /// время берётся из [createAt]). По нему считается срок пересоздания.
  final int keyCreateAt;

  const Session({
    this.sessionID = const [],
    this.session = const [],
    this.userID = const [],
    this.sharedKey = const [],
    this.salt = const [],
    this.isActive = false,
    this.createAt,
    this.keyEpoch = 0,
    this.keyCreateAt = 0,
  });

  /// Время создания текущего ключа: [keyCreateAt] либо, для ключа от входа,
  /// [createAt].
  DateTime? get keyCreatedAt => keyCreateAt > 0 && keyEpoch > 0 ? DateTime.fromMillisecondsSinceEpoch(keyCreateAt) : createAt;

  /// Идентификатор ключа пушей сессии в заголовке payload `p` (формат —
  /// internal/crypto/push.go сервера: header = version(1) || keyId(8) ||
  /// nonce(12)). Эпоха 0 — ключ от входа: первые 8 байт id сессии. Эпоха
  /// n ≥ 1 — первые 4 байта id сессии + номер эпохи (u32 big-endian): у эпох
  /// после пересоздания разные id — нативная расшифровка (NSE, FCM-сервис)
  /// ищет ключ строго по keyId, прежний стирается по истечении серверного
  /// окна ([PushManager]). Пустой — id сессии короче 8 байт.
  List<int> get pushKeyID {
    if (session.length < 8) return const [];
    if (keyEpoch == 0) return session.sublist(0, 8);

    final epoch = ByteData(4)..setUint32(0, keyEpoch, Endian.big);
    return [...session.sublist(0, 4), ...epoch.buffer.asUint8List()];
  }

  ObjectId getUserIDObjectID() {
    return ObjectId.fromBytes(userID);
  }

  @override
  String toString() {
    return "sessionID=$sessionID, session=$session userID=$userID, sharedKey=$sharedKey, salt=$salt";
  }
}
