import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
// GlobalMaterialLocalizations уже приходит из material_ui — прячем дубликат.
// GlobalCupertinoLocalizations берём из cupertino_ui — тоже прячем flutter-версию.
import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
// Настоящие Flutter-овские Material/Cupertino Localizations. material_ui и
// cupertino_ui поставляют только СВОИ типы, а Flutter-виджеты из сторонних
// пакетов (pin_code_fields → Adaptive/Cupertino/Material тулбар выделения)
// требуют flutter-версии, иначе бросают «No CupertinoLocalizations found».
// Тянем делегаты под префиксом, чтобы не конфликтовать с *_ui.
// flutter_localizations deprecated с 3.50, но пока сторонние Flutter-виджеты
// не перейдут на material_ui/cupertino_ui, нужны именно они.
// ignore: deprecated_member_use
import 'package:flutter_localizations/flutter_localizations.dart' as flutter_l10n show GlobalMaterialLocalizations;
// ignore: deprecated_member_use
import 'package:flutter_localizations/flutter_localizations.dart' as flutter_l10n show GlobalCupertinoLocalizations;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screen_lock/flutter_screen_lock.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';

import 'api.dart';
import 'components/app_update/app_update_common.dart';
import 'components/app_update/app_update_material.dart';
import 'components/calls/incoming_call_card.dart';
import 'app_shortcuts.dart';
import 'calls.dart';
import 'cubit.dart';
import 'desktop.dart';
import 'di.dart';
import 'push.dart';
import 'i18n/translations.g.dart';
import 'logger.dart';
import 'models.dart';
import 'platform.dart';
import 'repositories.dart';
import 'report_context.dart';
import 'routers.dart';
import 'screens/call/call_material.dart';
import 'themes.dart';
import 'components.dart';
import 'chats/chats_remote_data_source.dart' show chatsDataSource;
import 'chats/secret/secret_chats_sync.dart';

// Material-корень приложения (Android). Вынесен из main.dart в отдельный файл,
// потому что импортирует material_ui, а Cupertino-корень — cupertino_ui: держать
// оба UI-пакета в одном файле нельзя (конфликт одноимённых символов).
class IperonMessengerMaterial extends StatefulWidget {
  final SettingsDeviceModel settingsDevice;
  final bool isBiometricAvailable;

  const IperonMessengerMaterial({required this.settingsDevice, required this.isBiometricAvailable, super.key});

  @override
  State<IperonMessengerMaterial> createState() => _IperonMessengerMaterial();
}

class _IperonMessengerMaterial extends State<IperonMessengerMaterial> with WidgetsBindingObserver {
  final navigatorGoRouterKey = GlobalKey<NavigatorState>();

  final routers = getIt.get<Routers>();
  final repositories = getIt.get<Repositories>();
  final api = getIt.get<API>();
  final calls = getIt.get<Calls>();
  final logger = getIt.get<Logger>();

  final themes = ThemesMaterial();
  late final GoRouter goRouter;

  bool isBlur = false;

  // Эпоха блюра: увеличивается при каждом включении, ключ слоя заставляет
  // BackdropFilter пересоздаваться, а не переиспользовать кэшированный снапшот
  // — иначе после долгого сна iPhone первый кадр композитится с растянутым
  // снимком устаревшей геометрии (Impeller), картинка «плывёт» пару секунд.
  int _blurEpoch = 0;

  // Снимок звонка для passcode-гейта: при блокировке экран `/call` из роутера не
  // рисуется (builder возвращает ScreenLock ВМЕСТО child — весь навигатор уходит
  // из дерева), поэтому активный звонок надо детектить здесь напрямую по
  // синглтону Calls и рисовать поверх локера отдельным экраном. Разговор при
  // этом жив всегда (LiveKit-комната живёт в синглтоне, не в дереве виджетов).
  CallSnapshot _callSnapshot = const CallSnapshot();
  StreamSubscription<CallSnapshot>? _callSub;

  // Активен ли звонок в смысле «показываем свой экран»: исходящий/соединение/
  // разговор. `incoming` ведёт системная звонилка (ConnectionService) — свой
  // экран не наш; `idle`/`ended` — звонка нет. Зеркалит CallGate._isActive.
  bool get _isCallActive => switch (_callSnapshot.status) {
    CallStatus.idle || CallStatus.ended || CallStatus.incoming => false,
    _ => true,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    goRouter = routers.material(navigatorGoRouterKey);
    ReportContext.router = goRouter;
    // Тап по push-уведомлению ведёт на нужный экран (см. PushManager.onRoute).
    getIt.get<PushManager>().onRoute = goRouter.go;
    Desktop.onRoute = goRouter.go;
    // «Ответить» из уведомления о сообщении (десктоп): отправка тем же
    // источником, что и из чата; в демо-режиме и без «Серверных чатов» — нет.
    Desktop.onNotificationReply = (chatID, text) async {
      try {
        final source = chatsDataSource(demo: false);
        if (source == null) return;
        await source.sendMessage(chatID, text: text);
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace, 'desktop: notification reply');
      }
    };
    goRouter.routerDelegate.addListener(_onRouteChanged);
    context.read<CommonCubit>().initialization(settingsDevice: widget.settingsDevice, isBiometricAvailable: widget.isBiometricAvailable);
    _onRouteChanged();
    // Следим за звонком, чтобы поднимать/убирать экран звонка поверх локера.
    _callSnapshot = calls.snapshot;
    _callSub = calls.snapshots.listen((s) {
      if (mounted) setState(() => _callSnapshot = s);
    });
  }

  void _onRouteChanged() {
    final location = goRouter.routerDelegate.currentConfiguration.uri.path;
    final isAuthRoute = location == "/auth" || location.startsWith("/auth/");
    context.read<CommonCubit>().setIsAuthRoute(isAuthRoute: isAuthRoute);
  }

  @override
  void dispose() {
    _callSub?.cancel();
    goRouter.routerDelegate.removeListener(_onRouteChanged);
    if (identical(ReportContext.router, goRouter)) ReportContext.router = null;
    getIt.get<PushManager>().onRoute = null;
    Desktop.onRoute = null;
    Desktop.onNotificationReply = null;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> localAuth(BuildContext context) async {
    final localAuth = LocalAuthentication();

    bool didAuthenticate = false;

    try {
      didAuthenticate = await localAuth.authenticate(localizedReason: context.t.common.biometricAuthenticateReason);
    } on LocalAuthException catch (e, stack) {
      if (e.code == LocalAuthExceptionCode.userCanceled) {
        logger.warning("passcode biometric user canceled");
        return;
      }

      logger.handle(e, stack);
      return;
    }

    if (context.mounted && didAuthenticate) {
      context.read<CommonCubit>().unlock();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // info (не debug): переходы жизненного цикла нужны в файловом логе для отладки
    // залипания стрима после звонков (файловый логгер пишет от info и выше).
    logger.info('lifecycle: $state');

    switch (state) {
      case AppLifecycleState.resumed:
        // Убираем блюр не мгновенно: первый после разблокировки кадр движок
        // композитит с устаревшим снапшотом BackdropFilter (растянутая
        // геометрия после сна) — держим слой ещё один кадр, пока свежий кадр
        // не отрисуется, и только потом снимаем.
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => isBlur = false);
        });
        api.setForeground(true);
        // Push-токен мог смениться, пока приложение было в фоне/выгружено.
        unawaited(getIt.get<PushManager>().syncTokens());
        // Таймеры Dart идут по монотонным часам, которые стоят, пока телефон
        // спит, — истёкшее за сон самоуничтожение убрать сейчас и перезавести
        // таймер по настоящему времени (стрим мог и не переподключаться).
        unawaited(SecretChatsSync.instance.expireNow());
        context.read<CommonCubit>().onAppResumed();
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        setState(() {
          isBlur = true;
          _blurEpoch++;
        });
        // Досбрасываем файловый лог перед возможным убийством процесса из фона.
        unawaited(logger.fileLogger.flush());
        // Десктоп: окно свёрнуто или закрыто другим, но приложение работает —
        // стрим держим (пушей нет, новые сообщения приходят только по нему).
        if (!AppPlatform.isDesktop) api.setForeground(false);
        context.read<CommonCubit>().onAppBackgrounded();
      case AppLifecycleState.detached:
        // На Android движок кэшируется на весь процесс, а Activity пересоздаётся
        // (например, после звонка через flutter_callkit_incoming) — тогда прилетает
        // detached, хотя процесс жив. Раньше здесь звали api.shutdown(), который
        // навсегда сбрасывал _authorized и закрывал broadcast incoming: после звонка
        // стрим больше не поднимался («Подключение», send() dropped authorized=false).
        // Трактуем detached как уход в фон — пауза; на resumed стрим переоткроется.
        unawaited(logger.fileLogger.flush());
        api.setForeground(false);
      case AppLifecycleState.inactive:
        // Десктоп: inactive — окно просто потеряло фокус (переключились в
        // другое приложение), это не уход в фон.
        if (AppPlatform.isDesktop) break;
        setState(() {
          isBlur = true;
          _blurEpoch++;
        });
        context.read<CommonCubit>().onAppBackgrounded();
    }
  }

  // Пользователь свернул экран звонка к чатам из-под passcode-лока
  // (CommonCubit.dismissCallOverlay). Навигатора в дереве ещё нет (рисуется
  // ScreenLock), но goRouter — контроллер, его состояние можно менять и вне
  // дерева: переводим на /chats (сбрасывая push `/call`), а calls-флаг не даёт
  // CallGate заново авто-открыть `/call` после ввода кода — останется плашка.
  void _onCallOverlayDismissed() {
    calls.markMinimizeRequest();
    goRouter.go('/chats');
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CommonCubit, CommonState>(
      listenWhen: (previous, current) => !previous.callOverlayDismissed && current.callOverlayDismissed,
      listener: (context, state) => _onCallOverlayDismissed(),
      builder: (context, state) {
        // На /auth (и подпутях) тема принудительно синяя — как в Cupertino.
        final ColorThemeModel colorTheme = state.isAuthRoute ? ColorThemeModel.blue : state.settingsDevice.colorTheme;

        ThemeMode themeMode = ThemeMode.system;
        if (state.settingsDevice.darkMode == DarkModeModel.alwaysOn) {
          themeMode = ThemeMode.dark;
        } else if (state.settingsDevice.darkMode == DarkModeModel.disabled) {
          themeMode = ThemeMode.light;
        }
        // Рамка окна (Windows) — за темой приложения; шлётся только при смене
        // (старт — main.dart), так что из build это безопасно.
        unawaited(
          Desktop.setWindowTheme(switch (themeMode) {
            ThemeMode.dark => DesktopTheme.dark,
            ThemeMode.light => DesktopTheme.light,
            ThemeMode.system => DesktopTheme.system,
          }),
        );

        // Плотность текста: на macOS — до нативных ~13pt из базы 16, как в
        // Mac-приложениях (Telegram); на остальных платформах — компактные
        // 0.95 как раньше. Системный масштаб домножается, а не отбрасывается.
        final double density = AppPlatform.isMacOS ? AppFontSizes.macosScale : AppFontSizes.densityScale;
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(MediaQuery.textScalerOf(context).scale(1.0) * density)),
          child: MaterialApp.router(
            debugShowCheckedModeBanner: kDebugMode,
            routerConfig: goRouter,
            // Десктоп: ⌘/Ctrl+F — поиск, ⌘/Ctrl+N — новое сообщение, Esc — назад.
            shortcuts: AppPlatform.isDesktop ? DesktopShortcuts.shortcuts() : null,
            actions: AppPlatform.isDesktop
                ? DesktopShortcuts.actions(goRouter.go, () => goRouter.routerDelegate.currentConfiguration.uri.path)
                : null,
            localizationsDelegates: const <LocalizationsDelegate<Object>>[
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              // Flutter-овские Material/Cupertino Localizations (см. импорт выше) —
              // нужны Flutter-виджетам (тулбар выделения текста в pin_code_fields).
              // ignore: deprecated_member_use
              flutter_l10n.GlobalMaterialLocalizations.delegate,
              // ignore: deprecated_member_use
              flutter_l10n.GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            supportedLocales: AppLocaleUtils.supportedLocales,
            locale: TranslationProvider.of(context).flutterLocale,
            theme: themes.theme(colorTheme: colorTheme, brightness: Brightness.light),
            darkTheme: themes.theme(colorTheme: colorTheme, brightness: Brightness.dark),
            themeMode: themeMode,
            builder: (context, child) {
              if (!state.isAuthRoute && state.settingsDevice.passcode.isNotEmpty && state.isLocked) {
                // Обход passcode ТОЛЬКО для активного звонка: рисуем экран звонка
                // поверх (вместо ScreenLock), остальное приложение остаётся под
                // кодом. ScreenLock при этом НЕ монтируем, иначе его onOpened
                // спровоцировал бы биометрию за спиной звонка. Когда звонок
                // завершится, подписка на calls.snapshots перерисует билд и вернёт
                // ScreenLock. Экран автономен (всё берёт из синглтона Calls).
                // callOverlayDismissed — пользователь свернул экран звонка к
                // чатам (кнопка на CallView): перестаём рисовать его в обход
                // локера, показываем ScreenLock (навигацию на /chats выполняет
                // слушатель ниже). См. CommonCubit.dismissCallOverlay.
                if (_isCallActive && !state.callOverlayDismissed) {
                  return BlocProvider<CallCubit>(create: (_) => CallCubit()..initialization(), child: const CallMaterial());
                }
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ScreenLock(
                      correctString: '0000',
                      onValidate: (input) => context.read<CommonCubit>().verifyPasscode(input),
                      onUnlocked: () => context.read<CommonCubit>().unlock(),
                      useBlur: false,
                      keyPadConfig: ThemesMaterial.screenLockKeyPad(context),
                      config: ThemesMaterial.screenLockConfig(context),
                      title: Text(context.t.common.biometricPleaseEnterPasscode),
                      customizedButtonChild: state.settingsDevice.passcodeBiometric && state.isBiometricAvailable
                          ? const HugeIcon(icon: HugeIcons.strokeRoundedFingerAccess, size: 48.0)
                          : null,
                      customizedButtonTap: () async =>
                          state.settingsDevice.passcodeBiometric && state.isBiometricAvailable ? await localAuth(context) : null,
                      onOpened: () async => state.settingsDevice.passcodeBiometric && state.isBiometricAvailable && state.autoBiometrics
                          ? await localAuth(context)
                          : null,
                    ),
                    // Десктоп: системные уведомления о новых сообщениях под
                    // замком (без текста, docs/plans/desktop-client.md §12).
                    const LockedNoticesDesktop(),
                  ],
                );
              }

              // Баннер о новом сообщении в другом чате (системные уведомления
              // на переднем плане не показываются).
              return Stack(
                fit: StackFit.expand,
                children: [
                  // Десктоп: где нажали мышью — там откроется контекстное меню
                  // (showActionsMaterial).
                  Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: AppPlatform.isDesktop ? (event) => DesktopPointer.last = event.position : null,
                    child: child ?? const SizedBox.shrink(),
                  ),
                  InAppNoticeHost(
                    router: goRouter,
                    card: (context, notice) => InAppNoticeMaterial(notice: notice),
                  ),
                  // Десктоп: карточка входящего звонка поверх чатов — над
                  // маршрутами и диалогами, чтобы кнопки звонка были всегда
                  // доступны (docs/plans/44-desktop-incoming-call-card.md).
                  if (AppPlatform.isDesktop) const IncomingCallCard(),
                  // Сборка старше минимальной из админки — «Обновите
                  // приложение» поверх всего.
                  AppUpdateGate(
                    builder: (context, current, minimal) => AppUpdateMaterial(current: current, minimal: minimal),
                  ),
                  // Размытие при неактивности — слой поверх, а не обёртка над
                  // child: иначе смена структуры дерева на `inactive` (а его даёт
                  // и всплывающее окно автозаполнения Android) пересоздаёт экран
                  // и закрывает клавиатуру в поле ввода.
                  // Десктоп — без размытия: окно не уходит в «переключатель
                  // приложений», где его надо прятать, а свёрнутое и так не видно.
                  if (!AppPlatform.isDesktop && state.settingsDevice.isBlurOnInactive && isBlur)
                    Positioned.fill(
                      // Ключ пересоздаёт фильтр на каждый цикл inactive→resumed:
                      // без него Impeller переиспользует снапшот, снятый до сна,
                      // и после разблокировки кадр растянут до пары секунд.
                      key: ValueKey(_blurEpoch),
                      child: BlurLayer(
                        blur: 5,
                        blurColor: Theme.of(context).brightness == Brightness.dark ? Colors.black54 : Colors.white54,
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
