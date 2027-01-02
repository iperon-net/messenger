import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../calls.dart';
import '../../desktop.dart';
import '../../di.dart';
import '../../i18n/translations.g.dart';
import '../../logger.dart';
import '../../peer_names.dart';
import '../../platform.dart';
import '../no_connection_alert.dart';
import 'call_alerts.dart';

/// Слушатель звонков в шелле: подписан на [Calls.snapshots] и открывает
/// полноэкранный `/call` на исходящий звонок и на принятый входящий, а по
/// завершении — закрывает его. Пока звонок активен, но экран `/call` свёрнут,
/// показывает сверху зелёную полоску «вернуться к звонку» — тап переоткрывает
/// `/call`. Сам входящий звонок этот экран не открывает: на мобильных его ведёт
/// системная звонилка, на десктопе — карточка [IncomingCallCard] в корне
/// приложения (тут остаётся подъём окна и уведомление, см.
/// [_syncDesktopIncoming]).
/// Живёт под роутером (обёрнут вокруг `navigationShell`), поэтому у него есть
/// валидный контекст для навигации на корневом навигаторе.
///
/// Провайдится один раз в обоих шеллах (см. `routers.dart`), чтобы входящий
/// ловился на любой вкладке.
class CallGate extends StatefulWidget {
  final Widget child;

  const CallGate({required this.child, super.key});

  @override
  State<CallGate> createState() => _CallGateState();
}

class _CallGateState extends State<CallGate> {
  final _calls = getIt.get<Calls>();
  final _logger = getIt.get<Logger>();

  StreamSubscription<CallSnapshot>? _sub;
  StreamSubscription<void>? _focusSub;

  // Последний снимок звонка — для отрисовки полоски возврата. Обновляется в
  // [_handle] (через setState на события стрима).
  CallSnapshot _snapshot = const CallSnapshot();

  // Открыт ли сейчас `/call` в стеке навигации. Синхронизируется через future
  // от push(): когда экран закрывают (в т.ч. свайпом-назад при живом звонке),
  // future завершается и флаг сбрасывается — тогда полоска возврата (или тап по
  // ongoing-нотификации) сможет открыть экран заново.
  bool _routeOpen = false;
  GoRouterDelegate? _pendingCloseDelegate;
  VoidCallback? _pendingCloseListener;

  // Был ли звонок активен на прошлом снимке — чтобы авто-открывать `/call`
  // только на переходе в активное состояние (начало звонка), а не переоткрывать
  // после того, как пользователь сам свернул экран во время звонка.
  bool _wasActive = false;

  // callId звонка, для которого уже показали пояснительный алерт/плашку
  // (запрещён приватностью или нет сети). Дедуп: снимок `ended` приходит раз, но
  // защищаемся и от повторов, чтобы не открыть уведомление дважды на один звонок.
  // Static — переживает пересоздание State (пересборка шелла в 2-секундном
  // окне ended→idle иначе показывала алерт второй раз).
  static String? _alertShownCallId;

  @override
  void initState() {
    super.initState();
    // Начальная синхронизация без setState (билд ещё не прошёл).
    _snapshot = _calls.snapshot;
    // Пользователь свернул экран звонка к чатам из-под passcode-лока: после ввода
    // кода навигатор пересобирается заново с активным звонком. Обычно [_handle]
    // на маунте авто-открыл бы `/call` (переход не-активный → активный), но здесь
    // это вернуло бы экран звонка вместо чатов. Считаем звонок «уже активным на
    // старте» — авто-открытия не будет, останется только плашка возврата.
    if (_calls.consumeMinimizeRequest()) {
      _wasActive = _isActive(_snapshot.status);
    }
    _handle(_snapshot, initial: true);
    _sub = _calls.snapshots.listen((s) => _handle(s, initial: false));
    // Тап по ongoing-нотификации звонка (Android) — переоткрываем `/call`.
    _focusSub = _calls.focusRequests.listen((_) => _openCall());
  }

  void _handle(CallSnapshot snapshot, {required bool initial}) {
    if (!initial && mounted) {
      setState(() => _snapshot = snapshot);
    } else {
      _snapshot = snapshot;
    }

    // Входящий (`incoming`) НЕ открывает свой экран: на обеих мобильных
    // платформах системную звонилку (CallKit/ConnectionService) ведёт ОС — на
    // iOS входящий репортит CallKit из VoIP-push (AppDelegate; сервер шлёт его
    // всегда, см. push.go `ignoreOnline`), на Android — ConnectionService; свой
    // `CallView` поднимаем только с принятия (`connecting`/`active`), чтобы в
    // foreground не было ДВУХ входящих UI (свой экран + системный баннер). На
    // десктопе системной звонилки нет — входящий показывает карточка
    // [IncomingCallCard] (принять / отклонить), отсюда — окно вперёд, значок и
    // уведомление. Исходящий открываем всегда. См. Calls.incomingRings /
    // CallPush._onIncomingRing.
    final active = _isActive(snapshot.status);
    if (AppPlatform.isDesktop) _syncDesktopIncoming(snapshot);

    // Авто-открытие только на переходе не-активный → активный (старт звонка).
    if (active && !_wasActive) {
      _logger.info('call_gate: sync -> active (status=${snapshot.status}), opening /call (routeOpen=$_routeOpen)');
      _openCall();
    }
    _wasActive = active;

    if ((snapshot.status == CallStatus.ended || snapshot.status == CallStatus.idle) && _routeOpen) {
      // Звонок завершён (ended) или уже сброшен в idle (см. Calls._scheduleIdleReset)
      // — сразу закрываем экран звонка, не задерживаясь на «завершён»: пользователь
      // возвращается туда, где был, а не «попадает» на экран звонилки после
      // разговора. Обрабатываем и idle, т.к. звонок с локскрина/фона мог
      // завершиться, пока приложение не рисовало кадры, и pop по ended не отработал.
      WidgetsBinding.instance.addPostFrameCallback((_) => _closeCallRoute());
    }

    // Исходящий звонок не состоялся по объяснимой причине — показываем явное
    // уведомление (алерт на iOS, нижнюю плашку на Android) вместо мелькающего
    // экрана «Звонок завершён»:
    //  - notAllowed  — серверный гейт приватности (абонент принимает звонки
    //    только от контактов, а нас у него в книге нет);
    //  - callsDisabled — у абонента выключены входящие звонки на всех
    //    устройствах (план 41): звонок не начат, гудков не было.
    //  - noConnection — нет сети (звонок даже не начинали, экран не открывался).
    // Экран `/call` (если открылся на `outgoing`) уже закрывается блоком выше —
    // алерт регистрируем следующим post-frame, поэтому он всплывёт поверх того
    // экрана, откуда звонили.
    if (snapshot.status == CallStatus.ended && snapshot.callId != _alertShownCallId) {
      final showAlert = switch (snapshot.endReason) {
        CallEndReason.notAllowed => showCallNotAllowed,
        CallEndReason.callsDisabled => showCallCallsDisabled,
        CallEndReason.noConnection => showNoConnectionAlert,
        // deviceBusy — телефон занят другим звонком (iOS CXCallObserver): исходящий
        // не начали, объясняем алертом.
        CallEndReason.deviceBusy => showCallDeviceBusy,
        _ => null,
      };
      if (showAlert != null) {
        _alertShownCallId = snapshot.callId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          showAlert(context);
        });
      }
    }
  }

  void _closeCallRoute() {
    if (!mounted || !_routeOpen) return;
    // Быстрый новый звонок переиспользует уже открытый `/call`.
    if (_isActive(_snapshot.status)) {
      _cancelPendingClose();
      return;
    }
    final router = GoRouter.of(context);
    if (router.state.matchedLocation != '/call') {
      // Поверх `/call` открыт другой экран: его закрывать нельзя. Дождёмся,
      // когда пользователь вернётся к завершённому звонку, и закроем уже его.
      if (_pendingCloseDelegate != null) return;
      final delegate = router.routerDelegate;
      void listener() {
        if (!mounted || !_routeOpen || _isActive(_snapshot.status)) {
          _cancelPendingClose();
          return;
        }
        if (router.state.matchedLocation != '/call') return;
        _cancelPendingClose();
        WidgetsBinding.instance.addPostFrameCallback((_) => _closeCallRoute());
      }

      _pendingCloseDelegate = delegate;
      _pendingCloseListener = listener;
      delegate.addListener(listener);
      return;
    }
    if (router.canPop()) router.pop();
    _setRouteOpen(false);
  }

  void _cancelPendingClose() {
    final delegate = _pendingCloseDelegate;
    final listener = _pendingCloseListener;
    if (delegate != null && listener != null) delegate.removeListener(listener);
    _pendingCloseDelegate = null;
    _pendingCloseListener = null;
  }

  // Активен ли звонок в смысле «ведём свой экран» (исходящий/соединение/разговор).
  // `idle`/`ended` — звонка нет. `incoming` не активен ни на одной платформе:
  // на мобильных входящего ведёт системная звонилка (CallKit из VoIP-push,
  // Android ConnectionService), на десктопе — карточка входящего
  // ([IncomingCallCard]); свой экран поднимаем только с принятия.
  static bool _isActive(CallStatus status) => switch (status) {
    CallStatus.idle || CallStatus.ended || CallStatus.incoming => false,
    _ => true,
  };

  /// Десктоп: callId входящего, о котором сейчас сообщаем (окно, значок,
  /// уведомление).
  String? _ringingCallId;

  /// Десктоп, входящий: окно вперёд, значок в Dock прыгает, пока не откроют, и
  /// системное уведомление (окно могло быть свёрнуто или за другими окнами;
  /// отнять фокус у другого приложения система может и не дать). Ушли из
  /// `incoming` (приняли, отклонили, звонящий снял) — всё убираем.
  void _syncDesktopIncoming(CallSnapshot snapshot) {
    final ringing = snapshot.status == CallStatus.incoming ? snapshot.callId : null;
    if (ringing == _ringingCallId) return;
    final previous = _ringingCallId;
    _ringingCallId = ringing;
    if (previous != null) {
      unawaited(Desktop.cancelAttention());
      unawaited(Desktop.removeNotification('call:$previous'));
    }
    if (ringing == null) return;
    unawaited(Desktop.showWindow(attention: true));
    // Без контекста: [_handle] вызывается и из initState (маунт с активным
    // входящим, напр. после разблокировки passcode) — зависимость на
    // InheritedWidget оттуда бросает assertion в debug.
    final t = LocaleSettings.instance.currentTranslations.screenCall;
    final body = snapshot.video ? t.incomingVideo : t.incomingAudio;
    unawaited(
      peerDisplayName(snapshot.remoteUserID).then((name) async {
        // Пока узнавали имя, звонок мог закончиться.
        if (_ringingCallId == ringing) await Desktop.showNotification(id: 'call:$ringing', title: name, body: body);
      }),
    );
  }

  // Показывать ли полоску возврата: звонок активен, но экран `/call` свёрнут.
  bool get _shouldShowBanner => !_routeOpen && _isActive(_snapshot.status);

  /// Открывает `/call`, если звонок активен и экран ещё не показан. Отслеживает
  /// закрытие через future от push().
  void _openCall() {
    if (_routeOpen) {
      _logger.info('call_gate: openCall skipped (already open)');
      return;
    }
    final status = _calls.snapshot.status;
    // idle/ended — звонка нет; incoming — чужая территория (системная звонилка
    // на мобильных, карточка входящего на десктопе): свой экран поднимаем лишь
    // с принятия (connecting/active). См. [_isActive].
    if (!_isActive(status)) {
      _logger.info('call_gate: openCall skipped (status=$status)');
      return;
    }

    _setRouteOpen(true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _logger.warning('call_gate: openCall aborted (not mounted)');
        _setRouteOpen(false);
        return;
      }
      // Пока ждали post-frame, звонок мог завершиться (например, на другом
      // устройстве). Не открываем маршрут, который pop по ended уже не сможет
      // найти в навигаторе до следующего кадра.
      if (!_isActive(_calls.snapshot.status)) {
        _logger.info('call_gate: openCall aborted (call ended before push)');
        _setRouteOpen(false);
        return;
      }
      _logger.info('call_gate: pushing /call');
      final future = GoRouter.of(context).push('/call');
      // Когда экран звонка закрыт (pop / свайп-назад), сбрасываем флаг, чтобы
      // его можно было открыть снова полоской возврата при живом звонке.
      future.whenComplete(() {
        _logger.info('call_gate: /call route closed');
        _setRouteOpen(false);
      });
    });
  }

  // Меняет [_routeOpen] и перерисовывает полоску (её видимость зависит от флага).
  void _setRouteOpen(bool value) {
    if (_routeOpen == value) return;
    _routeOpen = value;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cancelPendingClose();
    _sub?.cancel();
    _focusSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_shouldShowBanner) return widget.child;
    // Полоска съедает верхний системный инсет своим SafeArea (рисуется под
    // статус-баром), поэтому у содержимого ниже убираем верхний padding —
    // иначе его собственный SafeArea добавил бы второй отступ и появился бы зазор.
    return Column(
      children: [
        CallReturnBanner(snapshot: _snapshot, onTap: _openCall),
        Expanded(
          child: MediaQuery.removePadding(context: context, removeTop: true, child: widget.child),
        ),
      ],
    );
  }
}

/// Зелёная полоска активного звонка поверх содержимого: иконка + статус/таймер,
/// по тапу — переоткрывает `/call`. Тикает раз в секунду для таймера разговора.
/// Та же полоска — у свёрнутой карточки входящего звонка на десктопе
/// ([IncomingCallCard]): своя строка [status], тап возвращает карточку.
class CallReturnBanner extends StatefulWidget {
  final CallSnapshot snapshot;
  final VoidCallback onTap;

  /// Своя строка статуса вместо выведенной из снимка.
  final String? status;

  const CallReturnBanner({required this.snapshot, required this.onTap, this.status, super.key});

  @override
  State<CallReturnBanner> createState() => _CallReturnBannerState();
}

class _CallReturnBannerState extends State<CallReturnBanner> {
  // Зелёный «активного звонка» — чуть темнее системного iOS-green.
  static const _green = Color(0xFF248A3D);

  // Приглушённый (не яркий) красный — когда свой микрофон выключен.
  static const _mutedRed = Color(0xFFA6413B);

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

  static String _formatDuration(Duration d) {
    final total = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final ss = (total % 60).toString().padLeft(2, '0');
    if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$ss';
    return '$m:$ss';
  }

  // Статус-слово полоски (подчёркнутое): «Вызов» до ответа, «Идёт разговор» в
  // разговоре.
  String _statusWord(BuildContext context) {
    final t = context.t.screenCall;
    if (widget.status != null) return widget.status!;
    if (widget.snapshot.status != CallStatus.active) return t.bannerRinging;
    // Кто на другой линии — поясняем тишину прямо в полоске возврата; наша линия
    // раньше: это пользователь может исправить сам.
    final snapshot = widget.snapshot;
    if (snapshot.reconnecting || snapshot.remoteReconnecting) return t.bannerReconnecting;
    if (snapshot.localOnHold) return t.bannerLocalOnHold;
    return snapshot.remoteOnHold ? t.bannerOnHold : t.bannerActive;
  }

  // Таймер разговора (пусто, пока не active) — рядом со статусом, без подчёркивания.
  String _timerText() {
    final at = widget.snapshot.connectedAt;
    if (widget.snapshot.status != CallStatus.active || at == null) return '';
    return _formatDuration(DateTime.now().difference(at));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenCall;
    const white = Color(0xFFFFFFFF);
    final timer = _timerText();
    // Индикация mute — только в разговоре: до соединения remoteMicMuted=true
    // (дорожки ещё нет), и красный/иконка вводили бы в заблуждение.
    final active = widget.snapshot.status == CallStatus.active;
    final localMuted = active && widget.snapshot.micMuted;
    final remoteMuted = active && widget.snapshot.remoteMicMuted;
    return Semantics(
      button: true,
      label: widget.status ?? t.returnToCall,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          // Свой микрофон выключен — приглушённый красный, иначе зелёный.
          color: localMuted ? _mutedRed : _green,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              // Полоска рисуется ВЫШЕ Scaffold — там нет валидного DefaultTextStyle,
              // и Text по умолчанию получил бы дебажное жёлтое двойное подчёркивание.
              // Задаём чистый базовый стиль (в т.ч. decoration: none) для всего текста.
              child: DefaultTextStyle(
                style: const TextStyle(color: white, decoration: TextDecoration.none),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const FaIcon(FontAwesomeIcons.phone, size: 15, color: white),
                    // Собеседник выключил микрофон — иконка перечёркнутого микрофона
                    // сразу после трубки.
                    if (remoteMuted) ...[const SizedBox(width: 8), const FaIcon(FontAwesomeIcons.microphoneSlash, size: 15, color: white)],
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        _statusWord(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: white, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (timer.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        timer,
                        style: const TextStyle(
                          color: white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
