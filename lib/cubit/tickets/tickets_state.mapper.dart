// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'tickets_state.dart';

class TicketsStateMapper extends ClassMapperBase<TicketsState> {
  TicketsStateMapper._();

  static TicketsStateMapper? _instance;
  static TicketsStateMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = TicketsStateMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'TicketsState';

  static Status _$status(TicketsState v) => v.status;
  static const Field<TicketsState, Status> _f$status = Field(
    'status',
    _$status,
    opt: true,
    def: Status.initialization,
  );
  static List<Tickets_Item> _$items(TicketsState v) => v.items;
  static const Field<TicketsState, List<Tickets_Item>> _f$items = Field(
    'items',
    _$items,
    opt: true,
    def: const [],
  );
  static Set<String> _$unread(TicketsState v) => v.unread;
  static const Field<TicketsState, Set<String>> _f$unread = Field(
    'unread',
    _$unread,
    opt: true,
    def: const {},
  );
  static bool _$refreshing(TicketsState v) => v.refreshing;
  static const Field<TicketsState, bool> _f$refreshing = Field(
    'refreshing',
    _$refreshing,
    opt: true,
    def: false,
  );
  static bool _$failed(TicketsState v) => v.failed;
  static const Field<TicketsState, bool> _f$failed = Field(
    'failed',
    _$failed,
    opt: true,
    def: false,
  );

  @override
  final MappableFields<TicketsState> fields = const {
    #status: _f$status,
    #items: _f$items,
    #unread: _f$unread,
    #refreshing: _f$refreshing,
    #failed: _f$failed,
  };

  static TicketsState _instantiate(DecodingData data) {
    return TicketsState(
      status: data.dec(_f$status),
      items: data.dec(_f$items),
      unread: data.dec(_f$unread),
      refreshing: data.dec(_f$refreshing),
      failed: data.dec(_f$failed),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static TicketsState fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<TicketsState>(map);
  }

  static TicketsState fromJson(String json) {
    return ensureInitialized().decodeJson<TicketsState>(json);
  }
}

mixin TicketsStateMappable {
  String toJson() {
    return TicketsStateMapper.ensureInitialized().encodeJson<TicketsState>(
      this as TicketsState,
    );
  }

  Map<String, dynamic> toMap() {
    return TicketsStateMapper.ensureInitialized().encodeMap<TicketsState>(
      this as TicketsState,
    );
  }

  TicketsStateCopyWith<TicketsState, TicketsState, TicketsState> get copyWith =>
      _TicketsStateCopyWithImpl<TicketsState, TicketsState>(
        this as TicketsState,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return TicketsStateMapper.ensureInitialized().stringifyValue(
      this as TicketsState,
    );
  }

  @override
  bool operator ==(Object other) {
    return TicketsStateMapper.ensureInitialized().equalsValue(
      this as TicketsState,
      other,
    );
  }

  @override
  int get hashCode {
    return TicketsStateMapper.ensureInitialized().hashValue(
      this as TicketsState,
    );
  }
}

extension TicketsStateValueCopy<$R, $Out>
    on ObjectCopyWith<$R, TicketsState, $Out> {
  TicketsStateCopyWith<$R, TicketsState, $Out> get $asTicketsState =>
      $base.as((v, t, t2) => _TicketsStateCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class TicketsStateCopyWith<$R, $In extends TicketsState, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, Tickets_Item, ObjectCopyWith<$R, Tickets_Item, Tickets_Item>>
  get items;
  $R call({
    Status? status,
    List<Tickets_Item>? items,
    Set<String>? unread,
    bool? refreshing,
    bool? failed,
  });
  TicketsStateCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _TicketsStateCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, TicketsState, $Out>
    implements TicketsStateCopyWith<$R, TicketsState, $Out> {
  _TicketsStateCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<TicketsState> $mapper =
      TicketsStateMapper.ensureInitialized();
  @override
  ListCopyWith<$R, Tickets_Item, ObjectCopyWith<$R, Tickets_Item, Tickets_Item>>
  get items => ListCopyWith(
    $value.items,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(items: v),
  );
  @override
  $R call({
    Status? status,
    List<Tickets_Item>? items,
    Set<String>? unread,
    bool? refreshing,
    bool? failed,
  }) => $apply(
    FieldCopyWithData({
      if (status != null) #status: status,
      if (items != null) #items: items,
      if (unread != null) #unread: unread,
      if (refreshing != null) #refreshing: refreshing,
      if (failed != null) #failed: failed,
    }),
  );
  @override
  TicketsState $make(CopyWithData data) => TicketsState(
    status: data.get(#status, or: $value.status),
    items: data.get(#items, or: $value.items),
    unread: data.get(#unread, or: $value.unread),
    refreshing: data.get(#refreshing, or: $value.refreshing),
    failed: data.get(#failed, or: $value.failed),
  );

  @override
  TicketsStateCopyWith<$R2, TicketsState, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _TicketsStateCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

