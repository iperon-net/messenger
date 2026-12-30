// This is a generated file - do not edit.
//
// Generated from protos/v1.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class MessageType extends $pb.ProtobufEnum {
  static const MessageType HEALTHCHECK = MessageType._(0, _omitEnumNames ? '' : 'HEALTHCHECK');
  static const MessageType META_DATA_INFO = MessageType._(1, _omitEnumNames ? '' : 'META_DATA_INFO');
  static const MessageType AUTH_CALL_PASSWORD = MessageType._(2, _omitEnumNames ? '' : 'AUTH_CALL_PASSWORD');
  static const MessageType AUTH_CALL_PASSWORD_CONFIRMATION = MessageType._(3, _omitEnumNames ? '' : 'AUTH_CALL_PASSWORD_CONFIRMATION');
  static const MessageType AUTH_MODERATION_APPLICATION_STORE = MessageType._(4, _omitEnumNames ? '' : 'AUTH_MODERATION_APPLICATION_STORE');
  static const MessageType AUTH_MODERATION_APPLICATION_STORE_CONFIRMATION =
      MessageType._(5, _omitEnumNames ? '' : 'AUTH_MODERATION_APPLICATION_STORE_CONFIRMATION');
  static const MessageType DEVICE_SESSIONS = MessageType._(6, _omitEnumNames ? '' : 'DEVICE_SESSIONS');
  static const MessageType LOGOUT = MessageType._(7, _omitEnumNames ? '' : 'LOGOUT');
  static const MessageType SUBSCRIBE = MessageType._(8, _omitEnumNames ? '' : 'SUBSCRIBE');
  static const MessageType DEVICE_SESSIONS_TERMINATE = MessageType._(9, _omitEnumNames ? '' : 'DEVICE_SESSIONS_TERMINATE');
  static const MessageType AUTH_CONFIRMATION = MessageType._(10, _omitEnumNames ? '' : 'AUTH_CONFIRMATION');
  static const MessageType MY_PROFILE = MessageType._(11, _omitEnumNames ? '' : 'MY_PROFILE');
  static const MessageType MY_PROFILE_UPDATE = MessageType._(12, _omitEnumNames ? '' : 'MY_PROFILE_UPDATE');
  static const MessageType DEVICE_INFO_UPDATE = MessageType._(13, _omitEnumNames ? '' : 'DEVICE_INFO_UPDATE');
  static const MessageType MY_PROFILE_AVATAR_UPDATE = MessageType._(14, _omitEnumNames ? '' : 'MY_PROFILE_AVATAR_UPDATE');
  static const MessageType UPLOAD_CONFIRM = MessageType._(15, _omitEnumNames ? '' : 'UPLOAD_CONFIRM');
  static const MessageType CALL_HANGUP = MessageType._(19, _omitEnumNames ? '' : 'CALL_HANGUP');
  static const MessageType CALL_REJECT = MessageType._(20, _omitEnumNames ? '' : 'CALL_REJECT');
  static const MessageType MY_PROFILE_USERNAME_UPDATE = MessageType._(22, _omitEnumNames ? '' : 'MY_PROFILE_USERNAME_UPDATE');
  static const MessageType PROFILE = MessageType._(23, _omitEnumNames ? '' : 'PROFILE');
  static const MessageType CONTACTS_DISCOVERY_EVALUATE = MessageType._(24, _omitEnumNames ? '' : 'CONTACTS_DISCOVERY_EVALUATE');
  static const MessageType CONTACTS_DISCOVERY_MATCH = MessageType._(25, _omitEnumNames ? '' : 'CONTACTS_DISCOVERY_MATCH');
  static const MessageType REGISTER_PUSH_TOKEN = MessageType._(26, _omitEnumNames ? '' : 'REGISTER_PUSH_TOKEN');
  static const MessageType CALL_TOKEN = MessageType._(27, _omitEnumNames ? '' : 'CALL_TOKEN');
  static const MessageType CALL_RING = MessageType._(28, _omitEnumNames ? '' : 'CALL_RING');

  /// CALL_ACCEPT — «я принял звонок на этом устройстве». Клиент шлёт его на
  /// СВОЙ userID (toUserID = self) при ответе на входящий; сервер рассылает
  /// сигнал остальным устройствам владельца (NATS + cancel-пуш, исключая
  /// принявшее устройство), чтобы на них снялся баннер входящего
  /// («ответили на другом устройстве»). На звонящего не идёт — он видит вход
  /// абонента как ParticipantConnected в комнате LiveKit. См. call_v1.proto.
  static const MessageType CALL_ACCEPT = MessageType._(48, _omitEnumNames ? '' : 'CALL_ACCEPT');

  /// Облачная адресная книга / серверный граф контактов (этап 1: гейт звонков).
  /// UPSERT/REMOVE пишут рёбра владельца, PRIVACY_SETTINGS(_UPDATE) — настройку
  /// «кто может звонить». См. contacts_v1.proto / privacy_v1.proto.
  static const MessageType CONTACTS_UPSERT = MessageType._(29, _omitEnumNames ? '' : 'CONTACTS_UPSERT');
  static const MessageType CONTACTS_REMOVE = MessageType._(30, _omitEnumNames ? '' : 'CONTACTS_REMOVE');
  static const MessageType PRIVACY_SETTINGS = MessageType._(31, _omitEnumNames ? '' : 'PRIVACY_SETTINGS');
  static const MessageType PRIVACY_SETTINGS_UPDATE = MessageType._(32, _omitEnumNames ? '' : 'PRIVACY_SETTINGS_UPDATE');

  /// Облачные контакты (синхронизация PII между устройствами): LIST — pull всего
  /// списка на bootstrap; UPDATED — push-дельта на устройства владельца. См.
  /// contacts_v1.proto (Contact / ContactsList / ContactsUpdated).
  static const MessageType CONTACTS_LIST = MessageType._(33, _omitEnumNames ? '' : 'CONTACTS_LIST');
  static const MessageType CONTACTS_UPDATED = MessageType._(34, _omitEnumNames ? '' : 'CONTACTS_UPDATED');

  /// Присутствие (online / last-seen) для списка контактов — pull batch по userID
  /// (см. presence_v1.proto). Видимость гейтится звонковой приватностью.
  static const MessageType PRESENCE = MessageType._(35, _omitEnumNames ? '' : 'PRESENCE');

  /// Полная замена allow-list «всегда разрешать» для звонков (см.
  /// privacy_v1.proto, PrivacyCallsAllowUpdate).
  static const MessageType PRIVACY_CALLS_ALLOW_UPDATE = MessageType._(36, _omitEnumNames ? '' : 'PRIVACY_CALLS_ALLOW_UPDATE');

  /// Полная замена deny-list «всегда запрещать» для звонков (см.
  /// privacy_v1.proto, PrivacyCallsDenyUpdate).
  static const MessageType PRIVACY_CALLS_DENY_UPDATE = MessageType._(37, _omitEnumNames ? '' : 'PRIVACY_CALLS_DENY_UPDATE');

  /// Приватность дня рождения (аудитория + allow/deny + «скрыть год»). См.
  /// privacy_v1.proto (PrivacyBirthday*Update / PrivacyHideBirthYearUpdate).
  static const MessageType PRIVACY_BIRTHDAY_UPDATE = MessageType._(38, _omitEnumNames ? '' : 'PRIVACY_BIRTHDAY_UPDATE');
  static const MessageType PRIVACY_BIRTHDAY_ALLOW_UPDATE = MessageType._(39, _omitEnumNames ? '' : 'PRIVACY_BIRTHDAY_ALLOW_UPDATE');
  static const MessageType PRIVACY_BIRTHDAY_DENY_UPDATE = MessageType._(40, _omitEnumNames ? '' : 'PRIVACY_BIRTHDAY_DENY_UPDATE');
  static const MessageType PRIVACY_HIDE_BIRTH_YEAR_UPDATE = MessageType._(41, _omitEnumNames ? '' : 'PRIVACY_HIDE_BIRTH_YEAR_UPDATE');

  /// Приватность «О себе» (аудитория + allow/deny). См. privacy_v1.proto
  /// (PrivacyAboutMe*Update). Не разрешено — aboutMe в Profile.Response не отдаётся.
  static const MessageType PRIVACY_ABOUT_ME_UPDATE = MessageType._(42, _omitEnumNames ? '' : 'PRIVACY_ABOUT_ME_UPDATE');
  static const MessageType PRIVACY_ABOUT_ME_ALLOW_UPDATE = MessageType._(43, _omitEnumNames ? '' : 'PRIVACY_ABOUT_ME_ALLOW_UPDATE');
  static const MessageType PRIVACY_ABOUT_ME_DENY_UPDATE = MessageType._(44, _omitEnumNames ? '' : 'PRIVACY_ABOUT_ME_DENY_UPDATE');

  /// Приватность последнего посещения (аудитория + allow/deny). Гейтит весь
  /// presence (online + last-seen); взаимность для NOBODY. См. privacy_v1.proto
  /// (PrivacyLastSeen*Update).
  static const MessageType PRIVACY_LAST_SEEN_UPDATE = MessageType._(45, _omitEnumNames ? '' : 'PRIVACY_LAST_SEEN_UPDATE');
  static const MessageType PRIVACY_LAST_SEEN_ALLOW_UPDATE = MessageType._(46, _omitEnumNames ? '' : 'PRIVACY_LAST_SEEN_ALLOW_UPDATE');
  static const MessageType PRIVACY_LAST_SEEN_DENY_UPDATE = MessageType._(47, _omitEnumNames ? '' : 'PRIVACY_LAST_SEEN_DENY_UPDATE');
  static const MessageType AUTH_CLOUD_PASSWORD_RECOVERY = MessageType._(50, _omitEnumNames ? '' : 'AUTH_CLOUD_PASSWORD_RECOVERY');
  static const MessageType AUTH_CLOUD_PASSWORD_RECOVERY_CONFIRM =
      MessageType._(51, _omitEnumNames ? '' : 'AUTH_CLOUD_PASSWORD_RECOVERY_CONFIRM');
  static const MessageType CLOUD_PASSWORD_INFO = MessageType._(52, _omitEnumNames ? '' : 'CLOUD_PASSWORD_INFO');
  static const MessageType CLOUD_PASSWORD_DISABLE = MessageType._(54, _omitEnumNames ? '' : 'CLOUD_PASSWORD_DISABLE');
  static const MessageType CLOUD_PASSWORD_EMAIL_SET = MessageType._(55, _omitEnumNames ? '' : 'CLOUD_PASSWORD_EMAIL_SET');
  static const MessageType CLOUD_PASSWORD_EMAIL_VERIFY = MessageType._(56, _omitEnumNames ? '' : 'CLOUD_PASSWORD_EMAIL_VERIFY');
  static const MessageType CLOUD_PASSWORD_RECOVERY_SEND = MessageType._(58, _omitEnumNames ? '' : 'CLOUD_PASSWORD_RECOVERY_SEND');
  static const MessageType CLOUD_PASSWORD_RESET = MessageType._(59, _omitEnumNames ? '' : 'CLOUD_PASSWORD_RESET');

  /// Passkeys (WebAuthn / FIDO2) — беспарольный вход по ключу доступа. REGISTER/
  /// LIST/DELETE — authenticated (через exchangeEncrypted); LOGIN_* — pre-auth
  /// unary (discoverable), выдаёт confirmationSession для AUTH_CONFIRMATION. См.
  /// passkey_v1.proto.
  static const MessageType PASSKEY_REGISTER_BEGIN = MessageType._(60, _omitEnumNames ? '' : 'PASSKEY_REGISTER_BEGIN');
  static const MessageType PASSKEY_REGISTER_FINISH = MessageType._(61, _omitEnumNames ? '' : 'PASSKEY_REGISTER_FINISH');
  static const MessageType PASSKEY_LIST = MessageType._(62, _omitEnumNames ? '' : 'PASSKEY_LIST');
  static const MessageType PASSKEY_DELETE = MessageType._(63, _omitEnumNames ? '' : 'PASSKEY_DELETE');
  static const MessageType PASSKEY_LOGIN_BEGIN = MessageType._(64, _omitEnumNames ? '' : 'PASSKEY_LOGIN_BEGIN');
  static const MessageType PASSKEY_LOGIN_FINISH = MessageType._(65, _omitEnumNames ? '' : 'PASSKEY_LOGIN_FINISH');

  /// Вход через Яндекс ID — pre-auth unary: OAuth-токен → подтверждённый телефон
  /// → confirmationSession для AUTH_CONFIRMATION. См. yandex_v1.proto.
  static const MessageType AUTH_YANDEX = MessageType._(66, _omitEnumNames ? '' : 'AUTH_YANDEX');

  /// Тестовый push на все устройства вызывающего (authenticated, через
  /// exchangeEncrypted) — проверка доставки APNs/FCM с экрана «Разработчик». См.
  /// push_test_v1.proto.
  static const MessageType PUSH_TEST = MessageType._(67, _omitEnumNames ? '' : 'PUSH_TEST');

  /// Клиент → сервер по стриму: приложение ушло в фон / вернулось. Сервер сразу
  /// снимает/ставит presence сессии, не дожидаясь обрыва стрима (иначе свёрнутая
  /// iOS-сессия ~25 с числится онлайн и не получает пушей). См. app_state_v1.proto.
  static const MessageType APP_STATE = MessageType._(68, _omitEnumNames ? '' : 'APP_STATE');

  /// Настройки уведомлений (общие для всех устройств пользователя): чтение
  /// снимка (он же push по стриму после изменения) и изменение одной настройки.
  /// См. notify_settings_v1.proto.
  static const MessageType NOTIFY_SETTINGS = MessageType._(69, _omitEnumNames ? '' : 'NOTIFY_SETTINGS');
  static const MessageType NOTIFY_SETTINGS_UPDATE = MessageType._(70, _omitEnumNames ? '' : 'NOTIFY_SETTINGS_UPDATE');

  /// Чаты и сообщения (первый срез — личные чаты). Протокол по доменам: внутри
  /// запроса/ответа — oneof действия. UPDATES — push по стриму (журнал
  /// обновлений с pts), GET_DIFFERENCE — догон после переподключения. См.
  /// chats_v1.proto.
  static const MessageType CHATS = MessageType._(71, _omitEnumNames ? '' : 'CHATS');
  static const MessageType MESSAGES = MessageType._(72, _omitEnumNames ? '' : 'MESSAGES');
  static const MessageType UPDATES = MessageType._(73, _omitEnumNames ? '' : 'UPDATES');
  static const MessageType GET_DIFFERENCE = MessageType._(74, _omitEnumNames ? '' : 'GET_DIFFERENCE');

  /// Приватность «кто может мне писать» (аудитория + allow/deny). Гейт — при
  /// отправке в личный чат. См. privacy_v1.proto (PrivacyMessages*Update).
  static const MessageType PRIVACY_MESSAGES_UPDATE = MessageType._(75, _omitEnumNames ? '' : 'PRIVACY_MESSAGES_UPDATE');
  static const MessageType PRIVACY_MESSAGES_ALLOW_UPDATE = MessageType._(76, _omitEnumNames ? '' : 'PRIVACY_MESSAGES_ALLOW_UPDATE');
  static const MessageType PRIVACY_MESSAGES_DENY_UPDATE = MessageType._(77, _omitEnumNames ? '' : 'PRIVACY_MESSAGES_DENY_UPDATE');
  static const MessageType PRIVACY_HIDE_READ_TIME_UPDATE = MessageType._(78, _omitEnumNames ? '' : 'PRIVACY_HIDE_READ_TIME_UPDATE');

  /// Приватность «ссылка на аккаунт при пересылке» (аудитория + allow/deny).
  /// Гейт — при пересылке (Messages.Send.forwardFrom). См. privacy_v1.proto
  /// (PrivacyForwards*Update).
  static const MessageType PRIVACY_FORWARDS_UPDATE = MessageType._(79, _omitEnumNames ? '' : 'PRIVACY_FORWARDS_UPDATE');
  static const MessageType PRIVACY_FORWARDS_ALLOW_UPDATE = MessageType._(80, _omitEnumNames ? '' : 'PRIVACY_FORWARDS_ALLOW_UPDATE');
  static const MessageType PRIVACY_FORWARDS_DENY_UPDATE = MessageType._(81, _omitEnumNames ? '' : 'PRIVACY_FORWARDS_DENY_UPDATE');

  /// «Печатает…» / «отправляет фото…» — эфемерный сигнал по стриму в обе
  /// стороны (клиент → сервер → участники чата), без ответа. См.
  /// chats_v1.proto (ChatTyping).
  static const MessageType CHAT_TYPING = MessageType._(82, _omitEnumNames ? '' : 'CHAT_TYPING');

  /// Автоудаление по умолчанию для новых чатов (PrivacySettings.messages_ttl).
  /// См. privacy_v1.proto (PrivacyMessagesTTLUpdate).
  static const MessageType PRIVACY_MESSAGES_TTL_UPDATE = MessageType._(83, _omitEnumNames ? '' : 'PRIVACY_MESSAGES_TTL_UPDATE');

  /// Секретные чаты (E2EE, чат = пара устройств): SECRET_CHATS — запрос/ответ
  /// (oneof действия), SECRET_UPDATES — push по стриму в сессию (очередь
  /// устройства с qts). См. secret_chats_v1.proto.
  static const MessageType SECRET_CHATS = MessageType._(84, _omitEnumNames ? '' : 'SECRET_CHATS');
  static const MessageType SECRET_UPDATES = MessageType._(85, _omitEnumNames ? '' : 'SECRET_UPDATES');

  /// Заблокировать / разблокировать пользователя (PrivacySettings.blocked). См.
  /// privacy_v1.proto (PrivacyBlockUpdate).
  static const MessageType PRIVACY_BLOCK_UPDATE = MessageType._(86, _omitEnumNames ? '' : 'PRIVACY_BLOCK_UPDATE');

  /// «Кто видит мой номер телефона» (+ исключения) и «кто может найти меня по
  /// номеру» (PrivacySettings.phone_number*). См. privacy_v1.proto.
  static const MessageType PRIVACY_PHONE_NUMBER_UPDATE = MessageType._(87, _omitEnumNames ? '' : 'PRIVACY_PHONE_NUMBER_UPDATE');
  static const MessageType PRIVACY_PHONE_NUMBER_ALLOW_UPDATE = MessageType._(88, _omitEnumNames ? '' : 'PRIVACY_PHONE_NUMBER_ALLOW_UPDATE');
  static const MessageType PRIVACY_PHONE_NUMBER_DENY_UPDATE = MessageType._(89, _omitEnumNames ? '' : 'PRIVACY_PHONE_NUMBER_DENY_UPDATE');
  static const MessageType PRIVACY_PHONE_NUMBER_FIND_UPDATE = MessageType._(90, _omitEnumNames ? '' : 'PRIVACY_PHONE_NUMBER_FIND_UPDATE');

  /// «Кто может добавлять меня в группы» (+ исключения,
  /// PrivacySettings.group_invites*). См. privacy_v1.proto.
  static const MessageType PRIVACY_GROUP_INVITES_UPDATE = MessageType._(91, _omitEnumNames ? '' : 'PRIVACY_GROUP_INVITES_UPDATE');
  static const MessageType PRIVACY_GROUP_INVITES_ALLOW_UPDATE =
      MessageType._(92, _omitEnumNames ? '' : 'PRIVACY_GROUP_INVITES_ALLOW_UPDATE');
  static const MessageType PRIVACY_GROUP_INVITES_DENY_UPDATE = MessageType._(93, _omitEnumNames ? '' : 'PRIVACY_GROUP_INVITES_DENY_UPDATE');

  /// Отчёты о сбоях клиента без Crashlytics (десктоп). См. crash_report_v1.proto.
  static const MessageType CRASH_REPORT = MessageType._(94, _omitEnumNames ? '' : 'CRASH_REPORT');

  /// Вход на десктопе по QR с телефона: AUTH_QR — десктоп без сессии (токен,
  /// опрос), AUTH_QR_CONFIRM — телефон подтверждает. См. qr_login_v1.proto.
  static const MessageType AUTH_QR = MessageType._(95, _omitEnumNames ? '' : 'AUTH_QR');
  static const MessageType AUTH_QR_CONFIRM = MessageType._(96, _omitEnumNames ? '' : 'AUTH_QR_CONFIRM');

  /// Жалоба модерации (пользователь, чат, сообщения). См. reports_v1.proto.
  static const MessageType REPORT = MessageType._(97, _omitEnumNames ? '' : 'REPORT');

  /// Настройки приложения с сервера (вместо Remote Config): pre-auth unary и
  /// пуш по стриму при изменении в админке. См. client_config_v1.proto.
  static const MessageType CLIENT_CONFIG = MessageType._(98, _omitEnumNames ? '' : 'CLIENT_CONFIG');

  /// Облачный пароль по OPAQUE: вход (KE1/KE3), новый пароль при входе после
  /// восстановления, проверка и регистрация пароля в настройках. См.
  /// cloud_password_v1.proto.
  static const MessageType AUTH_CLOUD_PASSWORD_START = MessageType._(99, _omitEnumNames ? '' : 'AUTH_CLOUD_PASSWORD_START');
  static const MessageType AUTH_CLOUD_PASSWORD_FINISH = MessageType._(100, _omitEnumNames ? '' : 'AUTH_CLOUD_PASSWORD_FINISH');
  static const MessageType AUTH_CLOUD_PASSWORD_REGISTER_START =
      MessageType._(101, _omitEnumNames ? '' : 'AUTH_CLOUD_PASSWORD_REGISTER_START');
  static const MessageType AUTH_CLOUD_PASSWORD_REGISTER_FINISH =
      MessageType._(102, _omitEnumNames ? '' : 'AUTH_CLOUD_PASSWORD_REGISTER_FINISH');
  static const MessageType CLOUD_PASSWORD_AUTH_START = MessageType._(103, _omitEnumNames ? '' : 'CLOUD_PASSWORD_AUTH_START');
  static const MessageType CLOUD_PASSWORD_AUTH_FINISH = MessageType._(104, _omitEnumNames ? '' : 'CLOUD_PASSWORD_AUTH_FINISH');
  static const MessageType CLOUD_PASSWORD_REGISTER_START = MessageType._(105, _omitEnumNames ? '' : 'CLOUD_PASSWORD_REGISTER_START');
  static const MessageType CLOUD_PASSWORD_REGISTER_FINISH = MessageType._(106, _omitEnumNames ? '' : 'CLOUD_PASSWORD_REGISTER_FINISH');
  static const MessageType MY_PROFILE_STATUS_UPDATE = MessageType._(107, _omitEnumNames ? '' : 'MY_PROFILE_STATUS_UPDATE');
  static const MessageType PRIVACY_AUTO_DELETE_UPDATE = MessageType._(108, _omitEnumNames ? '' : 'PRIVACY_AUTO_DELETE_UPDATE');
  static const MessageType ACCOUNT_DELETION_REQUEST = MessageType._(109, _omitEnumNames ? '' : 'ACCOUNT_DELETION_REQUEST');
  static const MessageType ACCOUNT_DELETION_CANCEL = MessageType._(110, _omitEnumNames ? '' : 'ACCOUNT_DELETION_CANCEL');
  static const MessageType ACCOUNT_DELETION_STATUS = MessageType._(111, _omitEnumNames ? '' : 'ACCOUNT_DELETION_STATUS');
  static const MessageType ACCOUNT_ACTIVITY = MessageType._(112, _omitEnumNames ? '' : 'ACCOUNT_ACTIVITY');

  /// Вход через VK ID — pre-auth unary: access_token от VK ID SDK + client_id →
  /// подтверждённый телефон → confirmationSession для AUTH_CONFIRMATION. См.
  /// vk_v1.proto.
  static const MessageType AUTH_VK = MessageType._(113, _omitEnumNames ? '' : 'AUTH_VK');

  /// Обращения в поддержку («Обратная связь»): список, создание, карточка,
  /// комментарий, закрытие — зашифрованные unary; TICKET_UPDATE — пуш по
  /// стриму на все сессии пользователя при любом изменении обращения. См.
  /// tickets_v1.proto.
  static const MessageType TICKETS = MessageType._(114, _omitEnumNames ? '' : 'TICKETS');
  static const MessageType TICKET_CREATE = MessageType._(115, _omitEnumNames ? '' : 'TICKET_CREATE');
  static const MessageType TICKET_GET = MessageType._(116, _omitEnumNames ? '' : 'TICKET_GET');
  static const MessageType TICKET_COMMENT_ADD = MessageType._(117, _omitEnumNames ? '' : 'TICKET_COMMENT_ADD');
  static const MessageType TICKET_CLOSE = MessageType._(118, _omitEnumNames ? '' : 'TICKET_CLOSE');
  static const MessageType TICKET_UPDATE = MessageType._(119, _omitEnumNames ? '' : 'TICKET_UPDATE');

  /// Пересоздание ключа сессии (ротация): зашифрованный unary на текущем ключе,
  /// сервер инкапсулирует под новые пары ML-KEM-768 и подписывает ML-DSA-65.
  /// См. SessionKeyRotate в auth_v1.proto.
  static const MessageType SESSION_KEY_ROTATE = MessageType._(120, _omitEnumNames ? '' : 'SESSION_KEY_ROTATE');

  /// «Принимать на этом устройстве»: сменить на своей сессии приём новых
  /// секретных чатов и входящих звонков. См. DeviceSessionsUpdate в
  /// device_sessions_v1.proto.
  static const MessageType DEVICE_SESSIONS_UPDATE = MessageType._(121, _omitEnumNames ? '' : 'DEVICE_SESSIONS_UPDATE');

  static const $core.List<MessageType> values = <MessageType>[
    HEALTHCHECK,
    META_DATA_INFO,
    AUTH_CALL_PASSWORD,
    AUTH_CALL_PASSWORD_CONFIRMATION,
    AUTH_MODERATION_APPLICATION_STORE,
    AUTH_MODERATION_APPLICATION_STORE_CONFIRMATION,
    DEVICE_SESSIONS,
    LOGOUT,
    SUBSCRIBE,
    DEVICE_SESSIONS_TERMINATE,
    AUTH_CONFIRMATION,
    MY_PROFILE,
    MY_PROFILE_UPDATE,
    DEVICE_INFO_UPDATE,
    MY_PROFILE_AVATAR_UPDATE,
    UPLOAD_CONFIRM,
    CALL_HANGUP,
    CALL_REJECT,
    MY_PROFILE_USERNAME_UPDATE,
    PROFILE,
    CONTACTS_DISCOVERY_EVALUATE,
    CONTACTS_DISCOVERY_MATCH,
    REGISTER_PUSH_TOKEN,
    CALL_TOKEN,
    CALL_RING,
    CALL_ACCEPT,
    CONTACTS_UPSERT,
    CONTACTS_REMOVE,
    PRIVACY_SETTINGS,
    PRIVACY_SETTINGS_UPDATE,
    CONTACTS_LIST,
    CONTACTS_UPDATED,
    PRESENCE,
    PRIVACY_CALLS_ALLOW_UPDATE,
    PRIVACY_CALLS_DENY_UPDATE,
    PRIVACY_BIRTHDAY_UPDATE,
    PRIVACY_BIRTHDAY_ALLOW_UPDATE,
    PRIVACY_BIRTHDAY_DENY_UPDATE,
    PRIVACY_HIDE_BIRTH_YEAR_UPDATE,
    PRIVACY_ABOUT_ME_UPDATE,
    PRIVACY_ABOUT_ME_ALLOW_UPDATE,
    PRIVACY_ABOUT_ME_DENY_UPDATE,
    PRIVACY_LAST_SEEN_UPDATE,
    PRIVACY_LAST_SEEN_ALLOW_UPDATE,
    PRIVACY_LAST_SEEN_DENY_UPDATE,
    AUTH_CLOUD_PASSWORD_RECOVERY,
    AUTH_CLOUD_PASSWORD_RECOVERY_CONFIRM,
    CLOUD_PASSWORD_INFO,
    CLOUD_PASSWORD_DISABLE,
    CLOUD_PASSWORD_EMAIL_SET,
    CLOUD_PASSWORD_EMAIL_VERIFY,
    CLOUD_PASSWORD_RECOVERY_SEND,
    CLOUD_PASSWORD_RESET,
    PASSKEY_REGISTER_BEGIN,
    PASSKEY_REGISTER_FINISH,
    PASSKEY_LIST,
    PASSKEY_DELETE,
    PASSKEY_LOGIN_BEGIN,
    PASSKEY_LOGIN_FINISH,
    AUTH_YANDEX,
    PUSH_TEST,
    APP_STATE,
    NOTIFY_SETTINGS,
    NOTIFY_SETTINGS_UPDATE,
    CHATS,
    MESSAGES,
    UPDATES,
    GET_DIFFERENCE,
    PRIVACY_MESSAGES_UPDATE,
    PRIVACY_MESSAGES_ALLOW_UPDATE,
    PRIVACY_MESSAGES_DENY_UPDATE,
    PRIVACY_HIDE_READ_TIME_UPDATE,
    PRIVACY_FORWARDS_UPDATE,
    PRIVACY_FORWARDS_ALLOW_UPDATE,
    PRIVACY_FORWARDS_DENY_UPDATE,
    CHAT_TYPING,
    PRIVACY_MESSAGES_TTL_UPDATE,
    SECRET_CHATS,
    SECRET_UPDATES,
    PRIVACY_BLOCK_UPDATE,
    PRIVACY_PHONE_NUMBER_UPDATE,
    PRIVACY_PHONE_NUMBER_ALLOW_UPDATE,
    PRIVACY_PHONE_NUMBER_DENY_UPDATE,
    PRIVACY_PHONE_NUMBER_FIND_UPDATE,
    PRIVACY_GROUP_INVITES_UPDATE,
    PRIVACY_GROUP_INVITES_ALLOW_UPDATE,
    PRIVACY_GROUP_INVITES_DENY_UPDATE,
    CRASH_REPORT,
    AUTH_QR,
    AUTH_QR_CONFIRM,
    REPORT,
    CLIENT_CONFIG,
    AUTH_CLOUD_PASSWORD_START,
    AUTH_CLOUD_PASSWORD_FINISH,
    AUTH_CLOUD_PASSWORD_REGISTER_START,
    AUTH_CLOUD_PASSWORD_REGISTER_FINISH,
    CLOUD_PASSWORD_AUTH_START,
    CLOUD_PASSWORD_AUTH_FINISH,
    CLOUD_PASSWORD_REGISTER_START,
    CLOUD_PASSWORD_REGISTER_FINISH,
    MY_PROFILE_STATUS_UPDATE,
    PRIVACY_AUTO_DELETE_UPDATE,
    ACCOUNT_DELETION_REQUEST,
    ACCOUNT_DELETION_CANCEL,
    ACCOUNT_DELETION_STATUS,
    ACCOUNT_ACTIVITY,
    AUTH_VK,
    TICKETS,
    TICKET_CREATE,
    TICKET_GET,
    TICKET_COMMENT_ADD,
    TICKET_CLOSE,
    TICKET_UPDATE,
    SESSION_KEY_ROTATE,
    DEVICE_SESSIONS_UPDATE,
  ];

  static final $core.List<MessageType?> _byValue = $pb.ProtobufEnum.$_initByValueList(values, 121);
  static MessageType? valueOf($core.int value) => value < 0 || value >= _byValue.length ? null : _byValue[value];

  const MessageType._(super.value, super.name);
}

const $core.bool _omitEnumNames = $core.bool.fromEnvironment('protobuf.omit_enum_names');
