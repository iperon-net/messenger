import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http2/transport.dart' show TransportConnectionException;

import 'account_scope.dart';
import 'app_cupertino.dart';
import 'app_material.dart';
import 'crash_reports.dart';
import 'cubit.dart';
import 'desktop.dart';
import 'di.dart';
import 'logger_livekit.dart';
import 'firebase_options.dart';
import 'i18n/translations.g.dart';
import 'models.dart';
import 'platform.dart';
import 'repositories.dart';
import 'report_context.dart';
import 'split_layout.dart';
import 'utils.dart';
import 'device_performance.dart';
import 'video_backend.dart';

// @pragma('vm:entry-point')
// Future<bool> helloWorldWorker(Map<String, dynamic>? input) async {
//   await registerCommonDependencies();
//   final logger = getIt.get<Logger>();
//   logger.debug('hello world! background worker fired at ${DateTime.now()}');
//   return true;
// }

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Авторство анимированных эмодзи (CC BY 4.0) — в списке лицензий приложения.
  LicenseRegistry.addLicense(
    () => Stream.value(
      const LicenseEntryWithLineBreaks(
        ['Noto Animated Emoji'],
        'Animated emoji: Google Noto Emoji Animation (https://googlefonts.github.io/noto-emoji-animation/), '
        'licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).',
      ),
    ),
  );
  // Бинарники бэкенда video_player на Windows (план 39, шаг 9) приходят из
  // media_kit_libs_windows_video без файлов лицензий — NOTICE пакетов Flutter
  // собирает сам, а про эти DLL никто не расскажет. libmpv собран так, что
  // LGPL, а не GPL: FFmpeg с --disable-gpl --disable-nonfree --enable-version3,
  // mpv с gpl=false (packages/ffmpeg.cmake, packages/mpv.cmake в
  // media-kit/libmpv-win32-video-build).
  if (AppPlatform.isWindows) {
    LicenseRegistry.addLicense(_videoBackendLicenses);
  }

  // Пакет cryptography_flutter подключён как зависимость намеренно: он
  // автоматически (через регистрацию плагина) подменяет pure-Dart реализации
  // AES-GCM/SHA-256/HKDF в package:cryptography на нативные (платформенные).
  // Расшифровка аватаров и медиа (CDNManager.download → FileEncryptor.decryptFile
  // + Sha256) — CPU-тяжёлая и раньше блокировала UI-изолят на медленных
  // Android-устройствах на несколько секунд; нативный бэкенд ускоряет её кратно.
  // Явный FlutterCryptography.enable() больше не нужен (deprecated) — плагин
  // включается сам.

  // Firebase (Crashlytics, Remote Config, пуши) — только на мобильных; на
  // десктопе сбои собираем сами (CrashReports, docs/plans/desktop-client.md §3.1).
  if (AppPlatform.hasFirebase) {
    await _initFirebase();
  } else {
    _initCrashReports();
  }

  // Dependencies
  await registerCommonDependencies();
  if (!AppPlatform.hasFirebase) await CrashReports.instance.attach(getIt.get<DeviceRepositories>().db);
  // Windows: video_player через media_kit (libmpv) — до первого экрана с видео.
  initVideoPlayerBackend();
  // Десктоп: уведомления, счётчик в Dock, «в сети» по присутствию за компьютером.
  unawaited(Desktop.start());
  // iPad и складной iPhone (Duo) — двухпанельные «Чаты» (до роутера: от этого
  // зависят маршруты).
  await SplitLayout.detect();
  await SplitLayout.loadListWidth();

  // Подробные логи LiveKit (FINE) → talker: диагностика ICE/TURN звонков видна в
  // экране «Логи» и в экспорте логов (экран «Разработчик»).
  attachLiveKitLogging();

  // Класс производительности (упрощение анимаций на слабых и в энергосбережении).
  // Не ждём: до ответа натива — «мощное», как было.
  unawaited(DevicePerformance.instance.init());

  // Get all settings
  SettingsDeviceModel settingsDevice = await getIt.get<DeviceRepositories>().settingsDevice.getAll();

  // Рамка окна (Windows) — за темой приложения, до первого кадра; при смене
  // в настройках её ведёт app_material.dart.
  unawaited(
    Desktop.setWindowTheme(switch (settingsDevice.darkMode) {
      DarkModeModel.alwaysOn => DesktopTheme.dark,
      DarkModeModel.disabled => DesktopTheme.light,
      DarkModeModel.system => DesktopTheme.system,
    }),
  );

  final utils = getIt.get<Utils>();

  // locale
  if (settingsDevice.locale != null) {
    await utils.applyLocale(settingsDevice.locale ?? AppLocale.en);
  } else {
    AppLocale appLocale = await LocaleSettings.useDeviceLocale();
    await utils.applyLocale(appLocale);
    settingsDevice = settingsDevice.copyWith(locale: appLocale);
  }

  // Пуш-токены, мост call-пушей, спойлеры — для активного аккаунта; при
  // переключении аккаунта — заново (switchAccount).
  await startAccountServices();

  // Доступность биометрии узнаём ДО первого кадра и прокидываем в кубит, чтобы
  // экран блокировки на холодном старте эмитился синхронно (без await) — иначе
  // на миг мелькает основной экран, пока идёт асинхронная проверка биометрии.
  final isBiometricAvailable = await getIt.get<Utils>().isBiometricAvailable();

  runApp(
    TranslationProvider(
      child: MultiBlocProvider(
        providers: <BlocProvider>[BlocProvider<CommonCubit>(create: (_) => CommonCubit())],
        // child: Platform.isIOS ? const IperonMessengerCupertino() : const IperonMessengerCupertino(),
        // Корень приложения — на аккаунт: при переключении (AccountScope.generation)
        // собирается заново, кубиты и подписки — уже на новом аккаунте. Пока идёт
        // переключение — застывший снимок прежнего экрана; новый корень
        // собирается под ним, и снимок плавно гаснет, когда тот уже нарисован
        // (без чёрного кадра и мерцания).
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ValueListenableBuilder<bool>(
            valueListenable: accountSwitching,
            builder: (context, switching, _) => Stack(
              fit: StackFit.expand,
              children: [
                if (!switching)
                  RepaintBoundary(
                    key: accountRootKey,
                    child: ValueListenableBuilder<int>(
                      valueListenable: AccountScope.generation,
                      builder: (context, generation, _) => Platform.isIOS
                          ? IperonMessengerCupertino(
                              key: ValueKey(generation),
                              settingsDevice: settingsDevice,
                              isBiometricAvailable: isBiometricAvailable,
                            )
                          : IperonMessengerMaterial(
                              key: ValueKey(generation),
                              settingsDevice: settingsDevice,
                              isBiometricAvailable: isBiometricAvailable,
                            ),
                    ),
                  ),
                ValueListenableBuilder(
                  key: const ValueKey('accountSwitchSnapshot'),
                  valueListenable: accountSwitchSnapshot,
                  builder: (context, image, _) => image == null && !switching
                      ? const SizedBox.shrink()
                      : AccountSwitchSnapshot(key: ObjectKey(image), image: image, fading: !switching),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Лицензии DLL из media_kit_libs_windows_video (см. main): libmpv с FFmpeg,
/// ANGLE и SwiftShader, которыми он рисует в текстуру, и zlib.
Stream<LicenseEntry> _videoBackendLicenses() => Stream.fromIterable(const [
  LicenseEntryWithLineBreaks(
    ['libmpv', 'FFmpeg'],
    'libmpv (https://github.com/mpv-player/mpv) and FFmpeg (https://ffmpeg.org), built by media-kit '
    '(https://github.com/media-kit/libmpv-win32-video-build): GNU Lesser General Public License, '
    'version 3 or later (https://www.gnu.org/licenses/lgpl-3.0.html).',
  ),
  LicenseEntryWithLineBreaks([
    'ANGLE',
  ], 'ANGLE, libEGL.dll and libGLESv2.dll (https://chromium.googlesource.com/angle/angle): BSD 2-Clause license.'),
  LicenseEntryWithLineBreaks(
    ['SwiftShader'],
    'SwiftShader, vk_swiftshader.dll (https://github.com/google/swiftshader): Apache License 2.0 '
    '(https://www.apache.org/licenses/LICENSE-2.0).',
  ),
  LicenseEntryWithLineBreaks(['zlib'], 'zlib, zlib.dll (https://zlib.net): zlib License (https://zlib.net/zlib_license.html).'),
]);

Future<void> _initFirebase() async {
  FlutterError.onError = (errorDetails) {
    if (kDebugMode) {
      FlutterError.presentError(errorDetails);
      return;
    }
    // MissingPluginException на listen/cancel platform-stream — безобидная гонка
    // teardown, а не краш. Так, flutter_webrtc заводит EventChannel на каждый
    // PeerConnection (FlutterWebRTC/peerConnectionEvent<id>); при room.dispose()
    // натив снимает обработчик раньше, чем Dart успевает отменить подписку, и
    // `cancel` прилетает на уже несуществующий канал. Flutter SDK репортит это
    // через FlutterError.reportError — не даём ему стать ложным fatal.
    if (errorDetails.exception is MissingPluginException) {
      FirebaseCrashlytics.instance.recordError(
        errorDetails.exception,
        errorDetails.stack,
        reason: errorDetails.context?.toString(),
        fatal: false,
      );
      return;
    }
    // Где и с какой клавиатурой случилась ошибка — ключами отчёта (план 24).
    for (final MapEntry(:String key, :String value) in ReportContext.keys().entries) {
      FirebaseCrashlytics.instance.setCustomKey(key, value);
    }
    FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) return false;
    if (_isConnectionDrop(error) || _isUnsupportedFocusPoint(error)) return true;
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: false);
    return true;
  };

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(!kDebugMode);
}

/// Сбор сбоев без Crashlytics (десктоп): то же разделение, что в [_initFirebase]
/// — в debug только в консоль, в release в [CrashReports].
void _initCrashReports() {
  FlutterError.onError = (errorDetails) {
    if (kDebugMode) {
      FlutterError.presentError(errorDetails);
      return;
    }
    CrashReports.instance.record(
      errorDetails.exception,
      errorDetails.stack,
      reason: errorDetails.context?.toString(),
      // Гонка teardown platform-stream — не краш (см. _initFirebase).
      fatal: errorDetails.exception is! MissingPluginException,
    );
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) return false;
    if (_isConnectionDrop(error) || _isUnsupportedFocusPoint(error)) return true;
    CrashReports.instance.record(error, stack);
    return true;
  };
}

/// Обрыв HTTP/2-соединения gRPC — не сбой. Keepalive в grpc-dart шлёт
/// `transport.ping()` без обработки ошибки (`Http2ClientConnection._connect`),
/// и когда сокет умирает (iOS усыпил приложение, сменилась сеть), висящий пинг
/// завершается `TransportConnectionException` («Connection is being forcefully
/// terminated») мимо всех наших обработчиков. Сам стрим это видит в `onError`
/// и переподключается (`API._scheduleReconnect`).
bool _isConnectionDrop(Object error) => error is TransportConnectionException;

/// Тап по видео в звонке — не сбой. livekit_client
/// (`VideoTrackRenderer.onViewFinderTap`) на каждый тап зовёт
/// `Helper.setFocusPoint` / `setExposurePoint`, не проверяя поддержку камеры и
/// не дожидаясь Future. На камере без точки фокуса/экспозиции (фронтальная)
/// flutter_webrtc возвращает PlatformException («Focus point of interest is
/// not supported») — она необработанной уходит сюда, хотя эффекта у тапа и
/// так нет; в Crashlytics это был самый частый non-fatal.
bool _isUnsupportedFocusPoint(Object error) =>
    error is PlatformException &&
    (error.code == 'mediaStreamTrackSetFocusPointFailed' || error.code == 'mediaStreamTrackSetExposurePointFailed');
