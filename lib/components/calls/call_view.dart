import 'dart:async';
import 'dart:io' show File, Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:flutter/foundation.dart' show listEquals, ValueListenable;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_boring_avatars/flutter_boring_avatars.dart';
import 'package:go_router/go_router.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:material_ui/material_ui.dart' show Tooltip;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../auth.dart';
import '../../call_pip_ios.dart';
import '../../calls.dart';
import '../../cubit.dart';
import '../../desktop.dart';
import '../../di.dart';
import '../../i18n/translations.g.dart';
import '../../media_devices.dart';
import '../../models/constants.dart';
import '../../platform.dart';
import '../../repositories.dart';
import '../../settings.dart';
import '../../themes/cupertino.dart';
import '../../themes/material.dart';
import '../../utils.dart';
import '../../screens/chats/forward_picker.dart';
import '../call_permissions.dart';
import '../no_connection_alert.dart';
import '../user_avatar.dart';
import 'audio_routes_sheet.dart';
import 'call_alerts.dart';
import 'call_more_menu.dart';
import 'call_stage.dart';
import 'device_picker_desktop.dart';
import 'route_picker_button.dart';
import 'screen_share_notices.dart';
import 'screen_source_picker.dart';

/// Подпись статуса «соединение» (общая для экранов 1-на-1 и группового):
/// просто «Соединение…» на первой попытке, «Соединение… · попытка N/M» на
/// ретрае — чтобы соединение после провала попытки не выглядело зависшим
/// (см. [CallSnapshot.connectAttempt]). N прижимаем к M: Remote Config мог
/// сменить лимит посреди звонка, а цикл зафиксировал старый.
String _connectingLabel(BuildContext context, int attempt) {
  if (attempt <= 1) return context.t.screenCall.connecting;
  final total = getIt.get<Settings>().callConnectMaxAttempts;
  return context.t.screenCall.connectingAttempt(n: attempt > total ? total : attempt, total: total);
}

/// Палитра экрана звонка. Две версии — светлая/тёмная (см. [_CallPalette.of]),
/// плюс «поверх медиа» ([_CallPalette.overMedia]): когда на весь экран идёт видео
/// собеседника, текст/контролы всегда светлые для контраста над картинкой,
/// независимо от темы приложения.
class _CallPalette {
  final Color bg;
  final Color fg;
  final Color dim;
  final Color controlBg;
  final Color controlActiveBg;

  /// Цвет имени собеседника (заголовок).
  final Color name;

  /// Цвет строки статуса соединения (calling/connecting/talking/ended…).
  final Color status;

  /// Цвет таймера разговора на активном звонке.
  final Color timer;

  /// Цвет подписей под круглыми кнопками управления.
  final Color buttonLabel;

  const _CallPalette({
    required this.bg,
    required this.fg,
    required this.dim,
    required this.controlBg,
    required this.controlActiveBg,
    required this.name,
    required this.status,
    required this.timer,
    required this.buttonLabel,
  });

  static const _dark = _CallPalette(
    bg: Color(0xFFF2F2F7),
    fg: Color(0xFF1C1C1E),
    dim: Color(0xFF6C6C70),
    controlBg: Color(0xFFE3E3E8),
    controlActiveBg: Color(0xFFCED0D6),
    name: Color(0xFFCED0D6),
    status: Color(0xFFCED0D6),
    timer: Color(0xFFCED0D6),
    buttonLabel: Color(0xFFFFFFFF),
  );

  static const _light = _CallPalette(
    bg: Color(0xFFF2F2F7),
    fg: Color(0xFF1C1C1E),
    dim: Color(0xFF6C6C70),
    controlBg: Color(0xFFE3E3E8),
    controlActiveBg: Color(0xFFCED0D6),
    name: Color(0xFFCED0D6),
    status: Color(0xFFCED0D6),
    timer: Color(0xFFCED0D6),
    buttonLabel: Color(0xFFFFFFFF),
  );

  /// Поверх видео — та же тёмная палитра (светлый текст на картинке).
  static const overMedia = _dark;

  _CallPalette _withBg(Color bg) => _CallPalette(
    bg: bg,
    fg: fg,
    dim: dim,
    controlBg: controlBg,
    controlActiveBg: controlActiveBg,
    name: name,
    status: status,
    timer: timer,
    buttonLabel: buttonLabel,
  );

  /// Палитра под тему приложения: [darkMode] из настроек (система/светлая/тёмная),
  /// для `system` берём яркость платформы. Фон подменяется на зависящий от
  /// оформления [ThemesCupertino.callBackground] / [ThemesMaterial.callBackground],
  /// а остальные цвета (текст/контролы) остаются под яркость.
  static _CallPalette of(BuildContext context, DarkModeModel darkMode) {
    final brightness = switch (darkMode) {
      DarkModeModel.alwaysOn => Brightness.dark,
      DarkModeModel.disabled => Brightness.light,
      DarkModeModel.system => MediaQuery.platformBrightnessOf(context),
    };
    final base = brightness == Brightness.dark ? _dark : _light;
    final bg = Platform.isIOS ? ThemesCupertino.callBackground(context) : ThemesMaterial.callBackground(context);
    return base._withBg(bg);
  }
}

/// Экран звонка (общий для обеих платформ): рендерит удалённое видео на весь
/// экран, локальное — картинкой-в-картинке, а для аудиозвонка — аватар/имя
/// собеседника, плюс панель управления, зависящую от стадии звонка
/// ([CallStatus]). Действия проксируются в [CallCubit] → [Calls]. Платформенные
/// обёртки (`CallCupertino`/`CallMaterial`) лишь дают Scaffold и фон. Палитра
/// следует теме приложения (светлая/тёмная), а поверх активного видео всегда
/// светлая — см. [_CallPalette].
class CallView extends StatefulWidget {
  const CallView({super.key});

  // Семантические цвета кнопок/индикатора — одинаковы в обеих темах (хорошо
  // читаются и на светлом, и на тёмном фоне).
  static const _red = Color(0xFFFF3B30);
  static const _green = Color(0xFF34C759);
  static const _amber = Color(0xFFFF9F0A);

  // Цвет иконки на цветной (красной/зелёной) кнопке — всегда белый в обеих темах.
  static const _onAccent = Color(0xFFFFFFFF);

  @override
  State<CallView> createState() => _CallViewState();
}

class _CallViewState extends State<CallView> with WidgetsBindingObserver {
  // Picture-in-Picture (Android): мини-окно видеозвонка поверх рабочего стола.
  // Канал совпадает с обработчиком в MainActivity.kt. `_pipAllowed` — что мы уже
  // сообщили нативу (дедуп, как у [_wakelockEnabled]); `_inPip` — активен ли режим
  // мини-окна сейчас (натив шлёт `pipModeChanged`), в нём прячем панель управления.
  static const _pipChannel = MethodChannel('net.iperon.messenger/call_pip');
  bool _pipAllowed = false;
  bool _inPip = false;

  // iOS: открыто ли системное PiP-окно ([CallPipIos.pipActive]). Натив закрывает
  // окно при возврате приложения на передний план, но до конца анимации закрытия
  // (и если окно всё же осталось) оно дублирует мини-окно собеседника при свапе:
  // обе плитки показывают одну и ту же удалённую дорожку («два экрана»). На это
  // время мини-окно не рисуем. Аналог на Android — [_inPip].
  bool _systemPipActive = false;

  // Позиция перетаскиваемого мини-окна нашей камеры. Живёт в родителе (а не в
  // [_SelfView]), чтобы пережить выключение/включение камеры: при выключении
  // дорожка становится null и [_SelfView] удаляется из дерева — если бы позиция
  // хранилась в его State, она бы сбрасывалась в дефолт.
  final ValueNotifier<Offset?> _selfViewPos = ValueNotifier(null);

  // Свап камер: `true` — наша камера на весь экран, собеседник в мини-окне
  // (по умолчанию наоборот). Переключается тапом по мини-окну (см. [_SelfView]).
  // Живёт в родителе (а не выводится из снимка), т.к. это чисто локальный выбор
  // раскладки, не связанный с состоянием звонка. Сбрасывается по завершении.
  bool _swapped = false;

  // Ключи для двух видеорендереров (наш/собеседника). Каждый рендерер НАВСЕГДА
  // привязан к своей дорожке; при свапе (Task2) мы перемещаем сам виджет между
  // полноэкранным слотом и мини-окном через [GlobalKey] — Element/State (и нативный
  // FlutterRTCVideoRenderer/текстура) переносятся, а НЕ пересоздаются. Так мы НЕ
  // трогаем `srcObject` рендерера — это критично: смена дорожки у живого рендерера
  // (setSrcObject) гонялась с блоком `renderFrame:` на главном потоке и роняла
  // приложение (EXC_BAD_ACCESS в FlutterRTCVideoRenderer).
  final GlobalKey _remoteViewKey = GlobalKey();
  final GlobalKey _localViewKey = GlobalKey();

  // Task1 (видеозвонок): панель управления/имя скрываются по тапу по экрану и
  // возвращаются следующим тапом; на активном видео сами гаснут через
  // [_overlayHideAfter] бездействия (Telegram-стиль). Отдельный notifier, чтобы
  // переключение видимости перестраивало ТОЛЬКО оверлей, а не тяжёлые рендереры.
  // `_overlayHideable` помнит, включён ли сейчас режим автоскрытия (только на
  // активном видеозвонке — в дозвоне/соединении/аудио панель всегда видна).
  final ValueNotifier<bool> _overlayVisible = ValueNotifier(true);
  Timer? _overlayHideTimer;
  bool _overlayHideable = false;
  static const Duration _overlayHideAfter = Duration(seconds: 4);

  // Рингтон входящего. Играет ТОЛЬКО пока звонок в статусе `incoming` и только
  // там, где входящий ведёт наш экран (iOS-foreground — см. CallGate); на Android
  // и на фоне/локскрине/cold-start iOS входящий ведёт системная звонилка и звонит
  // сама. Зациклённый; гасится при уходе из `incoming` (принятие/отбой) и в
  // [dispose]. Ошибки проигрывания глушим — рингтон косметика, звонок из-за него
  // падать не должен.
  AudioPlayer? _ringtone;

  // Держим экран включённым только на видеозвонке: пользователь смотрит на
  // картинку, а не держит телефон у уха, поэтому системный таймаут гашения/
  // блокировки экрана здесь мешает. Для аудио wakelock НЕ включаем — там экран
  // должен гаснуть штатно и у уха (датчик приближения — CallProximity). Флаг хранит
  // текущее состояние, чтобы не дёргать нативный вызов на каждый build.
  bool _wakelockEnabled = false;

  // Аудио-контекст рингтона. На iOS категория `ambient` — её ГЛУШИТ аппаратный
  // переключатель «без звука» (в отличие от `playback`), т.е. рингтон уважает
  // беззвучный режим. `mixWithOthers` — не выбиваем чужое аудио. Android: usage
  // `notificationRingtone` следует громкости/режиму звонка (в текущем потоке экран
  // входящего показывается лишь на iOS, но контекст задаём корректный).
  static final AudioContext _ringtoneAudioContext = AudioContext(
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient, options: const {AVAudioSessionOptions.mixWithOthers}),
    android: const AudioContextAndroid(
      isSpeakerphoneOn: false,
      stayAwake: false,
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.notificationRingtone,
      audioFocus: AndroidAudioFocus.gainTransientMayDuck,
    ),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Android: слушаем смену режима PiP от натива (вход/выход мини-окна).
    if (Platform.isAndroid) _pipChannel.setMethodCallHandler(_onPipCall);
    // iOS: системное PiP-окно открывается в фоне и может быть открыто уже к
    // монтированию экрана — берём текущее состояние и слушаем дальнейшие смены.
    if (Platform.isIOS) {
      _systemPipActive = CallPipIos.pipActive.value;
      CallPipIos.pipActive.addListener(_onSystemPipActiveChanged);
    }
    // Экран звонка — только портрет: в ландшафте вертикальная колонка контролов
    // не влезала и кнопка отбоя уезжала за пределы экрана. Возвращаем свободную
    // ориентацию при уходе с экрана.
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    // Экран мог открыться сразу на входящем (CallGate пушит `/call` по `incoming`).
    // Слушатель ниже ловит только СМЕНЫ статуса, поэтому стартовый `incoming`
    // заводим здесь, после первого кадра (нужен доступ к CallCubit из контекста).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.read<CallCubit>().state.callStatus == CallStatus.incoming) {
        unawaited(_startRingtone());
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Уходим с экрана звонка — запрещаем PiP и снимаем обработчик канала.
    _syncPipAllowed(false);
    if (Platform.isAndroid) _pipChannel.setMethodCallHandler(null);
    if (Platform.isIOS) CallPipIos.pipActive.removeListener(_onSystemPipActiveChanged);
    unawaited(_stopRingtone());
    _syncWakelock(false);
    _overlayHideTimer?.cancel();
    _overlayVisible.dispose();
    _selfViewPos.dispose();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  /// Обработчик вызовов от натива по PiP-каналу:
  ///  • `pipModeChanged` — вход/выход мини-окна, переключаем компактный лейаут;
  ///  • `pipSwitchCamera` — тап по кнопке «Сменить камеру» в PiP-окне (кнопки в
  ///    PiP не могут дёргать Flutter напрямую, натив ретранслирует их сюда).
  Future<dynamic> _onPipCall(MethodCall call) async {
    if (!mounted) return null;
    switch (call.method) {
      case 'pipModeChanged':
        setState(() => _inPip = call.arguments == true);
      case 'pipSwitchCamera':
        unawaited(context.read<CallCubit>().switchCamera());
      case 'pipClosed':
        // Пользователь закрыл мини-окно крестиком (убрать эту кнопку нельзя — она
        // системная). Система лишь убирает окно, поэтому завершаем звонок сами.
        unawaited(context.read<CallCubit>().hangup());
    }
    return null;
  }

  /// Открылось/закрылось системное PiP-окно — перестраиваем экран, чтобы спрятать
  /// (или вернуть) своё мини-окно на это время (см. [_systemPipActive]).
  void _onSystemPipActiveChanged() {
    if (!mounted) return;
    setState(() => _systemPipActive = CallPipIos.pipActive.value);
  }

  /// Разрешает/запрещает нативу автовход в PiP по Home. Идемпотентно (дедуп по
  /// [_pipAllowed]); только Android. Взводим на активном видеозвонке, снимаем на
  /// аудио/уходе с экрана — иначе любое сворачивание уводило бы в мини-окно.
  void _syncPipAllowed(bool allow) {
    if (!Platform.isAndroid || _pipAllowed == allow) return;
    _pipAllowed = allow;
    unawaited(_pipChannel.invokeMethod<void>('setPipAllowed', allow).catchError((_) {}));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (!mounted) return;
    _lifecycle = lifecycle;
    final cubit = context.read<CallCubit>();
    final isVideoCall =
        cubit.state.video && (cubit.state.callStatus == CallStatus.active || cubit.state.callStatus == CallStatus.connecting);
    if (!isVideoCall) return;

    switch (lifecycle) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        // Уход в фон: на iOS до 18 (и без мини-окна PiP) камера в фоне не снимает
        // — глушим её, чтобы собеседник увидел аватар, а не застывший последний
        // кадр (на Android захват в фоне продолжается, метод там no-op).
        unawaited(_pauseVideoForBackground(cubit));
      case AppLifecycleState.resumed:
        // Возврат из фона: восстанавливаем приглушённую камеру. Кадры сами пойдут в
        // уже существующий рендерер — пересоздавать его НЕЛЬЗЯ (гонка с renderFrame:
        // на главном потоке роняет flutter_webrtc, EXC_BAD_ACCESS).
        unawaited(cubit.resumeVideoAfterBackground());
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        // `inactive` на iOS прилетает и на транзиентные помехи (шторка/переключатель)
        // — камеру на нём НЕ трогаем, иначе моргала бы зря.
        break;
    }
  }

  // Последнее состояние жизненного цикла: пока [_pauseVideoForBackground]
  // ждёт PiP-канал, приложение могло вернуться — глушить камеру в переднем
  // плане нельзя (resume уже отработал как no-op и не вернётся).
  AppLifecycleState? _lifecycle;

  /// Уход в фон на видеозвонке. iOS 18+ с мини-окном PiP — камеру НЕ глушим:
  /// захват в многозадачности разрешён, собеседник продолжает нас видеть (если
  /// система всё же прервёт захват позже, сервис звонков заглушит камеру сам — см.
  /// CallPipIos.onCameraInterrupted). Иначе — глушим, как раньше.
  Future<void> _pauseVideoForBackground(CallCubit cubit) async {
    if (await CallPipIos.keepCameraInBackground()) return;
    if (_lifecycle == AppLifecycleState.resumed) return;
    await cubit.pauseVideoForBackground();
  }

  /// Включает/выключает удержание экрана. Идемпотентно — дёргает нативный вызов
  /// только при реальной смене состояния. Ошибки глушим: wakelock не критичен.
  void _syncWakelock(bool enable) {
    if (_wakelockEnabled == enable) return;
    _wakelockEnabled = enable;
    unawaited(WakelockPlus.toggle(enable: enable).catchError((_) {}));
  }

  /// Включает/выключает режим автоскрытия панели управления (Task1). Вызывается
  /// из [build]; сам notifier трогаем в post-frame, чтобы не мутировать его во
  /// время сборки (иначе setState в [ValueListenableBuilder] на этапе build).
  /// При входе в режим — показываем панель и заводим таймер; при выходе (уход с
  /// активного видео) — гасим таймер и оставляем панель видимой.
  void _syncOverlayHideable(bool hideable) {
    if (_overlayHideable == hideable) return;
    _overlayHideable = hideable;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_overlayHideable) {
        _overlayVisible.value = true;
        _scheduleOverlayHide();
      } else {
        _overlayHideTimer?.cancel();
        _overlayVisible.value = true;
      }
    });
  }

  void _scheduleOverlayHide() {
    _overlayHideTimer?.cancel();
    _overlayHideTimer = Timer(_overlayHideAfter, () {
      if (mounted) _overlayVisible.value = false;
    });
  }

  /// Ревью шага 14: перетаскивание мини-окна не должно обрываться растворением —
  /// на время драга автоскрытие замирает ([_SelfView.onDragStart]/[onDragEnd]).
  void _pauseOverlayHide() {
    _overlayHideTimer?.cancel();
    _overlayVisible.value = true;
  }

  void _resumeOverlayHide() {
    if (_overlayHideable) _scheduleOverlayHide();
  }

  /// Тап по «пустому» видео (Task1): прячет/показывает панель управления. Работает
  /// только в режиме автоскрытия (активный видеозвонок) — иначе панель постоянна.
  void _toggleOverlay() {
    if (!_overlayHideable) return;
    if (_overlayVisible.value) {
      _overlayHideTimer?.cancel();
      _overlayVisible.value = false;
    } else {
      _overlayVisible.value = true;
      _scheduleOverlayHide();
    }
  }

  /// Десктоп: видео собеседника не на весь экран (на большом мониторе лицо
  /// выходило огромным), а «сценой» — кадр 16:9 не шире [_stageMaxWidth] со
  /// скруглением между шапкой (имя, статус, сеть) и кнопками, которые поэтому
  /// всегда видны. Отступы повторяют геометрию [_Overlay]: сверху — шапка в
  /// две строки имени, снизу — блок кнопок и его нижний отступ.
  Widget _stage(CallState state, Widget video) {
    final top = stageTopOffset(notice: _headerNotice(state));
    final bottom = 32 + _Overlay.mediaControlsHeight + 24;
    return Positioned.fill(
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, top, 24, bottom),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _stageMaxWidth),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ColoredBox(color: const Color(0xFF000000), child: video),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const double _stageMaxWidth = 960;

  /// В шапке активного звонка есть строка пояснения ([CallNotice]) — она
  /// занижает «сцену» и мини-окна, чтобы не налезать на неё.
  static bool _headerNotice(CallState state) => state.callStatus == CallStatus.active && CallNotice.of(state) != null;

  /// Ассет рингтона файлом для нативного плеера (пишем разово за сессию).
  static String? _ringtoneFile;

  Future<void> _startRingtone() async {
    // Рингтон своего экрана входящего: iOS на переднем плане и десктоп (там
    // системной звонилки нет вовсе).
    if (!(Platform.isIOS || AppPlatform.isDesktop) || _ringtone != null || _ringtoneNative) return;
    // Токен попытки: перед стартом — сотни мс await'ов (настройки, устройства,
    // извлечение файла). Пришедший в этом окне `_stopRingtone` иначе прошёл бы
    // как no-op, и зацикленный рингтон играл бы поверх разговора.
    final seq = ++_ringtoneSeq;
    try {
      if (AppPlatform.isDesktop) {
        // Через выбранный в «Звонках» динамик (нативно): audioplayers играет
        // только в системный вывод. Файл извлекаем ДО проверки токена: первая
        // загрузка ассета — сотни мс, отмена в этом окне должна успеть.
        final settings = await getIt.get<DeviceRepositories>().settingsDevice.getAll();
        final device = MediaDevices.speaker(await MediaDevices.speakers(), settings)?.id ?? '';
        final file = await _extractRingtone();
        if (seq != _ringtoneSeq) return;
        _ringtoneNative = true;
        await Desktop.playSound(file, device: device);
        return;
      }
      final player = AudioPlayer();
      try {
        if (Platform.isIOS) await player.setAudioContext(_ringtoneAudioContext);
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(0.9);
        if (seq != _ringtoneSeq) {
          unawaited(player.dispose());
          return;
        }
        _ringtone = player;
        await player.play(AssetSource('audio/ringtone.wav'));
      } catch (_) {
        // Ошибка настройки или старта: прибираем плеер сами — нерабочий игрок
        // в `_ringtone` заблокировал бы следующий запуск (старт выходит по
        // `_ringtone != null`) и остался бы неосвобождённым.
        if (_ringtone == player) _ringtone = null;
        unawaited(player.dispose());
      }
    } catch (_) {
      // Рингтон косметика — проигрывание не критично.
    }
  }

  /// Рингтон играет нативно ([Desktop.playSound]) — останавливать [Desktop.stopSound].
  bool _ringtoneNative = false;

  // Токен попытки запуска рингтона: инкрементируется в старт/стоп, чтобы
  // стоп, прилетевший в окно await'ов старта, отменял его (см. [_startRingtone]).
  int _ringtoneSeq = 0;

  Future<String> _extractRingtone() async {
    final cached = _ringtoneFile;
    if (cached != null) return cached;
    final data = await rootBundle.load('assets/audio/ringtone.wav');
    final file = File(p.join((await getTemporaryDirectory()).path, 'ringtone.wav'));
    await file.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    return _ringtoneFile = file.path;
  }

  Future<void> _stopRingtone() async {
    _ringtoneSeq++;
    final player = _ringtone;
    _ringtone = null;
    if (_ringtoneNative) {
      _ringtoneNative = false;
      await Desktop.stopSound();
    }
    if (player == null) return;
    try {
      await player.stop();
      await player.dispose();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final darkMode = context.select((CommonCubit c) => c.state.settingsDevice.darkMode);

    return BlocConsumer<CallCubit, CallState>(
      // Рингтон завязан на статус: заводим на входящем, гасим при любом другом
      // (принятие → connecting, отбой → ended). Реагируем только на смену статуса.
      listenWhen: (prev, curr) => prev.callStatus != curr.callStatus,
      listener: (context, state) {
        if (state.callStatus == CallStatus.incoming) {
          unawaited(_startRingtone());
        } else {
          unawaited(_stopRingtone());
        }
        // Звонок завершился — сбрасываем свап камер, чтобы следующий звонок на этом
        // же экране не унаследовал перевёрнутую раскладку.
        if (state.callStatus == CallStatus.ended || state.callStatus == CallStatus.idle) {
          _swapped = false;
        }
        // Звонок завершился, пока мы в мини-окне (в т.ч. собеседник положил трубку):
        // просим натив закрыть PiP-окно, иначе оно осталось бы висеть после конца
        // звонка. В обычном (не PiP) режиме окно закрывать не нужно — экран звонка
        // свернёт CallGate штатной навигацией.
        if (_inPip && (state.callStatus == CallStatus.ended || state.callStatus == CallStatus.idle)) {
          unawaited(_pipChannel.invokeMethod<void>('exitPip').catchError((_) {}));
        }
      },
      builder: (context, state) {
        final cubit = context.read<CallCubit>();
        final video = state.video;
        final isVideoCall = video && (state.callStatus == CallStatus.active || state.callStatus == CallStatus.connecting);
        // Удерживаем экран включённым, пока идёт видеозвонок; на аудио и после
        // завершения — отпускаем (dispose тоже страхует на уходе с экрана).
        _syncWakelock(isVideoCall);
        // Android: разрешаем автовход в PiP по Home ровно на время видеозвонка.
        _syncPipAllowed(isVideoCall);
        // iOS: имя/аватар собеседника для плейсхолдера в системном мини-окне (само
        // окно и видео в нём ведёт сервис звонков, см. CallPipIos). Дедуп внутри.
        // Групповой звонок — тот, на ком фокус (говорящий), см. [CallSnapshot.focusUserID].
        final focus = _focusOf(state);
        CallPipIos.setPeer(focus?.name ?? state.displayName, focus == null ? state.avatarBytes : focus.avatarBytes);
        // Дорожки берём из сервиса; mediaEpoch в state гарантирует, что при их
        // появлении/смене BlocBuilder перестроит рендереры (сами VideoTrack не
        // участвуют в equality состояния).
        final remoteTrack = cubit.remoteVideoTrack;
        final localTrack = cubit.localVideoTrack;
        // Реально видимое видео с каждой стороны: дорожка есть И камера не
        // выключена (LiveKit при выключении мьютит дорожку, но не отписывает —
        // рендер застыл бы на последнем кадре, поэтому показываем аватар, см.
        // [CallSnapshot.remoteVideoOff]).
        final remoteOn = isVideoCall && remoteTrack != null && !state.remoteVideoOff;
        final localOn = isVideoCall && localTrack != null;

        // Демонстрация экрана (план 27): пока кто-то показывает, она занимает
        // главный экран целиком, без обрезки, а камера собеседника уходит плиткой
        // к левому краю (см. [callStageLayout]). Своя демонстрация не рендерится —
        // на iOS трансляция захватывает и само приложение; вместо неё пояснение
        // ([CallNotice.localScreenShare]). Рендерер сцены живёт, пока та же
        // дорожка: ключ — сама дорожка (на другую показывающего заводим новый,
        // живой рендерер к другой дорожке не перекидываем).
        final screenTrack = state.screenShare ? cubit.remoteScreenTrack : null;
        final Widget? screenVideo = isVideoCall && screenTrack != null
            ? KeyedSubtree(
                key: ObjectKey(screenTrack),
                child: VideoTrackRenderer(screenTrack, fit: VideoViewFit.contain, mirrorMode: VideoViewMirrorMode.auto),
              )
            : null;
        final layout = callStageLayout(
          screen: screenVideo != null,
          isVideoCall: isVideoCall,
          swappedRequested: _swapped,
          localOn: localOn,
          remoteOn: remoteOn,
          pip: _inPip,
        );

        // Task2 — свап камер: при [_swapped] наша камера идёт на весь экран, а
        // собеседник — в мини-окно. Активен только когда наша камера реально есть
        // (иначе главный экран был бы пустым) и вне PiP (в мини-окне ОС всегда
        // показываем собеседника). Тап по мини-окну переключает [_swapped]. Пока
        // главный экран занят демонстрацией — не действует (см. [callStageLayout]).
        final swapped = layout.swapped;

        // Два рендерера, КАЖДЫЙ жёстко привязан к своей дорожке (см. поля-ключи).
        // Рендерим только пока камера реально включена (иначе аватар). Свап меняет
        // не дорожку рендерера, а его слот в дереве — Flutter по [GlobalKey]
        // переносит тот же рендерер, `srcObject` не трогается (нет краша renderFrame).
        // Десктоп — «сцена» (см. [_stage]): кадр целиком, с полями, без обрезки.
        final desktop = AppPlatform.isDesktop;
        final Widget? remoteVideo = remoteOn
            ? KeyedSubtree(
                key: _remoteViewKey,
                // Десктоп — целиком в «сцене»; плиткой у края (при демонстрации) — с обрезкой, как мини-окно.
                child: VideoTrackRenderer(
                  remoteTrack,
                  fit: desktop && !layout.stage ? VideoViewFit.contain : VideoViewFit.cover,
                  mirrorMode: VideoViewMirrorMode.auto,
                ),
              )
            : null;
        final Widget? localVideo = localOn
            ? KeyedSubtree(
                key: _localViewKey,
                child: VideoTrackRenderer(localTrack, fit: VideoViewFit.cover, mirrorMode: VideoViewMirrorMode.auto),
              )
            : null;

        // Что на главном экране и что в мини-окне (с учётом свапа и сцены).
        final mainVideo = swapped ? localVideo : remoteVideo;
        final mainOn = layout.mainOn;
        final pipVideo = swapped ? remoteVideo : localVideo;
        // Мини-окно видно: при свапе — всегда (видео собеседника или его аватар),
        // без свапа — только пока наша камера включена (как было).
        final pipVisible = isVideoCall && !_inPip && (swapped || localOn);

        // Поверх видео — светлая палитра (контраст над картинкой); иначе — под тему.
        // Десктоп: имя и кнопки не над видео, а над и под «сценой» — под тему.
        final palette = mainOn && !desktop ? _CallPalette.overMedia : _CallPalette.of(context, darkMode);

        // Групповой звонок — сетка участников (входящее приглашение — обычный экран
        // входящего с составом в подписи).
        if (state.group && state.callStatus != CallStatus.incoming && !_inPip) {
          _syncOverlayHideable(false);
          return _GroupCallView(state: state, palette: _CallPalette.of(context, darkMode));
        }

        // Task1 + шаг 14: панель управления скрываем по тапу на активном видео с
        // картинкой на главном экране (в дозвоне/соединении/аудио — всегда видна).
        // Десктоп — только пока главный экран занимает демонстрация: плитки на ней,
        // тап возвращает всё; вне сцены видео панель не перекрывает — она постоянна.
        _syncOverlayHideable(
          overlayAutoHides(
            desktop: desktop,
            stage: layout.stage,
            mainOn: mainOn,
            active: state.callStatus == CallStatus.active,
            pip: _inPip,
          ),
        );

        // Единый Stack для обоих режимов (полный экран и мини-окно PiP). Главный
        // видеорендерер — ПЕРВЫМ; при свапе/входе-выходе PiP его виджет переносится
        // по [GlobalKey] (Element/State/текстура сохраняются, дорожка та же). В PiP
        // прячем панель/имя и мини-окно — места нет и они не нужны.
        return ColoredBox(
          color: palette.bg,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  // Главный экран — демонстрация; без неё — видео с учётом свапа.
                  if (layout.stage && screenVideo != null)
                    desktop ? _stage(state, screenVideo) : ColoredBox(color: const Color(0xFF000000), child: screenVideo)
                  else if (mainOn && mainVideo != null)
                    desktop ? _stage(state, mainVideo) : mainVideo,
                  // Слой перехвата тапа по экрану (Task1) — под панелью и мини-окном
                  // (они выше в Stack и получают тап первыми), поверх видео. Тап по
                  // «пустому» видео прячет/показывает панель (см. [_toggleOverlay]).
                  if (!_inPip)
                    Positioned.fill(
                      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _toggleOverlay),
                    ),
                  // В мини-окне ОС без видео собеседника (камера у него выключена) —
                  // его аватар по центру вместо пустого фона.
                  if (_inPip && !mainOn)
                    Center(
                      child: _focusOf(state) == null
                          ? _Avatar(state: state, palette: palette)
                          : UserAvatar(
                              userID: Uint8List.fromList(_focusOf(state)!.userID),
                              placeholderName: getIt.get<Utils>().bytesToHex(Uint8List.fromList(_focusOf(state)!.userID)),
                              size: 96,
                            ),
                    ),
                  if (!_inPip)
                    ValueListenableBuilder<bool>(
                      valueListenable: _overlayVisible,
                      builder: (context, visible, _) => IgnorePointer(
                        ignoring: !visible,
                        child: AnimatedOpacity(
                          opacity: visible ? 1 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: _Overlay(state: state, showVideo: mainOn, overVideo: mainOn && !desktop, palette: palette),
                        ),
                      ),
                    ),
                  // Значок «микрофон собеседника выключен» — по центру над рядом
                  // кнопок управления. Живёт в главном Stack (а НЕ в _Overlay),
                  // поэтому НЕ гаснет вместе с панелью при автоскрытии на видеозвонке
                  // — висит ровно над тем местом, где появляются/скрываются кнопки, и
                  // виден постоянно. Нижний отступ повторяет геометрию панели
                  // ([_Overlay]): её нижний padding (32) + высота блока управления
                  // ([_Overlay.mediaControlsHeight]) + зазор. Нужен именно когда видео
                  // собеседника на главном экране ([mainOn]): при выключенной у него
                  // камере его mute уже показан бейджем на аватаре (см. [_Avatar]).
                  // Слой не перехватывает жесты (нет GestureDetector) — тап по экрану
                  // проходит сквозь него к слою [_toggleOverlay] ниже.
                  // Та же плашка показывает и состояние связи — переподключение /
                  // «на другой линии» (наша или собеседника; приоритетнее mute:
                  // звука в этот момент всё равно нет). См. [CallNotice].
                  if (!_inPip && mainOn && (state.remoteMicMuted || CallNotice.of(state) != null))
                    Positioned.fill(
                      // Шаг 14: во время демонстрации плашка гаснет вместе с панелью.
                      // Ревью: только статус демонстрации — переподключение и удержание
                      // важное, скрывать его нельзя.
                      child: StageFloat(
                        visible: layout.stage && stagePillFades(CallNotice.of(state)) ? _overlayVisible : null,
                        child: SafeArea(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: EdgeInsets.only(bottom: 32 + _Overlay.mediaControlsHeight + 12),
                              child: RemoteMicPill(notice: CallNotice.of(state), peerName: screenSharerName(state)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  // «Надя: звонок отклонён» — приглашение не состоялось (звонок мог
                  // снова стать 1-на-1, когда отказался единственный приглашённый).
                  if (!_inPip)
                    Positioned.fill(
                      child: SafeArea(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 32 + _Overlay.mediaControlsHeight + 56),
                            child: _InviteNotice(state: state),
                          ),
                        ),
                      ),
                    ),
                  // Мини-окно (наша камера, либо собеседник при свапе) — перетаскиваемое
                  // окно картинкой-в-картинке. Держим ПОСЛЕДНИМ в Stack (поверх панели
                  // и слоя тапа), иначе кнопки/слой перехватывали бы его жесты. Внутри —
                  // видеовиджет (тот же, что мог быть на весь экран, переносится по
                  // ключу) либо аватар, когда видео нет.
                  if (pipVisible)
                    _SelfView(
                      // При свапе мини-окно показывает собеседника — то же видео,
                      // что и системное PiP-окно, пока оно открыто (см.
                      // [_systemPipActive]). Без свапа здесь наша камера — дубля нет.
                      hidden: swapped && _systemPipActive,
                      // При демонстрации на главном экране тап ничего не меняет.
                      onTapTile: layout.stage ? () {} : () => setState(() => _swapped = !_swapped),
                      pos: _selfViewPos,
                      maxWidth: constraints.maxWidth,
                      maxHeight: constraints.maxHeight,
                      // Шаг 14: во время демонстрации мини-окно гаснет с панелью.
                      fadeWith: layout.stage ? _overlayVisible : null,
                      onDragStart: _pauseOverlayHide,
                      onDragEnd: _resumeOverlayHide,
                      // Двухстрочная шапка (имя+фамилия) выше — опускаем дефолтную
                      // позицию мини-окна на строку, чтобы оно не налезало на имя
                      // (критично на маленьких экранах).
                      extraTopOffset: (state.nameLines.length > 1 ? 30 : 0) + (_headerNotice(state) ? 24 : 0),
                      child: pipVideo ?? _Avatar(state: state, palette: palette, fill: true),
                    ),
                  // Камера собеседника — плиткой у левого края, пока главный экран
                  // занимает демонстрация. Не перетаскивается и не меняет камеры
                  // местами. Выше панели: она его не перекрывает. Шаг 14: гаснет
                  // вместе с панелью.
                  if (layout.peerTile && remoteVideo != null)
                    _PeerTile(
                      top: stageTileTop(
                        desktop: desktop,
                        safeTop: MediaQuery.paddingOf(context).top,
                        twoNameLines: state.nameLines.length > 1,
                        notice: _headerNotice(state),
                      ),
                      fadeWith: layout.stage ? _overlayVisible : null,
                      child: remoteVideo,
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

/// Перетаскиваемое мини-окно картинкой-в-картинке (Telegram-стиль: остаётся там,
/// где отпустили). Показывает переданный [child] — видеовиджет (нашу камеру, либо
/// собеседника при свапе) или аватар, когда видео нет. Тап по окну зовёт
/// [onTapTile] (родитель меняет камеры местами). Вынесено в отдельный
/// [StatefulWidget], чтобы перетаскивание (частый апдейт позиции) перестраивало
/// ТОЛЬКО это окно, а не весь [CallView] с главным рендерером — иначе движение
/// дёргается. Видеовиджет внутри переносится по [GlobalKey] родителем и НЕ
/// пересоздаётся при свапе (см. комментарий у ключей в [_CallViewState]).
class _SelfView extends StatefulWidget {
  // Содержимое окна: видеовиджет (в KeyedSubtree с GlobalKey) либо аватар.
  final Widget child;
  // Тап по окну — родитель меняет главный экран и мини-окно местами.
  final VoidCallback onTapTile;
  // Позиция окна — во владении родителя [_CallViewState], чтобы пережить
  // выключение/включение камеры (см. комментарий у поля).
  final ValueNotifier<Offset?> pos;
  final double maxWidth;
  final double maxHeight;

  // Доп. отступ сверху для дефолтной позиции окна — сдвигает его ниже под более
  // высокую (двухстрочную) шапку с именем. См. [_SelfViewState._defaultPos].
  final double extraTopOffset;

  // Не рисовать окно, оставив его в дереве: рендерер живой дорожки нельзя
  // пересоздавать (см. комментарий у ключей в [_CallViewState]).
  final bool hidden;

  // Шаг 14: во время демонстрации окно гаснет вместе с панелью (тап возвращает).
  // `null` — рисуется как раньше (вне сцены).
  final ValueListenable<bool>? fadeWith;

  // Ревью шага 14: границы перетаскивания — на них владелец замирает/возобновляет
  // автоскрытие, чтобы окно не растворилось под пальцем.
  final VoidCallback? onDragStart;
  final VoidCallback? onDragEnd;

  const _SelfView({
    required this.child,
    required this.onTapTile,
    required this.pos,
    required this.maxWidth,
    required this.maxHeight,
    this.extraTopOffset = 0,
    this.hidden = false,
    this.fadeWith,
    this.onDragStart,
    this.onDragEnd,
  });

  // Размер окна. Было 110×160, увеличено на 20%.
  static const double _width = 132;
  static const double _height = 192;
  // Отступ от краёв экрана при клампе и в дефолтной позиции.
  static const double _margin = 16;

  @override
  State<_SelfView> createState() => _SelfViewState();
}

class _SelfViewState extends State<_SelfView> {
  // Позиция окна ([widget.pos], левый-верхний угол в системе координат [Stack];
  // `null` — «ещё не двигали» → дефолтный верхний правый угол) обновляется при
  // перетаскивании через [ValueListenableBuilder], поэтому перестраивается ТОЛЬКО
  // [Positioned], а сам [VideoTrackRenderer] остаётся тем же инстансом.
  // Пересоздание тяжёлого рендерера на каждый кадр драга и тормозило движение, и
  // ломало хит-тест по текстуре (после отпускания окно переставало ловить жесты).

  // id активного пальца. Тащим окно ровно одним указателем; остальные игнорируем.
  int? _activePointer;
  // Позиция pointer-down (в координатах окна) и признак сдвига — отличить тап
  // (свап камер) от перетаскивания прямо в [Listener].
  Offset _downPos = Offset.zero;
  bool _moved = false;
  static const double _tapSlop = 12;

  // Обёртка над [widget.child] собирается в [build] и прокидывается в
  // [ValueListenableBuilder] как `child`, поэтому при перетаскивании (обновляется
  // только позиция) НЕ перестраивается. И перетаскивание, И тап (свап камер) ведёт
  // [Listener] по сырым событиям указателя, а НЕ [GestureDetector]: во-первых,
  // одиночный pan проигрывал арену жестов родительскому распознавателю драга (у
  // одномерных распознавателей меньше touch slop); во-вторых — и это ломало свап —
  // у [VideoTrackRenderer] для ЛОКАЛЬНОГО трека на мобильных ВНУТРИ свой
  // [GestureDetector] (зум/фокус), а вложенный распознаватель выигрывает арену и
  // съедал бы наш тап. [Listener] получает события по хит-тесту, вне арены, поэтому
  // работает всегда. Тап = pointer-up без сдвига > [_tapSlop] → свап (onTapTile).
  Widget _buildContent(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        if (_activePointer != null) return;
        _activePointer = event.pointer;
        _downPos = event.localPosition;
        _moved = false;
        // Ревью шага 14: на время драга автоскрытие замирает — окно не должно
        // раствориться под пальцем.
        widget.onDragStart?.call();
      },
      onPointerMove: (event) {
        if (event.pointer != _activePointer) return;
        if ((event.localPosition - _downPos).distance > _tapSlop) _moved = true;
        final base = widget.pos.value ?? _defaultPos;
        widget.pos.value = Offset(
          (base.dx + event.delta.dx).clamp(_SelfView._margin, _maxX),
          (base.dy + event.delta.dy).clamp(_SelfView._margin, _maxY),
        );
      },
      onPointerUp: (event) {
        if (event.pointer != _activePointer) return;
        _activePointer = null;
        widget.onDragEnd?.call();
        // Тап без сдвига — свап камер (Task2). Смена фронт/тыл теперь в ряду кнопок.
        if (!_moved) widget.onTapTile();
      },
      onPointerCancel: (event) {
        if (event.pointer == _activePointer) {
          _activePointer = null;
          widget.onDragEnd?.call();
        }
      },
      child: ClipRRect(borderRadius: BorderRadius.circular(12), child: widget.child),
    );
  }

  double get _maxX => (widget.maxWidth - _SelfView._width - _SelfView._margin).clamp(_SelfView._margin, double.infinity);
  double get _maxY => (widget.maxHeight - _SelfView._height - _SelfView._margin).clamp(_SelfView._margin, double.infinity);
  // Дефолт — справа, ПОД шапкой оверлея (имя собеседника + статус соединения +
  // индикатор качества): отступ от безопасной зоны сверху + ~высота этого блока.
  Offset get _defaultPos => Offset(_maxX, MediaQuery.paddingOf(context).top + 128 + widget.extraTopOffset);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Offset?>(
      valueListenable: widget.pos,
      // child (содержимое) прокидывается насквозь — не перестраивается при драге;
      // [ValueListenableBuilder] погружён внутрь, чтобы скрытие/появление
      // ([widget.fadeWith]) тоже не пересобирало позицию.
      child: StageFloat(visible: widget.fadeWith, child: _buildContent(context)),
      builder: (context, raw, child) {
        final base = raw ?? _defaultPos;
        // Клампим на случай смены размеров экрана (поворот и т.п.).
        final pos = Offset(base.dx.clamp(_SelfView._margin, _maxX), base.dy.clamp(_SelfView._margin, _maxY));
        // Скрытое окно — [Offstage], а не удаление из дерева: содержимое
        // переносится по GlobalKey и его рендерер нельзя пересоздавать.
        return Positioned(
          left: pos.dx,
          top: pos.dy,
          width: _SelfView._width,
          height: _SelfView._height,
          child: Offstage(offstage: widget.hidden, child: child),
        );
      },
    );
  }
}

/// Плитка камеры собеседника у левого края, пока главный экран занимает
/// демонстрация экрана (план 27). Размер — как у мини-окна своей камеры
/// ([_SelfView]); не перетаскивается. Шаг 14: во время демонстрации гаснет
/// вместе с панелью ([fadeWith]).
class _PeerTile extends StatelessWidget {
  final Widget child;
  final double top;
  final ValueListenable<bool>? fadeWith;

  const _PeerTile({required this.child, required this.top, this.fadeWith});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: _SelfView._margin + MediaQuery.paddingOf(context).left,
      top: top,
      width: _SelfView._width,
      height: _SelfView._height,
      child: StageFloat(
        visible: fadeWith,
        child: ClipRRect(borderRadius: BorderRadius.circular(12), child: child),
      ),
    );
  }
}

/// Плавающий элемент сцены (шаг 14): когда [visible] стал `false`, содержимое
/// растворяется и перестаёт ловить жесты — тап проходит к слою показа панели.
/// `null` — элемент рисуется как раньше (вне демонстрации). [ValueListenableBuilder]
/// погружён к содержимому: позиция [_SelfView] при этом не пересобирается.
class StageFloat extends StatelessWidget {
  final ValueListenable<bool>? visible;
  final Widget child;

  const StageFloat({super.key, required this.child, this.visible});

  @override
  Widget build(BuildContext context) {
    final listener = visible;
    if (listener == null) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: listener,
      builder: (context, shown, _) => IgnorePointer(
        ignoring: !shown,
        child: AnimatedOpacity(opacity: shown ? 1 : 0, duration: const Duration(milliseconds: 200), child: child),
      ),
    );
  }
}

class _Overlay extends StatelessWidget {
  final CallState state;
  final bool showVideo;

  /// Имя и статус рисуются поверх видео (мобильные) — тогда под ними подложка.
  final bool overVideo;
  final _CallPalette palette;

  const _Overlay({required this.state, required this.showVideo, required this.overVideo, required this.palette});

  // Размер кнопок ряда управления и их иконок — уменьшены относительно дефолтных
  // 68/28, чтобы 4 кнопки (смена камеры/микрофон/динамик/камера) помещались в ряд.
  static const double _rowButtonSize = 58;
  static const double _rowIconSize = 24;

  // Высота блока управления медиа ([_mediaControls]) при скрытых подписях
  // (_showLabels=false): ряд круглых кнопок ([_rowButtonSize]) + отступ (24) +
  // крупная кнопка отбоя (дефолтные 68 у [_CircleButton]). Используется в
  // [CallView] для позиционирования значка «микрофон собеседника выключен»
  // ровно над этим блоком.
  // Десктоп — один ряд, отбой в нём же.
  static final double mediaControlsHeight = AppPlatform.isDesktop ? _rowButtonSize : _rowButtonSize + 24 + 68;

  // ВРЕМЕННО: подписи под кнопками управления скрыты — смотрим вид «только иконки».
  // Вернуть подписи = сменить на `true`.
  static const bool _showLabels = false;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CallCubit>();
    final active = state.callStatus == CallStatus.active;
    // Кнопка перехода к чатам (правый верхний угол). Показываем на
    // исходящем/соединении/активном разговоре.
    final showAccount =
        state.callStatus == CallStatus.outgoing || state.callStatus == CallStatus.connecting || state.callStatus == CallStatus.active;

    return SafeArea(
      child: Stack(
        // На всё окно: иначе колонка ужимается по самому широкому ряду и прилипает
        // к левому краю (десктоп — ряд кнопок компактный, не во всю ширину).
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  children: [
                    const SizedBox(height: 8),
                    // Для видеозвонка лицо собеседника уже на весь экран — аватар не
                    // дублируем. Для аудио (или до старта видео) показываем аватар.
                    if (!showVideo) ...[_Avatar(state: state, palette: palette), const SizedBox(height: 20)],
                    // Имя + таймер/статус. Поверх видео собеседника ([showVideo])
                    // заворачиваем в полупрозрачную тёмную подложку со скруглением:
                    // светлый текст на светлом кадре (напр. белый фон у собеседника)
                    // иначе не читается. На аудио/аватаре фон экрана сплошной —
                    // подложка не нужна (decoration=null, нулевые отступы).
                    // [IntrinsicWidth] заставляет подложку облегать текст, а не
                    // растягиваться на всю ширину.
                    IntrinsicWidth(
                      child: DecoratedBox(
                        decoration: overVideo
                            ? BoxDecoration(color: const Color(0x52000000), borderRadius: BorderRadius.circular(16))
                            : const BoxDecoration(),
                        child: Padding(
                          padding: overVideo ? const EdgeInsets.symmetric(horizontal: 16, vertical: 10) : EdgeInsets.zero,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Имя в 1–2 строки (RU: фамилия сверху, имя снизу; иначе
                              // наоборот — см. [Utils.composeNameLines]). Каждая строка
                              // с многоточием: длинная фамилия/имя иначе переносились бы
                              // сами (у Text нет лимита), раздувая подложку и рискуя
                              // вертикальным overflow во внешней Column. IntrinsicWidth
                              // ужимает блок по короткой строке, длинную — расширяет до
                              // ширины экрана и обрезает.
                              for (final line in _nameLines(context))
                                Text(
                                  line,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: palette.name, fontSize: 22, fontWeight: FontWeight.w600, height: 1.15),
                                ),
                              const SizedBox(height: 8),
                              // На активном звонке подпись — таймер разговора; иначе —
                              // статус. Перед таймером — иконка качества связи (только
                              // когда LiveKit уже прислал оценку); текста нет, лишь
                              // значок нужного цвета.
                              if (active && state.connectedAt != null)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // Пока оценки качества нет (`unknown`) — иконку не
                                    // показываем вовсе, чтобы не мигать до первой оценки.
                                    if (state.quality != CallQuality.unknown) ...[
                                      _QualityIndicator(quality: state.quality),
                                      const SizedBox(width: 6),
                                    ],
                                    _CallTimer(connectedAt: state.connectedAt!, color: palette.timer),
                                  ],
                                )
                              else
                                Text(
                                  _subtitle(context),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: palette.status, fontSize: 15),
                                ),
                              // Состояние связи (переподключение, «на другой
                              // линии» — наша или собеседника) — поясняем, почему
                              // кого-то не слышно.
                              if (CallNotice.of(state) case final notice? when active) ...[
                                const SizedBox(height: 6),
                                _NoticeRow(notice: notice, color: palette.status, peerName: screenSharerName(state)),
                              ],
                              // Сквозное шифрование: замок + подпись, тап раскрывает
                              // SAS. Виджет сам решает, показывать ли себя.
                              _E2eeBadge(state: state, palette: palette),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                _controls(context, cubit, state),
              ],
            ),
          ),
          if (showAccount && !AppPlatform.isDesktop) Positioned(top: 8, right: 24, child: _AccountButton(palette: palette)),
        ],
      ),
    );
  }

  Widget _controls(BuildContext context, CallCubit cubit, CallState state) {
    final t = context.t.screenCall;
    switch (state.callStatus) {
      case CallStatus.incoming:
        // Кнопки «отклонить»/«принять» разнесены к краям экрана (spaceBetween +
        // боковой отступ), чтобы их было труднее нажать по ошибке.
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CircleButton(
                label: t.decline,
                icon: HugeIcons.strokeRoundedCallEnd03,
                color: CallView._red,
                iconColor: CallView._onAccent,
                palette: palette,
                onTap: cubit.reject,
              ),
              _CircleButton(
                label: t.accept,
                icon: HugeIcons.strokeRoundedCall02,
                color: CallView._green,
                iconColor: CallView._onAccent,
                palette: palette,
                onTap: cubit.accept,
              ),
            ],
          ),
        );
      // Исходящий/соединение показывают тот же набор управления, что и активный
      // разговор (микрофон/динамик/камера + отбой): на исходящем комната LiveKit
      // уже подключена и локальный трек опубликован (см. Calls.startCall →
      // _connectRoom), поэтому mute/динамик работают ещё до ответа абонента.
      case CallStatus.outgoing:
      case CallStatus.connecting:
      case CallStatus.active:
        return _mediaControls(context, cubit, state);
      case CallStatus.ended:
      case CallStatus.idle:
        return const SizedBox.shrink();
    }
  }

  /// Ряд кнопок управления медиа (смена камеры/микрофон/динамик/камера) плюс
  /// кнопка отбоя. Общий для исходящего, соединения и активного разговора. Кнопки
  /// ряда уменьшены ([_rowButtonSize]), чтобы 4 штуки помещались без тесноты;
  /// кнопка отбоя ниже — крупная (по умолчанию).
  Widget _mediaControls(BuildContext context, CallCubit cubit, CallState state) {
    final t = context.t.screenCall;
    const size = _rowButtonSize;
    const iconSize = _rowIconSize;
    final hangup = _CircleButton(
      label: t.hangup,
      icon: HugeIcons.strokeRoundedCallEnd03,
      color: CallView._red,
      iconColor: CallView._onAccent,
      palette: palette,
      size: AppPlatform.isDesktop ? size : 68,
      iconSize: AppPlatform.isDesktop ? iconSize : 28,
      showLabel: _showLabels,
      onTap: cubit.hangup,
    );
    final buttons = <Widget>[
      _CircleButton(
        label: state.micMuted ? t.micOn : t.micOff,
        icon: state.micMuted ? HugeIcons.strokeRoundedMicOff01 : HugeIcons.strokeRoundedMic01,
        color: state.micMuted ? palette.controlActiveBg : palette.controlBg,
        iconColor: palette.fg,
        palette: palette,
        size: size,
        iconSize: iconSize,
        showLabel: _showLabels,
        onTap: cubit.toggleMic,
      ),
      // Выбор аудио-выхода. iOS — системный пикер (AVRoutePickerView:
      // iPhone/Speaker/BT/CarPlay/AirPlay); Android — свой лист устройств
      // (setCommunicationDevice); десктоп — меню динамиков (см.
      // route_picker_button.dart / audio_routes_sheet.dart /
      // device_picker_desktop.dart).
      if (Platform.isIOS)
        RoutePickerButton(
          backgroundColor: palette.controlBg,
          iconColor: palette.fg,
          labelColor: palette.buttonLabel,
          size: size,
          iconSize: iconSize,
          showLabel: _showLabels,
        )
      else if (AppPlatform.isDesktop)
        _CircleButton(
          label: t.audioOutput,
          icon: HugeIcons.strokeRoundedSpeaker,
          color: palette.controlBg,
          iconColor: palette.fg,
          palette: palette,
          size: size,
          iconSize: iconSize,
          showLabel: _showLabels,
          onTap: () => showSpeakerPicker(context),
        )
      else
        AudioOutputButton(
          backgroundColor: palette.controlBg,
          iconColor: palette.fg,
          labelColor: palette.buttonLabel,
          size: size,
          iconSize: iconSize,
          showLabel: _showLabels,
        ),
      // Камера. В аудиозвонке — кнопка «Видео»: апгрейд аудио→видео
      // (публикует нашу камеру, собеседник увидит картинку). В видео —
      // вкл/выкл своей камеры.
      if (!state.video)
        _CircleButton(
          label: t.startVideo,
          icon: HugeIcons.strokeRoundedVideo01,
          color: palette.controlBg,
          iconColor: palette.fg,
          palette: palette,
          size: size,
          iconSize: iconSize,
          showLabel: _showLabels,
          onTap: cubit.enableVideo,
        )
      else
        _CircleButton(
          label: state.cameraOff ? t.cameraOn : t.cameraOff,
          icon: state.cameraOff ? HugeIcons.strokeRoundedVideoOff : HugeIcons.strokeRoundedVideo01,
          color: state.cameraOff ? palette.controlActiveBg : palette.controlBg,
          iconColor: palette.fg,
          palette: palette,
          size: size,
          iconSize: iconSize,
          showLabel: _showLabels,
          onTap: cubit.toggleCamera,
        ),
      // Смена камеры — справа, после кнопки камеры. Только когда наша камера
      // включена (видеозвонок и камера не выключена); при выключенной камере
      // кнопка пропадает (менять нечего). На телефоне — фронт/тыл; на десктопе
      // — меню подключённых камер (device_picker_desktop.dart).
      if (state.video && !state.cameraOff && AppPlatform.isDesktop)
        _CircleButton(
          label: t.switchCamera,
          icon: HugeIcons.strokeRoundedSwitchCamera,
          color: palette.controlBg,
          iconColor: palette.fg,
          palette: palette,
          size: size,
          iconSize: iconSize,
          showLabel: _showLabels,
          onTap: () => showCameraPicker(context),
        ),
      if (state.video && !state.cameraOff && !AppPlatform.isDesktop)
        _CircleButton(
          label: t.switchCamera,
          icon: HugeIcons.strokeRoundedSwitchCamera,
          color: palette.controlBg,
          iconColor: palette.fg,
          palette: palette,
          size: size,
          iconSize: iconSize,
          showLabel: _showLabels,
          onTap: cubit.switchCamera,
        ),
      ..._sharingControls(context, state, palette, size: size, iconSize: iconSize),
    ];
    // Десктоп: окно широкое — один компактный ряд по центру, отбой в нём же, и
    // там же «К чатам» (на мобильных — в правом верхнем углу).
    if (AppPlatform.isDesktop) {
      return _controlsRow([...buttons, _AccountButton(palette: palette, size: size), hangup]);
    }
    return Column(children: [_controlsRow(buttons), const SizedBox(height: 24), hangup]);
  }

  List<String> _nameLines(BuildContext context) {
    // Имя собеседника построчно из профиля (кэш/стрим, см. CallCubit); пока не
    // разрешено — нейтральный фолбэк одной строкой.
    return state.nameLines.isNotEmpty ? state.nameLines : [context.t.screenCall.title];
  }

  String _subtitle(BuildContext context) {
    final t = context.t.screenCall;
    switch (state.callStatus) {
      case CallStatus.incoming:
        // Позвали в групповой звонок — кто в нём.
        if (state.group) {
          final names = [for (final participant in state.participants) participant.name].where((name) => name.isNotEmpty).join(', ');
          return names.isEmpty ? t.groupInvite : '${t.groupInvite}: $names';
        }
        return state.video ? t.incomingVideo : t.incomingAudio;
      case CallStatus.outgoing:
        return t.calling;
      case CallStatus.connecting:
        return _connectingLabel(context, state.connectAttempt);
      case CallStatus.active:
        return t.talking;
      case CallStatus.ended:
        switch (state.endReason) {
          case CallEndReason.rejected:
            return t.endedRejected;
          case CallEndReason.failed:
            return t.endedFailed;
          case CallEndReason.busy:
            return t.endedBusy;
          case CallEndReason.notAllowed:
            return t.endedNotAllowed;
          // Исходящий не начат: у абонента выключены входящие звонки на всех
          // устройствах (объясняем алертом в CallGate — сюда практически не доходит).
          case CallEndReason.callsDisabled:
            return t.endedCallsDisabled;
          case CallEndReason.noConnection:
            return t.endedNoConnection;
          case CallEndReason.connectionLost:
            return t.endedConnectionLost;
          case CallEndReason.unavailable:
            return t.endedUnavailable;
          // Приняли, но звонящий так и не вошёл в комнату.
          case CallEndReason.peerNotJoined:
            return t.endedPeerNotJoined;
          // Разговор состоялся на другом устройстве владельца.
          case CallEndReason.answeredElsewhere:
            return t.endedAnsweredElsewhere;
          // deviceBusy блокирует исходящий ещё до открытия экрана `/call`
          // (CallGate показывает алерт), сюда практически не доходит — нейтральный
          // текст на случай гонки.
          case CallEndReason.deviceBusy:
          case CallEndReason.hangup:
          case CallEndReason.none:
            return t.ended;
        }
      case CallStatus.idle:
        return '';
    }
  }
}

/// Ряд кнопок управления звонком: на мобильных — по всей ширине, на десктопе —
/// компактно по центру (в широком окне иначе кнопки разъезжаются по краям).
Widget _controlsRow(List<Widget> buttons) {
  if (!AppPlatform.isDesktop) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, crossAxisAlignment: CrossAxisAlignment.start, children: buttons);
  }
  return Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (index, button) in buttons.indexed) ...[if (index > 0) const SizedBox(width: 20), button],
    ],
  );
}

/// Тикающий таймер разговора (mm:ss, а от часа — h:mm:ss) от момента
/// [connectedAt]. Обновляется раз в секунду.
class _CallTimer extends StatefulWidget {
  final DateTime connectedAt;
  final Color color;

  const _CallTimer({required this.connectedAt, required this.color});

  @override
  State<_CallTimer> createState() => _CallTimerState();
}

class _CallTimerState extends State<_CallTimer> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static String _format(Duration d) {
    final total = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    final ss = s.toString().padLeft(2, '0');
    if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$ss';
    return '$m:$ss';
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _format(DateTime.now().difference(widget.connectedAt)),
      textAlign: TextAlign.center,
      style: TextStyle(color: widget.color, fontSize: 15, fontFeatures: const [FontFeature.tabularFigures()]),
    );
  }
}

/// Индикатор качества связи: одна иконка сигнала без подписи. Цвет —
/// красный/жёлтый/зелёный по качеству; сила сигнала — полный/средний/слабый.
/// Для [CallQuality.unknown] ничего не рисуем — вызывающий скрывает индикатор
/// целиком, пока оценки нет.
class _QualityIndicator extends StatelessWidget {
  final CallQuality quality;

  const _QualityIndicator({required this.quality});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (quality) {
      CallQuality.excellent => (HugeIcons.strokeRoundedFullSignal, CallView._green),
      CallQuality.good => (HugeIcons.strokeRoundedMediumSignal, CallView._amber),
      CallQuality.poor => (HugeIcons.strokeRoundedLowSignal, CallView._red),
      CallQuality.unknown => (null, CallView._green),
    };
    if (icon == null) return const SizedBox.shrink();
    return HugeIcon(icon: icon, color: color, size: 16);
  }
}

/// Бейдж сквозного шифрования под таймером/статусом: замок + подпись. При
/// согласованном E2EE строка кликабельна — тап раскрывает/сворачивает ниже SAS
/// (4 эмодзи) для сверки от активного MITM. Без E2EE — янтарный перечёркнутый
/// замок. Пока статус не определился (собеседник ещё не вошёл в комнату), ничего
/// не рисуем, чтобы не мигать (см. [CallEncryption]).
class _E2eeBadge extends StatefulWidget {
  final CallState state;
  final _CallPalette palette;

  const _E2eeBadge({required this.state, required this.palette});

  @override
  State<_E2eeBadge> createState() => _E2eeBadgeState();
}

class _E2eeBadgeState extends State<_E2eeBadge> {
  bool _sasExpanded = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenCall;
    final state = widget.state;
    final palette = widget.palette;
    final active = state.callStatus == CallStatus.active;

    final rows = <Widget>[];

    // Сквозное шифрование — на соединении/разговоре, когда статус определился.
    if ((active || state.callStatus == CallStatus.connecting) && state.encryption != CallEncryption.negotiating) {
      if (state.encryption == CallEncryption.encrypted) {
        final canExpand = state.sas.isNotEmpty;
        rows.add(
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: canExpand ? () => setState(() => _sasExpanded = !_sasExpanded) : null,
            child: _badgeRow(
              icon: const HugeIcon(icon: HugeIcons.strokeRoundedSquareLock02, color: CallView._green, size: 14),
              color: CallView._green,
              label: t.encrypted,
              trailing: canExpand
                  ? HugeIcon(
                      icon: _sasExpanded ? HugeIcons.strokeRoundedArrowUp01 : HugeIcons.strokeRoundedArrowDown01,
                      color: CallView._green,
                      size: 12,
                    )
                  : null,
            ),
          ),
        );
        // Раскрывающийся SAS под строкой-замком.
        rows.add(
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeInOut,
            child: (canExpand && _sasExpanded)
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final emoji in state.sas)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(emoji, style: const TextStyle(fontSize: 30)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          t.verifyEmoji,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: palette.dim, fontSize: 11),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        );
      } else {
        rows.add(
          _badgeRow(
            icon: const HugeIcon(icon: HugeIcons.strokeRoundedSquareUnlock02, color: CallView._amber, size: 14),
            color: CallView._amber,
            label: t.notEncrypted,
          ),
        );
      }
    }

    if (rows.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(mainAxisSize: MainAxisSize.min, children: rows),
    );
  }

  /// Одна строка-бейдж: иконка + подпись + опциональный trailing (chevron).
  Widget _badgeRow({required Widget icon, required Color color, required String label, Widget? trailing}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: color, fontSize: 12)),
        if (trailing != null) ...[const SizedBox(width: 4), trailing],
      ],
    );
  }
}

/// Значок «микрофон собеседника выключен»: перечёркнутый микрофон + подпись.
/// Показывается под индикатором качества связи на активном звонке.
// class _RemoteMicIndicator extends StatelessWidget {
//   final Color dim;
//
//   const _RemoteMicIndicator({required this.dim});
//
//   @override
//   Widget build(BuildContext context) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Icon(CupertinoIcons.mic_slash_fill, color: dim, size: 14),
//         const SizedBox(width: 6),
//         Text(context.t.screenCall.remoteMicMuted, style: TextStyle(color: dim, fontSize: 12)),
//       ],
//     );
//   }
// }

/// Аватар собеседника на экране аудиозвонка: скачанная картинка либо
/// BoringAvatar-плейсхолдер (сид — hex userID), как на экране профиля.
class _Avatar extends StatelessWidget {
  final CallState state;
  final _CallPalette palette;

  /// Заполнить всё доступное пространство прямоугольником (скругление даёт внешний
  /// [ClipRRect] окна), а не рисовать круг фиксированного размера. Нужно для
  /// мини-окна PiP: его пропорции неквадратные (132×192), и круглый аватар,
  /// растянутый на всю область, превращался в овал.
  final bool fill;

  const _Avatar({required this.state, required this.palette, this.fill = false});

  static const _size = 128.0;

  @override
  Widget build(BuildContext context) {
    final bytes = state.avatarBytes;

    if (fill) {
      final Widget avatar = bytes != null
          ? Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true)
          : (state.boringAvatarHash.isNotEmpty
                // AnimatedBoringAvatar внутри жёстко квадратный (AspectRatio: 1) —
                // под неквадратным окном узор растянется, поэтому центрируем его
                // квадратом по меньшей стороне и заполняем фоном по краям.
                ? Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: AnimatedBoringAvatar(
                        name: state.boringAvatarHash,
                        type: BoringAvatarType.beam,
                        shape: const RoundedRectangleBorder(),
                        duration: const Duration(milliseconds: 600),
                      ),
                    ),
                  )
                : const SizedBox.shrink());

      return Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(decoration: BoxDecoration(color: palette.controlBg)),
          Positioned.fill(child: avatar),
          if (state.remoteMicMuted) Positioned(right: 4, bottom: 4, child: _MicBadge(palette: palette)),
        ],
      );
    }

    final avatar = bytes != null
        ? ClipOval(
            child: Image.memory(
              bytes,
              width: _size,
              height: _size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              cacheWidth: (_size * MediaQuery.devicePixelRatioOf(context)).round(),
              cacheHeight: (_size * MediaQuery.devicePixelRatioOf(context)).round(),
            ),
          )
        : (state.boringAvatarHash.isNotEmpty
              ? AnimatedBoringAvatar(
                  name: state.boringAvatarHash,
                  type: BoringAvatarType.beam,
                  shape: const CircleBorder(),
                  duration: const Duration(milliseconds: 600),
                )
              : DecoratedBox(
                  decoration: BoxDecoration(color: palette.controlBg, shape: BoxShape.circle),
                ));

    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: avatar),
          // Бейдж «микрофон собеседника выключен» — перечёркнутый микрофон в углу
          // аватара, чтобы было однозначно видно, чей это микрофон.
          if (state.remoteMicMuted) Positioned(right: -2, bottom: -2, child: _MicBadge(palette: palette)),
        ],
      ),
    );
  }
}

/// Круглый бейдж с перечёркнутым микрофоном поверх угла аватара собеседника.
/// Обводка цветом фона экрана визуально «вырезает» бейдж из аватара.
class _MicBadge extends StatelessWidget {
  final _CallPalette palette;

  const _MicBadge({required this.palette});

  static const _size = 36.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        color: CallView._red,
        shape: BoxShape.circle,
        border: Border.all(color: palette.bg, width: 3),
      ),
      alignment: Alignment.center,
      child: const HugeIcon(icon: HugeIcons.strokeRoundedMicOff01, color: CallView._onAccent, size: 18),
    );
  }
}

/// Плашка «микрофон собеседника выключен» для видеозвонка — перечёркнутый
/// микрофон + подпись на тёмном полупрозрачном фоне (читается над любой
/// картинкой). Рисуется в левом верхнем углу и, в отличие от бейджа на аватаре
/// ([_MicBadge]), живёт вне автоскрывающейся панели — виден всё время, пока у
/// собеседника выключен микрофон. Цвета фиксированные (не из палитры): плашка
/// всегда лежит поверх видео, где нужен светлый текст на тёмном.
///
/// [notice] — вместо mute показывает состояние связи (переподключение, «на
/// другой линии»), см. [CallNotice]. Подпись переносится: пояснение длиннее
/// «микрофон выключен» и на узком экране с крупным шрифтом в одну строку не
/// влезает. Класс открыт для widget-теста переноса.
///
/// [peerName] — чей экран на сцене: подпись демонстрации ([CallNotice.peerScreenShare]).
class RemoteMicPill extends StatelessWidget {
  final CallNotice? notice;
  final String peerName;

  const RemoteMicPill({super.key, this.notice, this.peerName = ''});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: const Color(0x62000000), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          notice != null
              ? HugeIcon(icon: notice!.icon, color: CallView._onAccent, size: 18)
              : const HugeIcon(icon: HugeIcons.strokeRoundedMicOff01, color: CallView._red, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              notice?.text(context, peerName: peerName) ?? context.t.screenCall.remoteMicMuted,
              textAlign: TextAlign.center,
              style: const TextStyle(color: CallView._onAccent, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

/// Пояснение к активному звонку, когда кого-то не слышно не по его воле, — и
/// подпись демонстрации экрана (план 27). Приоритет: наше переподключение → его
/// переподключение → мы на другой линии (нас не слышат) → он на другой линии →
/// мы показываем экран → он показывает экран: раньше то, что пользователь может
/// исправить сам. `null` — всё в порядке.
enum CallNotice {
  reconnecting(HugeIcons.strokeRoundedWifiDisconnected01),
  remoteReconnecting(HugeIcons.strokeRoundedWifiDisconnected01),
  localOnHold(HugeIcons.strokeRoundedPause),
  remoteOnHold(HugeIcons.strokeRoundedPause),
  localScreenShare(HugeIcons.strokeRoundedScreenShare),
  peerScreenShare(HugeIcons.strokeRoundedScreenShare);

  // Иконка HugeIcons (формат пакета hugeicons — список SVG-фигур).
  final List<List<dynamic>> icon;

  const CallNotice(this.icon);

  static CallNotice? of(CallState state) {
    if (state.reconnecting) return reconnecting;
    if (state.remoteReconnecting) return remoteReconnecting;
    if (state.localOnHold) return localOnHold;
    if (state.remoteOnHold) return remoteOnHold;
    if (state.localScreenShare) return localScreenShare;
    if (state.screenShare) return peerScreenShare;
    return null;
  }

  /// [peerName] — чей экран на сцене (см. [screenSharerName]); пока имя не
  /// разрешено — нейтральная подпись.
  String text(BuildContext context, {String peerName = ''}) {
    final t = context.t.screenCall;
    return switch (this) {
      reconnecting => t.reconnecting,
      remoteReconnecting => t.remoteReconnecting,
      localOnHold => t.localOnHold,
      remoteOnHold => t.remoteOnHold,
      localScreenShare => t.sharingScreen,
      peerScreenShare => peerName.isEmpty ? t.sharingScreenTitle : t.peerSharingScreen(name: peerName),
    };
  }
}

/// Строка пояснения под именем и таймером: иконка и текст ([CallNotice]) — в
/// шапке звонка 1-на-1 ([_Overlay]) и группового ([_GroupCallView]).
class _NoticeRow extends StatelessWidget {
  final CallNotice notice;
  final Color color;
  final String peerName;

  const _NoticeRow({required this.notice, required this.color, required this.peerName});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        HugeIcon(icon: notice.icon, color: color, size: 16),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            notice.text(context, peerName: peerName),
            textAlign: TextAlign.center,
            style: TextStyle(color: color, fontSize: 15),
          ),
        ),
      ],
    );
  }
}

/// Кнопка в правом верхнем углу экрана звонка — сворачивает экран звонка и
/// переходит к списку чатов (`/chats`).
///
/// Два сценария:
///  1. Обычный (без passcode-лока): экран `/call` открыт как push-маршрут на
///     корневом навигаторе. Просто `context.go('/chats')` уводит на вкладку, но
///     НЕ закрывает этот push корректно — future от `push('/call')` в [CallGate]
///     не завершается, флаг `_routeOpen` залипает в `true`, и плашка возврата
///     (условие `!_routeOpen`) не показывается. Поэтому сначала явно попим экран
///     звонка (это завершит future и покажет плашку), а затем переключаемся на
///     вкладку чатов.
///  2. Под passcode-локом экран звонка нарисован ПОВЕРХ ScreenLock в обход
///     роутера (см. `app_cupertino`/`app_material`) — навигатора в дереве нет,
///     `GoRouter.of` тут недоступен, поэтому pop/go невозможны. Вместо этого
///     просим [CommonCubit.dismissCallOverlay]: app-root спрячет экран звонка и
///     покажет ScreenLock, а на `/chats` переведёт роутер сам (введя код).
class _AccountButton extends StatelessWidget {
  final _CallPalette palette;

  final double size;

  const _AccountButton({required this.palette, this.size = 44});

  void _onTap(BuildContext context) {
    // Под локом экран звонка рисуется в обход роутера — навигации нет, отдаём
    // управление app-root'у через кубит (он покажет ScreenLock и уведёт в чаты
    // после ввода кода).
    if (context.read<CommonCubit>().state.isLocked) {
      context.read<CommonCubit>().dismissCallOverlay();
      return;
    }
    final router = GoRouter.of(context);
    if (router.canPop()) router.pop();
    router.go('/chats');
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _onTap(context),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: palette.controlBg, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: HugeIcon(icon: HugeIcons.strokeRoundedMessagesSquare, color: palette.fg, size: 24),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final String label;
  final List<List<dynamic>> icon;
  final Color color;
  final Color iconColor;
  final _CallPalette palette;
  final VoidCallback onTap;

  /// Диаметр круга и размер иконки (по умолчанию 68/28; ряд управления передаёт
  /// уменьшенные — см. [_Overlay._rowButtonSize]).
  final double size;
  final double iconSize;

  /// Показывать подпись под кнопкой (временно отключается на экране звонка).
  final bool showLabel;

  const _CircleButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.palette,
    required this.onTap,
    this.size = 68,
    this.iconSize = 28,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: HugeIcon(icon: icon, color: iconColor, size: iconSize),
          ),
          // Подпись ограничена по ширине (может переноситься на 2 строки, напр.
          // «Сменить камеру») — чтобы длинный текст не расползался и не ломал ряд.
          if (showLabel) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: size + 24,
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.buttonLabel, fontSize: 13),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// «Добавить участника»: выбор из собеседников личных чатов и контактов, затем
/// приглашение ([Calls.invite]) — у адресата звонит обычный входящий. Отказ
/// сервера объясняем тем же уведомлением, что и для обычного звонка.
Future<void> inviteToCall(BuildContext context) async {
  final cubit = context.read<CallCubit>();
  final t = context.t.screenCall;
  final users = await cubit.inviteCandidates();
  if (!context.mounted) return;
  final user = await showUserPicker(context, title: t.addParticipant, users: users, emptyText: t.addParticipantEmpty);
  if (user == null || !context.mounted) return;
  final result = await cubit.invite(user.userID);
  if (!context.mounted) return;
  switch (result) {
    case CallInviteResult.notAllowed:
      await showCallNotAllowed(context);
    case CallInviteResult.noConnection:
      await showNoConnectionAlert(context);
    case CallInviteResult.full:
      await showCallFull(context);
    case CallInviteResult.sent || CallInviteResult.already || CallInviteResult.failed:
      break;
  }
}

/// Запускает ([CallMoreAction.shareScreen]) или прекращает демонстрацию экрана
/// (план 27) — явно, а не переключением по состоянию: пока меню открыто, показ
/// мог уже закончиться (пользователь — системным интерфейсом), и «Прекратить»
/// по переключению запустил бы новый. На десктопе перед публикацией предлагает
/// выбрать экран или окно; результат, который нужно объяснить (отказ в
/// разрешении, сбой), — плашкой или диалогом.
Future<void> _runScreenShare(BuildContext context, CallMoreAction action) async {
  final cubit = context.read<CallCubit>();
  final result = await (action == CallMoreAction.shareScreen
      ? cubit.startScreenShare(
          pickSource: AppPlatform.isDesktop ? (sources) async => context.mounted ? showScreenSourcePicker(context, sources) : null : null,
        )
      : cubit.stopScreenShare());
  if (context.mounted) showScreenShareResult(context, result);
}

void _runMoreAction(BuildContext context, CallMoreAction action) {
  switch (action) {
    case CallMoreAction.shareScreen:
    case CallMoreAction.cancelScreenShare:
    case CallMoreAction.stopScreenShare:
      unawaited(_runScreenShare(context, action));
    case CallMoreAction.invite:
      unawaited(inviteToCall(context));
  }
}

/// Демонстрация экрана и «Позвать ещё» — кнопки ряда управления (план 27).
/// Десктоп: места хватает, обе кнопки прямые, демонстрация — переключатель.
/// Телефон: ряд не шире пяти кнопок, обе уходят в меню «Ещё» (call_more_menu.dart);
/// кнопки «…» нет, пока в меню нечего показывать.
List<Widget> _sharingControls(
  BuildContext context,
  CallState state,
  _CallPalette palette, {
  required double size,
  required double iconSize,
}) {
  final calls = getIt.get<Calls>();
  final actions = callMoreActions(state, screenShareEnabled: calls.screenShareEnabled, groupCallsEnabled: calls.groupCallsEnabled);
  if (actions.isEmpty) return const [];

  Widget button({required String label, required List<List<dynamic>> icon, required Color color, required VoidCallback onTap}) =>
      _CircleButton(
        label: label,
        icon: icon,
        color: color,
        iconColor: palette.fg,
        palette: palette,
        size: size,
        iconSize: iconSize,
        showLabel: false,
        onTap: onTap,
      );
  if (!AppPlatform.isDesktop) {
    return [
      CallMoreMenu(
        actions: actions,
        active: state.localScreenShare,
        backgroundColor: palette.controlBg,
        activeColor: palette.controlActiveBg,
        iconColor: palette.fg,
        size: size,
        iconSize: iconSize,
        onAction: (action) => _runMoreAction(context, action),
      ),
    ];
  }
  final active = state.callStatus == CallStatus.active;
  final sharing = state.localScreenShare || state.screenSharePending;
  final control = screenShareControl(state, context.t);
  final action = screenShareAction(state);
  return [
    if (screenShareOffered(state, screenShareEnabled: calls.screenShareEnabled))
      Tooltip(
        message: control.label,
        child: button(
          label: control.label,
          icon: control.icon,
          color: sharing ? palette.controlActiveBg : palette.controlBg,
          onTap: () => unawaited(_runScreenShare(context, action)),
        ),
      ),
    if (calls.groupCallsEnabled && active)
      button(
        label: context.t.screenCall.addParticipant,
        icon: HugeIcons.strokeRoundedUserAdd01,
        color: palette.controlBg,
        onTap: () => unawaited(inviteToCall(context)),
      ),
  ];
}

/// Групповой звонок: сетка участников (мы — первая плитка), сверху число
/// участников и время, снизу — микрофон, камера, «Добавить», отбой. Рендерер
/// видео каждого участника привязан к своему [GlobalKey] — при перестройке
/// сетки (кто-то вошёл / вышел) он переносится, а не пересоздаётся (пересоздание
/// рендерера на живой дорожке роняет flutter_webrtc).
class _GroupCallView extends StatefulWidget {
  final CallState state;
  final _CallPalette palette;

  const _GroupCallView({required this.state, required this.palette});

  @override
  State<_GroupCallView> createState() => _GroupCallViewState();
}

class _GroupCallViewState extends State<_GroupCallView> {
  final _keys = <String, GlobalKey>{};

  GlobalKey _key(String id) => _keys.putIfAbsent(id, GlobalKey.new);

  static const _gap = 8.0;

  /// Сетка плиток одной формы (окно шире, чем выше, — 16:9, иначе 3:4): число
  /// колонок — то, при котором плитки крупнее всего. Не растягиваем плитку на всё
  /// свободное место: иначе 2 участника на телефоне — две узкие полосы.
  static ({int columns, Size tile}) _grid(Size area, int count) {
    final aspect = area.width > area.height ? 16 / 9 : 3 / 4;
    var best = (columns: 1, tile: Size.zero);
    for (var columns = 1; columns <= count; columns++) {
      final rows = (count / columns).ceil();
      final byWidth = (area.width - _gap * (columns - 1)) / columns;
      final byHeight = (area.height - _gap * (rows - 1)) / rows;
      final width = byWidth < byHeight * aspect ? byWidth : byHeight * aspect;
      if (width > best.tile.width) best = (columns: columns, tile: Size(width, width / aspect));
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CallCubit>();
    final state = widget.state;
    final palette = widget.palette;
    final t = context.t.screenCall;
    final joined = state.participants.where((participant) => participant.joined).length;

    final local = state.video && !state.cameraOff ? cubit.localVideoTrack : null;
    // Демонстрация экрана (план 27): сцена над лентой плиток, показывающие — с меткой на плитке.
    final screenTrack = state.screenShare ? cubit.remoteScreenTrack : null;
    final tiles = <Widget>[
      _GroupTile(
        name: t.you,
        userID: null,
        avatarBytes: state.selfAvatarBytes,
        seed: getIt.get<Utils>().bytesToHex(Uint8List.fromList(getIt.get<Auth>().session.userID)),
        video: local == null
            ? null
            : KeyedSubtree(
                key: _key('self'),
                child: VideoTrackRenderer(local, fit: VideoViewFit.cover, mirrorMode: VideoViewMirrorMode.auto),
              ),
        micMuted: state.micMuted,
        sharing: state.localScreenShare,
        palette: palette,
      ),
      for (final participant in state.participants) _participantTile(cubit, participant, palette, t.inviteRinging),
    ];

    return ColoredBox(
      color: palette.bg,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
              // На всю ширину: иначе Stack размером с заголовок, и «К чатам»
              // оказывается рядом с ним, у центра.
              child: SizedBox(
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Column(
                      children: [
                        Text(
                          t.groupCallTitle(n: joined + 1),
                          style: TextStyle(color: palette.name, fontSize: 20, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        if (state.callStatus == CallStatus.active && state.connectedAt != null)
                          _CallTimer(connectedAt: state.connectedAt!, color: palette.timer)
                        else
                          Text(
                            state.callStatus == CallStatus.outgoing ? t.calling : _connectingLabel(context, state.connectAttempt),
                            style: TextStyle(color: palette.status, fontSize: 15),
                          ),
                        if (CallNotice.of(state) case final notice? when state.callStatus == CallStatus.active) ...[
                          const SizedBox(height: 6),
                          _NoticeRow(notice: notice, color: palette.status, peerName: screenSharerName(state)),
                        ],
                        _E2eeBadge(state: state, palette: palette),
                      ],
                    ),
                    // «К чатам»: мобильные — в углу, десктоп — в ряду кнопок.
                    if (!AppPlatform.isDesktop) Positioned(top: 0, right: 0, child: _AccountButton(palette: palette)),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  if (screenTrack != null)
                    GroupStage(
                      // Ключ — дорожка: на другого показывающего заводим новый рендерер.
                      video: KeyedSubtree(
                        key: ObjectKey(screenTrack),
                        child: VideoTrackRenderer(screenTrack, fit: VideoViewFit.contain, mirrorMode: VideoViewMirrorMode.auto),
                      ),
                      caption: CallNotice.peerScreenShare.text(context, peerName: screenSharerName(state)),
                    ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        // Десктоп — сетка не шире «сцены» (на большом мониторе плитки
                        // не разрастаются).
                        constraints: const BoxConstraints(maxWidth: 1100),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final grid = _grid(constraints.biggest, tiles.length);
                              // Неполный последний ряд — по центру.
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (var start = 0; start < tiles.length; start += grid.columns) ...[
                                    if (start > 0) const SizedBox(height: _gap),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        for (var i = start; i < tiles.length && i < start + grid.columns; i++) ...[
                                          if (i > start) const SizedBox(width: _gap),
                                          SizedBox.fromSize(size: grid.tile, child: tiles[i]),
                                        ],
                                      ],
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _InviteNotice(state: state),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: _controlsRow([
                _CircleButton(
                  label: state.micMuted ? t.micOn : t.micOff,
                  icon: state.micMuted ? HugeIcons.strokeRoundedMicOff01 : HugeIcons.strokeRoundedMic01,
                  color: state.micMuted ? palette.controlActiveBg : palette.controlBg,
                  iconColor: palette.fg,
                  palette: palette,
                  size: _Overlay._rowButtonSize,
                  iconSize: _Overlay._rowIconSize,
                  showLabel: false,
                  onTap: cubit.toggleMic,
                ),
                _CircleButton(
                  label: !state.video || state.cameraOff ? t.cameraOn : t.cameraOff,
                  icon: !state.video || state.cameraOff ? HugeIcons.strokeRoundedVideoOff : HugeIcons.strokeRoundedVideo01,
                  color: !state.video || state.cameraOff ? palette.controlActiveBg : palette.controlBg,
                  iconColor: palette.fg,
                  palette: palette,
                  size: _Overlay._rowButtonSize,
                  iconSize: _Overlay._rowIconSize,
                  showLabel: false,
                  onTap: state.video ? cubit.toggleCamera : cubit.enableVideo,
                ),
                ..._sharingControls(context, state, palette, size: _Overlay._rowButtonSize, iconSize: _Overlay._rowIconSize),
                if (AppPlatform.isDesktop) _AccountButton(palette: palette, size: _Overlay._rowButtonSize),
                _CircleButton(
                  label: t.hangup,
                  icon: HugeIcons.strokeRoundedCallEnd03,
                  color: CallView._red,
                  iconColor: CallView._onAccent,
                  palette: palette,
                  size: _Overlay._rowButtonSize,
                  iconSize: _Overlay._rowIconSize,
                  showLabel: false,
                  onTap: cubit.hangup,
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _participantTile(CallCubit cubit, CallParticipantView participant, _CallPalette palette, String ringing) {
    final userID = Uint8List.fromList(participant.userID);
    final id = participant.userID.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final track = participant.joined && !participant.videoOff ? cubit.remoteVideoTrackOf(participant.userID) : null;
    return _GroupTile(
      name: participant.name,
      userID: userID,
      avatarBytes: participant.avatarBytes,
      seed: id,
      subtitle: participant.joined ? null : ringing,
      video: track == null
          ? null
          : KeyedSubtree(
              key: _key(id),
              child: VideoTrackRenderer(track, fit: VideoViewFit.cover, mirrorMode: VideoViewMirrorMode.auto),
            ),
      micMuted: participant.joined && participant.micMuted,
      sharing: participant.screenSharing,
      speaking: participant.speaking,
      dimmed: !participant.joined,
      palette: palette,
    );
  }
}

/// Плитка участника: видео или аватар, имя, значок выключенного микрофона,
/// рамка у говорящего; ещё не вошедший («Звонит…») — приглушён.
class _GroupTile extends StatelessWidget {
  final String name;
  final Uint8List? userID;

  /// Фото из кэша (кубит); нет — [UserAvatar] (догрузит) с инициалами.
  final Uint8List? avatarBytes;

  /// hex userID — сид генеративного аватара.
  final String seed;
  final String? subtitle;
  final Widget? video;
  final bool micMuted;
  final bool speaking;
  final bool dimmed;

  /// Показывает экран: метка на плитке — сам экран идёт на сцену (план 27).
  final bool sharing;
  final _CallPalette palette;

  const _GroupTile({
    required this.name,
    required this.userID,
    required this.avatarBytes,
    required this.seed,
    required this.video,
    required this.micMuted,
    required this.palette,
    this.subtitle,
    this.speaking = false,
    this.dimmed = false,
    this.sharing = false,
  });

  @override
  Widget build(BuildContext context) {
    final userID = this.userID;
    return Opacity(
      opacity: dimmed ? 0.55 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          // Цвет «обложки» звонка (фон экрана 1-на-1), чуть светлее фона сетки.
          color: Color.lerp(palette.bg, const Color(0xFFFFFFFF), 0.14),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: speaking ? CallView._green : const Color(0x00000000), width: 3),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (video != null)
                video!
              else
                Center(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = (constraints.biggest.shortestSide * 0.45).clamp(40.0, 120.0);
                      final bytes = avatarBytes;
                      if (bytes != null) {
                        return ClipOval(
                          child: Image.memory(bytes, width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true),
                        );
                      }
                      // Своя плитка без фото — тот же генеративный аватар, что везде.
                      return userID == null
                          ? SizedBox.square(
                              dimension: size,
                              child: AnimatedBoringAvatar(
                                name: seed,
                                type: BoringAvatarType.beam,
                                shape: const CircleBorder(),
                                duration: const Duration(milliseconds: 400),
                              ),
                            )
                          : UserAvatar(userID: userID, placeholderName: seed, size: size);
                    },
                  ),
                ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 8,
                child: Row(
                  children: [
                    // Показывает экран (сам экран — на сцене).
                    if (sharing) ...[
                      HugeIcon(icon: HugeIcons.strokeRoundedScreenShare, color: const Color(0xFFFFFFFF), size: 14),
                      const SizedBox(width: 4),
                    ],
                    if (micMuted) ...[
                      HugeIcon(icon: HugeIcons.strokeRoundedMicOff01, color: const Color(0xFFFFFFFF), size: 16),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(8)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          child: Text(
                            // Показывающий экран помечен и в подписи: сама сцена не даёт понять, чья это плитка.
                            subtitle == null
                                ? (sharing ? '$name · ${context.t.screenCall.sharingScreenTitle}' : name)
                                : '$name · $subtitle',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 13),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «Новый звонок» (трубка на вкладке «Звонки»): «Кому позвонить», затем
/// аудиозвонок сразу — камеру включают уже в звонке. Групповые звонки включены
/// в админке — выбор нескольких галочками (групповой звонок, [Calls.startCall]
/// с `others`), иначе — один человек тапом.
Future<void> startNewCall(BuildContext context) async {
  final t = context.t.screenCalls;
  final users = await callCandidates();
  if (!context.mounted) return;
  final List<PickerUser>? picked;
  if (getIt.get<Calls>().groupCallsEnabled) {
    picked = await showUsersPicker(
      context,
      title: t.pickTitle,
      users: users,
      max: Calls.maxParticipants - 1,
      action: t.pickCall,
      emptyText: context.t.screenCall.addParticipantEmpty,
    );
  } else {
    final user = await showUserPicker(context, title: t.pickTitle, users: users, emptyText: context.t.screenCall.addParticipantEmpty);
    picked = user == null ? null : [user];
  }
  if (picked == null || picked.isEmpty) return;
  await ensureCallMicPermission();
  await getIt.get<Calls>().startCall(toUserID: picked.first.userID, video: false, others: [for (final user in picked.skip(1)) user.userID]);
}

/// Участник группового звонка, на ком фокус мини-окна (PiP); `null` — звонок
/// 1-на-1 или фокуса ещё нет.
CallParticipantView? _focusOf(CallState state) {
  if (!state.group || state.focusUserID.isEmpty) return null;
  for (final participant in state.participants) {
    if (listEquals(participant.userID, state.focusUserID)) return participant;
  }
  return null;
}

/// Чей экран на сцене (план 27) — имя для подписи: в группе — имя участника, в
/// 1-на-1 — собеседник. Пусто, пока имя не разрешено.
/// (шаг 14, ревью) Гаснет ли плашка состояния с панелью во время демонстрации:
/// статус демонстрации — да, состояние связи (переподключение, удержание) — нет.
@visibleForTesting
bool stagePillFades(CallNotice? notice) => notice == null || notice == CallNotice.localScreenShare || notice == CallNotice.peerScreenShare;

String screenSharerName(CallState state) {
  for (final participant in state.participants) {
    if (listEquals(participant.userID, state.screenShareUserID)) return participant.name;
  }
  return state.displayName;
}

/// Короткая плашка «Надя: звонок отклонён / занято / нет ответа» — приглашение
/// в групповой звонок не состоялось (видят все участники). Показывается на
/// несколько секунд при новом [CallState.inviteNoticeSeq].
class _InviteNotice extends StatefulWidget {
  final CallState state;

  const _InviteNotice({required this.state});

  @override
  State<_InviteNotice> createState() => _InviteNoticeState();
}

class _InviteNoticeState extends State<_InviteNotice> {
  static const _shown = Duration(seconds: 4);

  late int _seq = widget.state.inviteNoticeSeq;
  bool _visible = false;
  Timer? _timer;

  @override
  void didUpdateWidget(_InviteNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    final seq = widget.state.inviteNoticeSeq;
    if (seq == _seq) return;
    _seq = seq;
    _timer?.cancel();
    _visible = true;
    _timer = Timer(_shown, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenCall;
    final state = widget.state;
    final name = state.inviteNoticeName.isEmpty ? t.inviteSomeone : state.inviteNoticeName;
    final text = switch (state.inviteNoticeOutcome) {
      'busy' => t.inviteBusy(name: name),
      'noAnswer' => t.inviteNoAnswer(name: name),
      _ => t.inviteDeclined(name: name),
    };
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: _visible ? 1 : 0,
        duration: const Duration(milliseconds: 250),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
          child: DecoratedBox(
            decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                text,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 14),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
