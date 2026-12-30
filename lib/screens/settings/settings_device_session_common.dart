import 'package:intl/intl.dart';

import '../../cubit.dart';
import '../../i18n/translations.g.dart';
import '../../models.dart';
import 'device_os.dart';

/// Экран «Сеанс» (план 41-device-session-accept): сведения об устройстве и
/// подключении, «Принимать на этом устройстве», «Завершить сеанс». Здесь общая
/// часть Cupertino- и Material-вариантов: адрес экрана, поиск сессии в снимке,
/// строки сведений и какие переключатели показывать.

/// Адрес экрана сеанса — hex id сессии (12 байт → 24 символа).
String deviceSessionRoute(DeviceSessionsModel session) => '/settings/device_sessions/${deviceSessionHex(session)}';

String deviceSessionHex(DeviceSessionsModel session) => session.sessionID.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

/// Сессия из снимка по hex id из маршрута; в списке её нет — null.
DeviceSessionsModel? deviceSessionByHex(Iterable<DeviceSessionsModel> sessions, String hex) {
  final wanted = hex.toLowerCase();
  for (final session in sessions) {
    if (deviceSessionHex(session) == wanted) return session;
  }
  return null;
}

/// Переключатель «Новые секретные чаты» есть только у мобильных сессий:
/// десктоп секретные чаты не умеет (без capability сервер его устройством
/// секретного чата не выберет) — переключатель был бы обманчив.
bool deviceSessionAcceptsSecretChats(DeviceSessionsModel session) => switch (osName(session.os)) {
  'iOS' || 'Android' => true,
  _ => false,
};

/// Чего не хватает экрану «Сеанс», когда сессии нет ни в кэше, ни в снимке.
enum DeviceSessionMissing {
  /// Снимок ещё не пришёл, соединение в норме — ждём ответа.
  syncing,

  /// Соединения нет: крутить индикатор бессмысленно — показываем статус
  /// соединения; снимок придёт сам при переподключении.
  offline,

  /// Пришёл свежий снимок, а сессии в нём нет — её завершили с другого
  /// устройства.
  notFound,
}

/// Сессия из кэша SQLite показывается сразу, offline тоже — свежий снимок
/// придёт push-ем. Пока её нет: пришёл снимок ([synced]) — сессии больше нет;
/// иначе ждём ответа, если соединение в норме, либо показываем статус соединения.
DeviceSessionMissing deviceSessionMissing({required bool synced, required ConnectionStatusModel connection}) => switch (synced) {
  true => DeviceSessionMissing.notFound,
  false when connection == ConnectionStatusModel.connected => DeviceSessionMissing.syncing,
  _ => DeviceSessionMissing.offline,
};

/// Строки сведений экрана «Сеанс».
class DeviceSessionDetails {
  /// «Приложение» — Iperon iOS / Android / macOS / Windows.
  final String application;

  /// Версия и номер сборки: «1.2.3 (45)».
  final String version;
  final String os;

  /// По языку интерфейса: русское или английское название места.
  final String location;

  /// «Дата первого входа»; неизвестна (сервер не прислал) — заглушка.
  final String firstLogin;

  /// «Последняя активность» absolute; для текущего устройства — «в сети».
  final String lastActivity;

  const DeviceSessionDetails({
    required this.application,
    required this.version,
    required this.os,
    required this.location,
    required this.firstLogin,
    required this.lastActivity,
  });

  factory DeviceSessionDetails.of(DeviceSessionsModel session, Translations t) {
    final locale = LocaleSettings.currentLocale;
    String date(DateTime time) => DateFormat('d MMM y, HH:mm', locale.languageCode).format(time.toLocal());

    return DeviceSessionDetails(
      application: deviceOsAppName(session.os),
      version: session.appBuildNumber.isEmpty ? session.appVersion : '${session.appVersion} (${session.appBuildNumber})',
      os: osWithVersion(session.os, session.osVersion),
      location: locale == AppLocale.ru ? session.locationRussian : session.locationEnglish,
      firstLogin: session.hasCreatedAt ? date(session.createdAt) : t.screenSettingsDevices.unknownDate,
      lastActivity: session.isCurrent ? t.screenSettingsDevices.online : date(session.updateAt),
    );
  }
}
