// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'settings_device_sessions_state.dart';

class SettingsDeviceSessionsStateMapper
    extends ClassMapperBase<SettingsDeviceSessionsState> {
  SettingsDeviceSessionsStateMapper._();

  static SettingsDeviceSessionsStateMapper? _instance;
  static SettingsDeviceSessionsStateMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = SettingsDeviceSessionsStateMapper._(),
      );
      DeviceSessionsModelMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SettingsDeviceSessionsState';

  static Status _$status(SettingsDeviceSessionsState v) => v.status;
  static const Field<SettingsDeviceSessionsState, Status> _f$status = Field(
    'status',
    _$status,
    opt: true,
    def: Status.initialization,
  );
  static List<DeviceSessionsModel> _$deviceSessions(
    SettingsDeviceSessionsState v,
  ) => v.deviceSessions;
  static const Field<SettingsDeviceSessionsState, List<DeviceSessionsModel>>
  _f$deviceSessions = Field(
    'deviceSessions',
    _$deviceSessions,
    opt: true,
    def: const <DeviceSessionsModel>[],
  );
  static Status _$requestStatus(SettingsDeviceSessionsState v) =>
      v.requestStatus;
  static const Field<SettingsDeviceSessionsState, Status> _f$requestStatus =
      Field(
        'requestStatus',
        _$requestStatus,
        opt: true,
        def: Status.initialization,
      );
  static String _$error(SettingsDeviceSessionsState v) => v.error;
  static const Field<SettingsDeviceSessionsState, String> _f$error = Field(
    'error',
    _$error,
    opt: true,
    def: '',
  );
  static bool _$synced(SettingsDeviceSessionsState v) => v.synced;
  static const Field<SettingsDeviceSessionsState, bool> _f$synced = Field(
    'synced',
    _$synced,
    opt: true,
    def: false,
  );

  @override
  final MappableFields<SettingsDeviceSessionsState> fields = const {
    #status: _f$status,
    #deviceSessions: _f$deviceSessions,
    #requestStatus: _f$requestStatus,
    #error: _f$error,
    #synced: _f$synced,
  };

  static SettingsDeviceSessionsState _instantiate(DecodingData data) {
    return SettingsDeviceSessionsState(
      status: data.dec(_f$status),
      deviceSessions: data.dec(_f$deviceSessions),
      requestStatus: data.dec(_f$requestStatus),
      error: data.dec(_f$error),
      synced: data.dec(_f$synced),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static SettingsDeviceSessionsState fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<SettingsDeviceSessionsState>(map);
  }

  static SettingsDeviceSessionsState fromJson(String json) {
    return ensureInitialized().decodeJson<SettingsDeviceSessionsState>(json);
  }
}

mixin SettingsDeviceSessionsStateMappable {
  String toJson() {
    return SettingsDeviceSessionsStateMapper.ensureInitialized()
        .encodeJson<SettingsDeviceSessionsState>(
          this as SettingsDeviceSessionsState,
        );
  }

  Map<String, dynamic> toMap() {
    return SettingsDeviceSessionsStateMapper.ensureInitialized()
        .encodeMap<SettingsDeviceSessionsState>(
          this as SettingsDeviceSessionsState,
        );
  }

  SettingsDeviceSessionsStateCopyWith<
    SettingsDeviceSessionsState,
    SettingsDeviceSessionsState,
    SettingsDeviceSessionsState
  >
  get copyWith =>
      _SettingsDeviceSessionsStateCopyWithImpl<
        SettingsDeviceSessionsState,
        SettingsDeviceSessionsState
      >(this as SettingsDeviceSessionsState, $identity, $identity);
  @override
  String toString() {
    return SettingsDeviceSessionsStateMapper.ensureInitialized().stringifyValue(
      this as SettingsDeviceSessionsState,
    );
  }

  @override
  bool operator ==(Object other) {
    return SettingsDeviceSessionsStateMapper.ensureInitialized().equalsValue(
      this as SettingsDeviceSessionsState,
      other,
    );
  }

  @override
  int get hashCode {
    return SettingsDeviceSessionsStateMapper.ensureInitialized().hashValue(
      this as SettingsDeviceSessionsState,
    );
  }
}

extension SettingsDeviceSessionsStateValueCopy<$R, $Out>
    on ObjectCopyWith<$R, SettingsDeviceSessionsState, $Out> {
  SettingsDeviceSessionsStateCopyWith<$R, SettingsDeviceSessionsState, $Out>
  get $asSettingsDeviceSessionsState => $base.as(
    (v, t, t2) => _SettingsDeviceSessionsStateCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class SettingsDeviceSessionsStateCopyWith<
  $R,
  $In extends SettingsDeviceSessionsState,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<
    $R,
    DeviceSessionsModel,
    DeviceSessionsModelCopyWith<$R, DeviceSessionsModel, DeviceSessionsModel>
  >
  get deviceSessions;
  $R call({
    Status? status,
    List<DeviceSessionsModel>? deviceSessions,
    Status? requestStatus,
    String? error,
    bool? synced,
  });
  SettingsDeviceSessionsStateCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _SettingsDeviceSessionsStateCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, SettingsDeviceSessionsState, $Out>
    implements
        SettingsDeviceSessionsStateCopyWith<
          $R,
          SettingsDeviceSessionsState,
          $Out
        > {
  _SettingsDeviceSessionsStateCopyWithImpl(
    super.value,
    super.then,
    super.then2,
  );

  @override
  late final ClassMapperBase<SettingsDeviceSessionsState> $mapper =
      SettingsDeviceSessionsStateMapper.ensureInitialized();
  @override
  ListCopyWith<
    $R,
    DeviceSessionsModel,
    DeviceSessionsModelCopyWith<$R, DeviceSessionsModel, DeviceSessionsModel>
  >
  get deviceSessions => ListCopyWith(
    $value.deviceSessions,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(deviceSessions: v),
  );
  @override
  $R call({
    Status? status,
    List<DeviceSessionsModel>? deviceSessions,
    Status? requestStatus,
    String? error,
    bool? synced,
  }) => $apply(
    FieldCopyWithData({
      if (status != null) #status: status,
      if (deviceSessions != null) #deviceSessions: deviceSessions,
      if (requestStatus != null) #requestStatus: requestStatus,
      if (error != null) #error: error,
      if (synced != null) #synced: synced,
    }),
  );
  @override
  SettingsDeviceSessionsState $make(CopyWithData data) =>
      SettingsDeviceSessionsState(
        status: data.get(#status, or: $value.status),
        deviceSessions: data.get(#deviceSessions, or: $value.deviceSessions),
        requestStatus: data.get(#requestStatus, or: $value.requestStatus),
        error: data.get(#error, or: $value.error),
        synced: data.get(#synced, or: $value.synced),
      );

  @override
  SettingsDeviceSessionsStateCopyWith<$R2, SettingsDeviceSessionsState, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _SettingsDeviceSessionsStateCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

