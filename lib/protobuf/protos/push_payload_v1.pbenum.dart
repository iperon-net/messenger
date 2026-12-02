// This is a generated file - do not edit.
//
// Generated from protos/push_payload_v1.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class PushPayload_Kind extends $pb.ProtobufEnum {
  static const PushPayload_Kind UNKNOWN = PushPayload_Kind._(0, _omitEnumNames ? '' : 'UNKNOWN');
  static const PushPayload_Kind TEST = PushPayload_Kind._(1, _omitEnumNames ? '' : 'TEST');
  static const PushPayload_Kind CONTACT_JOINED = PushPayload_Kind._(2, _omitEnumNames ? '' : 'CONTACT_JOINED');
  static const PushPayload_Kind CALL_MISSED = PushPayload_Kind._(3, _omitEnumNames ? '' : 'CALL_MISSED');
  static const PushPayload_Kind MESSAGE = PushPayload_Kind._(10, _omitEnumNames ? '' : 'MESSAGE');
  static const PushPayload_Kind READ_HISTORY = PushPayload_Kind._(11, _omitEnumNames ? '' : 'READ_HISTORY');
  static const PushPayload_Kind MESSAGE_DELETED = PushPayload_Kind._(12, _omitEnumNames ? '' : 'MESSAGE_DELETED');

  /// Реакция на моё сообщение (messageID): args[0] — эмодзи; body — начало
  /// текста сообщения, без текста args[1] — вид вложения («photo», «voice»…);
  /// без превью args и body пустые.
  static const PushPayload_Kind MESSAGE_REACTION = PushPayload_Kind._(13, _omitEnumNames ? '' : 'MESSAGE_REACTION');

  /// Новое сообщение секретного чата (chatID — secretChatID): только имя
  /// отправителя, текста нет (у сервера его нет); только на устройство чата.
  static const PushPayload_Kind SECRET_MESSAGE = PushPayload_Kind._(14, _omitEnumNames ? '' : 'SECRET_MESSAGE');

  /// Уведомление системного аккаунта «Iperon» (MessageSystemNotice): chatID /
  /// messageID — его чат, title — «Iperon», body пуст — текст собирает
  /// устройство: args[0] — имя MessageSystemNotice.Kind («NEW_LOGIN», …),
  /// args[1] — устройство, args[2] / args[3] — место (en / ru).
  static const PushPayload_Kind SYSTEM_NOTICE = PushPayload_Kind._(15, _omitEnumNames ? '' : 'SYSTEM_NOTICE');

  /// Ответ поддержки или смена статуса обращения («Обратная связь»): title и
  /// body пустые — текст собирает устройство («Поддержка Iperon», «Новый
  /// ответ по обращению …»); args[0] — номер обращения, args[1] — событие
  /// («comment» / «status»), args[2] — id обращения (ObjectID, hex) — тап
  /// открывает его карточку. Текста ответа в пуше нет.
  static const PushPayload_Kind TICKET_UPDATE = PushPayload_Kind._(16, _omitEnumNames ? '' : 'TICKET_UPDATE');

  /// Входящий звонок (бывший открытый call-пуш, см. ServicePush.SendCallPush):
  /// callID / video / fromUserID; title — имя звонящего (titleFromContact,
  /// senderPhone — как у сообщений). iOS — VoIP-пуш (PushKit → CallKit),
  /// Android — FCM data; оба вида — `{p}`. По keyId устройство понимает,
  /// какому аккаунту звонят (задел под мультиаккаунт и push-relay).
  static const PushPayload_Kind CALL_INCOMING = PushPayload_Kind._(20, _omitEnumNames ? '' : 'CALL_INCOMING');

  /// Снять входящий callID: звонящий отменил, отклонили или приняли на
  /// другом устройстве.
  static const PushPayload_Kind CALL_CANCEL = PushPayload_Kind._(21, _omitEnumNames ? '' : 'CALL_CANCEL');

  static const $core.List<PushPayload_Kind> values = <PushPayload_Kind>[
    UNKNOWN,
    TEST,
    CONTACT_JOINED,
    CALL_MISSED,
    MESSAGE,
    READ_HISTORY,
    MESSAGE_DELETED,
    MESSAGE_REACTION,
    SECRET_MESSAGE,
    SYSTEM_NOTICE,
    TICKET_UPDATE,
    CALL_INCOMING,
    CALL_CANCEL,
  ];

  static final $core.Map<$core.int, PushPayload_Kind> _byValue = $pb.ProtobufEnum.initByValue(values);
  static PushPayload_Kind? valueOf($core.int value) => _byValue[value];

  const PushPayload_Kind._(super.value, super.name);
}

const $core.bool _omitEnumNames = $core.bool.fromEnvironment('protobuf.omit_enum_names');
