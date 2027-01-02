import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Возможности текущей платформы (docs/plans/desktop-client.md, §3.1): вместо
/// разбросанных `Platform.isIOS / isAndroid` там, где важна не ОС, а наличие
/// сервиса. Десктоп (macOS / Windows) — без Firebase, пушей и секретных
/// чатов; звонки и демонстрация экрана — свои гейты ([hasCalls],
/// [hasScreenShare]).
abstract final class AppPlatform {
  static bool get isMobile => Platform.isIOS || Platform.isAndroid;
  static bool get isDesktop => Platform.isMacOS || Platform.isWindows || Platform.isLinux;

  /// macOS-десктоп: работает на Material-варианте с плотностью
  /// AppFontSizes.macosScale (типографика нативных Mac-приложений).
  static bool get isMacOS => Platform.isMacOS;

  /// Windows-десктоп (план 39): video_player на нём работает через media_kit
  /// (`initVideoPlayerBackend`), у остальных платформ — системные бэкенды.
  static bool get isWindows => Platform.isWindows;

  /// Кодирование HEVC при подготовке видео к отправке (`prepareChatVideo`):
  /// аппаратные кодировщики iOS, Android и macOS. На Windows Media Foundation
  /// кодирует только H.264 — его принимают все платформы.
  static bool get hasHevcVideoEncoder => hasHevcVideoEncoderForTest ?? !Platform.isWindows;

  /// Подмена [hasHevcVideoEncoder] в тестах: гейт зависит от ОС хоста.
  @visibleForTesting
  static bool? hasHevcVideoEncoderForTest;

  /// Firebase (Remote Config, Crashlytics, Messaging) — только на мобильных.
  static bool get hasFirebase => isMobile;

  /// Пуши (APNs / FCM) и нативный показ уведомлений.
  static bool get hasPush => isMobile;

  /// Звонки (LiveKit): мобильные, macOS (§7 плана, шаг 1) и Windows (план 39,
  /// шаг 19). Платформы считает [callsOn] — без чтения ОС хоста, чтобы таблицу
  /// можно было проверить тестом.
  static bool get hasCalls => hasCallsForTest ?? callsOn(mobile: isMobile, macos: Platform.isMacOS, windows: Platform.isWindows);

  /// Из каких платформ есть звонки (см. [hasCalls]).
  @visibleForTesting
  static bool callsOn({required bool mobile, required bool macos, required bool windows}) => mobile || macos || windows;

  /// Подмена [hasCalls] в тестах: гейт зависит от ОС хоста.
  @visibleForTesting
  static bool? hasCallsForTest;

  /// Демонстрация экрана в звонке (план 27): мобильные, macOS и Windows (план 39,
  /// шаг 20). Гейт отдельный от [hasCalls]: список платформ у своей возможности
  /// свой. Платформы считает [screenShareOn] — как [callsOn].
  static bool get hasScreenShare => screenShareOn(mobile: isMobile, macos: Platform.isMacOS, windows: Platform.isWindows);

  /// Из каких платформ есть демонстрация экрана (см. [hasScreenShare]).
  @visibleForTesting
  static bool screenShareOn({required bool mobile, required bool macos, required bool windows}) => mobile || macos || windows;

  /// Системный экран звонка (CallKit / ConnectionService) и call-пуши. На
  /// десктопе входящий — свой экран `/call` + рингтон, пока приложение запущено.
  static bool get hasSystemCallUi => isMobile;

  /// Секретные чаты — на десктопе не делаем (§3.7 плана).
  static bool get hasSecretChats => isMobile;

  /// Телефонная книга устройства (поиск знакомых по OPRF, баннер доступа) — на
  /// десктопе контакты только облачные (§3 плана).
  static bool get hasAddressBook => isMobile;
}

/// Keychain на macOS: обычный (login) keychain, не data protection — тому нужны
/// entitlement `keychain-access-groups` и подпись командой (Developer ID), без
/// них запись падает с -34018. Перейти на data protection вместе с подписью
/// (этап 6 docs/plans/desktop-client.md).
const macOSKeychainOptions = MacOsOptions(usesDataProtectionKeychain: false);
