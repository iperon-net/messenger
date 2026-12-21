// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'chat.dart';

class ChatTypeMapper extends EnumMapper<ChatType> {
  ChatTypeMapper._();

  static ChatTypeMapper? _instance;
  static ChatTypeMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatTypeMapper._());
    }
    return _instance!;
  }

  static ChatType fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ChatType decode(dynamic value) {
    switch (value) {
      case r'private':
        return ChatType.private;
      case r'group':
        return ChatType.group;
      case r'channel':
        return ChatType.channel;
      case r'community':
        return ChatType.community;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ChatType self) {
    switch (self) {
      case ChatType.private:
        return r'private';
      case ChatType.group:
        return r'group';
      case ChatType.channel:
        return r'channel';
      case ChatType.community:
        return r'community';
    }
  }
}

extension ChatTypeMapperExtension on ChatType {
  String toValue() {
    ChatTypeMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ChatType>(this) as String;
  }
}

class MessageStatusMapper extends EnumMapper<MessageStatus> {
  MessageStatusMapper._();

  static MessageStatusMapper? _instance;
  static MessageStatusMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = MessageStatusMapper._());
    }
    return _instance!;
  }

  static MessageStatus fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  MessageStatus decode(dynamic value) {
    switch (value) {
      case r'pending':
        return MessageStatus.pending;
      case r'sent':
        return MessageStatus.sent;
      case r'read':
        return MessageStatus.read;
      case r'failed':
        return MessageStatus.failed;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(MessageStatus self) {
    switch (self) {
      case MessageStatus.pending:
        return r'pending';
      case MessageStatus.sent:
        return r'sent';
      case MessageStatus.read:
        return r'read';
      case MessageStatus.failed:
        return r'failed';
    }
  }
}

extension MessageStatusMapperExtension on MessageStatus {
  String toValue() {
    MessageStatusMapper.ensureInitialized();
    return MapperContainer.globals.toValue<MessageStatus>(this) as String;
  }
}

class SecretChatStatusMapper extends EnumMapper<SecretChatStatus> {
  SecretChatStatusMapper._();

  static SecretChatStatusMapper? _instance;
  static SecretChatStatusMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = SecretChatStatusMapper._());
    }
    return _instance!;
  }

  static SecretChatStatus fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  SecretChatStatus decode(dynamic value) {
    switch (value) {
      case r'waiting':
        return SecretChatStatus.waiting;
      case r'ready':
        return SecretChatStatus.ready;
      case r'closed':
        return SecretChatStatus.closed;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(SecretChatStatus self) {
    switch (self) {
      case SecretChatStatus.waiting:
        return r'waiting';
      case SecretChatStatus.ready:
        return r'ready';
      case SecretChatStatus.closed:
        return r'closed';
    }
  }
}

extension SecretChatStatusMapperExtension on SecretChatStatus {
  String toValue() {
    SecretChatStatusMapper.ensureInitialized();
    return MapperContainer.globals.toValue<SecretChatStatus>(this) as String;
  }
}

class MessageKindMapper extends EnumMapper<MessageKind> {
  MessageKindMapper._();

  static MessageKindMapper? _instance;
  static MessageKindMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = MessageKindMapper._());
    }
    return _instance!;
  }

  static MessageKind fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  MessageKind decode(dynamic value) {
    switch (value) {
      case r'text':
        return MessageKind.text;
      case r'photo':
        return MessageKind.photo;
      case r'video':
        return MessageKind.video;
      case r'file':
        return MessageKind.file;
      case r'voice':
        return MessageKind.voice;
      case r'poll':
        return MessageKind.poll;
      case r'call':
        return MessageKind.call;
      case r'videoMessage':
        return MessageKind.videoMessage;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(MessageKind self) {
    switch (self) {
      case MessageKind.text:
        return r'text';
      case MessageKind.photo:
        return r'photo';
      case MessageKind.video:
        return r'video';
      case MessageKind.file:
        return r'file';
      case MessageKind.voice:
        return r'voice';
      case MessageKind.poll:
        return r'poll';
      case MessageKind.call:
        return r'call';
      case MessageKind.videoMessage:
        return r'videoMessage';
    }
  }
}

extension MessageKindMapperExtension on MessageKind {
  String toValue() {
    MessageKindMapper.ensureInitialized();
    return MapperContainer.globals.toValue<MessageKind>(this) as String;
  }
}

class CallOutcomeMapper extends EnumMapper<CallOutcome> {
  CallOutcomeMapper._();

  static CallOutcomeMapper? _instance;
  static CallOutcomeMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CallOutcomeMapper._());
    }
    return _instance!;
  }

  static CallOutcome fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  CallOutcome decode(dynamic value) {
    switch (value) {
      case r'ended':
        return CallOutcome.ended;
      case r'missed':
        return CallOutcome.missed;
      case r'declined':
        return CallOutcome.declined;
      case r'busy':
        return CallOutcome.busy;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(CallOutcome self) {
    switch (self) {
      case CallOutcome.ended:
        return r'ended';
      case CallOutcome.missed:
        return r'missed';
      case CallOutcome.declined:
        return r'declined';
      case CallOutcome.busy:
        return r'busy';
    }
  }
}

extension CallOutcomeMapperExtension on CallOutcome {
  String toValue() {
    CallOutcomeMapper.ensureInitialized();
    return MapperContainer.globals.toValue<CallOutcome>(this) as String;
  }
}

class ChatActivityMapper extends EnumMapper<ChatActivity> {
  ChatActivityMapper._();

  static ChatActivityMapper? _instance;
  static ChatActivityMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatActivityMapper._());
    }
    return _instance!;
  }

  static ChatActivity fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ChatActivity decode(dynamic value) {
    switch (value) {
      case r'typing':
        return ChatActivity.typing;
      case r'recordVoice':
        return ChatActivity.recordVoice;
      case r'uploadPhoto':
        return ChatActivity.uploadPhoto;
      case r'uploadVideo':
        return ChatActivity.uploadVideo;
      case r'uploadFile':
        return ChatActivity.uploadFile;
      case r'recordVideo':
        return ChatActivity.recordVideo;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ChatActivity self) {
    switch (self) {
      case ChatActivity.typing:
        return r'typing';
      case ChatActivity.recordVoice:
        return r'recordVoice';
      case ChatActivity.uploadPhoto:
        return r'uploadPhoto';
      case ChatActivity.uploadVideo:
        return r'uploadVideo';
      case ChatActivity.uploadFile:
        return r'uploadFile';
      case ChatActivity.recordVideo:
        return r'recordVideo';
    }
  }
}

extension ChatActivityMapperExtension on ChatActivity {
  String toValue() {
    ChatActivityMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ChatActivity>(this) as String;
  }
}

class ChatReactionsModeMapper extends EnumMapper<ChatReactionsMode> {
  ChatReactionsModeMapper._();

  static ChatReactionsModeMapper? _instance;
  static ChatReactionsModeMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatReactionsModeMapper._());
    }
    return _instance!;
  }

  static ChatReactionsMode fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ChatReactionsMode decode(dynamic value) {
    switch (value) {
      case r'all':
        return ChatReactionsMode.all;
      case r'some':
        return ChatReactionsMode.some;
      case r'none':
        return ChatReactionsMode.none;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ChatReactionsMode self) {
    switch (self) {
      case ChatReactionsMode.all:
        return r'all';
      case ChatReactionsMode.some:
        return r'some';
      case ChatReactionsMode.none:
        return r'none';
    }
  }
}

extension ChatReactionsModeMapperExtension on ChatReactionsMode {
  String toValue() {
    ChatReactionsModeMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ChatReactionsMode>(this) as String;
  }
}

class ChatInheritedSettingMapper extends EnumMapper<ChatInheritedSetting> {
  ChatInheritedSettingMapper._();

  static ChatInheritedSettingMapper? _instance;
  static ChatInheritedSettingMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatInheritedSettingMapper._());
    }
    return _instance!;
  }

  static ChatInheritedSetting fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ChatInheritedSetting decode(dynamic value) {
    switch (value) {
      case r'defaultRole':
        return ChatInheritedSetting.defaultRole;
      case r'slowMode':
        return ChatInheritedSetting.slowMode;
      case r'reactions':
        return ChatInheritedSetting.reactions;
      case r'newcomerMediaDelay':
        return ChatInheritedSetting.newcomerMediaDelay;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ChatInheritedSetting self) {
    switch (self) {
      case ChatInheritedSetting.defaultRole:
        return r'defaultRole';
      case ChatInheritedSetting.slowMode:
        return r'slowMode';
      case ChatInheritedSetting.reactions:
        return r'reactions';
      case ChatInheritedSetting.newcomerMediaDelay:
        return r'newcomerMediaDelay';
    }
  }
}

extension ChatInheritedSettingMapperExtension on ChatInheritedSetting {
  String toValue() {
    ChatInheritedSettingMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ChatInheritedSetting>(this)
        as String;
  }
}

class ChatRoleMapper extends EnumMapper<ChatRole> {
  ChatRoleMapper._();

  static ChatRoleMapper? _instance;
  static ChatRoleMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatRoleMapper._());
    }
    return _instance!;
  }

  static ChatRole fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ChatRole decode(dynamic value) {
    switch (value) {
      case r'reader':
        return ChatRole.reader;
      case r'writer':
        return ChatRole.writer;
      case r'admin':
        return ChatRole.admin;
      case r'owner':
        return ChatRole.owner;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ChatRole self) {
    switch (self) {
      case ChatRole.reader:
        return r'reader';
      case ChatRole.writer:
        return r'writer';
      case ChatRole.admin:
        return r'admin';
      case ChatRole.owner:
        return r'owner';
    }
  }
}

extension ChatRoleMapperExtension on ChatRole {
  String toValue() {
    ChatRoleMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ChatRole>(this) as String;
  }
}

class ChatJoinModeMapper extends EnumMapper<ChatJoinMode> {
  ChatJoinModeMapper._();

  static ChatJoinModeMapper? _instance;
  static ChatJoinModeMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatJoinModeMapper._());
    }
    return _instance!;
  }

  static ChatJoinMode fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ChatJoinMode decode(dynamic value) {
    switch (value) {
      case r'open':
        return ChatJoinMode.open;
      case r'link':
        return ChatJoinMode.link;
      case r'request':
        return ChatJoinMode.request;
      case r'admins':
        return ChatJoinMode.admins;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ChatJoinMode self) {
    switch (self) {
      case ChatJoinMode.open:
        return r'open';
      case ChatJoinMode.link:
        return r'link';
      case ChatJoinMode.request:
        return r'request';
      case ChatJoinMode.admins:
        return r'admins';
    }
  }
}

extension ChatJoinModeMapperExtension on ChatJoinMode {
  String toValue() {
    ChatJoinModeMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ChatJoinMode>(this) as String;
  }
}

class ChatCommentsWhoMapper extends EnumMapper<ChatCommentsWho> {
  ChatCommentsWhoMapper._();

  static ChatCommentsWhoMapper? _instance;
  static ChatCommentsWhoMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatCommentsWhoMapper._());
    }
    return _instance!;
  }

  static ChatCommentsWho fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  ChatCommentsWho decode(dynamic value) {
    switch (value) {
      case r'all':
        return ChatCommentsWho.all;
      case r'subscribers':
        return ChatCommentsWho.subscribers;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(ChatCommentsWho self) {
    switch (self) {
      case ChatCommentsWho.all:
        return r'all';
      case ChatCommentsWho.subscribers:
        return r'subscribers';
    }
  }
}

extension ChatCommentsWhoMapperExtension on ChatCommentsWho {
  String toValue() {
    ChatCommentsWhoMapper.ensureInitialized();
    return MapperContainer.globals.toValue<ChatCommentsWho>(this) as String;
  }
}

class ChatTypingMapper extends ClassMapperBase<ChatTyping> {
  ChatTypingMapper._();

  static ChatTypingMapper? _instance;
  static ChatTypingMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatTypingMapper._());
      ChatActivityMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'ChatTyping';

  static String _$userID(ChatTyping v) => v.userID;
  static const Field<ChatTyping, String> _f$userID = Field('userID', _$userID);
  static String _$name(ChatTyping v) => v.name;
  static const Field<ChatTyping, String> _f$name = Field(
    'name',
    _$name,
    opt: true,
    def: '',
  );
  static ChatActivity _$activity(ChatTyping v) => v.activity;
  static const Field<ChatTyping, ChatActivity> _f$activity = Field(
    'activity',
    _$activity,
    opt: true,
    def: ChatActivity.typing,
  );

  @override
  final MappableFields<ChatTyping> fields = const {
    #userID: _f$userID,
    #name: _f$name,
    #activity: _f$activity,
  };

  static ChatTyping _instantiate(DecodingData data) {
    return ChatTyping(
      userID: data.dec(_f$userID),
      name: data.dec(_f$name),
      activity: data.dec(_f$activity),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ChatTyping fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ChatTyping>(map);
  }

  static ChatTyping fromJson(String json) {
    return ensureInitialized().decodeJson<ChatTyping>(json);
  }
}

mixin ChatTypingMappable {
  String toJson() {
    return ChatTypingMapper.ensureInitialized().encodeJson<ChatTyping>(
      this as ChatTyping,
    );
  }

  Map<String, dynamic> toMap() {
    return ChatTypingMapper.ensureInitialized().encodeMap<ChatTyping>(
      this as ChatTyping,
    );
  }

  ChatTypingCopyWith<ChatTyping, ChatTyping, ChatTyping> get copyWith =>
      _ChatTypingCopyWithImpl<ChatTyping, ChatTyping>(
        this as ChatTyping,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ChatTypingMapper.ensureInitialized().stringifyValue(
      this as ChatTyping,
    );
  }

  @override
  bool operator ==(Object other) {
    return ChatTypingMapper.ensureInitialized().equalsValue(
      this as ChatTyping,
      other,
    );
  }

  @override
  int get hashCode {
    return ChatTypingMapper.ensureInitialized().hashValue(this as ChatTyping);
  }
}

extension ChatTypingValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ChatTyping, $Out> {
  ChatTypingCopyWith<$R, ChatTyping, $Out> get $asChatTyping =>
      $base.as((v, t, t2) => _ChatTypingCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ChatTypingCopyWith<$R, $In extends ChatTyping, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? userID, String? name, ChatActivity? activity});
  ChatTypingCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ChatTypingCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ChatTyping, $Out>
    implements ChatTypingCopyWith<$R, ChatTyping, $Out> {
  _ChatTypingCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ChatTyping> $mapper =
      ChatTypingMapper.ensureInitialized();
  @override
  $R call({String? userID, String? name, ChatActivity? activity}) => $apply(
    FieldCopyWithData({
      if (userID != null) #userID: userID,
      if (name != null) #name: name,
      if (activity != null) #activity: activity,
    }),
  );
  @override
  ChatTyping $make(CopyWithData data) => ChatTyping(
    userID: data.get(#userID, or: $value.userID),
    name: data.get(#name, or: $value.name),
    activity: data.get(#activity, or: $value.activity),
  );

  @override
  ChatTypingCopyWith<$R2, ChatTyping, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ChatTypingCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class MessageCallMapper extends ClassMapperBase<MessageCall> {
  MessageCallMapper._();

  static MessageCallMapper? _instance;
  static MessageCallMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = MessageCallMapper._());
      CallOutcomeMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'MessageCall';

  static bool _$video(MessageCall v) => v.video;
  static const Field<MessageCall, bool> _f$video = Field(
    'video',
    _$video,
    opt: true,
    def: false,
  );
  static CallOutcome _$outcome(MessageCall v) => v.outcome;
  static const Field<MessageCall, CallOutcome> _f$outcome = Field(
    'outcome',
    _$outcome,
    opt: true,
    def: CallOutcome.ended,
  );
  static int _$duration(MessageCall v) => v.duration;
  static const Field<MessageCall, int> _f$duration = Field(
    'duration',
    _$duration,
    opt: true,
    def: 0,
  );

  @override
  final MappableFields<MessageCall> fields = const {
    #video: _f$video,
    #outcome: _f$outcome,
    #duration: _f$duration,
  };

  static MessageCall _instantiate(DecodingData data) {
    return MessageCall(
      video: data.dec(_f$video),
      outcome: data.dec(_f$outcome),
      duration: data.dec(_f$duration),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static MessageCall fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<MessageCall>(map);
  }

  static MessageCall fromJson(String json) {
    return ensureInitialized().decodeJson<MessageCall>(json);
  }
}

mixin MessageCallMappable {
  String toJson() {
    return MessageCallMapper.ensureInitialized().encodeJson<MessageCall>(
      this as MessageCall,
    );
  }

  Map<String, dynamic> toMap() {
    return MessageCallMapper.ensureInitialized().encodeMap<MessageCall>(
      this as MessageCall,
    );
  }

  MessageCallCopyWith<MessageCall, MessageCall, MessageCall> get copyWith =>
      _MessageCallCopyWithImpl<MessageCall, MessageCall>(
        this as MessageCall,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return MessageCallMapper.ensureInitialized().stringifyValue(
      this as MessageCall,
    );
  }

  @override
  bool operator ==(Object other) {
    return MessageCallMapper.ensureInitialized().equalsValue(
      this as MessageCall,
      other,
    );
  }

  @override
  int get hashCode {
    return MessageCallMapper.ensureInitialized().hashValue(this as MessageCall);
  }
}

extension MessageCallValueCopy<$R, $Out>
    on ObjectCopyWith<$R, MessageCall, $Out> {
  MessageCallCopyWith<$R, MessageCall, $Out> get $asMessageCall =>
      $base.as((v, t, t2) => _MessageCallCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class MessageCallCopyWith<$R, $In extends MessageCall, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({bool? video, CallOutcome? outcome, int? duration});
  MessageCallCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _MessageCallCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, MessageCall, $Out>
    implements MessageCallCopyWith<$R, MessageCall, $Out> {
  _MessageCallCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<MessageCall> $mapper =
      MessageCallMapper.ensureInitialized();
  @override
  $R call({bool? video, CallOutcome? outcome, int? duration}) => $apply(
    FieldCopyWithData({
      if (video != null) #video: video,
      if (outcome != null) #outcome: outcome,
      if (duration != null) #duration: duration,
    }),
  );
  @override
  MessageCall $make(CopyWithData data) => MessageCall(
    video: data.get(#video, or: $value.video),
    outcome: data.get(#outcome, or: $value.outcome),
    duration: data.get(#duration, or: $value.duration),
  );

  @override
  MessageCallCopyWith<$R2, MessageCall, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _MessageCallCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class ChatAdminRightsMapper extends ClassMapperBase<ChatAdminRights> {
  ChatAdminRightsMapper._();

  static ChatAdminRightsMapper? _instance;
  static ChatAdminRightsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatAdminRightsMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'ChatAdminRights';

  static bool _$changeInfo(ChatAdminRights v) => v.changeInfo;
  static const Field<ChatAdminRights, bool> _f$changeInfo = Field(
    'changeInfo',
    _$changeInfo,
    opt: true,
    def: false,
  );
  static bool _$postMessages(ChatAdminRights v) => v.postMessages;
  static const Field<ChatAdminRights, bool> _f$postMessages = Field(
    'postMessages',
    _$postMessages,
    opt: true,
    def: false,
  );
  static bool _$editMessages(ChatAdminRights v) => v.editMessages;
  static const Field<ChatAdminRights, bool> _f$editMessages = Field(
    'editMessages',
    _$editMessages,
    opt: true,
    def: false,
  );
  static bool _$deleteMessages(ChatAdminRights v) => v.deleteMessages;
  static const Field<ChatAdminRights, bool> _f$deleteMessages = Field(
    'deleteMessages',
    _$deleteMessages,
    opt: true,
    def: false,
  );
  static bool _$banUsers(ChatAdminRights v) => v.banUsers;
  static const Field<ChatAdminRights, bool> _f$banUsers = Field(
    'banUsers',
    _$banUsers,
    opt: true,
    def: false,
  );
  static bool _$inviteUsers(ChatAdminRights v) => v.inviteUsers;
  static const Field<ChatAdminRights, bool> _f$inviteUsers = Field(
    'inviteUsers',
    _$inviteUsers,
    opt: true,
    def: false,
  );
  static bool _$pinMessages(ChatAdminRights v) => v.pinMessages;
  static const Field<ChatAdminRights, bool> _f$pinMessages = Field(
    'pinMessages',
    _$pinMessages,
    opt: true,
    def: false,
  );
  static bool _$manageCalls(ChatAdminRights v) => v.manageCalls;
  static const Field<ChatAdminRights, bool> _f$manageCalls = Field(
    'manageCalls',
    _$manageCalls,
    opt: true,
    def: false,
  );
  static bool _$anonymous(ChatAdminRights v) => v.anonymous;
  static const Field<ChatAdminRights, bool> _f$anonymous = Field(
    'anonymous',
    _$anonymous,
    opt: true,
    def: false,
  );
  static bool _$addAdmins(ChatAdminRights v) => v.addAdmins;
  static const Field<ChatAdminRights, bool> _f$addAdmins = Field(
    'addAdmins',
    _$addAdmins,
    opt: true,
    def: false,
  );

  @override
  final MappableFields<ChatAdminRights> fields = const {
    #changeInfo: _f$changeInfo,
    #postMessages: _f$postMessages,
    #editMessages: _f$editMessages,
    #deleteMessages: _f$deleteMessages,
    #banUsers: _f$banUsers,
    #inviteUsers: _f$inviteUsers,
    #pinMessages: _f$pinMessages,
    #manageCalls: _f$manageCalls,
    #anonymous: _f$anonymous,
    #addAdmins: _f$addAdmins,
  };

  static ChatAdminRights _instantiate(DecodingData data) {
    return ChatAdminRights(
      changeInfo: data.dec(_f$changeInfo),
      postMessages: data.dec(_f$postMessages),
      editMessages: data.dec(_f$editMessages),
      deleteMessages: data.dec(_f$deleteMessages),
      banUsers: data.dec(_f$banUsers),
      inviteUsers: data.dec(_f$inviteUsers),
      pinMessages: data.dec(_f$pinMessages),
      manageCalls: data.dec(_f$manageCalls),
      anonymous: data.dec(_f$anonymous),
      addAdmins: data.dec(_f$addAdmins),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ChatAdminRights fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ChatAdminRights>(map);
  }

  static ChatAdminRights fromJson(String json) {
    return ensureInitialized().decodeJson<ChatAdminRights>(json);
  }
}

mixin ChatAdminRightsMappable {
  String toJson() {
    return ChatAdminRightsMapper.ensureInitialized()
        .encodeJson<ChatAdminRights>(this as ChatAdminRights);
  }

  Map<String, dynamic> toMap() {
    return ChatAdminRightsMapper.ensureInitialized().encodeMap<ChatAdminRights>(
      this as ChatAdminRights,
    );
  }

  ChatAdminRightsCopyWith<ChatAdminRights, ChatAdminRights, ChatAdminRights>
  get copyWith =>
      _ChatAdminRightsCopyWithImpl<ChatAdminRights, ChatAdminRights>(
        this as ChatAdminRights,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ChatAdminRightsMapper.ensureInitialized().stringifyValue(
      this as ChatAdminRights,
    );
  }

  @override
  bool operator ==(Object other) {
    return ChatAdminRightsMapper.ensureInitialized().equalsValue(
      this as ChatAdminRights,
      other,
    );
  }

  @override
  int get hashCode {
    return ChatAdminRightsMapper.ensureInitialized().hashValue(
      this as ChatAdminRights,
    );
  }
}

extension ChatAdminRightsValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ChatAdminRights, $Out> {
  ChatAdminRightsCopyWith<$R, ChatAdminRights, $Out> get $asChatAdminRights =>
      $base.as((v, t, t2) => _ChatAdminRightsCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ChatAdminRightsCopyWith<$R, $In extends ChatAdminRights, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    bool? changeInfo,
    bool? postMessages,
    bool? editMessages,
    bool? deleteMessages,
    bool? banUsers,
    bool? inviteUsers,
    bool? pinMessages,
    bool? manageCalls,
    bool? anonymous,
    bool? addAdmins,
  });
  ChatAdminRightsCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _ChatAdminRightsCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ChatAdminRights, $Out>
    implements ChatAdminRightsCopyWith<$R, ChatAdminRights, $Out> {
  _ChatAdminRightsCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ChatAdminRights> $mapper =
      ChatAdminRightsMapper.ensureInitialized();
  @override
  $R call({
    bool? changeInfo,
    bool? postMessages,
    bool? editMessages,
    bool? deleteMessages,
    bool? banUsers,
    bool? inviteUsers,
    bool? pinMessages,
    bool? manageCalls,
    bool? anonymous,
    bool? addAdmins,
  }) => $apply(
    FieldCopyWithData({
      if (changeInfo != null) #changeInfo: changeInfo,
      if (postMessages != null) #postMessages: postMessages,
      if (editMessages != null) #editMessages: editMessages,
      if (deleteMessages != null) #deleteMessages: deleteMessages,
      if (banUsers != null) #banUsers: banUsers,
      if (inviteUsers != null) #inviteUsers: inviteUsers,
      if (pinMessages != null) #pinMessages: pinMessages,
      if (manageCalls != null) #manageCalls: manageCalls,
      if (anonymous != null) #anonymous: anonymous,
      if (addAdmins != null) #addAdmins: addAdmins,
    }),
  );
  @override
  ChatAdminRights $make(CopyWithData data) => ChatAdminRights(
    changeInfo: data.get(#changeInfo, or: $value.changeInfo),
    postMessages: data.get(#postMessages, or: $value.postMessages),
    editMessages: data.get(#editMessages, or: $value.editMessages),
    deleteMessages: data.get(#deleteMessages, or: $value.deleteMessages),
    banUsers: data.get(#banUsers, or: $value.banUsers),
    inviteUsers: data.get(#inviteUsers, or: $value.inviteUsers),
    pinMessages: data.get(#pinMessages, or: $value.pinMessages),
    manageCalls: data.get(#manageCalls, or: $value.manageCalls),
    anonymous: data.get(#anonymous, or: $value.anonymous),
    addAdmins: data.get(#addAdmins, or: $value.addAdmins),
  );

  @override
  ChatAdminRightsCopyWith<$R2, ChatAdminRights, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ChatAdminRightsCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class ChatMemberMapper extends ClassMapperBase<ChatMember> {
  ChatMemberMapper._();

  static ChatMemberMapper? _instance;
  static ChatMemberMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatMemberMapper._());
      ChatRoleMapper.ensureInitialized();
      ChatAdminRightsMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'ChatMember';

  static String _$id(ChatMember v) => v.id;
  static const Field<ChatMember, String> _f$id = Field('id', _$id);
  static String _$name(ChatMember v) => v.name;
  static const Field<ChatMember, String> _f$name = Field('name', _$name);
  static String _$username(ChatMember v) => v.username;
  static const Field<ChatMember, String> _f$username = Field(
    'username',
    _$username,
    opt: true,
    def: '',
  );
  static ChatRole _$role(ChatMember v) => v.role;
  static const Field<ChatMember, ChatRole> _f$role = Field(
    'role',
    _$role,
    opt: true,
    def: ChatRole.writer,
  );
  static bool _$online(ChatMember v) => v.online;
  static const Field<ChatMember, bool> _f$online = Field(
    'online',
    _$online,
    opt: true,
    def: false,
  );
  static DateTime? _$lastSeen(ChatMember v) => v.lastSeen;
  static const Field<ChatMember, DateTime> _f$lastSeen = Field(
    'lastSeen',
    _$lastSeen,
    opt: true,
  );
  static bool _$isSelf(ChatMember v) => v.isSelf;
  static const Field<ChatMember, bool> _f$isSelf = Field(
    'isSelf',
    _$isSelf,
    opt: true,
    def: false,
  );
  static ChatAdminRights _$rights(ChatMember v) => v.rights;
  static const Field<ChatMember, ChatAdminRights> _f$rights = Field(
    'rights',
    _$rights,
    opt: true,
    def: const ChatAdminRights(),
  );
  static String _$rank(ChatMember v) => v.rank;
  static const Field<ChatMember, String> _f$rank = Field(
    'rank',
    _$rank,
    opt: true,
    def: '',
  );
  static bool _$fromCommunity(ChatMember v) => v.fromCommunity;
  static const Field<ChatMember, bool> _f$fromCommunity = Field(
    'fromCommunity',
    _$fromCommunity,
    opt: true,
    def: false,
  );
  static String _$phone(ChatMember v) => v.phone;
  static const Field<ChatMember, String> _f$phone = Field(
    'phone',
    _$phone,
    opt: true,
    def: '',
  );

  @override
  final MappableFields<ChatMember> fields = const {
    #id: _f$id,
    #name: _f$name,
    #username: _f$username,
    #role: _f$role,
    #online: _f$online,
    #lastSeen: _f$lastSeen,
    #isSelf: _f$isSelf,
    #rights: _f$rights,
    #rank: _f$rank,
    #fromCommunity: _f$fromCommunity,
    #phone: _f$phone,
  };

  static ChatMember _instantiate(DecodingData data) {
    return ChatMember(
      id: data.dec(_f$id),
      name: data.dec(_f$name),
      username: data.dec(_f$username),
      role: data.dec(_f$role),
      online: data.dec(_f$online),
      lastSeen: data.dec(_f$lastSeen),
      isSelf: data.dec(_f$isSelf),
      rights: data.dec(_f$rights),
      rank: data.dec(_f$rank),
      fromCommunity: data.dec(_f$fromCommunity),
      phone: data.dec(_f$phone),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ChatMember fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ChatMember>(map);
  }

  static ChatMember fromJson(String json) {
    return ensureInitialized().decodeJson<ChatMember>(json);
  }
}

mixin ChatMemberMappable {
  String toJson() {
    return ChatMemberMapper.ensureInitialized().encodeJson<ChatMember>(
      this as ChatMember,
    );
  }

  Map<String, dynamic> toMap() {
    return ChatMemberMapper.ensureInitialized().encodeMap<ChatMember>(
      this as ChatMember,
    );
  }

  ChatMemberCopyWith<ChatMember, ChatMember, ChatMember> get copyWith =>
      _ChatMemberCopyWithImpl<ChatMember, ChatMember>(
        this as ChatMember,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ChatMemberMapper.ensureInitialized().stringifyValue(
      this as ChatMember,
    );
  }

  @override
  bool operator ==(Object other) {
    return ChatMemberMapper.ensureInitialized().equalsValue(
      this as ChatMember,
      other,
    );
  }

  @override
  int get hashCode {
    return ChatMemberMapper.ensureInitialized().hashValue(this as ChatMember);
  }
}

extension ChatMemberValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ChatMember, $Out> {
  ChatMemberCopyWith<$R, ChatMember, $Out> get $asChatMember =>
      $base.as((v, t, t2) => _ChatMemberCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ChatMemberCopyWith<$R, $In extends ChatMember, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ChatAdminRightsCopyWith<$R, ChatAdminRights, ChatAdminRights> get rights;
  $R call({
    String? id,
    String? name,
    String? username,
    ChatRole? role,
    bool? online,
    DateTime? lastSeen,
    bool? isSelf,
    ChatAdminRights? rights,
    String? rank,
    bool? fromCommunity,
    String? phone,
  });
  ChatMemberCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ChatMemberCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ChatMember, $Out>
    implements ChatMemberCopyWith<$R, ChatMember, $Out> {
  _ChatMemberCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ChatMember> $mapper =
      ChatMemberMapper.ensureInitialized();
  @override
  ChatAdminRightsCopyWith<$R, ChatAdminRights, ChatAdminRights> get rights =>
      $value.rights.copyWith.$chain((v) => call(rights: v));
  @override
  $R call({
    String? id,
    String? name,
    String? username,
    ChatRole? role,
    bool? online,
    Object? lastSeen = $none,
    bool? isSelf,
    ChatAdminRights? rights,
    String? rank,
    bool? fromCommunity,
    String? phone,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (name != null) #name: name,
      if (username != null) #username: username,
      if (role != null) #role: role,
      if (online != null) #online: online,
      if (lastSeen != $none) #lastSeen: lastSeen,
      if (isSelf != null) #isSelf: isSelf,
      if (rights != null) #rights: rights,
      if (rank != null) #rank: rank,
      if (fromCommunity != null) #fromCommunity: fromCommunity,
      if (phone != null) #phone: phone,
    }),
  );
  @override
  ChatMember $make(CopyWithData data) => ChatMember(
    id: data.get(#id, or: $value.id),
    name: data.get(#name, or: $value.name),
    username: data.get(#username, or: $value.username),
    role: data.get(#role, or: $value.role),
    online: data.get(#online, or: $value.online),
    lastSeen: data.get(#lastSeen, or: $value.lastSeen),
    isSelf: data.get(#isSelf, or: $value.isSelf),
    rights: data.get(#rights, or: $value.rights),
    rank: data.get(#rank, or: $value.rank),
    fromCommunity: data.get(#fromCommunity, or: $value.fromCommunity),
    phone: data.get(#phone, or: $value.phone),
  );

  @override
  ChatMemberCopyWith<$R2, ChatMember, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ChatMemberCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class ChatLastMessageMapper extends ClassMapperBase<ChatLastMessage> {
  ChatLastMessageMapper._();

  static ChatLastMessageMapper? _instance;
  static ChatLastMessageMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatLastMessageMapper._());
      MessageKindMapper.ensureInitialized();
      MessageStatusMapper.ensureInitialized();
      MessageCallMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'ChatLastMessage';

  static MessageKind _$kind(ChatLastMessage v) => v.kind;
  static const Field<ChatLastMessage, MessageKind> _f$kind = Field(
    'kind',
    _$kind,
    opt: true,
    def: MessageKind.text,
  );
  static String _$text(ChatLastMessage v) => v.text;
  static const Field<ChatLastMessage, String> _f$text = Field(
    'text',
    _$text,
    opt: true,
    def: '',
  );
  static String _$senderName(ChatLastMessage v) => v.senderName;
  static const Field<ChatLastMessage, String> _f$senderName = Field(
    'senderName',
    _$senderName,
    opt: true,
    def: '',
  );
  static bool _$outgoing(ChatLastMessage v) => v.outgoing;
  static const Field<ChatLastMessage, bool> _f$outgoing = Field(
    'outgoing',
    _$outgoing,
    opt: true,
    def: false,
  );
  static MessageStatus _$status(ChatLastMessage v) => v.status;
  static const Field<ChatLastMessage, MessageStatus> _f$status = Field(
    'status',
    _$status,
    opt: true,
    def: MessageStatus.sent,
  );
  static DateTime _$date(ChatLastMessage v) => v.date;
  static const Field<ChatLastMessage, DateTime> _f$date = Field('date', _$date);
  static String _$chatTitle(ChatLastMessage v) => v.chatTitle;
  static const Field<ChatLastMessage, String> _f$chatTitle = Field(
    'chatTitle',
    _$chatTitle,
    opt: true,
    def: '',
  );
  static MessageCall? _$phoneCall(ChatLastMessage v) => v.phoneCall;
  static const Field<ChatLastMessage, MessageCall> _f$phoneCall = Field(
    'phoneCall',
    _$phoneCall,
    opt: true,
  );
  static bool _$pin(ChatLastMessage v) => v.pin;
  static const Field<ChatLastMessage, bool> _f$pin = Field(
    'pin',
    _$pin,
    opt: true,
    def: false,
  );
  static String _$pinText(ChatLastMessage v) => v.pinText;
  static const Field<ChatLastMessage, String> _f$pinText = Field(
    'pinText',
    _$pinText,
    opt: true,
    def: '',
  );
  static int? _$ttlChange(ChatLastMessage v) => v.ttlChange;
  static const Field<ChatLastMessage, int> _f$ttlChange = Field(
    'ttlChange',
    _$ttlChange,
    opt: true,
  );
  static bool? _$noForwardsChange(ChatLastMessage v) => v.noForwardsChange;
  static const Field<ChatLastMessage, bool> _f$noForwardsChange = Field(
    'noForwardsChange',
    _$noForwardsChange,
    opt: true,
  );
  static bool _$noForwardsPrev(ChatLastMessage v) => v.noForwardsPrev;
  static const Field<ChatLastMessage, bool> _f$noForwardsPrev = Field(
    'noForwardsPrev',
    _$noForwardsPrev,
    opt: true,
    def: false,
  );
  static bool _$noForwardsRequest(ChatLastMessage v) => v.noForwardsRequest;
  static const Field<ChatLastMessage, bool> _f$noForwardsRequest = Field(
    'noForwardsRequest',
    _$noForwardsRequest,
    opt: true,
    def: false,
  );

  @override
  final MappableFields<ChatLastMessage> fields = const {
    #kind: _f$kind,
    #text: _f$text,
    #senderName: _f$senderName,
    #outgoing: _f$outgoing,
    #status: _f$status,
    #date: _f$date,
    #chatTitle: _f$chatTitle,
    #phoneCall: _f$phoneCall,
    #pin: _f$pin,
    #pinText: _f$pinText,
    #ttlChange: _f$ttlChange,
    #noForwardsChange: _f$noForwardsChange,
    #noForwardsPrev: _f$noForwardsPrev,
    #noForwardsRequest: _f$noForwardsRequest,
  };

  static ChatLastMessage _instantiate(DecodingData data) {
    return ChatLastMessage(
      kind: data.dec(_f$kind),
      text: data.dec(_f$text),
      senderName: data.dec(_f$senderName),
      outgoing: data.dec(_f$outgoing),
      status: data.dec(_f$status),
      date: data.dec(_f$date),
      chatTitle: data.dec(_f$chatTitle),
      phoneCall: data.dec(_f$phoneCall),
      pin: data.dec(_f$pin),
      pinText: data.dec(_f$pinText),
      ttlChange: data.dec(_f$ttlChange),
      noForwardsChange: data.dec(_f$noForwardsChange),
      noForwardsPrev: data.dec(_f$noForwardsPrev),
      noForwardsRequest: data.dec(_f$noForwardsRequest),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ChatLastMessage fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ChatLastMessage>(map);
  }

  static ChatLastMessage fromJson(String json) {
    return ensureInitialized().decodeJson<ChatLastMessage>(json);
  }
}

mixin ChatLastMessageMappable {
  String toJson() {
    return ChatLastMessageMapper.ensureInitialized()
        .encodeJson<ChatLastMessage>(this as ChatLastMessage);
  }

  Map<String, dynamic> toMap() {
    return ChatLastMessageMapper.ensureInitialized().encodeMap<ChatLastMessage>(
      this as ChatLastMessage,
    );
  }

  ChatLastMessageCopyWith<ChatLastMessage, ChatLastMessage, ChatLastMessage>
  get copyWith =>
      _ChatLastMessageCopyWithImpl<ChatLastMessage, ChatLastMessage>(
        this as ChatLastMessage,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ChatLastMessageMapper.ensureInitialized().stringifyValue(
      this as ChatLastMessage,
    );
  }

  @override
  bool operator ==(Object other) {
    return ChatLastMessageMapper.ensureInitialized().equalsValue(
      this as ChatLastMessage,
      other,
    );
  }

  @override
  int get hashCode {
    return ChatLastMessageMapper.ensureInitialized().hashValue(
      this as ChatLastMessage,
    );
  }
}

extension ChatLastMessageValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ChatLastMessage, $Out> {
  ChatLastMessageCopyWith<$R, ChatLastMessage, $Out> get $asChatLastMessage =>
      $base.as((v, t, t2) => _ChatLastMessageCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ChatLastMessageCopyWith<$R, $In extends ChatLastMessage, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  MessageCallCopyWith<$R, MessageCall, MessageCall>? get phoneCall;
  $R call({
    MessageKind? kind,
    String? text,
    String? senderName,
    bool? outgoing,
    MessageStatus? status,
    DateTime? date,
    String? chatTitle,
    MessageCall? phoneCall,
    bool? pin,
    String? pinText,
    int? ttlChange,
    bool? noForwardsChange,
    bool? noForwardsPrev,
    bool? noForwardsRequest,
  });
  ChatLastMessageCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _ChatLastMessageCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ChatLastMessage, $Out>
    implements ChatLastMessageCopyWith<$R, ChatLastMessage, $Out> {
  _ChatLastMessageCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ChatLastMessage> $mapper =
      ChatLastMessageMapper.ensureInitialized();
  @override
  MessageCallCopyWith<$R, MessageCall, MessageCall>? get phoneCall =>
      $value.phoneCall?.copyWith.$chain((v) => call(phoneCall: v));
  @override
  $R call({
    MessageKind? kind,
    String? text,
    String? senderName,
    bool? outgoing,
    MessageStatus? status,
    DateTime? date,
    String? chatTitle,
    Object? phoneCall = $none,
    bool? pin,
    String? pinText,
    Object? ttlChange = $none,
    Object? noForwardsChange = $none,
    bool? noForwardsPrev,
    bool? noForwardsRequest,
  }) => $apply(
    FieldCopyWithData({
      if (kind != null) #kind: kind,
      if (text != null) #text: text,
      if (senderName != null) #senderName: senderName,
      if (outgoing != null) #outgoing: outgoing,
      if (status != null) #status: status,
      if (date != null) #date: date,
      if (chatTitle != null) #chatTitle: chatTitle,
      if (phoneCall != $none) #phoneCall: phoneCall,
      if (pin != null) #pin: pin,
      if (pinText != null) #pinText: pinText,
      if (ttlChange != $none) #ttlChange: ttlChange,
      if (noForwardsChange != $none) #noForwardsChange: noForwardsChange,
      if (noForwardsPrev != null) #noForwardsPrev: noForwardsPrev,
      if (noForwardsRequest != null) #noForwardsRequest: noForwardsRequest,
    }),
  );
  @override
  ChatLastMessage $make(CopyWithData data) => ChatLastMessage(
    kind: data.get(#kind, or: $value.kind),
    text: data.get(#text, or: $value.text),
    senderName: data.get(#senderName, or: $value.senderName),
    outgoing: data.get(#outgoing, or: $value.outgoing),
    status: data.get(#status, or: $value.status),
    date: data.get(#date, or: $value.date),
    chatTitle: data.get(#chatTitle, or: $value.chatTitle),
    phoneCall: data.get(#phoneCall, or: $value.phoneCall),
    pin: data.get(#pin, or: $value.pin),
    pinText: data.get(#pinText, or: $value.pinText),
    ttlChange: data.get(#ttlChange, or: $value.ttlChange),
    noForwardsChange: data.get(#noForwardsChange, or: $value.noForwardsChange),
    noForwardsPrev: data.get(#noForwardsPrev, or: $value.noForwardsPrev),
    noForwardsRequest: data.get(
      #noForwardsRequest,
      or: $value.noForwardsRequest,
    ),
  );

  @override
  ChatLastMessageCopyWith<$R2, ChatLastMessage, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ChatLastMessageCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

class ChatMapper extends ClassMapperBase<Chat> {
  ChatMapper._();

  static ChatMapper? _instance;
  static ChatMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatMapper._());
      ChatTypeMapper.ensureInitialized();
      ChatLastMessageMapper.ensureInitialized();
      ChatTypingMapper.ensureInitialized();
      ChatReactionsModeMapper.ensureInitialized();
      ChatJoinModeMapper.ensureInitialized();
      ChatRoleMapper.ensureInitialized();
      ChatCommentsWhoMapper.ensureInitialized();
      ChatInheritedSettingMapper.ensureInitialized();
      ChatAdminRightsMapper.ensureInitialized();
      SecretChatStatusMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'Chat';

  static String _$id(Chat v) => v.id;
  static const Field<Chat, String> _f$id = Field('id', _$id);
  static ChatType _$type(Chat v) => v.type;
  static const Field<Chat, ChatType> _f$type = Field('type', _$type);
  static String _$title(Chat v) => v.title;
  static const Field<Chat, String> _f$title = Field('title', _$title);
  static bool _$isContact(Chat v) => v.isContact;
  static const Field<Chat, bool> _f$isContact = Field(
    'isContact',
    _$isContact,
    opt: true,
    def: false,
  );
  static bool _$isSelf(Chat v) => v.isSelf;
  static const Field<Chat, bool> _f$isSelf = Field(
    'isSelf',
    _$isSelf,
    opt: true,
    def: false,
  );
  static String _$peerUserID(Chat v) => v.peerUserID;
  static const Field<Chat, String> _f$peerUserID = Field(
    'peerUserID',
    _$peerUserID,
    opt: true,
    def: '',
  );
  static ChatLastMessage? _$lastMessage(Chat v) => v.lastMessage;
  static const Field<Chat, ChatLastMessage> _f$lastMessage = Field(
    'lastMessage',
    _$lastMessage,
    opt: true,
  );
  static int _$unreadCount(Chat v) => v.unreadCount;
  static const Field<Chat, int> _f$unreadCount = Field(
    'unreadCount',
    _$unreadCount,
    opt: true,
    def: 0,
  );
  static int _$unreadMentions(Chat v) => v.unreadMentions;
  static const Field<Chat, int> _f$unreadMentions = Field(
    'unreadMentions',
    _$unreadMentions,
    opt: true,
    def: 0,
  );
  static int _$unreadReactions(Chat v) => v.unreadReactions;
  static const Field<Chat, int> _f$unreadReactions = Field(
    'unreadReactions',
    _$unreadReactions,
    opt: true,
    def: 0,
  );
  static bool _$markedUnread(Chat v) => v.markedUnread;
  static const Field<Chat, bool> _f$markedUnread = Field(
    'markedUnread',
    _$markedUnread,
    opt: true,
    def: false,
  );
  static bool _$muted(Chat v) => v.muted;
  static const Field<Chat, bool> _f$muted = Field(
    'muted',
    _$muted,
    opt: true,
    def: false,
  );
  static DateTime? _$mutedUntil(Chat v) => v.mutedUntil;
  static const Field<Chat, DateTime> _f$mutedUntil = Field(
    'mutedUntil',
    _$mutedUntil,
    opt: true,
  );
  static int _$ttlPeriod(Chat v) => v.ttlPeriod;
  static const Field<Chat, int> _f$ttlPeriod = Field(
    'ttlPeriod',
    _$ttlPeriod,
    opt: true,
    def: 0,
  );
  static bool _$noForwards(Chat v) => v.noForwards;
  static const Field<Chat, bool> _f$noForwards = Field(
    'noForwards',
    _$noForwards,
    opt: true,
    def: false,
  );
  static bool _$noForwardsMine(Chat v) => v.noForwardsMine;
  static const Field<Chat, bool> _f$noForwardsMine = Field(
    'noForwardsMine',
    _$noForwardsMine,
    opt: true,
    def: false,
  );
  static bool _$pinned(Chat v) => v.pinned;
  static const Field<Chat, bool> _f$pinned = Field(
    'pinned',
    _$pinned,
    opt: true,
    def: false,
  );
  static bool _$archived(Chat v) => v.archived;
  static const Field<Chat, bool> _f$archived = Field(
    'archived',
    _$archived,
    opt: true,
    def: false,
  );
  static String _$draft(Chat v) => v.draft;
  static const Field<Chat, String> _f$draft = Field(
    'draft',
    _$draft,
    opt: true,
    def: '',
  );
  static List<ChatTyping> _$typing(Chat v) => v.typing;
  static const Field<Chat, List<ChatTyping>> _f$typing = Field(
    'typing',
    _$typing,
    opt: true,
    def: const [],
  );
  static ChatReactionsMode _$reactionsMode(Chat v) => v.reactionsMode;
  static const Field<Chat, ChatReactionsMode> _f$reactionsMode = Field(
    'reactionsMode',
    _$reactionsMode,
    opt: true,
    def: ChatReactionsMode.all,
  );
  static List<String> _$reactions(Chat v) => v.reactions;
  static const Field<Chat, List<String>> _f$reactions = Field(
    'reactions',
    _$reactions,
    opt: true,
    def: const [],
  );
  static int _$maxReactions(Chat v) => v.maxReactions;
  static const Field<Chat, int> _f$maxReactions = Field(
    'maxReactions',
    _$maxReactions,
    opt: true,
    def: 11,
  );
  static int _$slowMode(Chat v) => v.slowMode;
  static const Field<Chat, int> _f$slowMode = Field(
    'slowMode',
    _$slowMode,
    opt: true,
    def: 0,
  );
  static DateTime? _$slowModeUntil(Chat v) => v.slowModeUntil;
  static const Field<Chat, DateTime> _f$slowModeUntil = Field(
    'slowModeUntil',
    _$slowModeUntil,
    opt: true,
  );
  static String _$about(Chat v) => v.about;
  static const Field<Chat, String> _f$about = Field(
    'about',
    _$about,
    opt: true,
    def: '',
  );
  static String _$username(Chat v) => v.username;
  static const Field<Chat, String> _f$username = Field(
    'username',
    _$username,
    opt: true,
    def: '',
  );
  static String _$inviteLink(Chat v) => v.inviteLink;
  static const Field<Chat, String> _f$inviteLink = Field(
    'inviteLink',
    _$inviteLink,
    opt: true,
    def: '',
  );
  static String _$avatarPath(Chat v) => v.avatarPath;
  static const Field<Chat, String> _f$avatarPath = Field(
    'avatarPath',
    _$avatarPath,
    opt: true,
    def: '',
  );
  static String _$avatarThumbhash(Chat v) => v.avatarThumbhash;
  static const Field<Chat, String> _f$avatarThumbhash = Field(
    'avatarThumbhash',
    _$avatarThumbhash,
    opt: true,
    def: '',
  );
  static bool _$accountBlocked(Chat v) => v.accountBlocked;
  static const Field<Chat, bool> _f$accountBlocked = Field(
    'accountBlocked',
    _$accountBlocked,
    opt: true,
    def: false,
  );
  static bool _$moderationBlocked(Chat v) => v.moderationBlocked;
  static const Field<Chat, bool> _f$moderationBlocked = Field(
    'moderationBlocked',
    _$moderationBlocked,
    opt: true,
    def: false,
  );
  static bool _$verified(Chat v) => v.verified;
  static const Field<Chat, bool> _f$verified = Field(
    'verified',
    _$verified,
    opt: true,
    def: false,
  );
  static String _$coverPath(Chat v) => v.coverPath;
  static const Field<Chat, String> _f$coverPath = Field(
    'coverPath',
    _$coverPath,
    opt: true,
    def: '',
  );
  static String _$phone(Chat v) => v.phone;
  static const Field<Chat, String> _f$phone = Field(
    'phone',
    _$phone,
    opt: true,
    def: '',
  );
  static String _$address(Chat v) => v.address;
  static const Field<Chat, String> _f$address = Field(
    'address',
    _$address,
    opt: true,
    def: '',
  );
  static double? _$latitude(Chat v) => v.latitude;
  static const Field<Chat, double> _f$latitude = Field(
    'latitude',
    _$latitude,
    opt: true,
  );
  static double? _$longitude(Chat v) => v.longitude;
  static const Field<Chat, double> _f$longitude = Field(
    'longitude',
    _$longitude,
    opt: true,
  );
  static ChatJoinMode _$joinMode(Chat v) => v.joinMode;
  static const Field<Chat, ChatJoinMode> _f$joinMode = Field(
    'joinMode',
    _$joinMode,
    opt: true,
    def: ChatJoinMode.link,
  );
  static ChatRole _$defaultRole(Chat v) => v.defaultRole;
  static const Field<Chat, ChatRole> _f$defaultRole = Field(
    'defaultRole',
    _$defaultRole,
    opt: true,
    def: ChatRole.reader,
  );
  static int _$pendingRequests(Chat v) => v.pendingRequests;
  static const Field<Chat, int> _f$pendingRequests = Field(
    'pendingRequests',
    _$pendingRequests,
    opt: true,
    def: 0,
  );
  static bool _$commentsEnabled(Chat v) => v.commentsEnabled;
  static const Field<Chat, bool> _f$commentsEnabled = Field(
    'commentsEnabled',
    _$commentsEnabled,
    opt: true,
    def: false,
  );
  static int _$commentsTimeLimit(Chat v) => v.commentsTimeLimit;
  static const Field<Chat, int> _f$commentsTimeLimit = Field(
    'commentsTimeLimit',
    _$commentsTimeLimit,
    opt: true,
    def: 0,
  );
  static DateTime? _$commentsCloseDate(Chat v) => v.commentsCloseDate;
  static const Field<Chat, DateTime> _f$commentsCloseDate = Field(
    'commentsCloseDate',
    _$commentsCloseDate,
    opt: true,
  );
  static ChatCommentsWho _$commentsWho(Chat v) => v.commentsWho;
  static const Field<Chat, ChatCommentsWho> _f$commentsWho = Field(
    'commentsWho',
    _$commentsWho,
    opt: true,
    def: ChatCommentsWho.all,
  );
  static int _$commentsMinSubscription(Chat v) => v.commentsMinSubscription;
  static const Field<Chat, int> _f$commentsMinSubscription = Field(
    'commentsMinSubscription',
    _$commentsMinSubscription,
    opt: true,
    def: 0,
  );
  static DateTime? _$joinedAt(Chat v) => v.joinedAt;
  static const Field<Chat, DateTime> _f$joinedAt = Field(
    'joinedAt',
    _$joinedAt,
    opt: true,
  );
  static int _$newcomerMediaDelay(Chat v) => v.newcomerMediaDelay;
  static const Field<Chat, int> _f$newcomerMediaDelay = Field(
    'newcomerMediaDelay',
    _$newcomerMediaDelay,
    opt: true,
    def: 0,
  );
  static bool _$signMessages(Chat v) => v.signMessages;
  static const Field<Chat, bool> _f$signMessages = Field(
    'signMessages',
    _$signMessages,
    opt: true,
    def: false,
  );
  static bool _$membersHidden(Chat v) => v.membersHidden;
  static const Field<Chat, bool> _f$membersHidden = Field(
    'membersHidden',
    _$membersHidden,
    opt: true,
    def: false,
  );
  static bool _$historyHidden(Chat v) => v.historyHidden;
  static const Field<Chat, bool> _f$historyHidden = Field(
    'historyHidden',
    _$historyHidden,
    opt: true,
    def: false,
  );
  static bool _$isMember(Chat v) => v.isMember;
  static const Field<Chat, bool> _f$isMember = Field(
    'isMember',
    _$isMember,
    opt: true,
    def: true,
  );
  static bool _$joinRequested(Chat v) => v.joinRequested;
  static const Field<Chat, bool> _f$joinRequested = Field(
    'joinRequested',
    _$joinRequested,
    opt: true,
    def: false,
  );
  static bool _$browsing(Chat v) => v.browsing;
  static const Field<Chat, bool> _f$browsing = Field(
    'browsing',
    _$browsing,
    opt: true,
    def: false,
  );
  static String _$threadOf(Chat v) => v.threadOf;
  static const Field<Chat, String> _f$threadOf = Field(
    'threadOf',
    _$threadOf,
    opt: true,
    def: '',
  );
  static String _$threadPostID(Chat v) => v.threadPostID;
  static const Field<Chat, String> _f$threadPostID = Field(
    'threadPostID',
    _$threadPostID,
    opt: true,
    def: '',
  );
  static String _$communityID(Chat v) => v.communityID;
  static const Field<Chat, String> _f$communityID = Field(
    'communityID',
    _$communityID,
    opt: true,
    def: '',
  );
  static bool _$announcements(Chat v) => v.announcements;
  static const Field<Chat, bool> _f$announcements = Field(
    'announcements',
    _$announcements,
    opt: true,
    def: false,
  );
  static List<ChatInheritedSetting> _$overrides(Chat v) => v.overrides;
  static const Field<Chat, List<ChatInheritedSetting>> _f$overrides = Field(
    'overrides',
    _$overrides,
    opt: true,
    def: const [],
  );
  static int _$membersCount(Chat v) => v.membersCount;
  static const Field<Chat, int> _f$membersCount = Field(
    'membersCount',
    _$membersCount,
    opt: true,
    def: 0,
  );
  static ChatRole _$myRole(Chat v) => v.myRole;
  static const Field<Chat, ChatRole> _f$myRole = Field(
    'myRole',
    _$myRole,
    opt: true,
    def: ChatRole.writer,
  );
  static ChatAdminRights? _$myRights(Chat v) => v.myRights;
  static const Field<Chat, ChatAdminRights> _f$myRights = Field(
    'myRights',
    _$myRights,
    opt: true,
  );
  static String _$myRank(Chat v) => v.myRank;
  static const Field<Chat, String> _f$myRank = Field(
    'myRank',
    _$myRank,
    opt: true,
    def: '',
  );
  static SecretChatStatus? _$secretStatus(Chat v) => v.secretStatus;
  static const Field<Chat, SecretChatStatus> _f$secretStatus = Field(
    'secretStatus',
    _$secretStatus,
    opt: true,
  );
  static bool _$online(Chat v) => v.online;
  static const Field<Chat, bool> _f$online = Field(
    'online',
    _$online,
    opt: true,
    def: false,
  );
  static DateTime? _$lastSeen(Chat v) => v.lastSeen;
  static const Field<Chat, DateTime> _f$lastSeen = Field(
    'lastSeen',
    _$lastSeen,
    opt: true,
  );
  static DateTime? _$createdAt(Chat v) => v.createdAt;
  static const Field<Chat, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    opt: true,
  );

  @override
  final MappableFields<Chat> fields = const {
    #id: _f$id,
    #type: _f$type,
    #title: _f$title,
    #isContact: _f$isContact,
    #isSelf: _f$isSelf,
    #peerUserID: _f$peerUserID,
    #lastMessage: _f$lastMessage,
    #unreadCount: _f$unreadCount,
    #unreadMentions: _f$unreadMentions,
    #unreadReactions: _f$unreadReactions,
    #markedUnread: _f$markedUnread,
    #muted: _f$muted,
    #mutedUntil: _f$mutedUntil,
    #ttlPeriod: _f$ttlPeriod,
    #noForwards: _f$noForwards,
    #noForwardsMine: _f$noForwardsMine,
    #pinned: _f$pinned,
    #archived: _f$archived,
    #draft: _f$draft,
    #typing: _f$typing,
    #reactionsMode: _f$reactionsMode,
    #reactions: _f$reactions,
    #maxReactions: _f$maxReactions,
    #slowMode: _f$slowMode,
    #slowModeUntil: _f$slowModeUntil,
    #about: _f$about,
    #username: _f$username,
    #inviteLink: _f$inviteLink,
    #avatarPath: _f$avatarPath,
    #avatarThumbhash: _f$avatarThumbhash,
    #accountBlocked: _f$accountBlocked,
    #moderationBlocked: _f$moderationBlocked,
    #verified: _f$verified,
    #coverPath: _f$coverPath,
    #phone: _f$phone,
    #address: _f$address,
    #latitude: _f$latitude,
    #longitude: _f$longitude,
    #joinMode: _f$joinMode,
    #defaultRole: _f$defaultRole,
    #pendingRequests: _f$pendingRequests,
    #commentsEnabled: _f$commentsEnabled,
    #commentsTimeLimit: _f$commentsTimeLimit,
    #commentsCloseDate: _f$commentsCloseDate,
    #commentsWho: _f$commentsWho,
    #commentsMinSubscription: _f$commentsMinSubscription,
    #joinedAt: _f$joinedAt,
    #newcomerMediaDelay: _f$newcomerMediaDelay,
    #signMessages: _f$signMessages,
    #membersHidden: _f$membersHidden,
    #historyHidden: _f$historyHidden,
    #isMember: _f$isMember,
    #joinRequested: _f$joinRequested,
    #browsing: _f$browsing,
    #threadOf: _f$threadOf,
    #threadPostID: _f$threadPostID,
    #communityID: _f$communityID,
    #announcements: _f$announcements,
    #overrides: _f$overrides,
    #membersCount: _f$membersCount,
    #myRole: _f$myRole,
    #myRights: _f$myRights,
    #myRank: _f$myRank,
    #secretStatus: _f$secretStatus,
    #online: _f$online,
    #lastSeen: _f$lastSeen,
    #createdAt: _f$createdAt,
  };

  static Chat _instantiate(DecodingData data) {
    return Chat(
      id: data.dec(_f$id),
      type: data.dec(_f$type),
      title: data.dec(_f$title),
      isContact: data.dec(_f$isContact),
      isSelf: data.dec(_f$isSelf),
      peerUserID: data.dec(_f$peerUserID),
      lastMessage: data.dec(_f$lastMessage),
      unreadCount: data.dec(_f$unreadCount),
      unreadMentions: data.dec(_f$unreadMentions),
      unreadReactions: data.dec(_f$unreadReactions),
      markedUnread: data.dec(_f$markedUnread),
      muted: data.dec(_f$muted),
      mutedUntil: data.dec(_f$mutedUntil),
      ttlPeriod: data.dec(_f$ttlPeriod),
      noForwards: data.dec(_f$noForwards),
      noForwardsMine: data.dec(_f$noForwardsMine),
      pinned: data.dec(_f$pinned),
      archived: data.dec(_f$archived),
      draft: data.dec(_f$draft),
      typing: data.dec(_f$typing),
      reactionsMode: data.dec(_f$reactionsMode),
      reactions: data.dec(_f$reactions),
      maxReactions: data.dec(_f$maxReactions),
      slowMode: data.dec(_f$slowMode),
      slowModeUntil: data.dec(_f$slowModeUntil),
      about: data.dec(_f$about),
      username: data.dec(_f$username),
      inviteLink: data.dec(_f$inviteLink),
      avatarPath: data.dec(_f$avatarPath),
      avatarThumbhash: data.dec(_f$avatarThumbhash),
      accountBlocked: data.dec(_f$accountBlocked),
      moderationBlocked: data.dec(_f$moderationBlocked),
      verified: data.dec(_f$verified),
      coverPath: data.dec(_f$coverPath),
      phone: data.dec(_f$phone),
      address: data.dec(_f$address),
      latitude: data.dec(_f$latitude),
      longitude: data.dec(_f$longitude),
      joinMode: data.dec(_f$joinMode),
      defaultRole: data.dec(_f$defaultRole),
      pendingRequests: data.dec(_f$pendingRequests),
      commentsEnabled: data.dec(_f$commentsEnabled),
      commentsTimeLimit: data.dec(_f$commentsTimeLimit),
      commentsCloseDate: data.dec(_f$commentsCloseDate),
      commentsWho: data.dec(_f$commentsWho),
      commentsMinSubscription: data.dec(_f$commentsMinSubscription),
      joinedAt: data.dec(_f$joinedAt),
      newcomerMediaDelay: data.dec(_f$newcomerMediaDelay),
      signMessages: data.dec(_f$signMessages),
      membersHidden: data.dec(_f$membersHidden),
      historyHidden: data.dec(_f$historyHidden),
      isMember: data.dec(_f$isMember),
      joinRequested: data.dec(_f$joinRequested),
      browsing: data.dec(_f$browsing),
      threadOf: data.dec(_f$threadOf),
      threadPostID: data.dec(_f$threadPostID),
      communityID: data.dec(_f$communityID),
      announcements: data.dec(_f$announcements),
      overrides: data.dec(_f$overrides),
      membersCount: data.dec(_f$membersCount),
      myRole: data.dec(_f$myRole),
      myRights: data.dec(_f$myRights),
      myRank: data.dec(_f$myRank),
      secretStatus: data.dec(_f$secretStatus),
      online: data.dec(_f$online),
      lastSeen: data.dec(_f$lastSeen),
      createdAt: data.dec(_f$createdAt),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static Chat fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<Chat>(map);
  }

  static Chat fromJson(String json) {
    return ensureInitialized().decodeJson<Chat>(json);
  }
}

mixin ChatMappable {
  String toJson() {
    return ChatMapper.ensureInitialized().encodeJson<Chat>(this as Chat);
  }

  Map<String, dynamic> toMap() {
    return ChatMapper.ensureInitialized().encodeMap<Chat>(this as Chat);
  }

  ChatCopyWith<Chat, Chat, Chat> get copyWith =>
      _ChatCopyWithImpl<Chat, Chat>(this as Chat, $identity, $identity);
  @override
  String toString() {
    return ChatMapper.ensureInitialized().stringifyValue(this as Chat);
  }

  @override
  bool operator ==(Object other) {
    return ChatMapper.ensureInitialized().equalsValue(this as Chat, other);
  }

  @override
  int get hashCode {
    return ChatMapper.ensureInitialized().hashValue(this as Chat);
  }
}

extension ChatValueCopy<$R, $Out> on ObjectCopyWith<$R, Chat, $Out> {
  ChatCopyWith<$R, Chat, $Out> get $asChat =>
      $base.as((v, t, t2) => _ChatCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ChatCopyWith<$R, $In extends Chat, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ChatLastMessageCopyWith<$R, ChatLastMessage, ChatLastMessage>?
  get lastMessage;
  ListCopyWith<$R, ChatTyping, ChatTypingCopyWith<$R, ChatTyping, ChatTyping>>
  get typing;
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get reactions;
  ListCopyWith<
    $R,
    ChatInheritedSetting,
    ObjectCopyWith<$R, ChatInheritedSetting, ChatInheritedSetting>
  >
  get overrides;
  ChatAdminRightsCopyWith<$R, ChatAdminRights, ChatAdminRights>? get myRights;
  $R call({
    String? id,
    ChatType? type,
    String? title,
    bool? isContact,
    bool? isSelf,
    String? peerUserID,
    ChatLastMessage? lastMessage,
    int? unreadCount,
    int? unreadMentions,
    int? unreadReactions,
    bool? markedUnread,
    bool? muted,
    DateTime? mutedUntil,
    int? ttlPeriod,
    bool? noForwards,
    bool? noForwardsMine,
    bool? pinned,
    bool? archived,
    String? draft,
    List<ChatTyping>? typing,
    ChatReactionsMode? reactionsMode,
    List<String>? reactions,
    int? maxReactions,
    int? slowMode,
    DateTime? slowModeUntil,
    String? about,
    String? username,
    String? inviteLink,
    String? avatarPath,
    String? avatarThumbhash,
    bool? accountBlocked,
    bool? moderationBlocked,
    bool? verified,
    String? coverPath,
    String? phone,
    String? address,
    double? latitude,
    double? longitude,
    ChatJoinMode? joinMode,
    ChatRole? defaultRole,
    int? pendingRequests,
    bool? commentsEnabled,
    int? commentsTimeLimit,
    DateTime? commentsCloseDate,
    ChatCommentsWho? commentsWho,
    int? commentsMinSubscription,
    DateTime? joinedAt,
    int? newcomerMediaDelay,
    bool? signMessages,
    bool? membersHidden,
    bool? historyHidden,
    bool? isMember,
    bool? joinRequested,
    bool? browsing,
    String? threadOf,
    String? threadPostID,
    String? communityID,
    bool? announcements,
    List<ChatInheritedSetting>? overrides,
    int? membersCount,
    ChatRole? myRole,
    ChatAdminRights? myRights,
    String? myRank,
    SecretChatStatus? secretStatus,
    bool? online,
    DateTime? lastSeen,
    DateTime? createdAt,
  });
  ChatCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ChatCopyWithImpl<$R, $Out> extends ClassCopyWithBase<$R, Chat, $Out>
    implements ChatCopyWith<$R, Chat, $Out> {
  _ChatCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<Chat> $mapper = ChatMapper.ensureInitialized();
  @override
  ChatLastMessageCopyWith<$R, ChatLastMessage, ChatLastMessage>?
  get lastMessage =>
      $value.lastMessage?.copyWith.$chain((v) => call(lastMessage: v));
  @override
  ListCopyWith<$R, ChatTyping, ChatTypingCopyWith<$R, ChatTyping, ChatTyping>>
  get typing => ListCopyWith(
    $value.typing,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(typing: v),
  );
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get reactions =>
      ListCopyWith(
        $value.reactions,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(reactions: v),
      );
  @override
  ListCopyWith<
    $R,
    ChatInheritedSetting,
    ObjectCopyWith<$R, ChatInheritedSetting, ChatInheritedSetting>
  >
  get overrides => ListCopyWith(
    $value.overrides,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(overrides: v),
  );
  @override
  ChatAdminRightsCopyWith<$R, ChatAdminRights, ChatAdminRights>? get myRights =>
      $value.myRights?.copyWith.$chain((v) => call(myRights: v));
  @override
  $R call({
    String? id,
    ChatType? type,
    String? title,
    bool? isContact,
    bool? isSelf,
    String? peerUserID,
    Object? lastMessage = $none,
    int? unreadCount,
    int? unreadMentions,
    int? unreadReactions,
    bool? markedUnread,
    bool? muted,
    Object? mutedUntil = $none,
    int? ttlPeriod,
    bool? noForwards,
    bool? noForwardsMine,
    bool? pinned,
    bool? archived,
    String? draft,
    List<ChatTyping>? typing,
    ChatReactionsMode? reactionsMode,
    List<String>? reactions,
    int? maxReactions,
    int? slowMode,
    Object? slowModeUntil = $none,
    String? about,
    String? username,
    String? inviteLink,
    String? avatarPath,
    String? avatarThumbhash,
    bool? accountBlocked,
    bool? moderationBlocked,
    bool? verified,
    String? coverPath,
    String? phone,
    String? address,
    Object? latitude = $none,
    Object? longitude = $none,
    ChatJoinMode? joinMode,
    ChatRole? defaultRole,
    int? pendingRequests,
    bool? commentsEnabled,
    int? commentsTimeLimit,
    Object? commentsCloseDate = $none,
    ChatCommentsWho? commentsWho,
    int? commentsMinSubscription,
    Object? joinedAt = $none,
    int? newcomerMediaDelay,
    bool? signMessages,
    bool? membersHidden,
    bool? historyHidden,
    bool? isMember,
    bool? joinRequested,
    bool? browsing,
    String? threadOf,
    String? threadPostID,
    String? communityID,
    bool? announcements,
    List<ChatInheritedSetting>? overrides,
    int? membersCount,
    ChatRole? myRole,
    Object? myRights = $none,
    String? myRank,
    Object? secretStatus = $none,
    bool? online,
    Object? lastSeen = $none,
    Object? createdAt = $none,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (type != null) #type: type,
      if (title != null) #title: title,
      if (isContact != null) #isContact: isContact,
      if (isSelf != null) #isSelf: isSelf,
      if (peerUserID != null) #peerUserID: peerUserID,
      if (lastMessage != $none) #lastMessage: lastMessage,
      if (unreadCount != null) #unreadCount: unreadCount,
      if (unreadMentions != null) #unreadMentions: unreadMentions,
      if (unreadReactions != null) #unreadReactions: unreadReactions,
      if (markedUnread != null) #markedUnread: markedUnread,
      if (muted != null) #muted: muted,
      if (mutedUntil != $none) #mutedUntil: mutedUntil,
      if (ttlPeriod != null) #ttlPeriod: ttlPeriod,
      if (noForwards != null) #noForwards: noForwards,
      if (noForwardsMine != null) #noForwardsMine: noForwardsMine,
      if (pinned != null) #pinned: pinned,
      if (archived != null) #archived: archived,
      if (draft != null) #draft: draft,
      if (typing != null) #typing: typing,
      if (reactionsMode != null) #reactionsMode: reactionsMode,
      if (reactions != null) #reactions: reactions,
      if (maxReactions != null) #maxReactions: maxReactions,
      if (slowMode != null) #slowMode: slowMode,
      if (slowModeUntil != $none) #slowModeUntil: slowModeUntil,
      if (about != null) #about: about,
      if (username != null) #username: username,
      if (inviteLink != null) #inviteLink: inviteLink,
      if (avatarPath != null) #avatarPath: avatarPath,
      if (avatarThumbhash != null) #avatarThumbhash: avatarThumbhash,
      if (accountBlocked != null) #accountBlocked: accountBlocked,
      if (moderationBlocked != null) #moderationBlocked: moderationBlocked,
      if (verified != null) #verified: verified,
      if (coverPath != null) #coverPath: coverPath,
      if (phone != null) #phone: phone,
      if (address != null) #address: address,
      if (latitude != $none) #latitude: latitude,
      if (longitude != $none) #longitude: longitude,
      if (joinMode != null) #joinMode: joinMode,
      if (defaultRole != null) #defaultRole: defaultRole,
      if (pendingRequests != null) #pendingRequests: pendingRequests,
      if (commentsEnabled != null) #commentsEnabled: commentsEnabled,
      if (commentsTimeLimit != null) #commentsTimeLimit: commentsTimeLimit,
      if (commentsCloseDate != $none) #commentsCloseDate: commentsCloseDate,
      if (commentsWho != null) #commentsWho: commentsWho,
      if (commentsMinSubscription != null)
        #commentsMinSubscription: commentsMinSubscription,
      if (joinedAt != $none) #joinedAt: joinedAt,
      if (newcomerMediaDelay != null) #newcomerMediaDelay: newcomerMediaDelay,
      if (signMessages != null) #signMessages: signMessages,
      if (membersHidden != null) #membersHidden: membersHidden,
      if (historyHidden != null) #historyHidden: historyHidden,
      if (isMember != null) #isMember: isMember,
      if (joinRequested != null) #joinRequested: joinRequested,
      if (browsing != null) #browsing: browsing,
      if (threadOf != null) #threadOf: threadOf,
      if (threadPostID != null) #threadPostID: threadPostID,
      if (communityID != null) #communityID: communityID,
      if (announcements != null) #announcements: announcements,
      if (overrides != null) #overrides: overrides,
      if (membersCount != null) #membersCount: membersCount,
      if (myRole != null) #myRole: myRole,
      if (myRights != $none) #myRights: myRights,
      if (myRank != null) #myRank: myRank,
      if (secretStatus != $none) #secretStatus: secretStatus,
      if (online != null) #online: online,
      if (lastSeen != $none) #lastSeen: lastSeen,
      if (createdAt != $none) #createdAt: createdAt,
    }),
  );
  @override
  Chat $make(CopyWithData data) => Chat(
    id: data.get(#id, or: $value.id),
    type: data.get(#type, or: $value.type),
    title: data.get(#title, or: $value.title),
    isContact: data.get(#isContact, or: $value.isContact),
    isSelf: data.get(#isSelf, or: $value.isSelf),
    peerUserID: data.get(#peerUserID, or: $value.peerUserID),
    lastMessage: data.get(#lastMessage, or: $value.lastMessage),
    unreadCount: data.get(#unreadCount, or: $value.unreadCount),
    unreadMentions: data.get(#unreadMentions, or: $value.unreadMentions),
    unreadReactions: data.get(#unreadReactions, or: $value.unreadReactions),
    markedUnread: data.get(#markedUnread, or: $value.markedUnread),
    muted: data.get(#muted, or: $value.muted),
    mutedUntil: data.get(#mutedUntil, or: $value.mutedUntil),
    ttlPeriod: data.get(#ttlPeriod, or: $value.ttlPeriod),
    noForwards: data.get(#noForwards, or: $value.noForwards),
    noForwardsMine: data.get(#noForwardsMine, or: $value.noForwardsMine),
    pinned: data.get(#pinned, or: $value.pinned),
    archived: data.get(#archived, or: $value.archived),
    draft: data.get(#draft, or: $value.draft),
    typing: data.get(#typing, or: $value.typing),
    reactionsMode: data.get(#reactionsMode, or: $value.reactionsMode),
    reactions: data.get(#reactions, or: $value.reactions),
    maxReactions: data.get(#maxReactions, or: $value.maxReactions),
    slowMode: data.get(#slowMode, or: $value.slowMode),
    slowModeUntil: data.get(#slowModeUntil, or: $value.slowModeUntil),
    about: data.get(#about, or: $value.about),
    username: data.get(#username, or: $value.username),
    inviteLink: data.get(#inviteLink, or: $value.inviteLink),
    avatarPath: data.get(#avatarPath, or: $value.avatarPath),
    avatarThumbhash: data.get(#avatarThumbhash, or: $value.avatarThumbhash),
    accountBlocked: data.get(#accountBlocked, or: $value.accountBlocked),
    moderationBlocked: data.get(
      #moderationBlocked,
      or: $value.moderationBlocked,
    ),
    verified: data.get(#verified, or: $value.verified),
    coverPath: data.get(#coverPath, or: $value.coverPath),
    phone: data.get(#phone, or: $value.phone),
    address: data.get(#address, or: $value.address),
    latitude: data.get(#latitude, or: $value.latitude),
    longitude: data.get(#longitude, or: $value.longitude),
    joinMode: data.get(#joinMode, or: $value.joinMode),
    defaultRole: data.get(#defaultRole, or: $value.defaultRole),
    pendingRequests: data.get(#pendingRequests, or: $value.pendingRequests),
    commentsEnabled: data.get(#commentsEnabled, or: $value.commentsEnabled),
    commentsTimeLimit: data.get(
      #commentsTimeLimit,
      or: $value.commentsTimeLimit,
    ),
    commentsCloseDate: data.get(
      #commentsCloseDate,
      or: $value.commentsCloseDate,
    ),
    commentsWho: data.get(#commentsWho, or: $value.commentsWho),
    commentsMinSubscription: data.get(
      #commentsMinSubscription,
      or: $value.commentsMinSubscription,
    ),
    joinedAt: data.get(#joinedAt, or: $value.joinedAt),
    newcomerMediaDelay: data.get(
      #newcomerMediaDelay,
      or: $value.newcomerMediaDelay,
    ),
    signMessages: data.get(#signMessages, or: $value.signMessages),
    membersHidden: data.get(#membersHidden, or: $value.membersHidden),
    historyHidden: data.get(#historyHidden, or: $value.historyHidden),
    isMember: data.get(#isMember, or: $value.isMember),
    joinRequested: data.get(#joinRequested, or: $value.joinRequested),
    browsing: data.get(#browsing, or: $value.browsing),
    threadOf: data.get(#threadOf, or: $value.threadOf),
    threadPostID: data.get(#threadPostID, or: $value.threadPostID),
    communityID: data.get(#communityID, or: $value.communityID),
    announcements: data.get(#announcements, or: $value.announcements),
    overrides: data.get(#overrides, or: $value.overrides),
    membersCount: data.get(#membersCount, or: $value.membersCount),
    myRole: data.get(#myRole, or: $value.myRole),
    myRights: data.get(#myRights, or: $value.myRights),
    myRank: data.get(#myRank, or: $value.myRank),
    secretStatus: data.get(#secretStatus, or: $value.secretStatus),
    online: data.get(#online, or: $value.online),
    lastSeen: data.get(#lastSeen, or: $value.lastSeen),
    createdAt: data.get(#createdAt, or: $value.createdAt),
  );

  @override
  ChatCopyWith<$R2, Chat, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _ChatCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

