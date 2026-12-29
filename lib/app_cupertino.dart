import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
// GlobalCupertinoLocalizations уже приходит из cupertino_ui — прячем дубликат.
import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalCupertinoLocalizations;
// Настоящий Flutter-овский CupertinoLocalizations. cupertino_ui поставляет
// только СВОЙ тип CupertinoLocalizations, а Flutter-виджеты из сторонних
// пакетов (pin_code_fields → CupertinoTextSelectionToolbarButton) требуют
// именно flutter/cupertino-версию, иначе бросают «No CupertinoLocalizations
// found». Тянем делегат под префиксом, чтобы не конфликтовать с cupertino_ui.
// flutter_localizations deprecated с 3.50, но пока сторонние Flutter-виджеты
// не перейдут на cupertino_ui, нужен именно он.
// ignore: deprecated_member_use
import 'package:flutter_localizations/flutter_localizations.dart' as flutter_l10n show GlobalCupertinoLocalizations;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screen_lock/flutter_screen_lock.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:local_auth/local_auth.dart';
// material_ui — только ради его GlobalMaterialLocalizations (см.
// [appCupertinoLocalizationsDelegates]): оба UI-пакета в одном файле конфликтуют.
import 'package:material_ui/material_ui.dart' as material_ui show GlobalMaterialLocalizations;

import 'api.dart';
import 'components/app_update/app_update_common.dart';
import 'components/app_update/app_update_cupertino.dart';
import 'calls.dart';
import 'chats/chats_sync.dart';
import 'cubit.dart';
import 'di.dart';
import 'push.dart';
import 'report_context.dart';
import 'i18n/translations.g.dart';
import 'logger.dart';
import 'models.dart';
import 'repositories.dart';
import 'routers.dart';
import 'screens/call/call_cupertino.dart';
import 'themes.dart';
import 'components.dart';
import 'chats/secret/secret_chats_sync.dart';

/// Делегаты локализации Cupertino-корня. Вынесены в константу, чтобы тест
/// экрана логов (`talker_screen_localizations_test`) собирал его в том же
/// окружении, что и приложение.
const List<LocalizationsDelegate<Object>> appCupertinoLocalizationsDelegates = <LocalizationsDelegate<Object>>[
  // Некоторые Material-виджеты (напр. flutter_screen_lock) требуют
  // MaterialLocalizations, которых нет в GlobalCupertinoLocalizations.delegates.
  // ignore: deprecated_member_use
  GlobalMaterialLocalizations.delegate,
  // То же для material_ui: пакеты, собранные на нём (talker_flutter ≥ 5.4 —
  // экран логов: кнопка «назад» и поиск), ищут СВОЙ тип MaterialLocalizations,
  // а CupertinoApp его не ставит. Без делегата они падают («No
  // MaterialLocalizations found») — в release экран логов превращался в серые
  // плашки ErrorWidget.
  material_ui.GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  // Flutter-овский CupertinoLocalizations (см. импорт выше) — нужен
  // Flutter-виджетам (тулбар выделения текста в pin_code_fields).
  // ignore: deprecated_member_use
  flutter_l10n.GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];

// Cupertino-корень приложения (iOS). Вынесен из main.dart в отдельный файл,
// потому что импортирует cupertino_ui, а Material-корень — material_ui: держать
// оба UI-пакета в одном файле нельзя (конфликт одноимённых символов).
class IperonMessengerCupertino extends StatefulWidget {
  final SettingsDeviceModel settingsDevice;
  final bool isBiometricAvailable;

  const IperonMessengerCupertino({required this.settingsDevice, required this.isBiometricAvailable, super.key});

  @override
  State<IperonMessengerCupertino> createState() => _IperonMessengerCupertino();
}

class _IperonMessengerCupertino extends State<IperonMessengerCupertino> with WidgetsBindingObserver {
  final navigatorGoRouterKey = GlobalKey<NavigatorState>();

  final routers = getIt.get<Routers>();
  final repositories = getIt.get<Repositories>();
  final api = getIt.get<API>();
  final calls = getIt.get<Calls>();
  final logger = getIt.get<Logger>();

  final themes = ThemesCupertino();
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
  // разговор. `incoming` ведёт системная звонилка (CallKit) — свой экран не наш;
  // `idle`/`ended` — звонка нет. Зеркалит CallGate._isActive.
  bool get _isCallActive => switch (_callSnapshot.status) {
    CallStatus.idle || CallStatus.ended || CallStatus.incoming => false,
    _ => true,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    goRouter = routers.cupertino(navigatorGoRouterKey);
    ReportContext.router = goRouter;
    // Тап по push-уведомлению ведёт на нужный экран (см. PushManager.onRoute).
    getIt.get<PushManager>().onRoute = goRouter.go;
    // Смена маршрута не меняет CommonState сама по себе (переход на /auth роутер
    // делает через Auth.refresh → redirect). Поэтому слушаем роутер и прокидываем
    // признак «мы на /auth» в кубит, чтобы тема и код-пароль реагировали.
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

      // При любой ошибке биометрии просто не разблокируем — остаётся код-пароль.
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

        // Приложение снова на переднем плане — стрим поднимется через координатор.
        api.setForeground(true);
        // Push-токен мог смениться, пока приложение было в фоне/выгружено.
        unawaited(getIt.get<PushManager>().syncTokens());
        // Бейдж на иконке в фоне ставили пуши — сверить с прочитанным здесь.
        ChatsSync.instance.refreshBadge();
        // Таймеры Dart идут по монотонным часам, которые стоят, пока телефон
        // спит, — истёкшее за сон самоуничтожение убрать сейчас и перезавести
        // таймер по настоящему времени (стрим мог и не переподключаться).
        unawaited(SecretChatsSync.instance.expireNow());
        // Проверяем, не пора ли заблокировать экран по таймауту авто-блокировки.
        context.read<CommonCubit>().onAppResumed();
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        setState(() {
          isBlur = true;
          _blurEpoch++;
        });

        // Досбрасываем файловый лог: при убийстве процесса из фона хвост буфера
        // иначе теряется — а это как раз момент диагностики звонков.
        unawaited(logger.fileLogger.flush());
        // Ушли в фон — стрим встанет на паузу (с грейс-периодом).
        api.setForeground(false);
        // Засекаем время ухода в фон для авто-блокировки.
        context.read<CommonCubit>().onAppBackgrounded();
      case AppLifecycleState.detached:
        // detached трактуем как уход в фон (пауза), а не завершение процесса:
        // api.shutdown() навсегда сбрасывал _authorized и закрывал broadcast
        // incoming, из-за чего после звонка/пересоздания хоста стрим больше не
        // поднимался («Подключение», send() dropped authorized=false). На resumed
        // стрим переоткроется. См. app_material.dart.
        unawaited(logger.fileLogger.flush());
        api.setForeground(false);
      case AppLifecycleState.inactive:
        // `inactive` на iOS прилетает на ТРАНЗИЕНТНЫЕ помехи (шторка, переключатель
        // приложений, баннер CallKit/обычный сотовый звонок), а не только на уход в
        // фон. Стрим на нём НЕ трогаем: `setForeground(false)` здесь оставлял бы
        // свёрнутую сессию «online» риском залипания? — нет: см. ниже. Раньше тут
        // пробовали и `false` (чтобы presence в фоне ушёл в офлайн для call-пуша), и
        // `true` (чтобы поднять стрим после CallKit, когда `resumed` не пришёл) —
        // оба варианта конфликтуют между собой (presence vs resume). Сейчас входящие
        // в фоне гарантирует сервер (call-push уходит ВСЕГДА, независимо от presence
        // — см. push.go), поэтому здесь foreground НЕ трогаем: реальный уход в фон
        // ловим на `paused`/`hidden`/`detached`, возврат — на `resumed`. Блюр и
        // авто-блокировку по `inactive` оставляем — безвредны и нужны для превью в
        // переключателе.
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
        CupertinoDynamicColor colorSchemeSystem = ThemesCupertino.base(state.settingsDevice.colorTheme);

        Brightness? brightness;
        if (state.settingsDevice.darkMode == DarkModeModel.alwaysOn) {
          brightness = Brightness.dark;
        } else if (state.settingsDevice.darkMode == DarkModeModel.disabled) {
          brightness = Brightness.light;
        }

        // На /auth (и подпутях) тема принудительно синяя. Признак приходит из
        // кубита — его обновляет слушатель роутера (_onRouteChanged).
        if (state.isAuthRoute) {
          colorSchemeSystem = themes.blueScheme;
        }

        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(AppFontSizes.densityScale)),
          child: CupertinoApp.router(
            debugShowCheckedModeBanner: kDebugMode,
            routerConfig: goRouter,
            localizationsDelegates: appCupertinoLocalizationsDelegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            locale: TranslationProvider.of(context).flutterLocale,
            theme: CupertinoThemeData(
              brightness: brightness,
              // Светлая — цвет оформления как был, тёмная — светлый тон из
              // seed-схемы Android (см. ThemesCupertino.accent).
              primaryColor: ThemesCupertino.accent(colorSchemeSystem),
              primaryContrastingColor: ThemesCupertino.accentContrasting(colorSchemeSystem),
              scaffoldBackgroundColor: const CupertinoDynamicColor.withBrightness(color: Color(0xffffffff), darkColor: Color(0xff1b263b)),
            ),
            builder: (context, child) {
              // На экранах авторизации (/auth и подпути) код-пароль не показываем:
              // пользователь ещё логинится, блокировать нечего.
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
                  return BlocProvider<CallCubit>(create: (_) => CallCubit()..initialization(), child: const CallCupertino());
                }
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ScreenLock(
                      // correctString здесь лишь задаёт число вводимых цифр (digits),
                      // реальная проверка идёт через onValidate по сохранённому хешу.
                      correctString: '0000',
                      onValidate: (input) => context.read<CommonCubit>().verifyPasscode(input),
                      onUnlocked: () => context.read<CommonCubit>().unlock(),
                      useBlur: false,
                      keyPadConfig: ThemesCupertino.screenLockKeyPad(context),
                      config: ThemesCupertino.screenLockConfig(context),
                      title: Text(context.t.common.biometricPleaseEnterPasscode),
                      customizedButtonChild: state.settingsDevice.passcodeBiometric && state.isBiometricAvailable
                          ? HugeIcon(icon: HugeIcons.strokeRoundedFaceId, size: 48, color: ThemesCupertino.screenLockBiometricIcon(context))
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
                  child ?? const SizedBox.shrink(),
                  InAppNoticeHost(
                    router: goRouter,
                    card: (context, notice) => InAppNoticeCupertino(notice: notice),
                  ),
                  // Сборка старше минимальной из админки — «Обновите
                  // приложение» поверх всего.
                  AppUpdateGate(
                    builder: (context, current, minimal) => AppUpdateCupertino(current: current, minimal: minimal),
                  ),
                  // Размытие при неактивности — слой поверх, а не обёртка над
                  // child: иначе смена структуры дерева на `inactive` (а его даёт
                  // и всплывающее окно автозаполнения Android) пересоздаёт экран
                  // и закрывает клавиатуру в поле ввода.
                  if (state.settingsDevice.isBlurOnInactive && isBlur)
                    Positioned.fill(
                      // Ключ пересоздаёт фильтр на каждый цикл inactive→resumed:
                      // без него Impeller переиспользует снапшот, снятый до сна,
                      // и после разблокировки кадр растянут до пары секунд.
                      key: ValueKey(_blurEpoch),
                      child: BlurLayer(
                        blur: 5,
                        blurColor: CupertinoTheme.brightnessOf(context) == Brightness.dark
                            ? CupertinoColors.darkBackgroundGray
                            : CupertinoColors.inactiveGray,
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
