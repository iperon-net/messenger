import 'dart:io' show Platform;

import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart';
import 'package:messenger/platform.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:messenger/split_layout.dart';
import 'package:messenger/utils.dart';

/// Сведения об устройстве для обращения в поддержку (`Ticket.Device`) —
/// базовый блок (план 15): тип, платформа, модель, версия ОС, версия и сборка
/// приложения, язык. Их же пишет в шапку журнала [ticketLogHeader].
Future<Ticket_Device> collectTicketDevice({required String locale}) async {
  final utils = getIt.get<Utils>();
  // Сведения о платформе — по желанию: плагин не ответил — обращение всё равно
  // заводится; тип и платформа известны и без плагина (как в Utils.deviceInfo),
  // модели, версии ОС и приложения не будет.
  var info = DeviceInfoModel(
    deviceModel: '',
    os: Platform.isIOS
        ? OS.iOS
        : Platform.isMacOS
        ? OS.macOS
        : Platform.isWindows
        ? OS.windows
        : OS.android,
    osCode: 0,
    osVersion: '',
    isPhysicalDevice: true,
  );
  var package = const PackageInfoModel(appVersion: '', appBuildNumber: '');
  try {
    (info, package) = await (utils.deviceInfo(), utils.packageInfo()).wait;
  } catch (error, stackTrace) {
    getIt.get<Logger>().handle(error, stackTrace, 'tickets: device info failed');
  }

  return Ticket_Device(
    kind: ticketDeviceKind(),
    platform: switch (info.os) {
      OS.iOS => 'ios',
      OS.android => 'android',
      OS.macOS => 'macos',
      OS.windows => 'windows',
    },
    model: info.deviceModel,
    osVersion: info.osVersion,
    appVersion: package.appVersion,
    appBuildNumber: package.appBuildNumber,
    locale: locale,
    isPhysicalDevice: info.isPhysicalDevice,
  );
}

/// Тип устройства: компьютер — десктоп; планшет — устройство tablet-класса по
/// тому же критерию, что и две панели в настройках ([SplitLayout.enabled]:
/// iPad, Android от 600dp, складной iPhone Duo); остальное — телефон.
String ticketDeviceKind() {
  if (AppPlatform.isDesktop) return 'computer';
  return SplitLayout.enabled ? 'tablet' : 'phone';
}
