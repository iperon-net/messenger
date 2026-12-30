import 'dart:typed_data';

import 'package:dart_mappable/dart_mappable.dart';

import '../protobuf.dart' as pb;
import 'mapper.dart';

part 'device_sessions.mapper.dart';

/// Сеанс устройства (строка списка «Устройств» и экран «Сеанс»). Кэш
/// offline-снимка `DEVICE_SESSIONS`; `isCurrent` в таблице не хранится —
/// выставляется по своей сессии при чтении.
@MappableClass(includeCustomMappers: [EpochDateTimeMapper(), BoolMapper()])
class DeviceSessionsModel with DeviceSessionsModelMappable {
  final Uint8List sessionID;
  final bool isCurrent;
  final DateTime updateAt;
  final String deviceModel;
  final int os;
  final String osVersion;
  final String appVersion;
  final String appBuildNumber;
  final String locationEnglish;
  final String locationRussian;

  /// Дата первого входа (создания сессии) — «Дата первого входа» на экране
  /// «Сеанс». Эпоха 0 — сервер не прислал (неизвестна).
  final DateTime createdAt;

  /// «Принимать на этом устройстве» (план 41): выключены ли на этой сессии
  /// новые секретные чаты / входящие звонки. Хранится на сервере в записи
  /// сессии — видно и меняется с любого устройства аккаунта.
  final bool secretChatsDisabled;
  final bool callsDisabled;

  DeviceSessionsModel({
    required this.sessionID,
    this.isCurrent = false,
    DateTime? updateAt,
    this.deviceModel = '',
    this.os = 0,
    this.osVersion = '',
    this.appVersion = '',
    this.appBuildNumber = '',
    this.locationEnglish = '',
    this.locationRussian = '',
    DateTime? createdAt,
    this.secretChatsDisabled = false,
    this.callsDisabled = false,
  }) : updateAt = updateAt ?? DateTime.fromMicrosecondsSinceEpoch(0),
       createdAt = createdAt ?? DateTime.fromMicrosecondsSinceEpoch(0);

  /// Из снимка сервера (`DeviceSessions.DeviceSession`); [isCurrent] определяет
  /// вызывающий — по своей сессии.
  factory DeviceSessionsModel.fromDeviceSession(pb.DeviceSessions_DeviceSession item, {bool isCurrent = false}) {
    return DeviceSessionsModel(
      sessionID: Uint8List.fromList(item.sessionID),
      isCurrent: isCurrent,
      updateAt: item.updateAt.toDateTime(),
      deviceModel: item.deviceModel,
      os: item.os,
      osVersion: item.osVersion,
      appVersion: item.appVersion,
      appBuildNumber: item.appBuildNumber,
      locationEnglish: item.locationEnglish,
      locationRussian: item.locationRussian,
      createdAt: deviceSessionCreatedAt(item),
      secretChatsDisabled: item.secretChatsDisabled,
      callsDisabled: item.callsDisabled,
    );
  }

  /// Дата первого входа известна (сервер прислал; эпоха 0 — нет).
  bool get hasCreatedAt => createdAt.millisecondsSinceEpoch != 0;
}

/// `createdAt` из снимка: absent (старый сервер) и нулевая дата protobuf
/// (год 1 — документа без поля не бывает, но технически possible) — «неизвестна»,
/// эпоха 0. Iperon создан в 2026-м, более ранней сессии быть не может.
DateTime? deviceSessionCreatedAt(pb.DeviceSessions_DeviceSession item) {
  if (!item.hasCreatedAt()) return null;
  final createdAt = item.createdAt.toDateTime();
  return createdAt.year < 2000 ? null : createdAt;
}
