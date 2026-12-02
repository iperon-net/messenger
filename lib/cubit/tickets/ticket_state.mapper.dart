// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'ticket_state.dart';

class TicketStateMapper extends ClassMapperBase<TicketState> {
  TicketStateMapper._();

  static TicketStateMapper? _instance;
  static TicketStateMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = TicketStateMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'TicketState';

  static Status _$status(TicketState v) => v.status;
  static const Field<TicketState, Status> _f$status = Field(
    'status',
    _$status,
    opt: true,
    def: Status.initialization,
  );
  static Ticket? _$ticket(TicketState v) => v.ticket;
  static const Field<TicketState, Ticket> _f$ticket = Field(
    'ticket',
    _$ticket,
    opt: true,
  );
  static List<Ticket_Comment> _$comments(TicketState v) => v.comments;
  static const Field<TicketState, List<Ticket_Comment>> _f$comments = Field(
    'comments',
    _$comments,
    opt: true,
    def: const [],
  );
  static bool _$refreshing(TicketState v) => v.refreshing;
  static const Field<TicketState, bool> _f$refreshing = Field(
    'refreshing',
    _$refreshing,
    opt: true,
    def: false,
  );
  static bool _$failed(TicketState v) => v.failed;
  static const Field<TicketState, bool> _f$failed = Field(
    'failed',
    _$failed,
    opt: true,
    def: false,
  );
  static bool _$sending(TicketState v) => v.sending;
  static const Field<TicketState, bool> _f$sending = Field(
    'sending',
    _$sending,
    opt: true,
    def: false,
  );
  static bool _$closing(TicketState v) => v.closing;
  static const Field<TicketState, bool> _f$closing = Field(
    'closing',
    _$closing,
    opt: true,
    def: false,
  );
  static double _$progress(TicketState v) => v.progress;
  static const Field<TicketState, double> _f$progress = Field(
    'progress',
    _$progress,
    opt: true,
    def: 0,
  );
  static TicketError? _$error(TicketState v) => v.error;
  static const Field<TicketState, TicketError> _f$error = Field(
    'error',
    _$error,
    opt: true,
  );
  static int _$errorNotice(TicketState v) => v.errorNotice;
  static const Field<TicketState, int> _f$errorNotice = Field(
    'errorNotice',
    _$errorNotice,
    opt: true,
    def: 0,
  );
  static int _$floodSeconds(TicketState v) => v.floodSeconds;
  static const Field<TicketState, int> _f$floodSeconds = Field(
    'floodSeconds',
    _$floodSeconds,
    opt: true,
    def: 0,
  );

  @override
  final MappableFields<TicketState> fields = const {
    #status: _f$status,
    #ticket: _f$ticket,
    #comments: _f$comments,
    #refreshing: _f$refreshing,
    #failed: _f$failed,
    #sending: _f$sending,
    #closing: _f$closing,
    #progress: _f$progress,
    #error: _f$error,
    #errorNotice: _f$errorNotice,
    #floodSeconds: _f$floodSeconds,
  };

  static TicketState _instantiate(DecodingData data) {
    return TicketState(
      status: data.dec(_f$status),
      ticket: data.dec(_f$ticket),
      comments: data.dec(_f$comments),
      refreshing: data.dec(_f$refreshing),
      failed: data.dec(_f$failed),
      sending: data.dec(_f$sending),
      closing: data.dec(_f$closing),
      progress: data.dec(_f$progress),
      error: data.dec(_f$error),
      errorNotice: data.dec(_f$errorNotice),
      floodSeconds: data.dec(_f$floodSeconds),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static TicketState fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<TicketState>(map);
  }

  static TicketState fromJson(String json) {
    return ensureInitialized().decodeJson<TicketState>(json);
  }
}

mixin TicketStateMappable {
  String toJson() {
    return TicketStateMapper.ensureInitialized().encodeJson<TicketState>(
      this as TicketState,
    );
  }

  Map<String, dynamic> toMap() {
    return TicketStateMapper.ensureInitialized().encodeMap<TicketState>(
      this as TicketState,
    );
  }

  TicketStateCopyWith<TicketState, TicketState, TicketState> get copyWith =>
      _TicketStateCopyWithImpl<TicketState, TicketState>(
        this as TicketState,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return TicketStateMapper.ensureInitialized().stringifyValue(
      this as TicketState,
    );
  }

  @override
  bool operator ==(Object other) {
    return TicketStateMapper.ensureInitialized().equalsValue(
      this as TicketState,
      other,
    );
  }

  @override
  int get hashCode {
    return TicketStateMapper.ensureInitialized().hashValue(this as TicketState);
  }
}

extension TicketStateValueCopy<$R, $Out>
    on ObjectCopyWith<$R, TicketState, $Out> {
  TicketStateCopyWith<$R, TicketState, $Out> get $asTicketState =>
      $base.as((v, t, t2) => _TicketStateCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class TicketStateCopyWith<$R, $In extends TicketState, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<
    $R,
    Ticket_Comment,
    ObjectCopyWith<$R, Ticket_Comment, Ticket_Comment>
  >
  get comments;
  $R call({
    Status? status,
    Ticket? ticket,
    List<Ticket_Comment>? comments,
    bool? refreshing,
    bool? failed,
    bool? sending,
    bool? closing,
    double? progress,
    TicketError? error,
    int? errorNotice,
    int? floodSeconds,
  });
  TicketStateCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _TicketStateCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, TicketState, $Out>
    implements TicketStateCopyWith<$R, TicketState, $Out> {
  _TicketStateCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<TicketState> $mapper =
      TicketStateMapper.ensureInitialized();
  @override
  ListCopyWith<
    $R,
    Ticket_Comment,
    ObjectCopyWith<$R, Ticket_Comment, Ticket_Comment>
  >
  get comments => ListCopyWith(
    $value.comments,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(comments: v),
  );
  @override
  $R call({
    Status? status,
    Object? ticket = $none,
    List<Ticket_Comment>? comments,
    bool? refreshing,
    bool? failed,
    bool? sending,
    bool? closing,
    double? progress,
    Object? error = $none,
    int? errorNotice,
    int? floodSeconds,
  }) => $apply(
    FieldCopyWithData({
      if (status != null) #status: status,
      if (ticket != $none) #ticket: ticket,
      if (comments != null) #comments: comments,
      if (refreshing != null) #refreshing: refreshing,
      if (failed != null) #failed: failed,
      if (sending != null) #sending: sending,
      if (closing != null) #closing: closing,
      if (progress != null) #progress: progress,
      if (error != $none) #error: error,
      if (errorNotice != null) #errorNotice: errorNotice,
      if (floodSeconds != null) #floodSeconds: floodSeconds,
    }),
  );
  @override
  TicketState $make(CopyWithData data) => TicketState(
    status: data.get(#status, or: $value.status),
    ticket: data.get(#ticket, or: $value.ticket),
    comments: data.get(#comments, or: $value.comments),
    refreshing: data.get(#refreshing, or: $value.refreshing),
    failed: data.get(#failed, or: $value.failed),
    sending: data.get(#sending, or: $value.sending),
    closing: data.get(#closing, or: $value.closing),
    progress: data.get(#progress, or: $value.progress),
    error: data.get(#error, or: $value.error),
    errorNotice: data.get(#errorNotice, or: $value.errorNotice),
    floodSeconds: data.get(#floodSeconds, or: $value.floodSeconds),
  );

  @override
  TicketStateCopyWith<$R2, TicketState, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _TicketStateCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

