import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'bootstrap/bootstrap_config.dart';
import 'bootstrap/bootstrap_file.dart';
import 'di.dart';
import 'logger.dart';
import 'protobuf.dart';

/// Настройки приложения. Флаги поведения (секретные чаты, звонки, эмодзи,
/// Яндекс, минимальная версия) берутся по цепочке: `.env` (debug) → настройки
/// с сервера ([serverConfig], `ClientConfig` из админки, этап 5б
/// docs/plans/admin-panel.md) → [_defaults] (сборка). Новый [serverConfig] — [notifyListeners]. Адрес сервера —
/// окружения активного аккаунта ([environment]) из bootstrap-файла
/// ([BootstrapConfig]).
class Settings extends ChangeNotifier {
  final logger = getIt.get<Logger>();

  ClientConfig_Response? _serverConfig;

  /// Последние настройки с сервера (null — ещё не было ни ответа, ни кэша).
  /// Ставит [ClientConfigSync].
  ClientConfig_Response? get serverConfig => _serverConfig;

  set serverConfig(ClientConfig_Response? config) {
    _serverConfig = config;
    notifyListeners();
  }

  /// Окружение (сервер) активного аккаунта: `production` / `staging`. Ставит
  /// `openAccount` до создания `API` аккаунта.
  String environment = BootstrapConfig.builtIn.defaultEnvironment;

  /// Основной адрес окружения [environment].
  BootstrapApi get _api => BootstrapConfig.environment(environment).api.first;

  static const _defaults = <String, Object>{
    "YANDEX_OAUTH_CLIENT_ID": "c3ae9f778e734f70ad8b5bc96b419169",
    "CALL_CONNECT_MAX_ATTEMPTS": 3,
    "CALL_PEER_CONNECTION_TIMEOUT_SECONDS": 7,
    "CALL_RING_TIMEOUT_SECONDS": 45,
    // Окно правки своего сообщения, часы (сервер отдаёт то же число —
    // chats.editWindow; см. ChatCubit.canEdit).
    "CHAT_EDIT_WINDOW_HOURS": 48,
    // Анимированные эмодзи (Noto, Lottie JSON): `<url><имя>.json`.
    "ANIMATED_EMOJI_URL": "https://staging-cdn.iperon.net/emoji/noto/",
    // Секретные чаты (E2EE): показывать «Начать секретный чат»; создавать —
    // только Premium. Принимать запросы клиент умеет всегда, флаги — только
    // о создании (то же правило дублирует сервер, secretChats.*).
    "SECRET_CHATS_ENABLED": false,
    "SECRET_CHATS_PREMIUM_ONLY": false,
    // Групповые звонки: «Добавить участника» и «Позвонить нескольким». На
    // старте выключены (только 1-на-1); сервер дублирует — calls.groupEnabled.
    "GROUP_CALLS_ENABLED": false,
    // Демонстрация экрана в звонке: пункт «Поделиться экраном» в меню «Ещё».
    // На старте выключен; сервер дублирует — calls.screenShareEnabled.
    "SCREEN_SHARE_ENABLED": false,
    // Пересоздание ключа сессии (SessionKeyRotate, заголовок версии 2). На
    // старте выключено; сервер дублирует — session.keyRotationEnabled.
    "SESSION_KEY_ROTATION_ENABLED": false,
    // Срок жизни ключа сессии в днях, после него пересоздание при следующем
    // открытии стрима. Сервер заменяет — session.keyRotationDays; 0 там —
    // этот дефолт.
    "SESSION_KEY_ROTATION_DAYS": 7,
  };

  String _getString(String key) => _defaults[key] as String? ?? '';
  int _getInt(String key) => _defaults[key] as int? ?? 0;
  bool _getBool(String key) => _defaults[key] as bool? ?? false;

  static Future<Settings> initialization() async {
    final settings = Settings._();
    await settings._initialization();
    return settings;
  }

  Settings._();

  Future<void> _initialization() async {
    // dotenv нужно грузить в ОБОИХ режимах: flutter_dotenv 6.x бросает
    // NotInitializedError на любой dotenv.get(...) даже с fallback, если load()
    // не вызывали. Раньше (до fd0770e) загрузка была безусловной; ограничение
    // её дебагом ломало release-старт (крэш в Repositories на settings.databaseName).
    // isOptional: true — если ассета .env нет, load всё равно инициализирует dotenv.
    // Debug-сборка поверх читает `.env.development` (его значения побеждают):
    // оверрайды локальной разработки и e2e-переключатели (план 33).
    // isOptional — в CI файл создаётся пустым (touch).
    await dotenv.load(isOptional: true, overrideWithFiles: kDebugMode ? ['.env.development'] : const []);
  }

  String get databaseName => dotenv.get('DATABASE_NAME', fallback: "iperon.db");
  bool get isDeleteDatabase => dotenv.getBool('IS_DELETE_DATABASE', fallback: false);
  int get databaseVersion => dotenv.getInt('DATABASE_VERSION', fallback: 1);

  /// Отпечаток ML-DSA-ключа сервера, с которым сверяется ключ из
  /// `META_DATA_INFO` при входе ('' — не сверять). Адрес из `.env` — свой
  /// сервер, отпечаток тоже из `.env` (`SERVER_MLDSA_FINGERPRINT`), иначе без
  /// проверки.
  String get serverMlDsaFingerprint {
    if (dotenv.get('API_HOST', fallback: '').isNotEmpty) return dotenv.get('SERVER_MLDSA_FINGERPRINT', fallback: '');
    return BootstrapConfig.environment(environment).mldsaKeyFingerprint;
  }

  /// Флаг: `.env` (только debug) → сервер → [_defaults].
  bool _flag(String key, bool Function(ClientConfig_Response config) server) {
    if (kDebugMode && (dotenv.maybeGet(key) ?? '').isNotEmpty) return dotenv.getBool(key);
    final config = _serverConfig;
    if (config != null) return server(config);
    return _getBool(key);
  }

  /// Число: `.env` → сервер → [_defaults] → [fallback]; ноль
  /// и меньше — «не задано».
  int _number(String key, int server, int fallback) {
    final env = dotenv.getInt(key, fallback: 0);
    if (env > 0) return env;
    if (server > 0) return server;
    final built = _getInt(key);
    return built > 0 ? built : fallback;
  }

  /// Яндекс ID: client_id с сервера (по нему он и сверяет токен), иначе из
  /// сборки. Нативная часть (URL-схема `yx<id>`, manifestPlaceholders) — в
  /// сборке, поэтому id должен совпадать.
  String get yandexOauthClientID {
    final server = _serverConfig?.yandexClientId ?? '';
    if (server.isNotEmpty) return server;
    return _getString("YANDEX_OAUTH_CLIENT_ID");
  }

  /// Сборка старше этой версии («0.0.570») должна обновиться; '' — без
  /// ограничения. Только с сервера.
  String get minimalVersion => _serverConfig?.minimalVersion ?? '';

  /// «Обратная связь» выключена на сервере (админка, `tickets.disabled`) —
  /// секции в настройках нет. По умолчанию включены.
  bool get ticketsDisabled => _serverConfig?.ticketsDisabled ?? false;

  /// Откуда докачивать анимированные эмодзи, которых нет в приложении
  /// (`<url><имя>.json`, имена — как в пакете animated_emoji).
  String get animatedEmojiUrl {
    final res = dotenv.get('ANIMATED_EMOJI_URL', fallback: "");
    if (res.isNotEmpty) return res;
    final server = _serverConfig?.animatedEmojiUrl ?? '';
    if (server.isNotEmpty) return server;
    return _getString("ANIMATED_EMOJI_URL");
  }

  /// Адрес сервера: `.env` (`API_HOST` / `API_PORT` / `API_SECURE` — для
  /// любого окружения) → окружение активного аккаунта.
  String get apiHost {
    final res = dotenv.get('API_HOST', fallback: "");
    if (res.isNotEmpty) return res;
    return _api.host;
  }

  int get apiPort {
    final res = dotenv.getInt('API_PORT', fallback: 0);
    if (res > 0) return res;
    return _api.port;
  }

  bool get apiSecure {
    if (kDebugMode && (dotenv.maybeGet('API_SECURE') ?? '').isNotEmpty) return dotenv.getBool('API_SECURE');
    return _api.secure;
  }

  /// Номер для кнопки «вставить номер» на экране входа в debug (`.env`,
  /// первый через запятую): тестовый аккаунт стенда (`testAccounts` сервера,
  /// вход без звонка — сервер сам отвечает `fixedCode`).
  String get debugPhoneNumber {
    final res = dotenv.get('PHONE_NUMBER_MODERATION_APPLICATION_STORE', fallback: "");
    return res.split(',').first.trim();
  }

  /// Показывать «Начать секретный чат».
  bool get secretChatsEnabled => _flag('SECRET_CHATS_ENABLED', (config) => config.secretChatsEnabled);

  /// Групповые звонки. Выключены — нет «Добавить участника» и «Позвонить
  /// нескольким»; приглашения в чужой групповой звонок по-прежнему принимаются.
  bool get groupCallsEnabled => _flag('GROUP_CALLS_ENABLED', (config) => config.groupCallsEnabled);

  /// Демонстрация экрана в звонке (план 27). Выключена — пункта «Поделиться
  /// экраном» в меню звонка нет.
  bool get screenShareEnabled => _flag('SCREEN_SHARE_ENABLED', (config) => config.screenShareEnabled);

  /// Диктовка при записи голосового (план 28): цель «Текст» над панелью записи,
  /// речь распознаётся на устройстве и превращается в текст в поле ввода.
  /// Выключена — цели «Текст» нет, запись голосового как раньше.
  bool get voiceDictationEnabled => _flag('VOICE_DICTATION_ENABLED', (config) => config.voiceDictationEnabled);

  /// Видео-сообщения в чате (план 32): короткое нажатие на кнопку записи
  /// переключает её в режим видео, удержание записывает. Выключены — кнопка
  /// записи остаётся только микрофоном, полученные видео-сообщения играют.
  bool get videoMessagesEnabled => _flag('VIDEO_MESSAGES_ENABLED', (config) => config.videoMessagesEnabled);

  /// Пересоздание ключа сессии включено (админка, `session.keyRotationEnabled`).
  /// Пока пересозданий не было — заголовки версии 1; выключено — сессия живёт
  /// на ключе от входа до завершения.
  bool get sessionKeyRotationEnabled => _flag('SESSION_KEY_ROTATION_ENABLED', (config) => config.sessionKeyRotationEnabled);

  /// Срок жизни ключа сессии в днях: сервер (`session.keyRotationDays`), иначе
  /// клиентский дефолт — 7 дней. Срок наступил — пересоздание при следующем
  /// открытии стрима.
  int get sessionKeyRotationDays => _number('SESSION_KEY_ROTATION_DAYS', _serverConfig?.sessionKeyRotationDays ?? 0, 7);

  /// Debug-переключатель принудительного пересоздания при каждом открытии
  /// стрима (`.env.development`, только debug) — для e2e, чтобы не ждать срока.
  /// Настоящий срок и флаг не трогает.
  bool get debugForceKeyRotation => kDebugMode && dotenv.getBool('DEBUG_FORCE_KEY_ROTATION', fallback: false);

  /// Создавать секретные чаты может только Premium (принять — любой).
  bool get secretChatsPremiumOnly => _flag('SECRET_CHATS_PREMIUM_ONLY', (config) => config.secretChatsPremiumOnly);

  /// Сколько раз пробовать начальный connect к комнате LiveKit перед провалом
  /// звонка (см. `Calls._connectRoom`).
  int get callConnectMaxAttempts => _number('CALL_CONNECT_MAX_ATTEMPTS', _serverConfig?.callConnectMaxAttempts ?? 0, 3);

  /// Таймаут установления PeerConnection (ICE) для connect к комнате LiveKit, в
  /// секундах. Укорочен относительно дефолтных 10 с SDK ради живых повторов.
  int get callPeerConnectionTimeoutSeconds =>
      _number('CALL_PEER_CONNECTION_TIMEOUT_SECONDS', _serverConfig?.callPeerConnectionTimeoutSeconds ?? 0, 7);

  /// Сколько секунд звоним абоненту, прежде чем автоматически отменить исходящий
  /// недозвон (звонящий шлёт `CALL_HANGUP` → сервер снимает у абонента баннер
  /// входящего cancel-пушем). Без этого баннер у абонента висит, пока звонящий
  /// не нажмёт отбой вручную.
  int get callRingTimeoutSeconds => _number('CALL_RING_TIMEOUT_SECONDS', _serverConfig?.callRingTimeoutSeconds ?? 0, 45);

  /// Окно правки своего сообщения, часы: сервер позже этого срока правку
  /// отклоняет (`chats.editWindow` = `services.ChatEditWindow`, то же число —
  /// чтобы пункт «Редактировать» исчезал одновременно с запретом сервера).
  /// Окна нет у каналов (права) и «Избранного» — учтено в `ChatCubit.canEdit`,
  /// здесь только срок.
  Duration get chatEditWindow => Duration(hours: _number('CHAT_EDIT_WINDOW_HOURS', _serverConfig?.chatEditWindowHours ?? 0, 48));
}
