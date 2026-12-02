// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'ticket_create_state.dart';

class TicketCreateStateMapper extends ClassMapperBase<TicketCreateState> {
  TicketCreateStateMapper._();

  static TicketCreateStateMapper? _instance;
  static TicketCreateStateMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = TicketCreateStateMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'TicketCreateState';

  static Ticket_Category _$category(TicketCreateState v) => v.category;
  static const Field<TicketCreateState, Ticket_Category> _f$category = Field(
    'category',
    _$category,
    opt: true,
    def: Ticket_Category.CATEGORY_BUG,
  );
  static List<TicketFile> _$files(TicketCreateState v) => v.files;
  static const Field<TicketCreateState, List<TicketFile>> _f$files = Field(
    'files',
    _$files,
    opt: true,
    def: const [],
  );
  static bool _$attachLog(TicketCreateState v) => v.attachLog;
  static const Field<TicketCreateState, bool> _f$attachLog = Field(
    'attachLog',
    _$attachLog,
    opt: true,
    def: true,
  );
  static Ticket_Device? _$device(TicketCreateState v) => v.device;
  static const Field<TicketCreateState, Ticket_Device> _f$device = Field(
    'device',
    _$device,
    opt: true,
  );
  static bool _$sending(TicketCreateState v) => v.sending;
  static const Field<TicketCreateState, bool> _f$sending = Field(
    'sending',
    _$sending,
    opt: true,
    def: false,
  );
  static double _$progress(TicketCreateState v) => v.progress;
  static const Field<TicketCreateState, double> _f$progress = Field(
    'progress',
    _$progress,
    opt: true,
    def: 0,
  );
  static TicketError? _$error(TicketCreateState v) => v.error;
  static const Field<TicketCreateState, TicketError> _f$error = Field(
    'error',
    _$error,
    opt: true,
  );
  static int _$errorNotice(TicketCreateState v) => v.errorNotice;
  static const Field<TicketCreateState, int> _f$errorNotice = Field(
    'errorNotice',
    _$errorNotice,
    opt: true,
    def: 0,
  );
  static int _$floodSeconds(TicketCreateState v) => v.floodSeconds;
  static const Field<TicketCreateState, int> _f$floodSeconds = Field(
    'floodSeconds',
    _$floodSeconds,
    opt: true,
    def: 0,
  );
  static String? _$createdID(TicketCreateState v) => v.createdID;
  static const Field<TicketCreateState, String> _f$createdID = Field(
    'createdID',
    _$createdID,
    opt: true,
  );

  @override
  final MappableFields<TicketCreateState> fields = const {
    #category: _f$category,
    #files: _f$files,
    #attachLog: _f$attachLog,
    #device: _f$device,
    #sending: _f$sending,
    #progress: _f$progress,
    #error: _f$error,
    #errorNotice: _f$errorNotice,
    #floodSeconds: _f$floodSeconds,
    #createdID: _f$createdID,
  };

  static TicketCreateState _instantiate(DecodingData data) {
    return TicketCreateState(
      category: data.dec(_f$category),
      files: data.dec(_f$files),
      attachLog: data.dec(_f$attachLog),
      device: data.dec(_f$device),
      sending: data.dec(_f$sending),
      progress: data.dec(_f$progress),
      error: data.dec(_f$error),
      errorNotice: data.dec(_f$errorNotice),
      floodSeconds: data.dec(_f$floodSeconds),
      createdID: data.dec(_f$createdID),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static TicketCreateState fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<TicketCreateState>(map);
  }

  static TicketCreateState fromJson(String json) {
    return ensureInitialized().decodeJson<TicketCreateState>(json);
  }
}

mixin TicketCreateStateMappable {
  String toJson() {
    return TicketCreateStateMapper.ensureInitialized()
        .encodeJson<TicketCreateState>(this as TicketCreateState);
  }

  Map<String, dynamic> toMap() {
    return TicketCreateStateMapper.ensureInitialized()
        .encodeMap<TicketCreateState>(this as TicketCreateState);
  }

  TicketCreateStateCopyWith<
    TicketCreateState,
    TicketCreateState,
    TicketCreateState
  >
  get copyWith =>
      _TicketCreateStateCopyWithImpl<TicketCreateState, TicketCreateState>(
        this as TicketCreateState,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return TicketCreateStateMapper.ensureInitialized().stringifyValue(
      this as TicketCreateState,
    );
  }

  @override
  bool operator ==(Object other) {
    return TicketCreateStateMapper.ensureInitialized().equalsValue(
      this as TicketCreateState,
      other,
    );
  }

  @override
  int get hashCode {
    return TicketCreateStateMapper.ensureInitialized().hashValue(
      this as TicketCreateState,
    );
  }
}

extension TicketCreateStateValueCopy<$R, $Out>
    on ObjectCopyWith<$R, TicketCreateState, $Out> {
  TicketCreateStateCopyWith<$R, TicketCreateState, $Out>
  get $asTicketCreateState => $base.as(
    (v, t, t2) => _TicketCreateStateCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class TicketCreateStateCopyWith<
  $R,
  $In extends TicketCreateState,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, TicketFile, ObjectCopyWith<$R, TicketFile, TicketFile>>
  get files;
  $R call({
    Ticket_Category? category,
    List<TicketFile>? files,
    bool? attachLog,
    Ticket_Device? device,
    bool? sending,
    double? progress,
    TicketError? error,
    int? errorNotice,
    int? floodSeconds,
    String? createdID,
  });
  TicketCreateStateCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _TicketCreateStateCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, TicketCreateState, $Out>
    implements TicketCreateStateCopyWith<$R, TicketCreateState, $Out> {
  _TicketCreateStateCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<TicketCreateState> $mapper =
      TicketCreateStateMapper.ensureInitialized();
  @override
  ListCopyWith<$R, TicketFile, ObjectCopyWith<$R, TicketFile, TicketFile>>
  get files => ListCopyWith(
    $value.files,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(files: v),
  );
  @override
  $R call({
    Ticket_Category? category,
    List<TicketFile>? files,
    bool? attachLog,
    Object? device = $none,
    bool? sending,
    double? progress,
    Object? error = $none,
    int? errorNotice,
    int? floodSeconds,
    Object? createdID = $none,
  }) => $apply(
    FieldCopyWithData({
      if (category != null) #category: category,
      if (files != null) #files: files,
      if (attachLog != null) #attachLog: attachLog,
      if (device != $none) #device: device,
      if (sending != null) #sending: sending,
      if (progress != null) #progress: progress,
      if (error != $none) #error: error,
      if (errorNotice != null) #errorNotice: errorNotice,
      if (floodSeconds != null) #floodSeconds: floodSeconds,
      if (createdID != $none) #createdID: createdID,
    }),
  );
  @override
  TicketCreateState $make(CopyWithData data) => TicketCreateState(
    category: data.get(#category, or: $value.category),
    files: data.get(#files, or: $value.files),
    attachLog: data.get(#attachLog, or: $value.attachLog),
    device: data.get(#device, or: $value.device),
    sending: data.get(#sending, or: $value.sending),
    progress: data.get(#progress, or: $value.progress),
    error: data.get(#error, or: $value.error),
    errorNotice: data.get(#errorNotice, or: $value.errorNotice),
    floodSeconds: data.get(#floodSeconds, or: $value.floodSeconds),
    createdID: data.get(#createdID, or: $value.createdID),
  );

  @override
  TicketCreateStateCopyWith<$R2, TicketCreateState, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _TicketCreateStateCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

