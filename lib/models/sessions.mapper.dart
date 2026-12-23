// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'sessions.dart';

class SessionMapper extends ClassMapperBase<Session> {
  SessionMapper._();

  static SessionMapper? _instance;
  static SessionMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = SessionMapper._());
      MapperContainer.globals.useAll([BoolMapper(), EpochDateTimeMapper()]);
    }
    return _instance!;
  }

  @override
  final String id = 'Session';

  static List<int> _$sessionID(Session v) => v.sessionID;
  static const Field<Session, List<int>> _f$sessionID = Field(
    'sessionID',
    _$sessionID,
    opt: true,
    def: const [],
  );
  static List<int> _$session(Session v) => v.session;
  static const Field<Session, List<int>> _f$session = Field(
    'session',
    _$session,
    opt: true,
    def: const [],
  );
  static List<int> _$userID(Session v) => v.userID;
  static const Field<Session, List<int>> _f$userID = Field(
    'userID',
    _$userID,
    opt: true,
    def: const [],
  );
  static List<int> _$sharedKey(Session v) => v.sharedKey;
  static const Field<Session, List<int>> _f$sharedKey = Field(
    'sharedKey',
    _$sharedKey,
    opt: true,
    def: const [],
  );
  static List<int> _$salt(Session v) => v.salt;
  static const Field<Session, List<int>> _f$salt = Field(
    'salt',
    _$salt,
    opt: true,
    def: const [],
  );
  static bool _$isActive(Session v) => v.isActive;
  static const Field<Session, bool> _f$isActive = Field(
    'isActive',
    _$isActive,
    opt: true,
    def: false,
  );
  static DateTime? _$createAt(Session v) => v.createAt;
  static const Field<Session, DateTime> _f$createAt = Field(
    'createAt',
    _$createAt,
    opt: true,
  );
  static int _$keyEpoch(Session v) => v.keyEpoch;
  static const Field<Session, int> _f$keyEpoch = Field(
    'keyEpoch',
    _$keyEpoch,
    opt: true,
    def: 0,
  );
  static int _$keyCreateAt(Session v) => v.keyCreateAt;
  static const Field<Session, int> _f$keyCreateAt = Field(
    'keyCreateAt',
    _$keyCreateAt,
    opt: true,
    def: 0,
  );

  @override
  final MappableFields<Session> fields = const {
    #sessionID: _f$sessionID,
    #session: _f$session,
    #userID: _f$userID,
    #sharedKey: _f$sharedKey,
    #salt: _f$salt,
    #isActive: _f$isActive,
    #createAt: _f$createAt,
    #keyEpoch: _f$keyEpoch,
    #keyCreateAt: _f$keyCreateAt,
  };

  static Session _instantiate(DecodingData data) {
    return Session(
      sessionID: data.dec(_f$sessionID),
      session: data.dec(_f$session),
      userID: data.dec(_f$userID),
      sharedKey: data.dec(_f$sharedKey),
      salt: data.dec(_f$salt),
      isActive: data.dec(_f$isActive),
      createAt: data.dec(_f$createAt),
      keyEpoch: data.dec(_f$keyEpoch),
      keyCreateAt: data.dec(_f$keyCreateAt),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static Session fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<Session>(map);
  }

  static Session fromJson(String json) {
    return ensureInitialized().decodeJson<Session>(json);
  }
}

mixin SessionMappable {
  String toJson() {
    return SessionMapper.ensureInitialized().encodeJson<Session>(
      this as Session,
    );
  }

  Map<String, dynamic> toMap() {
    return SessionMapper.ensureInitialized().encodeMap<Session>(
      this as Session,
    );
  }

  SessionCopyWith<Session, Session, Session> get copyWith =>
      _SessionCopyWithImpl<Session, Session>(
        this as Session,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return SessionMapper.ensureInitialized().stringifyValue(this as Session);
  }

  @override
  bool operator ==(Object other) {
    return SessionMapper.ensureInitialized().equalsValue(
      this as Session,
      other,
    );
  }

  @override
  int get hashCode {
    return SessionMapper.ensureInitialized().hashValue(this as Session);
  }
}

extension SessionValueCopy<$R, $Out> on ObjectCopyWith<$R, Session, $Out> {
  SessionCopyWith<$R, Session, $Out> get $asSession =>
      $base.as((v, t, t2) => _SessionCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class SessionCopyWith<$R, $In extends Session, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get sessionID;
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get session;
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get userID;
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get sharedKey;
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get salt;
  $R call({
    List<int>? sessionID,
    List<int>? session,
    List<int>? userID,
    List<int>? sharedKey,
    List<int>? salt,
    bool? isActive,
    DateTime? createAt,
    int? keyEpoch,
    int? keyCreateAt,
  });
  SessionCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _SessionCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, Session, $Out>
    implements SessionCopyWith<$R, Session, $Out> {
  _SessionCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<Session> $mapper =
      SessionMapper.ensureInitialized();
  @override
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get sessionID =>
      ListCopyWith(
        $value.sessionID,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(sessionID: v),
      );
  @override
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get session =>
      ListCopyWith(
        $value.session,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(session: v),
      );
  @override
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get userID =>
      ListCopyWith(
        $value.userID,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(userID: v),
      );
  @override
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get sharedKey =>
      ListCopyWith(
        $value.sharedKey,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(sharedKey: v),
      );
  @override
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get salt => ListCopyWith(
    $value.salt,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(salt: v),
  );
  @override
  $R call({
    List<int>? sessionID,
    List<int>? session,
    List<int>? userID,
    List<int>? sharedKey,
    List<int>? salt,
    bool? isActive,
    Object? createAt = $none,
    int? keyEpoch,
    int? keyCreateAt,
  }) => $apply(
    FieldCopyWithData({
      if (sessionID != null) #sessionID: sessionID,
      if (session != null) #session: session,
      if (userID != null) #userID: userID,
      if (sharedKey != null) #sharedKey: sharedKey,
      if (salt != null) #salt: salt,
      if (isActive != null) #isActive: isActive,
      if (createAt != $none) #createAt: createAt,
      if (keyEpoch != null) #keyEpoch: keyEpoch,
      if (keyCreateAt != null) #keyCreateAt: keyCreateAt,
    }),
  );
  @override
  Session $make(CopyWithData data) => Session(
    sessionID: data.get(#sessionID, or: $value.sessionID),
    session: data.get(#session, or: $value.session),
    userID: data.get(#userID, or: $value.userID),
    sharedKey: data.get(#sharedKey, or: $value.sharedKey),
    salt: data.get(#salt, or: $value.salt),
    isActive: data.get(#isActive, or: $value.isActive),
    createAt: data.get(#createAt, or: $value.createAt),
    keyEpoch: data.get(#keyEpoch, or: $value.keyEpoch),
    keyCreateAt: data.get(#keyCreateAt, or: $value.keyCreateAt),
  );

  @override
  SessionCopyWith<$R2, Session, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _SessionCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

