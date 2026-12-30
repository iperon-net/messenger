import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cryptography/cryptography.dart';
import 'package:device_marketing_names/device_marketing_names.dart';
import 'package:dlibphonenumber/dlibphonenumber.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_boring_avatars/flutter_boring_avatars.dart';
import 'package:local_auth/local_auth.dart';
import 'package:objectid/objectid.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'di.dart';
import 'i18n/translations.g.dart';
import 'logger.dart';
import 'models.dart';
import 'platform.dart';
import 'extensions.dart';

class Utils {
  final phoneUtil = PhoneNumberUtil.instance;

  /// Держит подписку на connectivity всё время жизни приложения. На iOS плагин
  /// останавливает NWPathMonitor, когда отписывается последний слушатель
  /// (например, [ConnectionCubit] закрывается вместе с шеллом при logout), а
  /// следующий `checkConnectivity()` создаёт новый монитор и сразу читает его
  /// `currentPath` — до первого апдейта он `unsatisfied`, т.е. [hasNetwork]
  /// ложно возвращал «нет сети» (первый вход по passkey после выхода).
  StreamSubscription<List<ConnectivityResult>>? _connectivityKeepAlive;

  Utils() {
    _connectivityKeepAlive = Connectivity().onConnectivityChanged.listen((_) {});
  }

  Future<void> dispose() async {
    await _connectivityKeepAlive?.cancel();
    _connectivityKeepAlive = null;
  }

  /// Имя человека — одно правило для всего приложения (чаты, «Звонки»,
  /// «Контакты», экран звонка, системная звонилка), как в Telegram:
  ///   1. [contactName] — как я его записал: облачный контакт, затем адресная
  ///      книга (`Contacts.namesByUserID`; только настоящее имя, не номер);
  ///   2. имя из профиля с учётом локали (RU: «Фамилия Имя»);
  ///   3. `@username`;
  ///   4. [phoneNumber] (международный формат).
  /// Те же уровни ищут и пуши (сервер — облачный контакт и профиль, устройство
  /// — адресную книгу по номеру).
  String composeDisplayName({
    String contactName = '',
    required String firstName,
    required String lastName,
    required String phoneNumber,
    required String username,
  }) {
    return composeNameLines(
      contactName: contactName,
      firstName: firstName,
      lastName: lastName,
      phoneNumber: phoneNumber,
      username: username,
    ).join(' ');
  }

  /// То же имя, что и [composeDisplayName], но разнесённое по строкам для показа
  /// на экране звонка: имя из профиля — RU [Фамилия, Имя] (фамилия сверху),
  /// остальные локали [Имя, Фамилия]. Имя контакта и фолбэки — одной строкой.
  /// `join(' ')` даёт обратно однострочный [composeDisplayName].
  List<String> composeNameLines({
    String contactName = '',
    required String firstName,
    required String lastName,
    required String phoneNumber,
    required String username,
  }) {
    final contact = contactName.trim();
    if (contact.isNotEmpty) return [contact];
    final ru = LocaleSettings.currentLocale == AppLocale.ru;
    final parts = (ru ? [lastName, firstName] : [firstName, lastName]).map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    if (parts.isNotEmpty) return parts;
    if (username.isNotEmpty) return ['@$username'];
    if (phoneNumber.isNotEmpty) return [phoneNumber];
    return const [];
  }

  PhoneNumberModel phoneNormalization({required String phoneNumber}) => normalizePhone(phoneNumber: phoneNumber);

  /// Чистая (без состояния [Utils]) нормализация номера: зовётся и из
  /// UI-isolate, и из фонового изолята адресной книги (план
  /// 01-contacts-loading, шаг 2). dlibphonenumber — чистый Dart без
  /// платформенных каналов, `PhoneNumberUtil.instance` доступен в любом
  /// изоляте (в свежем — метаданные инициализируются лениво при первом вызове).
  static PhoneNumberModel normalizePhone({required String phoneNumber}) {
    const empty = PhoneNumberModel(international: "", national: "", e164: "", rfc3966: "", raw: "");

    var digits = phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return empty;

    if (digits.length == 11 && digits.startsWith('8')) {
      digits = '7${digits.substring(1)}';
    }

    final phoneUtil = PhoneNumberUtil.instance;
    PhoneNumber phoneNumberParse;
    try {
      if (digits.length == 10 && digits.startsWith('9')) {
        // Номер без кода страны ("9XXXXXXXXX") считаем российским мобильным.
        phoneNumberParse = phoneUtil.parse(digits, 'RU');
      } else {
        phoneNumberParse = phoneUtil.parse('+$digits', '');
      }
    } catch (e) {
      return empty;
    }

    if (!phoneUtil.isValidNumber(phoneNumberParse)) return empty;

    return PhoneNumberModel(
      international: phoneUtil.format(phoneNumberParse, PhoneNumberFormat.international),
      national: phoneUtil.format(phoneNumberParse, PhoneNumberFormat.national),
      e164: phoneUtil.format(phoneNumberParse, PhoneNumberFormat.e164),
      rfc3966: phoneUtil.format(phoneNumberParse, PhoneNumberFormat.rfc3966),
      raw: digits,
    );
  }

  /// Единая точка применения локали: и slang (переведённые строки), и intl
  /// (локале-зависимое форматирование дат/времени/чисел). Звать отовсюду, где
  /// меняется активная локаль, иначе `DateFormat`/`NumberFormat` останутся в
  /// старой локали до перезапуска.
  Future<void> applyLocale(AppLocale locale) async {
    // slang — грубая локаль (en/ru), регион ему не нужен.
    LocaleSettings.setLocale(locale);

    // intl — полный тег с регионом, чтобы различать en_US / en_GB и т.п.
    final tag = _formattingTag(locale);
    Intl.defaultLocale = tag;
    await initializeDateFormatting(tag);
  }

  /// Тег для intl-форматирования. Если регион устройства относится к тому же
  /// языку, что и выбранная локаль, — используем его (`en_GB`, `en_US`,
  /// `ru_RU`). Иначе возвращаем голый язык: пользователь сменил язык вручную,
  /// и регион устройства к нему не относится.
  String _formattingTag(AppLocale locale) {
    final device = WidgetsBinding.instance.platformDispatcher.locale;
    final lang = locale.languageCode;
    if (device.languageCode == lang && device.countryCode != null) {
      return '${lang}_${device.countryCode}';
    }
    return lang;
  }

  String bytesToHex(Uint8List bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// sha256 нормализованной код-фразы в hex — ключ показа скрытых профилей
  /// (см. `HiddenProfiles`). Нормализация: trim + нижний регистр, чтобы
  /// «Фраза», «фраза» и «фраза » совпадали. utf8 (а не codeUnits) — чтобы
  /// кириллица кодировалась одинаково при задании и при вводе в поиске.
  Future<String> passphraseHash(String phrase) async {
    final normalized = phrase.trim().toLowerCase();
    final hash = await Sha256().hash(utf8.encode(normalized));
    return bytesToHex(Uint8List.fromList(hash.bytes));
  }

  Uint8List hexToBytes(String hex) {
    final result = <int>[];
    for (var i = 0; i < hex.length; i += 2) {
      result.add(int.parse(hex.substring(i, i + 2), radix: 16));
    }
    return Uint8List.fromList(result);
  }

  /// Сведения о сборке. Не бросает: сбой плагина (нет реализации на платформе,
  /// сбой канала) — пустые значения. Нужны и там, где нельзя ронять вход
  /// (`AuthLoginCompleter`) — как [phoneNormalization] с пустым номером.
  Future<PackageInfoModel> packageInfo() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      return PackageInfoModel(appVersion: packageInfo.version, appBuildNumber: packageInfo.buildNumber);
    } catch (error, stackTrace) {
      getIt.get<Logger>().handle(error, stackTrace, 'package info');
      return const PackageInfoModel(appVersion: '', appBuildNumber: '');
    }
  }

  /// Стабильный идентификатор установки приложения. Генерируется один раз и
  /// хранится в защищённом хранилище (Keychain на iOS, Keystore/
  /// EncryptedSharedPreferences на Android). Уезжает на сервер при логине
  /// (AUTH_CONFIRMATION), чтобы сервер держал одну сессию на устройство и при
  /// повторном логине/переустановке заменял прежнюю сессию, а не плодил дубли —
  /// иначе на одно устройство приходит несколько call-пушей.
  ///
  /// На iOS Keychain переживает переустановку, поэтому id тот же и сессия
  /// корректно обновляется. На Android хранилище стирается при удалении
  /// приложения — тогда id новый (это ок: старую сессию добьёт очистка мёртвого
  /// FCM-токена на сервере).
  Future<String> deviceID() async {
    const storage = FlutterSecureStorage(aOptions: AndroidOptions(), iOptions: IOSOptions(), mOptions: macOSKeychainOptions);

    String? id = await storage.read(key: "deviceID");
    if (id == null || id.isEmpty) {
      id = ObjectId().hexString;
      await storage.write(key: "deviceID", value: id);
    }
    return id;
  }

  /// Сведения об устройстве. Не бросает: сбой плагина — модель и версия пустые,
  /// ОС верная (известна и без плагина) — по той же причине, что [packageInfo].
  Future<DeviceInfoModel> deviceInfo() async {
    final sessionOS = _sessionOS;
    try {
      final deviceInfo = DeviceInfoPlugin();
      final deviceNames = DeviceMarketingNames();

      if (Platform.isIOS) {
        final info = await deviceInfo.iosInfo;
        final singleDeviceName = await deviceNames.getSingleName();

        return DeviceInfoModel(
          deviceModel: singleDeviceName,
          os: sessionOS.os,
          osCode: sessionOS.osCode,
          osVersion: info.systemVersion,
          isPhysicalDevice: kDebugMode ? true : info.isPhysicalDevice,
        );
      } else if (Platform.isMacOS) {
        final info = await deviceInfo.macOsInfo;

        return DeviceInfoModel(
          // modelName — маркетинговое имя («MacBook Pro»); для новых моделей,
          // которых плагин ещё не знает, — «Unknown Model», тогда идентификатор.
          deviceModel: info.modelName.isNotEmpty && !info.modelName.startsWith('Unknown') ? info.modelName : info.model,
          os: sessionOS.os,
          osCode: sessionOS.osCode,
          osVersion: '${info.majorVersion}.${info.minorVersion}${info.patchVersion > 0 ? '.${info.patchVersion}' : ''}',
          isPhysicalDevice: true,
        );
      } else if (Platform.isWindows) {
        final info = await deviceInfo.windowsInfo;

        return DeviceInfoModel(
          deviceModel: info.computerName,
          os: sessionOS.os,
          osCode: sessionOS.osCode,
          osVersion: info.displayVersion.isNotEmpty ? info.displayVersion : '${info.majorVersion}.${info.minorVersion}.${info.buildNumber}',
          isPhysicalDevice: true,
        );
      } else {
        final info = await deviceInfo.androidInfo;
        final singleDeviceName = await deviceNames.getSingleName();

        return DeviceInfoModel(
          deviceModel: "${info.brand.capitalize()} $singleDeviceName",
          os: sessionOS.os,
          osCode: sessionOS.osCode,
          osVersion: info.version.release,
          isPhysicalDevice: kDebugMode ? true : info.isPhysicalDevice,
        );
      }
    } catch (error, stackTrace) {
      getIt.get<Logger>().handle(error, stackTrace, 'device info');
      return DeviceInfoModel(deviceModel: '', os: sessionOS.os, osCode: sessionOS.osCode, osVersion: '', isPhysicalDevice: true);
    }
  }

  /// ОС приложения и её код в сессии (см. [DeviceInfoModel]): прочее, кроме
  /// iOS, macOS и Windows, — как Android, последняя ветка [deviceInfo].
  static ({OS os, int osCode}) get _sessionOS => switch (Platform.operatingSystem) {
    'ios' => (os: OS.iOS, osCode: 1),
    'android' => (os: OS.android, osCode: 2),
    'macos' => (os: OS.macOS, osCode: 3),
    'windows' => (os: OS.windows, osCode: 4),
    _ => (os: OS.android, osCode: 2),
  };

  /// Номер в журнал не пишем (ни сырой, ни в `tel:`-ссылке): файловый лог
  /// уходит в обращение поддержки («Обратная связь»).
  Future<void> makePhoneCall(String phoneNumber) async {
    final phone = phoneNormalization(phoneNumber: phoneNumber);

    final logger = getIt.get<Logger>();

    if (phone.international.isEmpty) {
      logger.warning("makePhoneCall: invalid phone number");
      return;
    }

    final uri = Uri.parse('tel:${phone.international}');

    try {
      if (!await canLaunchUrl(uri)) {
        logger.warning("makePhoneCall: cannot launch tel: link (no dialer available?)");
        return;
      }

      final result = await launchUrl(uri);
      logger.debug("makePhoneCall: launchUrl(tel:) -> $result");
    } catch (e, s) {
      logger.handle(e, s, "makePhoneCall: failed to launch tel: link");
    }
  }

  String formatDuration(Duration duration) {
    String minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    String seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  /// Доступна ли биометрия на устройстве прямо сейчас: железо/ОС её поддерживают
  /// и хотя бы один способ реально настроен (Face ID — задано лицо, Touch ID —
  /// добавлен отпечаток).
  ///
  /// [isDeviceSupported] и [canCheckBiometrics] сами по себе не отражают
  /// enrollment: на iPhone с Face ID, но без заданного лица, оба вернут true.
  /// Поэтому решающая проверка — [getAvailableBiometrics], который возвращает
  /// только фактически настроенные способы (пустой список = ничего не задано).
  Future<bool> isBiometricAvailable() async {
    final logger = getIt.get<Logger>();
    final auth = LocalAuthentication();

    try {
      final isSupported = await auth.isDeviceSupported();
      if (!isSupported) return false;
      final canCheck = await auth.canCheckBiometrics;
      if (!canCheck) return false;
      final available = await auth.getAvailableBiometrics();
      return available.isNotEmpty;
    } catch (e, stack) {
      logger.handle(e, stack, "isBiometricAvailable: failed");
      return false;
    }
  }

  /// Есть ли на устройстве активный сетевой интерфейс (`connectivity_plus`).
  /// Это лишь наличие интерфейса, а не реальная достижимость сервера, но именно
  /// «нет сети» — тот случай, когда сетевой запрос гарантированно не пройдёт и
  /// лучше сразу сказать об этом пользователю, а не ждать таймаут gRPC. Если
  /// плагин не ответил — не блокируем операцию (считаем, что сеть есть).
  Future<bool> hasNetwork() async {
    final logger = getIt.get<Logger>();
    try {
      final results = await Connectivity().checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      return true;
    }
  }

  Future<({BoringAvatarType type, String hash})> boringAvatar(ObjectId userID) async {
    final values = [
      BoringAvatarType.ring,
      BoringAvatarType.bauhaus,
      BoringAvatarType.marble,
      BoringAvatarType.pixel,
      BoringAvatarType.sunset,
      BoringAvatarType.beam,
    ];

    final sha256 = Sha256();
    final hash = await sha256.hash(userID.bytes);
    final hashBytes = hash.bytes;

    BigInt hashInt = BigInt.zero;
    for (int i = 0; i < hashBytes.length; i++) {
      hashInt = (hashInt << 8) | BigInt.from(hashBytes[i]);
    }

    final index = (hashInt % BigInt.from(values.length)).toInt();
    return (type: values[index], hash: userID.toString());
  }
}
