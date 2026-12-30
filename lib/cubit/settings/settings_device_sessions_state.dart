import 'package:dart_mappable/dart_mappable.dart';

import '../../constants.dart';
import '../../models.dart';

part 'settings_device_sessions_state.mapper.dart';

@MappableClass()
class SettingsDeviceSessionsState with SettingsDeviceSessionsStateMappable {
  final Status status;
  final Status requestStatus;
  final String error;
  final List<DeviceSessionsModel> deviceSessions;

  /// Пришёл свежий снимок с сервера (не кэш SQLite): с этого момента
  /// отсутствующей в списке сессии действительно нет — экран «Сеанс» закрывает
  /// такую (план 41).
  final bool synced;

  const SettingsDeviceSessionsState({
    this.status = Status.initialization,
    this.deviceSessions = const <DeviceSessionsModel>[],
    this.requestStatus = Status.initialization,
    this.error = '',
    this.synced = false,
  });
}
