import 'package:dart_mappable/dart_mappable.dart';

import '../../constants.dart';

part 'settings_state.mapper.dart';

@MappableClass()
class SettingsState with SettingsStateMappable {
  final Status status;
  final int countDeviceSessions;

  /// Обращения с непрочитанным ответом поддержки — бейдж «Обратная связь».
  /// Из кэша (виден и без сети), обновляется с каждой записью в таблицу
  /// обращений.
  final int ticketsUnread;

  const SettingsState({this.status = Status.initialization, this.countDeviceSessions = 0, this.ticketsUnread = 0});
}
