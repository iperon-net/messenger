import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:grpc/grpc.dart';
import 'package:messenger/protobuf/protos/device_info_update_v1.pb.dart';
import 'package:talker_grpc_logger/talker_grpc_logger.dart';

import 'account_scope.dart';
import 'auth.dart';
import 'cdn.dart';
import 'calls.dart';
import 'chats/chats_sync.dart';
import 'chats/media_prepare.dart' show avatarThumbhash;
import 'chats/secret/secret_chats_sync.dart';
import 'client_config.dart';
import 'models.dart' as models;
import 'utils.dart';
import 'crypto.dart';
import 'crypto/session_key.dart';
import 'di.dart';
import 'logger.dart';
import 'platform.dart';
import 'network_usage.dart';
import 'push.dart';
import 'repositories.dart';
import 'settings.dart';
import 'crash_reports.dart';
import 'protobuf.dart';
import 'i18n/translations.g.dart';

enum APIStatus { success, error }

/// Подмешивает заголовок `accept-language` (текущая локаль приложения) во все
/// вызовы клиента. Сервер использует его для локализации писем облачного пароля
/// (код восстановления/верификации email); пустой/незнакомый язык откатывается на
/// язык по умолчанию. Провайдер вычисляется на каждый вызов, поэтому смена локали
/// подхватывается без пересоздания клиента.
class _LocaleInterceptor implements ClientInterceptor {
  const _LocaleInterceptor();

  CallOptions _withLocale(CallOptions options) {
    return options.mergedWith(
      CallOptions(
        providers: [
          (metadata, uri) async {
            metadata['accept-language'] = LocaleSettings.currentLocale.languageCode;
          },
        ],
      ),
    );
  }

  @override
  ResponseFuture<R> interceptUnary<Q, R>(ClientMethod<Q, R> method, Q request, CallOptions options, ClientUnaryInvoker<Q, R> invoker) {
    return invoker(method, request, _withLocale(options));
  }

  @override
  ResponseStream<R> interceptStreaming<Q, R>(
    ClientMethod<Q, R> method,
    Stream<Q> requests,
    CallOptions options,
    ClientStreamingInvoker<Q, R> invoker,
  ) {
    return invoker(method, requests, _withLocale(options));
  }
}

/// Считает трафик gRPC для «Использования трафика»: размер каждого
/// сообщения запроса и ответа (protobuf + 5 байт gRPC-кадра; заголовки HTTP/2
/// и TLS не видны — цифра чуть меньше реальной). Файлы на канале `Upload`
/// считает [CDNManager] — этот перехватчик там не стоит.
class _TrafficInterceptor implements ClientInterceptor {
  _TrafficInterceptor(this._usage);

  final NetworkUsage _usage;

  /// Префикс gRPC-сообщения: флаг сжатия + длина.
  static const _frame = 5;

  ClientMethod<Q, R> _counted<Q, R>(ClientMethod<Q, R> method) => ClientMethod<Q, R>(
    method.path,
    (request) {
      final bytes = method.requestSerializer(request);
      _usage.add(models.TrafficCategory.messages, sent: bytes.length + _frame);
      return bytes;
    },
    (bytes) {
      _usage.add(models.TrafficCategory.messages, received: bytes.length + _frame);
      return method.responseDeserializer(bytes);
    },
  );

  @override
  ResponseFuture<R> interceptUnary<Q, R>(ClientMethod<Q, R> method, Q request, CallOptions options, ClientUnaryInvoker<Q, R> invoker) {
    return invoker(_counted(method), request, options);
  }

  @override
  ResponseStream<R> interceptStreaming<Q, R>(
    ClientMethod<Q, R> method,
    Stream<Q> requests,
    CallOptions options,
    ClientStreamingInvoker<Q, R> invoker,
  ) {
    return invoker(_counted(method), requests, options);
  }
}

/// Состояние двунаправленного gRPC-стрима, наблюдаемое извне (UI/кубитами).
///
/// - [connecting] — стрим ещё не установлен или переподключается: `_open()`
///   вызван, но ни одного входящего сообщения от сервера пока не пришло, либо
///   запланировано переподключение;
/// - [updating] — стрим установлен и сейчас разбирается пачка входящих
///   сообщений (первичная синхронизация);
/// - [connected] — стрим установлен, входящие обработаны, обмен «в покое».
///
/// Паузу в фоне ([_pause]) наружу не отдаём: приложение не видно, показывать
/// статус незачем — при resume `_open()` снова выставит [connecting].
enum ApiConnectionStatus { connecting, updating, connected }

/// Входящее сообщение сервера с уже расшифрованной полезной нагрузкой.
/// Кубиты получают именно его и сразу вызывают `<Тип>_Response.fromBuffer(payload)`
/// — расшифровка сессионным ключом сделана централизованно в [API].
class IncomingMessage {
  final MessageType messageType;
  final Uint8List payload;

  const IncomingMessage({required this.messageType, required this.payload});
}

class APICallStatus {
  final APIStatus status;
  final String error;
  final int statusCode;
  final bool isGrpc;

  /// Трейлер ответа с ошибкой (подробности, например у `auth.accountBlocked`).
  final Map<String, String> trailers;

  const APICallStatus({required this.status, this.error = "", this.isGrpc = false, required this.statusCode, this.trailers = const {}});

  @override
  String toString() {
    return "status=$status, error=$error, statusCode=$statusCode";
  }
}

class API {
  final logger = getIt.get<Logger>();
  final settings = getIt.get<Settings>();

  /// Дедлайн unary-вызовов по умолчанию (план 01-contacts-loading, шаг 5): без
  /// него зависший RPC при живом, но молчащем соединении висит неопределённо и
  /// молча продлевает «загрузку» (контакты, присутствие, профили). 30 с — с
  /// запасом на переподключение канала после обрыва сети; истечение даёт
  /// DEADLINE_EXCEEDED, обрабатываемый как обычную ошибку вызова (retry/офлайн-
  /// ветки уже это умеют). Сигналингу звонков нужен короче — его передают явно
  /// (`timeout` в [unaryEncoded]).
  static final _unaryOptions = CallOptions(timeout: const Duration(seconds: 30));

  late IperonClient client;

  /// Канал [client]. После [resetConnection] здесь уже новый, прежний гасится.
  late ClientChannel _mainChannel;

  /// Отдельный клиент только для стрима `Upload` — на своём [ClientChannel],
  /// чтобы обрывы/отмены upload-стрима не рвали общее gRPC-соединение (см.
  /// конструктор).
  late IperonClient uploadClient;

  // Двунаправленный стрим (rpc Stream в v1.proto).
  //
  // `_outgoing` — очередь исходящих сообщений, которые уходят серверу;
  // `_incoming` — широковещательный поток входящих сообщений, на который
  // подписываются несколько слушателей (кубиты).
  //
  // Открыт ли стрим, решает координатор [_reconcile] по двум условиям:
  // пользователь авторизован ([_session], ставит `Auth`) и приложение на
  // переднем плане ([_appActive], ставит наблюдатель жизненного цикла). При
  // уходе в фон стрим мягко ставится на паузу ([_pause]) — рвётся только gRPC-
  // соединение, а broadcast `_incoming` остаётся живым, чтобы подписки кубитов
  // пережили паузу. Полное закрытие ([_close]) — только на разлогин/выход.
  StreamController<Message>? _outgoing;
  StreamController<IncomingMessage>? _incoming;
  StreamSubscription<Message>? _incomingSubscription;
  ResponseStream<Message>? _responseStream;

  Timer? _reconnectTimer;

  // Фиксированная пауза перед переподключением стрима.
  static const Duration _reconnectDelay = Duration(seconds: 3);

  // Троттлинг DEVICE_INFO_UPDATE: шлём не чаще раза в этот интервал на устройство,
  // чтобы не долбить БД сервера при каждом переподключении/resume из фона. Метка
  // последней отправки (мс эпохи) хранится в локальном кэше по этому ключу.
  static const Duration _deviceInfoUpdateInterval = Duration(hours: 3);
  static const String _deviceInfoUpdateCacheKey = 'device_info_update_sent_at';

  // Сессия аккаунта, от имени которого работает этот [API]: ей шифруются
  // запросы и расшифровывается стрим. Ставит `Auth` ([setSession]); null — не
  // авторизован. [API] не читает глобальный `Auth` — шаг к экземпляру на
  // аккаунт (docs/plans/multi-account.md, этап 2).
  models.Session? _session;

  /// Отозвана сессия [session] (UNAUTHENTICATED или LOGOUT с сервера). Ставит
  /// `Auth`: разлогинивает этот аккаунт, если [session] всё ещё его сессия.
  void Function(models.Session session)? onUnauthenticated;

  // Условия работы стрима и отложенная пауза.
  bool get _authorized => _session != null;

  /// Сессия, которой шифруются запросы; пустая — не авторизован.
  models.Session get _currentSession => _session ?? models.Session();
  bool _appActive = true;
  // Активный звонок: во время звонка приложение на iOS отдаёт передний план
  // CallKit (приходит paused/hidden, а resumed при возврате из CallKit может не
  // прийти) — [_appActive] залипает в false и стрим дропает сигналинг
  // (CALL_HANGUP и т.п.). Пока звонок идёт, держим стрим живым независимо от
  // foreground. Ставит/снимает [Calls] (setCallActive).
  bool _callActive = false;
  // Что сервер должен знать о сессии для presence: открыта ли она пользователем.
  // Отдельно от [_appActive]: при фоновом запуске системой (VoIP / тихий пуш на
  // iOS) жизненный цикл не приходит, [_appActive] остаётся true и стрим нужен
  // (сигналинг звонка), но presence online ставить нельзя — иначе сервер не шлёт
  // пуши, пока стрим не отвалится по keepalive. null — ещё не выяснили (см.
  // [_resolvePresenceForeground]).
  bool? _presenceForeground;
  Timer? _pauseTimer;

  // Задержка перед паузой при уходе в фон: быстрый «свернул-развернул» не должен
  // пересобирать gRPC-соединение.
  static const Duration _backgroundGrace = Duration(seconds: 3);

  // Пересоздание ключа сессии (план 33): срок ведёт [Settings.sessionKeyRotationDays],
  // попытка — при открытии стрима до [Subscribe]; обмен и запись — [_rotateSessionKey].
  late final SessionKeyRotation _keyRotation = SessionKeyRotation(rotate: _rotateSessionKey, days: settings.sessionKeyRotationDays);

  // Таймер «ключу исполнился срок» для долгоживущего соединения (Mac со
  // свёрнутым окном): закрывает и переоткрывает стрим — пересоздание сделает
  // [Subscribe] нового открытия. Во время звонка не срабатывает (откладывается
  // до отбоя, [setCallActive]).
  Timer? _keyRotationTimer;
  // Гейт открытия стрима: создаётся синхронно в [_open] и завершается, когда
  // [_subscribe] этого открытия отработал (пересоздание ключа + Subscribe).
  // Отправки ждут его, чтобы не класть сообщения в стрим до его Subscribe —
  // иначе запрос старым ключом встанет в очередь раньше Subscribe и ответ на
  // него после переключения не расшифруется.
  Completer<void>? _rotationGate;

  // Стрим должен работать, когда пользователь авторизован и приложение на
  // переднем плане ИЛИ идёт активный звонок (см. [_callActive]).
  bool get _shouldRun => _authorized && (_appActive || _callActive);

  /// Стрим сейчас нужен (авторизованы и на переднем плане / идёт звонок): [send]
  /// не выбросит сообщение. Иначе (фон, ответ из CallKit до входа в комнату) —
  /// слать unary-вызовом ([unaryEncoded]).
  bool get streamActive => _shouldRun;

  // Соединение считается открытым, пока жив исходящий контроллер.
  bool get _isRunning => _outgoing != null && !_outgoing!.isClosed;

  // Цепочка последовательной обработки входящих сообщений. Колбэк `.listen`
  // не умеет ждать `await`, поэтому каждое сообщение дообрабатывается в этой
  // цепочке: следующее не начнёт обрабатываться, пока не завершится предыдущее.
  // Это гарантирует порядок и корректную запись в БД.
  Future<void> _processingChain = Future.value();

  // Сколько входящих сообщений сейчас в очереди _processingChain. Пока счётчик
  // > 0 — идёт разбор пачки (статус updating); как только он опустеет — стрим
  // «в покое» (статус connected). См. _setConnectionStatus в _open/_dispatch.
  int _pendingIncoming = 0;

  /// Входящие сообщения сервера с уже расшифрованной нагрузкой. Широковещательный
  /// поток — можно слушать из нескольких мест. Подписка не запускает соединение
  /// сама по себе; открытием стрима управляет координатор [_reconcile].
  Stream<IncomingMessage> get incoming {
    _incoming ??= StreamController<IncomingMessage>.broadcast();
    return _incoming!.stream;
  }

  // Текущее состояние стрима и широковещательный поток его изменений. Стартовое
  // значение — connecting: пока стрим не установлен, мы «соединяемся».
  ApiConnectionStatus _connectionStatus = ApiConnectionStatus.connecting;
  StreamController<ApiConnectionStatus>? _connectionStatusController;

  /// Текущее состояние gRPC-стрима без подписки (для стартового значения в UI).
  ApiConnectionStatus get connectionStatus => _connectionStatus;

  /// Чаты уже догнаны на текущем открытии стрима (см. [_setConnectionStatus]).
  bool _chatsCaughtUp = false;

  /// Изменения состояния gRPC-стрима. Широковещательный поток — можно слушать из
  /// нескольких мест (например, из кубита статуса соединения). Значения приходят
  /// только при смене статуса; текущее берётся из [connectionStatus].
  Stream<ApiConnectionStatus> get connectionStatusStream {
    _connectionStatusController ??= StreamController<ApiConnectionStatus>.broadcast();
    return _connectionStatusController!.stream;
  }

  /// Единая точка смены состояния стрима: не эмитит дубликаты и защищена от
  /// уже закрытого контроллера.
  void _setConnectionStatus(ApiConnectionStatus status) {
    if (_connectionStatus == status) return;
    _connectionStatus = status;
    // Первый «в покое» после (пере)открытия стрима — догнать чаты (pts /
    // GET_DIFFERENCE) и отправить outbox. Сбрасывается в [_teardownStream].
    if (status == ApiConnectionStatus.connected && !_chatsCaughtUp) {
      _chatsCaughtUp = true;
      unawaited(ChatsSync.instance.onConnected());
      if (AppPlatform.hasSecretChats) unawaited(SecretChatsSync.instance.onConnected());
      // Сбои без Crashlytics (десктоп), накопленные офлайн или до входа.
      if (!AppPlatform.hasFirebase) unawaited(CrashReports.instance.flush());
    }
    final controller = _connectionStatusController;
    if (controller != null && !controller.isClosed) {
      controller.add(status);
    }
  }

  /// Отдельный поток расшифрованных полезных нагрузок только заданного [type].
  /// Каждый кубит подписывается на свой тип, не видит чужих сообщений и не знает
  /// про шифрование. Поток широковещательный (наследует [incoming]) и переживает
  /// переподключения стрима.
  ///
  /// Пример в кубите:
  /// ```dart
  ///  class SessionsCubit extends Cubit<SessionsState> {
  ///     SessionsCubit() : super(SessionsState()) {
  ///       _sub = api.on(MessageType.SESSIONS).listen((payload) {
  ///         final response = Sessions_Response.fromBuffer(payload);
  ///         // обновить state ...
  ///       });
  ///     }
  ///
  ///     final api = getIt.get<API>();
  ///     late final StreamSubscription<Uint8List> _sub;
  ///
  ///     @override
  ///     Future<void> close() {
  ///       _sub.cancel();
  ///       return super.close();
  ///     }
  ///   }
  /// ```
  Stream<Uint8List> on(MessageType type) {
    return incoming.where((message) => message.messageType == type).map((message) => message.payload);
  }

  API() {
    logger.debug('API channel target: secure=${settings.apiSecure} ${settings.apiHost}:${settings.apiPort}');
    settings.addListener(_onSettingsChanged);

    client = _createMainClient();

    // `Upload` живёт на СВОЁМ канале, а не на общем с персистентным `Stream`/
    // unary-вызовами. Стрим `Upload` открывается/рвётся/отменяется на каждую
    // попытку заливки (см. `CDNManager._runUploadStream`), а RST_STREAM при его
    // отмене одна из реализаций grpc-dart трактует как protocol error и рвёт
    // всё gRPC-соединение целиком — тогда заодно валится персистентный `Stream`.
    // Отдельный канал изолирует эти обрывы: они не задевают основной трафик.
    uploadClient = IperonClient(_buildChannel('upload'), interceptors: [TalkerGrpcLogger(talker: logger.talker)]);
  }

  /// Основной клиент (unary-вызовы и персистентный стрим) на свежем канале —
  /// то есть на новом TCP+TLS-соединении. Кроме конструктора — в
  /// [resetConnection].
  IperonClient _createMainClient() {
    final channel = _mainChannel = _buildChannel('main');
    return IperonClient(
      channel,
      interceptors: [
        const _LocaleInterceptor(),
        // Сервисы аккаунта создаются, когда его scope уже активен.
        _TrafficInterceptor(NetworkUsage.of(AccountScope.current)),
        TalkerGrpcLogger(talker: logger.talker),
      ],
    );
  }

  /// Заменяет основное соединение новым: unary-вызовы уходят по новому
  /// TCP+TLS-соединению, персистентный стрим переоткрывается на нём же.
  ///
  /// Нужно, когда канал мог «осиротеть» — сеть уже работает, а сокет не
  /// закрылся: запрос по такому соединению ждёт дедлайна, хотя по свежему прошёл
  /// бы (обращение IPR-QBWFCD: `CALL_TOKEN` ждал 30 с, `PRESENCE` следом по
  /// новому соединению — 0,5 с). Вызовы, ушедшие по старому каналу, там и
  /// завершатся: `shutdown` не обрывает начатые RPC.
  Future<void> resetConnection() async {
    final oldChannel = _mainChannel;
    logger.info('api: resetting the main connection');
    client = _createMainClient();
    // Стрим старого клиента закрываем и тут же открываем на новом — без паузы
    // [_reconnectDelay], как при обычном обрыве.
    await _teardownStream();
    _reconcile();
    unawaited(oldChannel.shutdown().catchError((Object error, StackTrace stackTrace) => logger.handle(error, stackTrace)));
  }

  /// Сбой вызова на транспорте — дедлайн, `unavailable` или `unknown`: соединение
  /// могло «осиротеть», и повтор имеет смысл только по новому ([resetConnection]).
  /// Прочие коды — ответ сервера, повтор тот же даст тот же.
  static bool isTransportFailure(APICallStatus status) {
    return status.status != APIStatus.success &&
        const [StatusCode.unknown, StatusCode.deadlineExceeded, StatusCode.unavailable].contains(status.statusCode);
  }

  /// Строит один [ClientChannel] с общими для приложения опциями (TLS, backoff,
  /// keepAlive, кодеки). [label] — только для логов, чтобы различать основной и
  /// upload-канал.
  ClientChannel _buildChannel(String label) {
    return ClientChannel(
      settings.apiHost,
      port: settings.apiPort,

      options: ChannelOptions(
        credentials: settings.apiSecure ? const ChannelCredentials.secure() : const ChannelCredentials.insecure(),
        // `connectionTimeout` — НЕ таймаут подключения: столько одно соединение
        // используется для новых запросов (grpc, `ChannelOptions`), затем клиент
        // поднимает вместо него новое. С 30 с (значение с первичной настройки
        // проекта) каждые полминуты поднималось новое TCP+TLS — unary то 220 мс,
        // то 500–750 мс, — а при смене соединения завершался его keepalive, и
        // персистентный стрим оставался на сокете, который никто не проверял.
        // 30 минут соединение живёт, keepalive работает весь срок. Таймаут
        // подключения — отдельный `connectTimeout`.
        connectionTimeout: const Duration(minutes: 30),
        connectTimeout: const Duration(seconds: 30), // The maximum allowed time to wait for a connection to be established
        userAgent: "Iperon/0.0.1",
        idleTimeout: const Duration(minutes: 5),
        backoffStrategy: (lastBackoff) {
          final base = lastBackoff == null ? const Duration(seconds: 1) : lastBackoff * 1.6;
          final capped = base > const Duration(seconds: 30) ? const Duration(seconds: 30) : base;
          return capped + Duration(milliseconds: Random().nextInt(1000));
        },
        // Таймаут ping 10 с (в пакете 5 с): в мобильной сети ответ на ping
        // опаздывает больше чем на 5 с чаще, чем соединение действительно мертво.
        keepAlive: const ClientKeepAliveOptions(
          pingInterval: Duration(seconds: 30),
          timeout: Duration(seconds: 10),
          permitWithoutCalls: true,
        ),
        codecRegistry: CodecRegistry(codecs: const [GzipCodec(), IdentityCodec()]),
      ),
      channelShutdownHandler: () {
        logger.debug('channelShutdownHandler ($label)');
      },
    );
  }

  /// [retryTransient] — повторить вызов при транзиентном обрыве соединения
  /// (`unavailable`/`unknown`). Только для идемпотентных запросов! Нужно сразу
  /// после выхода: закрытие стрима в [_teardownStream] (RST_STREAM) может уронить
  /// всё HTTP/2-соединение канала, и первый unary после этого (например,
  /// `PASSKEY_LOGIN_BEGIN`) падает на умирающем соединении, а следующая попытка
  /// уже идёт по переподключённому каналу.
  ///
  /// [session] — сессия, которой зашифрован запрос: при UNAUTHENTICATED
  /// разлогинивается она, а не та, что успела стать активной за время запроса.
  Future<APICallStatus> call(Function() func, {bool retryTransient = false, models.Session? session}) async {
    Logger logger = getIt.get<Logger>();

    // Повторы — только для транзиентных обрывов; последняя попытка (или любая
    // другая ошибка) идёт в общий маппинг ниже.
    final maxAttempts = retryTransient ? 3 : 1;
    for (var attempt = 1; ; attempt++) {
      try {
        await func();
        return const APICallStatus(status: APIStatus.success, statusCode: 0);
      } on GrpcError catch (err) {
        final isTransient = [StatusCode.unknown, StatusCode.unavailable].contains(err.code);
        if (!isTransient || attempt >= maxAttempts) return _mapGrpcError(err, session ?? _session);
        logger.logCustom(GrpcErrorLog('transient, retry #$attempt: $err'));
        await Future.delayed(Duration(milliseconds: 300 * attempt));
      }
    }
  }

  APICallStatus _mapGrpcError(GrpcError err, models.Session? session) {
    Logger logger = getIt.get<Logger>();

    logger.logCustom(GrpcErrorLog(err.toString()));

    if ([StatusCode.unauthenticated].contains(err.code)) {
      // Сервер отозвал сессию: `Auth` удалит её из БД и через
      // notifyListeners() уведёт пользователя на /auth (см. Auth.logout).
      // Не гейтим ответ вызывающему коду на разлогине.
      _revoked(session);
      return APICallStatus(status: APIStatus.error, error: "grpcError.unauthenticated", isGrpc: true, statusCode: err.code);
    } else if ([StatusCode.unknown, StatusCode.unavailable].contains(err.code)) {
      return APICallStatus(status: APIStatus.error, error: "grpcError.errorConnectingServer", isGrpc: true, statusCode: err.code);
    } else if ([StatusCode.deadlineExceeded].contains(err.code)) {
      return APICallStatus(status: APIStatus.error, error: "grpcError.unableConnectServer", isGrpc: true, statusCode: err.code);
    } else if ([StatusCode.cancelled, StatusCode.invalidArgument].contains(err.code)) {
      return APICallStatus(status: APIStatus.error, error: err.message.toString(), statusCode: err.code);
    } else if ([StatusCode.internal].contains(err.code)) {
      return APICallStatus(status: APIStatus.error, error: "grpcError.internalServerError", isGrpc: true, statusCode: err.code);
    } else {
      return APICallStatus(
        status: APIStatus.error,
        error: err.message.toString(),
        statusCode: err.code,
        trailers: err.trailers ?? const {},
      );
    }
  }

  /// Сессия аккаунта (null — не авторизован). Вызывается из `Auth` при старте,
  /// логине и logout. Стрим сам поднимется/закроется через [_reconcile]; смена
  /// одной сессии на другую переоткрывает его — стрим подписан старой.
  void setSession(models.Session? session) {
    final previous = _session;
    if (previous == null && session == null) return;
    if (previous != null && session != null && listEquals(previous.sessionID, session.sessionID)) {
      _session = session;
      return;
    }
    _session = session;
    if (previous != null && session != null) {
      // Другой аккаунт: стрим подписан прежней сессией — закрыть и открыть заново.
      unawaited(_close().then((_) => _reconcile()));
      return;
    }
    _reconcile();
  }

  /// Сервер отозвал [session] — сообщить владельцу ([onUnauthenticated]).
  void _revoked(models.Session? session) {
    if (session == null) return;
    onUnauthenticated?.call(session);
  }

  /// Сообщает, на переднем ли плане приложение. Вызывается наблюдателем
  /// жизненного цикла (`didChangeAppLifecycleState`).
  void setForeground(bool value) {
    // Presence — по фактическому состоянию, даже если [_appActive] не меняется:
    // после фонового запуска [_appActive] уже true, а онлайн сессия ещё не
    // ставилась. Пока [_presenceForeground] не выяснен, Subscribe ещё не уходил —
    // он сам понесёт актуальное значение.
    final previous = _presenceForeground;
    _presenceForeground = value;
    if (previous != null && previous != value) _sendAppState(value);

    if (_appActive == value) return;
    _appActive = value;
    _reconcile();
    if (value && _authorized) unawaited(recordAccountActivity());
  }

  DateTime? _lastAccountActivity;

  Future<void> recordAccountActivity() async {
    final now = DateTime.now();
    if (!_authorized || (_lastAccountActivity != null && now.difference(_lastAccountActivity!) < const Duration(hours: 24))) return;
    _lastAccountActivity = now;
    final status = await unaryEncoded(MessageType.ACCOUNT_ACTIVITY, AccountActivity_Request().writeToBuffer());
    if (status.status != APIStatus.success) _lastAccountActivity = null;
  }

  /// Десктоп: человек за компьютером ([DesktopPresence]) — presence сессии
  /// онлайн / нет. В отличие от [setForeground] стрим не трогает: на десктопе
  /// он живёт, пока запущено приложение.
  void setPresenceActive(bool value) {
    final previous = _presenceForeground;
    _presenceForeground = value;
    if (previous != null && previous != value) _sendAppState(value);
  }

  /// Открыто ли приложение пользователем — для Subscribe{background}. Первый раз
  /// спрашиваем натив ([PushManager.isLaunchedInBackground]); дальше значение
  /// ведёт [setForeground]. Если жизненный цикл успел прийти за время запроса —
  /// он главнее.
  Future<bool> _resolvePresenceForeground() async {
    final known = _presenceForeground;
    if (known != null) return known;
    final background = await PushManager.isLaunchedInBackground();
    return _presenceForeground ??= !background;
  }

  /// Сообщает серверу по ещё живому стриму, что приложение ушло в фон/вернулось
  /// (APP_STATE). На фоне сервер сразу снимает presence сессии — иначе до обрыва
  /// стрима по keepalive (~25 с, если iOS усыпит процесс раньше паузы через
  /// [_backgroundGrace]) сессия числится онлайн и push-уведомления за это окно
  /// не уходят. Возврат в пределах грейса (стрим не закрывался) ставит presence
  /// обратно; если стрим уже закрыли — presence поставит новый Subscribe.
  ///
  /// Пишем прямо в текущий [_outgoing], минуя [send]: к моменту отправки (после
  /// асинхронного шифрования) `_appActive` уже false и [send] дропнул бы
  /// сообщение. Старый сервер неизвестный тип молча игнорирует.
  void _sendAppState(bool foreground) {
    if (!_authorized || !_isRunning) return;
    final outgoing = _outgoing;

    unawaited(() async {
      try {
        final crypto = getIt.get<Crypto>();
        final encoded = await crypto.syncer.encode(
          session: _currentSession,
          message: AppState_Request(foreground: foreground).writeToBuffer(),
        );
        if (outgoing != null && identical(outgoing, _outgoing) && !outgoing.isClosed) {
          outgoing.add(Message(messageType: MessageType.APP_STATE, message: encoded));
        }
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
    }());
  }

  /// Сообщает, идёт ли активный звонок. Во время звонка стрим держится открытым
  /// даже в фоне (CallKit забирает передний план) — иначе сигналинг звонка
  /// (`CALL_HANGUP` и т.п.) дропается. Ставит/снимает [Calls].
  void setCallActive(bool value) {
    if (_callActive == value) return;
    _callActive = value;
    _reconcile();

    // Отбой: таймер срока мог сработать во время звонка (и тогда не был
    // переустановлен — [_maybeRotateSessionKey] в звонок не заходил) — заводим
    // заново: при наступившем сроке он переоткроет стрим, иначе дождётся срока.
    if (!value && settings.sessionKeyRotationEnabled) {
      _armKeyRotationTimer();
    }
  }

  /// Ключ старше срока ([Settings.sessionKeyRotationDays])?
  bool _keyIsDue() {
    _keyRotation.days = settings.sessionKeyRotationDays;
    return _keyRotation.due(_session);
  }

  /// Полностью закрывает стрим (в т.ч. broadcast) при завершении приложения
  /// (`AppLifecycleState.detached`).
  Future<void> shutdown() async {
    settings.removeListener(_onSettingsChanged);
    _appActive = false;
    _session = null;
    _callActive = false;
    await _close();

    // Только здесь (реальное завершение процесса/DI) закрываем broadcast
    // [incoming] — при обычном разлогине он остаётся жив (см. [_close]).
    await _incoming?.close();
    _incoming = null;
  }

  /// Единая точка решения: держать ли стрим открытым. Гейтит по [_shouldRun].
  /// - авторизован + на переднем плане → открыть ([_open]);
  /// - разлогинен → полностью закрыть ([_close]) сразу;
  /// - в фоне (но авторизован) → мягкая пауза ([_pause]) через грейс-период.
  void _reconcile() {
    if (_shouldRun) {
      _pauseTimer?.cancel();
      _pauseTimer = null;
      _open();
      return;
    }

    if (!_authorized) {
      _pauseTimer?.cancel();
      _pauseTimer = null;
      _close();
      return;
    }

    // Авторизован, но ушли в фон — пауза с задержкой, чтобы не пересобирать
    // соединение на быстрый «свернул-развернул».
    _pauseTimer ??= Timer(_backgroundGrace, () {
      _pauseTimer = null;
      if (!_shouldRun && _authorized) _pause();
    });
  }

  /// Открывает двунаправленный gRPC-стрим и начинает слушать входящие
  /// сообщения. Идемпотентен: при уже открытом стриме ничего не делает. При
  /// разрыве соединения переподключается с jittered exponential backoff, пока
  /// [_shouldRun] истинно.
  void _open() {
    if (_isRunning) {
      return;
    }

    _incoming ??= StreamController<IncomingMessage>.broadcast();
    _outgoing = StreamController<Message>();
    _rotationGate = Completer<void>();

    // Стрим (пере)открывается — до первого входящего мы «соединяемся».
    _setConnectionStatus(ApiConnectionStatus.connecting);

    try {
      _responseStream = client.stream(_outgoing!.stream);

      _incomingSubscription = _responseStream!.listen(
        (message) {
          // Пришло сообщение — стрим жив; пока пачка разбирается, статус
          // updating. Счётчик опустеет в _dispatch → вернём connected.
          _pendingIncoming++;
          _setConnectionStatus(ApiConnectionStatus.updating);

          // Всё обрабатываем строго по порядку в одной очереди: сначала
          // расшифровка (async), затем раздача слушателям и запись в БД.
          // Так сообщения не обрабатываются наперегонки и не перемешиваются.
          _processingChain = _processingChain
              .then((_) => _dispatch(message))
              .catchError((error, stackTrace) => logger.handle(error, stackTrace))
              .whenComplete(() {
                if (--_pendingIncoming <= 0) {
                  _pendingIncoming = 0;
                  _setConnectionStatus(ApiConnectionStatus.connected);
                }
              });
        },
        onError: (error, stackTrace) {
          logger.handle(error, stackTrace);

          // Сервер отозвал сессию прямо на стриме: не переподключаемся (это
          // бесполезно — сервер снова ответит UNAUTHENTICATED), а разлогиниваем.
          // `Auth` удалит сессию из БД и через notifyListeners() уведёт
          // пользователя на /auth; заодно setSession(null) закроет стрим.
          if (error is GrpcError && error.code == StatusCode.unauthenticated) {
            _revoked(_session);
            return;
          }

          _scheduleReconnect();
        },
        onDone: _scheduleReconnect,
        cancelOnError: true,
      );

      logger.debug('gRPC stream opened -> ${settings.apiHost}:${settings.apiPort}');

      // Сообщаем серверу, что стрим открыт (в т.ч. после каждого переподключения
      // и resume из фона). Fire-and-forget: не гейтим на этом остальной трафик —
      // прикладные запросы уходят независимо.
      _subscribe();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      _scheduleReconnect();
    }
  }

  /// Отправляет серверу [Subscribe] — сигнал, что стрим открыт и готов получать
  /// пуш-сообщения. Вызывается при каждом открытии стрима ([_open]). Шифрование
  /// асинхронно, поэтому сообщение кладём в тот `_outgoing`, что актуален уже
  /// после шифрования: если за это время стрим переподключился — подписываем
  /// новый (живой) стрим, а не роняем подписку. Fire-and-forget: ошибки в лог,
  /// открытие стрима не роняем; прикладные [send] работают независимо.
  void _subscribe() {
    // Свой гейт этого открытия: завершаем именно его (стрим мог смениться,
    // пока шла подготовка, — текущий _rotationGate принадлежит уже новому
    // открытию, и преждевременно открывать его нельзя).
    final gate = _rotationGate;
    unawaited(
      () async {
            // _open() вызывается ещё из Auth.initialization() (через setSession),
            // когда Crypto ещё не зарегистрирован в get_it. Ждём готовности DI,
            // иначе getIt.get<Crypto>() бросит «not ready yet» и подписка не уйдёт.
            await getIt.allReady();

            final crypto = getIt.get<Crypto>();

            // Пересоздание ключа — до Subscribe: первый конверт новой эпохи
            // (обычно этот Subscribe) активирует новый ключ на сервере, и переключений
            // посреди соединения не бывает. Сессию перечитываем — после пересоздания
            // она с новым ключом и эпохой (конверты версии 2).
            await _maybeRotateSessionKey();
            // За ожидания выше сессию могли убрать (выход, отзыв): подписка пустой
            // сессией падала на шифровании («Empty key»). Стрим к этому моменту
            // закрыт — подписывать нечего.
            final session = _session;
            if (session == null) {
              logger.debug('subscribe skipped: no session');
              return;
            }

            // Send subscribe. background — запущены системой в фоне: стрим нужен, но
            // presence online сервер не ставит (см. [_presenceForeground]).
            final background = !await _resolvePresenceForeground();
            if (background) logger.info('subscribe: background launch, presence stays offline');
            final encodedSubscribe = await crypto.syncer.encode(
              session: session,
              message: Subscribe_Request(
                background: background,
                // Десктоп секретные чаты не умеет (docs/plans/desktop-client.md §3.7) —
                // без capability сервер не выберет его устройством секретного чата.
                capabilities: [
                  if (AppPlatform.hasSecretChats) secretChatsCapability,
                  callPushEncryptedCapability,
                  groupsCapability,
                  channelsCapability,
                  // Десктоп получает звонки только с этой capability
                  // (сервер, Session.ReceivesCalls); мобильные — всегда.
                  if (AppPlatform.isDesktop && AppPlatform.hasCalls) callsCapability,
                ],
              ).writeToBuffer(),
            );

            final outgoing = _outgoing;
            if (outgoing == null || outgoing.isClosed) {
              logger.debug('subscribe skipped: no open stream after encode');
              return;
            }

            outgoing.add(Message(messageType: MessageType.SUBSCRIBE, message: encodedSubscribe));
            // «queued», а не «sent»: gRPC-стрим ленивый, сообщение уходит из буфера
            // _outgoing только когда соединение реально установится. Если коннект
            // упадёт — буфер выбросится, и subscribe переотправится на следующем _open.
            logger.debug('subscribe queued to stream');

            // Гейт открываем сразу после Subscribe: пересоздание ключа уже
            // отработало, и отправки могут идти. DEVICE_INFO_UPDATE ниже может
            // быть медленным (SQLite, платформенные каналы) — отправки за ним
            // стоять не должны. whenComplete ниже остаётся запасным: ошибка до
            // этой точки всё равно откроет гейт.
            _completeRotationGate();

            // DEVICE_INFO_UPDATE троттлится (см. _deviceInfoUpdateInterval): SUBSCRIBE
            // обязателен на каждое открытие стрима, а инфо об устройстве меняется
            // редко — незачем слать её при каждом переподключении/resume из фона.
            await _sendDeviceInfoUpdate(crypto: crypto, session: session);
          }()
          .catchError((Object error, StackTrace stackTrace) {
            logger.handle(error, stackTrace);
          })
          .whenComplete(() {
            if (gate != null && !gate.isCompleted) gate.complete();
          }),
    );
  }

  /// Открывает гейт [_rotationGate]: подготовка этого открытия стрима
  /// (пересоздание ключа + Subscribe) завершилась — или не понадобилась.
  void _completeRotationGate() {
    final gate = _rotationGate;
    if (gate != null && !gate.isCompleted) gate.complete();
  }

  /// Пересоздание ключа при открытии стрима (план 33): флаг сервера
  /// (`session.keyRotationEnabled`) включён и ключ старше срока — попытка;
  /// debug-переключатель форсирует без ожидания срока. После решения заводим
  /// таймер на момент «ключу исполнился срок» — для долгоживущего соединения.
  /// Во время звонка пересоздание откладывается: таймер не срабатывает
  /// ([_onKeyAgeElapsed]), [setCallActive] переоткроет стрим после отбоя.
  Future<void> _maybeRotateSessionKey() async {
    _keyRotation.days = settings.sessionKeyRotationDays;
    if (!settings.sessionKeyRotationEnabled) {
      _keyRotationTimer?.cancel();
      _keyRotationTimer = null;
      return;
    }
    // Во время звонка не трогаем — откладываем до отбоя ([setCallActive]
    // переоткроет стрим, если срок настал): пересоздание переоткрывает стрим
    // до Subscribe, а звонку важна непрерывность соединения.
    if (_callActive) return;

    await _keyRotation.run(_session, force: settings.debugForceKeyRotation);
    _armKeyRotationTimer();
  }

  /// Сам обмен пересоздания ([SessionKeyRotation.rotate]): общий протокол с
  /// входом (session_key.dart), запрос и ответ — unary под текущим ключом
  /// (сервер отвечает тем, которым расшифровал запрос). Новый ключ пишется в
  /// SQLite и в память — следующий конверт стрима ([Subscribe]) шифруется им
  /// и активирует ключ на сервере. Неудача — null: клиент остаётся на текущем
  /// ключе и повторяет при следующем открытии стрима, разлогина не бывает.
  Future<models.Session?> _rotateSessionKey() async {
    final session = _session;
    if (session == null || session.sessionID.isEmpty) return null;
    // Репозиторий снимаем до обмена: смена аккаунта среди асинхронных
    // ожиданий подменила бы и его — писать новый ключ пришлось бы в базу
    // уже другого аккаунта.
    final repositories = getIt.get<Repositories>();

    try {
      final serverPublicKey = await sessionServerPublicKey();
      // За время метаданных сессия могла смениться — обмен дальше ведётся
      // зафиксированной сессией (и её репозиторием): запрос уйдёт её ключом,
      // сервер пересоздаст её ключ, а не ключ случайно активной сессии.
      // Сравнение по sessionID: объект сессии мог замениться тем же
      // (Auth.refresh перечитал базу) — это не смена аккаунта.
      final current = _session;
      if (current == null || !listEquals(current.sessionID, session.sessionID)) {
        logger.debug('session key: session changed during metadata, aborting');
        return null;
      }
      final pairs = generateSessionKeyPairs();

      final (status, responsePayload) = await unaryEncodedWithResponse(
        MessageType.SESSION_KEY_ROTATE,
        SessionKeyRotate_Request(publicKeySharedKey: pairs.publicKeySharedKey, publicKeySalt: pairs.publicKeySalt).writeToBuffer(),
        session: session,
      );
      if (status.status != APIStatus.success || responsePayload == null) {
        logger.debug('session key: rotate request failed (${status.error})');
        return null;
      }

      final response = SessionKeyRotate_Response.fromBuffer(responsePayload);
      final (:sharedKey, :sharedSalt) = completeSessionKeyExchange(
        serverPublicKey: serverPublicKey,
        pairs: pairs,
        ciphertextSharedKey: response.ciphertextSharedKey,
        signatureSharedKey: response.signatureSharedKey,
        ciphertextSalt: response.ciphertextSalt,
        signatureSalt: response.signatureSalt,
      );

      // Запись одной транзакцией и в память; Auth.refresh() перечитает сессию
      // из БД (та же sessionID — стрим не переоткрывает, [API.setSession]).
      final keyCreateAt = DateTime.now();
      await repositories.sessions.rotateKey(
        sessionID: session.sessionID,
        sharedKey: sharedKey,
        sharedSalt: sharedSalt,
        keyEpoch: response.epoch,
        keyCreateAt: keyCreateAt,
      );

      // За время обмена вышел логин или сменился аккаунт — ключ записан в базу
      // своей сессии (там он подхватится при следующем входе), но память и
      // пуш-ключ текущей сессии не трогаем.
      if (!identical(_session, session)) {
        logger.debug('session key: rotated session is no longer current');
        return null;
      }

      final updated = session.copyWith(
        sharedKey: sharedKey,
        salt: sharedSalt,
        keyEpoch: response.epoch,
        keyCreateAt: keyCreateAt.millisecondsSinceEpoch,
      );
      // Пуш-ключ новой эпохи — в native-хранилище ДО публикации сессии в
      // память (параллельный unary-запрос может активировать новый ключ на
      // сервере раньше Subscribe) и ДО самого Subscribe: пуши под новым keyId
      // должны находить его сразу. Ошибка регистрации не срывает ротацию —
      // до следующей синхронизации пуши возьмут запасной текст; прежний ключ
      // натив сотрёт PushManager по истечении окна.
      if (getIt.isRegistered<PushManager>()) {
        await getIt.get<PushManager>().syncPushKeyFor(updated);
      }
      // Регистрация — await: за это время вышел логин или сменился аккаунт.
      // (Смена объекта при том же sessionID — Auth.refresh — не смена
      // аккаунта: запись ниже идёт той же сессией.)
      final sessionNow = _session;
      if (sessionNow == null || !listEquals(sessionNow.sessionID, session.sessionID)) {
        logger.debug('session key: session changed during push key sync, aborting');
        return null;
      }

      _session = updated;
      // Только номера: ключи и их производные в лог не попадают.
      logger.info('session key: rotated ${session.keyEpoch} → ${response.epoch}');
      unawaited(
        getIt.get<Auth>().refresh().then(
          (_) {},
          onError: (Object error, StackTrace stackTrace) {
            logger.handle(error, stackTrace, "session key: auth refresh failed");
          },
        ),
      );

      return updated;
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace, "session key: rotation failed");
      return null;
    }
  }

  /// Таймер на момент «ключу исполнился срок»: долгоживущее соединение
  /// закрывается и переоткрывается (`_close` → `_reconcile`) — пересоздание
  /// сделает [Subscribe] нового открытия. Во время звонка таймер не срабатывает:
  /// откладываем до отбоя ([setCallActive]); при закрытом стриме и так
  /// пересоздаст следующее открытие.
  void _armKeyRotationTimer() {
    _keyRotationTimer?.cancel();
    _keyRotationTimer = null;
    if (!settings.sessionKeyRotationEnabled || !_authorized) return;

    final createdAt = _session?.keyCreatedAt;
    if (createdAt == null) return;

    final delay = createdAt.add(Duration(days: settings.sessionKeyRotationDays)).difference(DateTime.now());
    if (delay <= Duration.zero) {
      // Срок уже наступил (например, был отложен звонком). Переоткрываем
      // живой стрим без звонка, только если следующее открытие реально
      // начнёт пересоздание: после неудачной попытки идёт часовая пауза —
      // переоткрытие без ротации сложилось бы в цикл «открыл-закрыл».
      final cooldown = _keyRotation.cooldownRemaining();
      if (cooldown != null) {
        _keyRotationTimer = Timer(cooldown, _onKeyAgeElapsed);
        return;
      }
      if (_isRunning && !_callActive) unawaited(_pause().then((_) => _reconcile()));
      return;
    }
    _keyRotationTimer = Timer(delay, _onKeyAgeElapsed);
  }

  void _onKeyAgeElapsed() {
    _keyRotationTimer = null;
    // Во время звонка не трогаем — отложим до отбоя ([setCallActive]).
    if (_callActive || !_shouldRun || !_isRunning) return;
    // Конфиг мог поменяться, пока таймер висел (срок увеличили, ротацию
    // выключили) — срок всё ещё актуален?
    if (!_keyIsDue()) {
      _armKeyRotationTimer();
      return;
    }
    // Мягкое переоткрытие (_pause, не _close): контроллер статуса соединения
    // и broadcast incoming переживают его — подписчики ConnectionCubit и
    // кубитов не остаются на закрытом стриме.
    unawaited(_pause().then((_) => _reconcile()));
  }

  /// Флаг и срок пересоздания приходят с сервера через [Settings] — при их
  /// изменении пересчитываем таймер срока (включение на живом стриме, снятие
  /// при выключении).
  void _onSettingsChanged() {
    if (!_authorized) return;
    if (!settings.sessionKeyRotationEnabled) {
      _keyRotationTimer?.cancel();
      _keyRotationTimer = null;
      return;
    }
    if (_isRunning) _armKeyRotationTimer();
  }

  /// Ставит в очередь DEVICE_INFO_UPDATE, но не чаще раза в
  /// [_deviceInfoUpdateInterval] на устройство. Метка последней отправки лежит в
  /// локальном кэше (ключ [_deviceInfoUpdateCacheKey]) по userID активной сессии:
  /// при смене аккаунта у нового userID своя метка, апдейт уйдёт сразу. Проверка
  /// делается до шифрования, чтобы в окне троттлинга не тратить и crypto-работу.
  Future<void> _sendDeviceInfoUpdate({required Crypto crypto, required models.Session session}) async {
    final repositories = getIt.get<Repositories>();
    final userID = Uint8List.fromList(session.userID);

    final now = DateTime.now().millisecondsSinceEpoch;
    final lastSent = await repositories.cache.getInt(userID: userID, key: _deviceInfoUpdateCacheKey);
    if (lastSent != null && now - lastSent < _deviceInfoUpdateInterval.inMilliseconds) {
      logger.debug('device info update skipped (throttled)');
      return;
    }

    final utils = getIt.get<Utils>();
    final packageInfo = await utils.packageInfo();
    final deviceInfo = await utils.deviceInfo();

    final encodedDeviceInfoUpdate = await crypto.syncer.encode(
      session: session,
      message: DeviceInfoUpdate_Request(
        deviceModel: deviceInfo.deviceModel,
        os: deviceInfo.osCode,
        osVersion: deviceInfo.osVersion,
        appVersion: packageInfo.appVersion,
        appBuildNumber: packageInfo.appBuildNumber,
      ).writeToBuffer(),
    );

    final outgoing = _outgoing;
    if (outgoing == null || outgoing.isClosed) {
      logger.debug('device info update skipped: no open stream after encode');
      return;
    }

    outgoing.add(Message(messageType: MessageType.DEVICE_INFO_UPDATE, message: encodedDeviceInfoUpdate));
    // Метку ставим только после постановки в живой буфер: если стрим успел
    // закрыться (проверка выше), апдейт не ушёл — оставляем метку старой, чтобы
    // он гарантированно ушёл на следующем открытии стрима.
    await repositories.cache.setInt(userID: userID, key: _deviceInfoUpdateCacheKey, value: now);
    logger.debug('device info update queued to stream');
  }

  /// Расшифровывает сообщение, раздаёт его живым слушателям ([incoming]/[on])
  /// и передаёт в персистентную обработку. Вызывается строго последовательно
  /// через [_processingChain].
  Future<void> _dispatch(Message message) async {
    final crypto = getIt.get<Crypto>();
    final session = _session;

    // Сессия могла быть удалена (logout / терминация текущей сессии), пока это
    // сообщение стояло в очереди _processingChain. Расшифровка пустым сессионным
    // ключом всё равно упадёт с MAC-ошибкой — просто отбрасываем сообщение.
    if (session == null) {
      logger.debug('dispatch skipped: no active session');
      return;
    }

    // Весь трафик по стриму зашифрован сессионным ключом — расшифровываем
    // централизованно, чтобы кубиты не знали про crypto/auth.
    final decoded = await crypto.syncer.decode(session: session, message: Uint8List.fromList(message.message));
    final payload = Uint8List.fromList(decoded);

    final incoming = IncomingMessage(messageType: message.messageType, payload: payload);

    // Живым слушателям (UI/кубитам).
    _incoming?.add(incoming);

    // Персистентность.
    await _handleMessage(incoming, session);
  }

  /// Асинхронная запись входящего сообщения в БД. Вызывается строго
  /// последовательно (см. [_dispatch]/[_processingChain]), поэтому здесь можно
  /// спокойно `await` — следующее сообщение дождётся завершения текущего.
  /// [message.payload] уже расшифрован.
  ///
  /// Это единственное место, куда стоит добавлять персистентность входящих
  /// сообщений: `<Тип>_Response.fromBuffer(message.payload)` в зависимости от
  /// `message.messageType`.
  /// Кладёт чужой профиль [payload] в кэш `profiles` (PROFILE по стриму,
  /// глобальный поиск людей). Отсутствующие поля (скрытые приватностью) затирают
  /// кэш пустыми. Аватар скачиваем и привязываем: download cache-aware, поэтому
  /// повторный вызов из ProfileCubit даст cache-hit; [waitAvatar] false — не
  /// ждём скачивания (поиск: строки показываем сразу, фото подтянется).
  Future<void> cacheProfile(Profile_Response payload, {bool waitAvatar = true}) async {
    final repositories = getIt.get<Repositories>();
    final userID = Uint8List.fromList(payload.userID);
    if (userID.isEmpty) return;

    await repositories.profiles.upsert(
      userID: userID,
      username: payload.username,
      fistName: payload.firstName,
      lastName: payload.lastName,
      birthDate: payload.hasBirthDate() ? payload.birthDate.toDateTime(toLocal: true) : null,
      hideBirthYear: payload.hideBirthYear,
      aboutMe: payload.aboutMe,
      phoneNumber: payload.phoneNumber,
      status: models.EmojiStatus.fromProto(payload.hasEmojiStatus() ? payload.emojiStatus : null),
      accountBlocked: payload.accountBlocked,
    );
    // Размытое превью — сразу, до скачивания картинки: строки покажут его
    // вместо заглушки.
    await repositories.profiles.setAvatarThumbhash(
      userID: userID,
      thumbhash: payload.hasAvatar() ? payload.avatarThumbhash : '',
      cdnID: payload.hasAvatar() ? payload.avatar.cdnID : null,
    );

    Future<void> avatar() async {
      if (payload.hasAvatar()) {
        try {
          final cdn = models.CDN.fromProto(payload.avatar);
          // Аватар — вне purgeable кэша: система чистит кэш, аватар должен
          // остаться (план 07-avatar-persistent-storage).
          final file = await getIt.get<CDNManager>().download(cdn: cdn, persistent: true);
          await repositories.profiles.updateAvatarByCdnID(userID: userID, cdnID: cdn.cdnID);
          // Сервер прислал аватар без ThumbHash (загружен старым клиентом) —
          // превью считаем локально по скачанному файлу: иначе строка списка
          // пуста, пока фото декодируется (план 07).
          if (payload.avatarThumbhash.isEmpty) {
            await repositories.profiles.backfillAvatarThumbhash(
              userID: userID,
              cdnID: cdn.cdnID,
              thumbhash: await avatarThumbhash(await file.readAsBytes()),
            );
          }
        } catch (error, stackTrace) {
          logger.handle(error, stackTrace);
        }
      } else {
        await repositories.profiles.clearAvatar(userID: userID);
      }
    }

    if (waitAvatar) {
      await avatar();
    } else {
      unawaited(avatar());
    }
  }

  // Аватары (cdnID hex), к которым уже пробовали дописать превью: не
  // вышло посчитать — сервер снова пришлёт MY_PROFILE без него, без
  // отметки это был бы цикл.
  final _thumbhashBackfilled = <String>{};

  /// Мой аватар загружен до появления ThumbHash — досчитываем по скачанному
  /// файлу и дописываем тем же cdnID (файл не меняется), чтобы у других до
  /// загрузки было размытое превью, а не заглушка. Раз за запуск.
  Future<void> _backfillAvatarThumbhash(List<int> cdnID, Uint8List image) async {
    if (!_thumbhashBackfilled.add(getIt.get<Utils>().bytesToHex(Uint8List.fromList(cdnID)))) return;
    final thumbhash = await avatarThumbhash(image);
    if (thumbhash.isEmpty) return;
    final status = await unaryEncoded(
      MessageType.MY_PROFILE_AVATAR_UPDATE,
      MyProfileAvatarUpdate_Request(cdnID: cdnID, thumbhash: thumbhash).writeToBuffer(),
    );
    if (status.status == APIStatus.error) logger.warning('avatar thumbhash backfill failed: $status');
  }

  Future<void> _handleMessage(IncomingMessage message, models.Session session) async {
    final repositories = getIt.get<Repositories>();

    switch (message.messageType) {
      case MessageType.DEVICE_SESSIONS:
        final payload = DeviceSessions_Response.fromBuffer(message.payload);

        List<models.DeviceSessionsModel> deviceSessionsModel = [];
        for (final item in payload.results) {
          deviceSessionsModel.add(
            models.DeviceSessionsModel(
              sessionID: Uint8List.fromList(item.sessionID),
              updateAt: item.updateAt.toDateTime(),
              deviceModel: item.deviceModel,
              os: item.os,
              osVersion: item.osVersion,
              appVersion: item.appVersion,
              appBuildNumber: item.appBuildNumber,
              locationEnglish: item.locationEnglish,
              locationRussian: item.locationRussian,
            ),
          );
        }
        logger.debug(deviceSessionsModel);
        await repositories.deviceSessions.deleteAndCreate(deviceSessionsModel: deviceSessionsModel, userID: session.userID);

      case MessageType.PRIVACY_SETTINGS:
        // Настройки приватности приходят и по запросу (SettingsPrivacyAndSecurityCubit
        // шлёт PrivacySettings_Request через стрим), и серверным push при смене на
        // другом устройстве. Кладём сырой буфер как есть — cubit парсит его при
        // чтении (offline) и обновляет UI из подписки api.on(PRIVACY_SETTINGS).
        await repositories.privacySettings.upsert(userID: session.userID, payload: message.payload);

      case MessageType.NOTIFY_SETTINGS:
        // Настройки уведомлений: ответ на запрос SettingsNotificationsCubit или
        // push при смене на другом устройстве. Как и приватность — сырой буфер,
        // парсит читатель (cubit, call_push).
        await repositories.notifySettings.upsert(userID: session.userID, payload: message.payload);

      case MessageType.TICKET_UPDATE:
        // Обращение в поддержку изменилось (ответ поддержки или действие на
        // другом устройстве): карточку и новые комментарии — в кэш; экраны
        // читают подписку api.on(TICKET_UPDATE) и db.onChange(['tickets']).
        final payload = TicketUpdate.fromBuffer(message.payload);
        if (payload.hasTicket()) {
          await repositories.tickets.upsertCard(payload.ticket, comments: payload.comments);
        }

      case MessageType.MY_PROFILE:
        final payload = MyProfile_Response.fromBuffer(message.payload);

        await repositories.myProfile.update(
          userID: session.userID,
          fistName: payload.firstName,
          lastName: payload.lastName,
          birthDate: payload.hasBirthDate() ? payload.birthDate.toDateTime(toLocal: true) : null,
          aboutMe: payload.aboutMe,
        );
        await repositories.myProfile.setPremium(userID: session.userID, isPremium: payload.isPremium);
        await repositories.myProfile.setEmojiStatus(
          userID: session.userID,
          status: models.EmojiStatus.fromProto(payload.hasEmojiStatus() ? payload.emojiStatus : null),
        );
        // Аватар привязываем к профилю, как у чужих (cacheProfile): иначе
        // avatarCdnID знает только устройство, которое его загрузило, и превью
        // приватности / пересылки показывают заглушку. Качаем в фоне — не
        // держим очередь стрима. Без аватара не сбрасываем: часть пушей
        // MY_PROFILE (правка имени) приходит без поля avatar.
        if (payload.hasAvatar()) {
          unawaited(() async {
            try {
              final cdn = models.CDN.fromProto(payload.avatar);
              final file = await getIt.get<CDNManager>().download(cdn: cdn, persistent: true);
              await repositories.myProfile.updateAvatarByCdnID(userID: session.userID, cdnID: cdn.cdnID);
              if (payload.avatarThumbhash.isEmpty) await _backfillAvatarThumbhash(cdn.cdnID, await file.readAsBytes());
            } catch (error, stackTrace) {
              logger.handle(error, stackTrace);
            }
          }());
        }

      case MessageType.PROFILE:
        // Публичный профиль чужого пользователя. userID приходит в самом ответе
        // (в отличие от MY_PROFILE, где это всегда текущая сессия) — по нему
        // раскладываем в локальный кэш.
        final payload = Profile_Response.fromBuffer(message.payload);
        if (payload.userID.isEmpty) {
          logger.warning('PROFILE message without userID, skipping');
          break;
        }
        // Аватар качается в фоне (план 07-avatar-persistent-storage): докачка
        // аватаров после системной чистки кэша не должна задерживать входящие
        // сообщения — список перечитается на updateAvatarByCdnID.
        await cacheProfile(payload, waitAvatar: false);

      case MessageType.SUBSCRIBE:
        // Подписка открыта: в ответе — настройки приложения (старый сервер
        // их не шлёт).
        final payload = Subscribe_Response.fromBuffer(message.payload);
        if (payload.hasClientConfig()) await ClientConfigSync.apply(payload.clientConfig.writeToBuffer());

      case MessageType.CLIENT_CONFIG:
        // Настройки приложения поменяли в админке.
        await ClientConfigSync.apply(message.payload);

      case MessageType.LOGOUT:
        // Сервер принудительно отзывает сессии (например, разлогин с другого
        // устройства). Пустой список sessionID означает «разлогинить текущую
        // сессию»; иначе разлогиниваемся, только если текущая сессия есть
        // среди отозванных. Auth.logout() снесёт её из БД и через
        // notifyListeners() уведёт go_router на /auth. Разлогин чужих сессий
        // нас здесь не касается — их отобразит следующий DEVICE_SESSIONS.
        final payload = Logout_Request.fromBuffer(message.payload);
        final revoked = payload.sessionID.isEmpty || payload.sessionID.any((id) => listEquals(id, session.sessionID));
        if (revoked) _revoked(session);

      case MessageType.UPDATES:
        // Журнал обновлений чатов (pts): применяет ChatsSync — по порядку, с
        // пропуском повторов и догоном дыр через GET_DIFFERENCE. Не ждём —
        // догон идёт по сети и не должен держать очередь стрима.
        ChatsSync.instance.handlePush(message.payload);

      case MessageType.SECRET_UPDATES:
        // Очередь устройства для секретных чатов (qts): применяет
        // SecretChatsSync по порядку, дыра — догон через GetUpdates. Не ждём —
        // применение может идти в сеть (принять запрос, раскрыть ключ).
        SecretChatsSync.instance.handlePush(message.payload);

      // TODO: добавить ветки под реальные серверные типы. Репозитории берутся
      // лениво — API не зависит от Repositories в графе DI, но к моменту прихода
      // сообщений по стриму они гарантированно готовы. Пример записи в БД:
      //
      // case MessageType.SOME_INCOMING_MESSAGE:
      //   final repositories = getIt.get<Repositories>();
      //   final payload = SomeMessage_Response.fromBuffer(message.payload);
      //   await repositories.messages.create(...);
      //   break;

      default:
        // Неизвестные/необрабатываемые типы просто логируем — они уже ушли
        // живым слушателям через broadcast `incoming`.
        logger.debug('unhandled stream message type: ${message.messageType}');
    }
  }

  /// Отправляет сообщение в стрим. Если стрим не должен работать (разлогин или
  /// фон) — сообщение отбрасывается с логом, а не поднимает соединение «из
  /// ниоткуда». Если работать должен, но соединение сейчас переустанавливается,
  /// поднимает его и ставит сообщение в очередь.
  Future<void> send(Message message) {
    return _sendWithBarrier((session) async => message);
  }

  /// Шифрует [payload] сессионным ключом, упаковывает в [Message] с заданным
  /// [type] и отправляет в стрим. Симметрично приёму ([_dispatch]/[on]): кубиты
  /// работают с чистыми protobuf-байтами и не знают про crypto/auth.
  ///
  /// Пример в кубите:
  /// ```dart
  /// await api.sendEncoded(MessageType.SESSIONS, Sessions_Request().writeToBuffer());
  /// ```
  Future<void> sendEncoded(MessageType type, Uint8List payload) async {
    final crypto = getIt.get<Crypto>();

    return _sendWithBarrier((session) async {
      // Шифруем ПОСЛЕ барьера — сессия на момент добавления в стрим
      // актуальна: иначе сообщение, зашифрованное старым ключом до
      // начавшегося пересоздания, попало бы в стрим, чей Subscribe уйдёт
      // новым ключом, и ответ на него клиент не расшифровал бы.
      final encoded = await crypto.syncer.encode(session: session, message: payload);
      return Message(messageType: type, message: encoded);
    });
  }

  /// Общий путь отправки в стрим с барьером пересоздания ключа (план 33):
  /// пока идёт попытка, начатая при открытии стрима, отправка ждёт её —
  /// запрос, ушедший под старым ключом по стриму, чей Subscribe уйдёт уже
  /// новым ключом, получит ответ, который клиент после переключения не
  /// откроет. Unary-вызовы барьер не проходят: они снимают сессию в момент
  /// вызова, а окно прежнего ключа на сервере их покрывает. Сообщение строит
  /// [build] после второго барьера — со свежей [_currentSession].
  Future<void> _sendWithBarrier(Future<Message> Function(models.Session session) build) async {
    // Сессия фиксируется на весь барьер: пока ждём ротацию/гейт, аккаунт мог
    // смениться — запрос предыдущего аккаунта не должен уйти от нового.
    final session = _currentSession;

    await _keyRotation.busy;

    if (!_shouldRun) {
      logger.warning('send() dropped: stream is not running (authorized=$_authorized, foreground=$_appActive)');
      return;
    }

    final opened = !_isRunning;
    if (opened) {
      _open();
    }

    // Стрим открыли из-под этого запроса (или его _subscribe ещё готовится —
    // см. [_rotationGate]): ждём, пока это открытие отработает пересоздание
    // и уйдёт Subscribe, — сообщение встанет в очередь уже после Subscribe
    // и актуальным ключом.
    await _keyRotation.busy;
    final gate = _rotationGate;
    if (gate != null && !gate.isCompleted) await gate.future;

    // Аккаунт сменился за время ожиданий — сообщение не наше. Успешная ротация
    // заменяет объект сессии новым (та же sessionID, новая эпоха) — это не
    // смена аккаунта: шифруем актуальной сессией (ключ новой эпохи совпадает
    // с тем, чем подписан стрим).
    if (!listEquals(session.sessionID, _currentSession.sessionID)) {
      logger.debug('send() dropped: session changed while waiting for the rotation barrier');
      return;
    }

    final outgoing = _outgoing;
    if (outgoing == null || outgoing.isClosed) {
      logger.debug('send() dropped: stream is gone after rotation barrier');
      return;
    }

    final message = await build(_currentSession);
    // Пока строили, стрим мог смениться (пауза/переподключение) — в новый
    // outgoing сообщение старым контроллером не кладём.
    if (!identical(outgoing, _outgoing) || outgoing.isClosed) {
      logger.debug('send() dropped: stream changed while encoding');
      return;
    }
    outgoing.add(message);
  }

  /// Как [sendEncoded], но отправляет запрос unary-вызовом (`client.unary`), а не
  /// через persistent-стрим, и ждёт ответ. Ошибки gRPC не бросаются — маппятся в
  /// [APICallStatus] через [call].
  ///
  /// Нужно для операций, после которых стрим сразу закрывается (например,
  /// завершение текущей сессии при выходе): unary-вызов живёт в собственном
  /// request-контексте на канале и не зависит от жизни стрима, поэтому его
  /// серверная обработка не будет отменена закрытием стрима (иначе на сервере
  /// операция падает с "context canceled").
  ///
  /// [timeout] — свой дедлайн вызова вместо общего [_unaryOptions].
  Future<APICallStatus> unaryEncoded(MessageType type, Uint8List payload, {Duration? timeout}) async {
    if (_session == null) return _noSession();
    final crypto = getIt.get<Crypto>();
    final session = _currentSession;

    final encoded = await crypto.syncer.encode(session: session, message: payload);

    return call(() async {
      await client.unary(
        Message(messageType: type, message: encoded),
        options: _unaryCallOptions(timeout),
      );
    }, session: _session == null ? null : session);
  }

  /// Как [unaryEncoded], но от имени другой сессии [session] — неактивного
  /// аккаунта того же сервера (отклонить звонок ему, не переключаясь). Отказ
  /// UNAUTHENTICATED не разлогинивает активный аккаунт: `Auth` сверяет сессию.
  Future<APICallStatus> unaryEncodedAs(models.Session session, MessageType type, Uint8List payload, {Duration? timeout}) async {
    final crypto = getIt.get<Crypto>();
    final encoded = await crypto.syncer.encode(session: session, message: payload);

    return call(() async {
      await client.unary(
        Message(messageType: type, message: encoded),
        options: _unaryCallOptions(timeout),
      );
    }, session: session);
  }

  /// Как [unaryEncoded], но также расшифровывает и возвращает тело ответа
  /// (тем же `crypto.syncer.decode`, что [_dispatch] использует для входящих
  /// сообщений стрима) — для вызовов, чей `_Response` не пуст (например,
  /// `UPLOAD_CONFIRM`, который должен вернуть `CDN`). [unaryEncoded] его
  /// специально отбрасывает и трогать не нужно — большинству unary-вызовов
  /// тело ответа не требуется.
  Future<(APICallStatus, Uint8List?)> unaryEncodedWithResponse(
    MessageType type,
    Uint8List payload, {
    Duration? timeout,
    models.Session? session,
  }) async {
    final crypto = getIt.get<Crypto>();
    // Явная сессия — для долгих обменов (пересоздание ключа): запрос и ответ
    // обязаны пойти ключом сессии, зафиксированной в начале обмена, а не той,
    // что окажется активной к моменту вызова.
    final resolved = session ?? _currentSession;
    if (session == null && _session == null) return (_noSession(), null);

    final encoded = await crypto.syncer.encode(session: resolved, message: payload);

    Uint8List? responsePayload;
    final status = await call(() async {
      final response = await client.unary(
        Message(messageType: type, message: encoded),
        options: _unaryCallOptions(timeout),
      );
      final decoded = await crypto.syncer.decode(session: resolved, message: Uint8List.fromList(response.message));
      responsePayload = Uint8List.fromList(decoded);
    }, session: _session == null ? null : resolved);

    return (status, responsePayload);
  }

  /// Запрос без активной сессии (logout или смена аккаунта успели раньше
  /// вызова): шифровать нечем — пустой ключ падает в нативном плагине
  /// (`IllegalArgumentException: Empty key` в `ChatsPresence._refresh`,
  /// Crashlytics). Как любой сбой вызова — статусом, не исключением.
  APICallStatus _noSession() {
    logger.warning('unaryEncoded dropped: no active session');
    return const APICallStatus(status: APIStatus.error, error: "grpcError.unauthenticated", statusCode: StatusCode.unauthenticated);
  }

  static CallOptions _unaryCallOptions(Duration? timeout) {
    if (timeout == null) return _unaryOptions;
    return CallOptions(timeout: timeout);
  }

  /// Планирует переподключение стрима через фиксированные [_reconnectDelay].
  /// Ничего не делает, если стрим сейчас не должен работать (разлогин или фон).
  ///
  /// Упавший стрим рвётся сразу ([_teardownStream]), не дожидаясь таймера: пока
  /// ждём переподключение, `_isRunning` честно `false`, и [send]/[_subscribe] не
  /// копят сообщения в уже мёртвый `_outgoing` (иначе subscribe уходит в буфер
  /// закрытого канала и теряется).
  void _scheduleReconnect() {
    if (!_shouldRun) {
      return;
    }

    unawaited(_teardownStream());

    // Не плодим таймеры — одна запланированная попытка за раз.
    if (_reconnectTimer?.isActive ?? false) {
      return;
    }

    logger.debug('scheduling gRPC stream reconnect in ${_reconnectDelay.inMilliseconds}ms');

    _reconnectTimer = Timer(_reconnectDelay, () {
      _reconnectTimer = null;
      if (_shouldRun) {
        _open();
      }
    });
  }

  /// Останавливает подписку и закрывает исходящий контроллер, не трогая
  /// широковещательный [incoming] — чтобы слушатели пережили переподключение.
  /// `_outgoing` обнуляется синхронно (до `await`), чтобы `_isRunning` сразу
  /// стал ложным и [send]/[_subscribe] не писали в закрываемое соединение.
  Future<void> _teardownStream() async {
    // Стрим рвётся (разрыв/пауза/закрытие) — «в покое» больше не находимся:
    // сбрасываем счётчик разбора и возвращаем статус «соединяемся».
    _pendingIncoming = 0;
    _chatsCaughtUp = false;
    _setConnectionStatus(ApiConnectionStatus.connecting);

    final subscription = _incomingSubscription;
    _incomingSubscription = null;
    _responseStream = null;

    final outgoing = _outgoing;
    _outgoing = null;
    // Ожидающие гейт отправки не должны зависнуть навсегда — завершаем его
    // до обнуления; они после ожидания увидят сменившийся стрим и выйдут.
    _completeRotationGate();
    _rotationGate = null;

    await subscription?.cancel();
    if (outgoing != null && !outgoing.isClosed) {
      await outgoing.close();
    }
  }

  /// Мягкая пауза (уход в фон): рвёт только gRPC-соединение и отменяет
  /// переподключение, но оставляет broadcast [incoming] живым — чтобы подписки
  /// кубитов пережили паузу и продолжили получать сообщения после resume.
  Future<void> _pause() async {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    await _teardownStream();

    logger.debug('gRPC stream paused (background)');
  }

  /// Закрытие соединения (logout/деавторизация): сносит gRPC-стрим и отменяет
  /// всё запланированное, но **оставляет broadcast [incoming] живым**.
  ///
  /// Раньше `_close()` закрывал и обнулял `_incoming` — и это ломало входящие
  /// звонки: `Calls` подписывается на `api.on(CALL_RING)` один раз в
  /// конструкторе, а на старте `_reconcile` успевает вызвать `_close()` (сессия
  /// ещё грузится, `!_authorized`) — старый контроллер уничтожался, а следующий
  /// `_open()` создавал новый, и подписка `Calls` навсегда оставалась на мёртвом
  /// контроллере. Контроллер должен жить столько же, сколько синглтон [API].
  /// Доставка сообщений чужой сессии при этом безопасна: [_dispatch] гейтится на
  /// наличие [_session] и расшифровывает ею.
  Future<void> _close() async {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _pauseTimer?.cancel();
    _pauseTimer = null;
    // Пересоздание ключа планирует следующее открытие стрима — таймер срока
    // при закрытии снимается, заново заведёт [Subscribe] ([_maybeRotateSessionKey]).
    _keyRotationTimer?.cancel();
    _keyRotationTimer = null;

    await _teardownStream();

    // API — долгоживущий синглтон: после разлогина/повторного входа стрим
    // откроется заново, поэтому контроллер статуса не просто закрываем, а
    // обнуляем — getter пересоздаст его лениво при следующей подписке.
    await _connectionStatusController?.close();
    _connectionStatusController = null;
    _connectionStatus = ApiConnectionStatus.connecting;

    logger.debug('gRPC stream closed');
  }
}
