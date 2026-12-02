// This is a generated file - do not edit.
//
// Generated from protos/tickets_v1.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart' as $0;

import 'models.pb.dart' as $1;
import 'tickets_v1.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'tickets_v1.pbenum.dart';

/// Сведения об устройстве — клиент собирает их при создании обращения.
class Ticket_Device extends $pb.GeneratedMessage {
  factory Ticket_Device({
    $core.String? kind,
    $core.String? platform,
    $core.String? model,
    $core.String? osVersion,
    $core.String? appVersion,
    $core.String? appBuildNumber,
    $core.String? locale,
    $core.bool? isPhysicalDevice,
  }) {
    final result = create();
    if (kind != null) result.kind = kind;
    if (platform != null) result.platform = platform;
    if (model != null) result.model = model;
    if (osVersion != null) result.osVersion = osVersion;
    if (appVersion != null) result.appVersion = appVersion;
    if (appBuildNumber != null) result.appBuildNumber = appBuildNumber;
    if (locale != null) result.locale = locale;
    if (isPhysicalDevice != null) result.isPhysicalDevice = isPhysicalDevice;
    return result;
  }

  Ticket_Device._();

  factory Ticket_Device.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory Ticket_Device.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'Ticket.Device',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'kind')
    ..aOS(2, _omitFieldNames ? '' : 'platform')
    ..aOS(3, _omitFieldNames ? '' : 'model')
    ..aOS(4, _omitFieldNames ? '' : 'osVersion', protoName: 'osVersion')
    ..aOS(5, _omitFieldNames ? '' : 'appVersion', protoName: 'appVersion')
    ..aOS(6, _omitFieldNames ? '' : 'appBuildNumber', protoName: 'appBuildNumber')
    ..aOS(7, _omitFieldNames ? '' : 'locale')
    ..aOB(8, _omitFieldNames ? '' : 'isPhysicalDevice', protoName: 'isPhysicalDevice')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Ticket_Device clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Ticket_Device copyWith(void Function(Ticket_Device) updates) =>
      super.copyWith((message) => updates(message as Ticket_Device)) as Ticket_Device;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static Ticket_Device create() => Ticket_Device._();
  @$core.override
  Ticket_Device createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static Ticket_Device getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Ticket_Device>(create);
  static Ticket_Device? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get kind => $_getSZ(0);
  @$pb.TagNumber(1)
  set kind($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKind() => $_has(0);
  @$pb.TagNumber(1)
  void clearKind() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get platform => $_getSZ(1);
  @$pb.TagNumber(2)
  set platform($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPlatform() => $_has(1);
  @$pb.TagNumber(2)
  void clearPlatform() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get model => $_getSZ(2);
  @$pb.TagNumber(3)
  set model($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasModel() => $_has(2);
  @$pb.TagNumber(3)
  void clearModel() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get osVersion => $_getSZ(3);
  @$pb.TagNumber(4)
  set osVersion($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasOsVersion() => $_has(3);
  @$pb.TagNumber(4)
  void clearOsVersion() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get appVersion => $_getSZ(4);
  @$pb.TagNumber(5)
  set appVersion($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAppVersion() => $_has(4);
  @$pb.TagNumber(5)
  void clearAppVersion() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get appBuildNumber => $_getSZ(5);
  @$pb.TagNumber(6)
  set appBuildNumber($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasAppBuildNumber() => $_has(5);
  @$pb.TagNumber(6)
  void clearAppBuildNumber() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get locale => $_getSZ(6);
  @$pb.TagNumber(7)
  set locale($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasLocale() => $_has(6);
  @$pb.TagNumber(7)
  void clearLocale() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get isPhysicalDevice => $_getBF(7);
  @$pb.TagNumber(8)
  set isPhysicalDevice($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasIsPhysicalDevice() => $_has(7);
  @$pb.TagNumber(8)
  void clearIsPhysicalDevice() => $_clearField(8);
}

/// Файл обращения. Клиент шифрует файл и грузит его в CDN (папка «tickets»,
/// CdnKind.CDN_KIND_TICKET) до запроса: в запрос уходит cdnID, имя, тип,
/// размер открытого файла и ключ с солью — по ним админка расшифровывает.
/// Сервер проверяет, что файл загружен этим пользователем, и прикрепляет
/// его к обращению (повторно тот же файл прикрепить нельзя). В ответах
/// сервер заполняет cdn — свежее описание файла (ссылка) для скачивания.
class Ticket_Attachment extends $pb.GeneratedMessage {
  factory Ticket_Attachment({
    $core.List<$core.int>? cdnID,
    $core.String? fileName,
    $core.String? contentType,
    $fixnum.Int64? size,
    $core.List<$core.int>? encryptionKey,
    $core.List<$core.int>? hkdfSalt,
    $1.CDN? cdn,
  }) {
    final result = create();
    if (cdnID != null) result.cdnID = cdnID;
    if (fileName != null) result.fileName = fileName;
    if (contentType != null) result.contentType = contentType;
    if (size != null) result.size = size;
    if (encryptionKey != null) result.encryptionKey = encryptionKey;
    if (hkdfSalt != null) result.hkdfSalt = hkdfSalt;
    if (cdn != null) result.cdn = cdn;
    return result;
  }

  Ticket_Attachment._();

  factory Ticket_Attachment.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory Ticket_Attachment.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'Ticket.Attachment',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..a<$core.List<$core.int>>(1, _omitFieldNames ? '' : 'cdnID', $pb.PbFieldType.OY, protoName: 'cdnID')
    ..aOS(2, _omitFieldNames ? '' : 'fileName', protoName: 'fileName')
    ..aOS(3, _omitFieldNames ? '' : 'contentType', protoName: 'contentType')
    ..aInt64(4, _omitFieldNames ? '' : 'size')
    ..a<$core.List<$core.int>>(5, _omitFieldNames ? '' : 'encryptionKey', $pb.PbFieldType.OY, protoName: 'encryptionKey')
    ..a<$core.List<$core.int>>(6, _omitFieldNames ? '' : 'hkdfSalt', $pb.PbFieldType.OY, protoName: 'hkdfSalt')
    ..aOM<$1.CDN>(7, _omitFieldNames ? '' : 'cdn', subBuilder: $1.CDN.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Ticket_Attachment clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Ticket_Attachment copyWith(void Function(Ticket_Attachment) updates) =>
      super.copyWith((message) => updates(message as Ticket_Attachment)) as Ticket_Attachment;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static Ticket_Attachment create() => Ticket_Attachment._();
  @$core.override
  Ticket_Attachment createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static Ticket_Attachment getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Ticket_Attachment>(create);
  static Ticket_Attachment? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get cdnID => $_getN(0);
  @$pb.TagNumber(1)
  set cdnID($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCdnID() => $_has(0);
  @$pb.TagNumber(1)
  void clearCdnID() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get fileName => $_getSZ(1);
  @$pb.TagNumber(2)
  set fileName($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasFileName() => $_has(1);
  @$pb.TagNumber(2)
  void clearFileName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get contentType => $_getSZ(2);
  @$pb.TagNumber(3)
  set contentType($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasContentType() => $_has(2);
  @$pb.TagNumber(3)
  void clearContentType() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get size => $_getI64(3);
  @$pb.TagNumber(4)
  set size($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSize() => $_has(3);
  @$pb.TagNumber(4)
  void clearSize() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get encryptionKey => $_getN(4);
  @$pb.TagNumber(5)
  set encryptionKey($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasEncryptionKey() => $_has(4);
  @$pb.TagNumber(5)
  void clearEncryptionKey() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.List<$core.int> get hkdfSalt => $_getN(5);
  @$pb.TagNumber(6)
  set hkdfSalt($core.List<$core.int> value) => $_setBytes(5, value);
  @$pb.TagNumber(6)
  $core.bool hasHkdfSalt() => $_has(5);
  @$pb.TagNumber(6)
  void clearHkdfSalt() => $_clearField(6);

  @$pb.TagNumber(7)
  $1.CDN get cdn => $_getN(6);
  @$pb.TagNumber(7)
  set cdn($1.CDN value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasCdn() => $_has(6);
  @$pb.TagNumber(7)
  void clearCdn() => $_clearField(7);
  @$pb.TagNumber(7)
  $1.CDN ensureCdn() => $_ensure(6);
}

/// Комментарий в переписке. Пользователю ответы администрации показываются
/// от «Поддержка Iperon» (byAdmin), без имени админа.
class Ticket_Comment extends $pb.GeneratedMessage {
  factory Ticket_Comment({
    $core.List<$core.int>? id,
    $core.bool? byAdmin,
    $core.String? text,
    $core.Iterable<Ticket_Attachment>? attachments,
    Ticket_Status? statusAfter,
    $0.Timestamp? createdAt,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (byAdmin != null) result.byAdmin = byAdmin;
    if (text != null) result.text = text;
    if (attachments != null) result.attachments.addAll(attachments);
    if (statusAfter != null) result.statusAfter = statusAfter;
    if (createdAt != null) result.createdAt = createdAt;
    return result;
  }

  Ticket_Comment._();

  factory Ticket_Comment.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory Ticket_Comment.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'Ticket.Comment',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..a<$core.List<$core.int>>(1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOB(2, _omitFieldNames ? '' : 'byAdmin', protoName: 'byAdmin')
    ..aOS(3, _omitFieldNames ? '' : 'text')
    ..pPM<Ticket_Attachment>(4, _omitFieldNames ? '' : 'attachments', subBuilder: Ticket_Attachment.create)
    ..aE<Ticket_Status>(5, _omitFieldNames ? '' : 'statusAfter', protoName: 'statusAfter', enumValues: Ticket_Status.values)
    ..aOM<$0.Timestamp>(6, _omitFieldNames ? '' : 'createdAt', protoName: 'createdAt', subBuilder: $0.Timestamp.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Ticket_Comment clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Ticket_Comment copyWith(void Function(Ticket_Comment) updates) =>
      super.copyWith((message) => updates(message as Ticket_Comment)) as Ticket_Comment;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static Ticket_Comment create() => Ticket_Comment._();
  @$core.override
  Ticket_Comment createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static Ticket_Comment getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Ticket_Comment>(create);
  static Ticket_Comment? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get byAdmin => $_getBF(1);
  @$pb.TagNumber(2)
  set byAdmin($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasByAdmin() => $_has(1);
  @$pb.TagNumber(2)
  void clearByAdmin() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get text => $_getSZ(2);
  @$pb.TagNumber(3)
  set text($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasText() => $_has(2);
  @$pb.TagNumber(3)
  void clearText() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<Ticket_Attachment> get attachments => $_getList(3);

  /// Статус, в который обращение перевёл этот комментарий администрации
  /// (0 — статус не менялся; у комментариев пользователя всегда 0).
  @$pb.TagNumber(5)
  Ticket_Status get statusAfter => $_getN(4);
  @$pb.TagNumber(5)
  set statusAfter(Ticket_Status value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasStatusAfter() => $_has(4);
  @$pb.TagNumber(5)
  void clearStatusAfter() => $_clearField(5);

  @$pb.TagNumber(6)
  $0.Timestamp get createdAt => $_getN(5);
  @$pb.TagNumber(6)
  set createdAt($0.Timestamp value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasCreatedAt() => $_has(5);
  @$pb.TagNumber(6)
  void clearCreatedAt() => $_clearField(6);
  @$pb.TagNumber(6)
  $0.Timestamp ensureCreatedAt() => $_ensure(5);
}

/// Обращение в поддержку («Обратная связь» в настройках приложения; план
/// docs/plans/15-feedback-tickets.md клиента). Пользователь заводит обращение
/// об ошибке / предложении / вопросе с вложениями, сведениями об устройстве и
/// журналом приложения, поддержка разбирает его в админке (/admin/tickets).
///
/// Всё — зашифрованные unary на сессии пользователя (TICKETS, TICKET_CREATE,
/// TICKET_GET, TICKET_COMMENT_ADD, TICKET_CLOSE). Любое изменение обращения
/// (действие пользователя на другом устройстве или администрации) приходит
/// пушем TICKET_UPDATE по стриму на все сессии пользователя; пользователь
/// комментирует только пока обращение не закрыто и не выполнено.
class Ticket extends $pb.GeneratedMessage {
  factory Ticket({
    $core.List<$core.int>? id,
    $core.String? number,
    Ticket_Status? status,
    Ticket_Category? category,
    $core.String? subject,
    $core.String? description,
    Ticket_Device? device,
    $core.Iterable<Ticket_Attachment>? attachments,
    Ticket_Attachment? log,
    $core.String? fixedInVersion,
    $0.Timestamp? createdAt,
    $0.Timestamp? updatedAt,
    $0.Timestamp? userActivityAt,
    $0.Timestamp? supportActivityAt,
    $core.int? commentsCount,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (number != null) result.number = number;
    if (status != null) result.status = status;
    if (category != null) result.category = category;
    if (subject != null) result.subject = subject;
    if (description != null) result.description = description;
    if (device != null) result.device = device;
    if (attachments != null) result.attachments.addAll(attachments);
    if (log != null) result.log = log;
    if (fixedInVersion != null) result.fixedInVersion = fixedInVersion;
    if (createdAt != null) result.createdAt = createdAt;
    if (updatedAt != null) result.updatedAt = updatedAt;
    if (userActivityAt != null) result.userActivityAt = userActivityAt;
    if (supportActivityAt != null) result.supportActivityAt = supportActivityAt;
    if (commentsCount != null) result.commentsCount = commentsCount;
    return result;
  }

  Ticket._();

  factory Ticket.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory Ticket.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'Ticket',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..a<$core.List<$core.int>>(1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'number')
    ..aE<Ticket_Status>(3, _omitFieldNames ? '' : 'status', enumValues: Ticket_Status.values)
    ..aE<Ticket_Category>(4, _omitFieldNames ? '' : 'category', enumValues: Ticket_Category.values)
    ..aOS(5, _omitFieldNames ? '' : 'subject')
    ..aOS(6, _omitFieldNames ? '' : 'description')
    ..aOM<Ticket_Device>(7, _omitFieldNames ? '' : 'device', subBuilder: Ticket_Device.create)
    ..pPM<Ticket_Attachment>(8, _omitFieldNames ? '' : 'attachments', subBuilder: Ticket_Attachment.create)
    ..aOM<Ticket_Attachment>(9, _omitFieldNames ? '' : 'log', subBuilder: Ticket_Attachment.create)
    ..aOS(10, _omitFieldNames ? '' : 'fixedInVersion', protoName: 'fixedInVersion')
    ..aOM<$0.Timestamp>(11, _omitFieldNames ? '' : 'createdAt', protoName: 'createdAt', subBuilder: $0.Timestamp.create)
    ..aOM<$0.Timestamp>(12, _omitFieldNames ? '' : 'updatedAt', protoName: 'updatedAt', subBuilder: $0.Timestamp.create)
    ..aOM<$0.Timestamp>(13, _omitFieldNames ? '' : 'userActivityAt', protoName: 'userActivityAt', subBuilder: $0.Timestamp.create)
    ..aOM<$0.Timestamp>(14, _omitFieldNames ? '' : 'supportActivityAt', protoName: 'supportActivityAt', subBuilder: $0.Timestamp.create)
    ..aI(15, _omitFieldNames ? '' : 'commentsCount', protoName: 'commentsCount')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Ticket clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Ticket copyWith(void Function(Ticket) updates) => super.copyWith((message) => updates(message as Ticket)) as Ticket;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static Ticket create() => Ticket._();
  @$core.override
  Ticket createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static Ticket getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Ticket>(create);
  static Ticket? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  /// Номер для людей («IPR-K7M2Q9»): 6 символов алфавита Crockford Base32,
  /// диктуется по телефону для поиска в админке. В API обращение адресуется
  /// по id.
  @$pb.TagNumber(2)
  $core.String get number => $_getSZ(1);
  @$pb.TagNumber(2)
  set number($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNumber() => $_has(1);
  @$pb.TagNumber(2)
  void clearNumber() => $_clearField(2);

  @$pb.TagNumber(3)
  Ticket_Status get status => $_getN(2);
  @$pb.TagNumber(3)
  set status(Ticket_Status value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasStatus() => $_has(2);
  @$pb.TagNumber(3)
  void clearStatus() => $_clearField(3);

  @$pb.TagNumber(4)
  Ticket_Category get category => $_getN(3);
  @$pb.TagNumber(4)
  set category(Ticket_Category value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasCategory() => $_has(3);
  @$pb.TagNumber(4)
  void clearCategory() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get subject => $_getSZ(4);
  @$pb.TagNumber(5)
  set subject($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSubject() => $_has(4);
  @$pb.TagNumber(5)
  void clearSubject() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get description => $_getSZ(5);
  @$pb.TagNumber(6)
  set description($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDescription() => $_has(5);
  @$pb.TagNumber(6)
  void clearDescription() => $_clearField(6);

  @$pb.TagNumber(7)
  Ticket_Device get device => $_getN(6);
  @$pb.TagNumber(7)
  set device(Ticket_Device value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasDevice() => $_has(6);
  @$pb.TagNumber(7)
  void clearDevice() => $_clearField(7);
  @$pb.TagNumber(7)
  Ticket_Device ensureDevice() => $_ensure(6);

  @$pb.TagNumber(8)
  $pb.PbList<Ticket_Attachment> get attachments => $_getList(7);

  /// Журнал приложения (gzip) — может не быть: пользователь отключил чекбокс.
  @$pb.TagNumber(9)
  Ticket_Attachment get log => $_getN(8);
  @$pb.TagNumber(9)
  set log(Ticket_Attachment value) => $_setField(9, value);
  @$pb.TagNumber(9)
  $core.bool hasLog() => $_has(8);
  @$pb.TagNumber(9)
  void clearLog() => $_clearField(9);
  @$pb.TagNumber(9)
  Ticket_Attachment ensureLog() => $_ensure(8);

  /// «Исправлено в версии» — заполняет админ (обычно вместе с «Выполнено»).
  @$pb.TagNumber(10)
  $core.String get fixedInVersion => $_getSZ(9);
  @$pb.TagNumber(10)
  set fixedInVersion($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasFixedInVersion() => $_has(9);
  @$pb.TagNumber(10)
  void clearFixedInVersion() => $_clearField(10);

  @$pb.TagNumber(11)
  $0.Timestamp get createdAt => $_getN(10);
  @$pb.TagNumber(11)
  set createdAt($0.Timestamp value) => $_setField(11, value);
  @$pb.TagNumber(11)
  $core.bool hasCreatedAt() => $_has(10);
  @$pb.TagNumber(11)
  void clearCreatedAt() => $_clearField(11);
  @$pb.TagNumber(11)
  $0.Timestamp ensureCreatedAt() => $_ensure(10);

  @$pb.TagNumber(12)
  $0.Timestamp get updatedAt => $_getN(11);
  @$pb.TagNumber(12)
  set updatedAt($0.Timestamp value) => $_setField(12, value);
  @$pb.TagNumber(12)
  $core.bool hasUpdatedAt() => $_has(11);
  @$pb.TagNumber(12)
  void clearUpdatedAt() => $_clearField(12);
  @$pb.TagNumber(12)
  $0.Timestamp ensureUpdatedAt() => $_ensure(11);

  /// Последнее действие пользователя (комментарий) и администрации
  /// (комментарий, смена статуса). Непрочитанное на клиенте:
  /// supportActivityAt позже момента, когда пользователь открыл обращение.
  @$pb.TagNumber(13)
  $0.Timestamp get userActivityAt => $_getN(12);
  @$pb.TagNumber(13)
  set userActivityAt($0.Timestamp value) => $_setField(13, value);
  @$pb.TagNumber(13)
  $core.bool hasUserActivityAt() => $_has(12);
  @$pb.TagNumber(13)
  void clearUserActivityAt() => $_clearField(13);
  @$pb.TagNumber(13)
  $0.Timestamp ensureUserActivityAt() => $_ensure(12);

  @$pb.TagNumber(14)
  $0.Timestamp get supportActivityAt => $_getN(13);
  @$pb.TagNumber(14)
  set supportActivityAt($0.Timestamp value) => $_setField(14, value);
  @$pb.TagNumber(14)
  $core.bool hasSupportActivityAt() => $_has(13);
  @$pb.TagNumber(14)
  void clearSupportActivityAt() => $_clearField(14);
  @$pb.TagNumber(14)
  $0.Timestamp ensureSupportActivityAt() => $_ensure(13);

  @$pb.TagNumber(15)
  $core.int get commentsCount => $_getIZ(14);
  @$pb.TagNumber(15)
  set commentsCount($core.int value) => $_setSignedInt32(14, value);
  @$pb.TagNumber(15)
  $core.bool hasCommentsCount() => $_has(14);
  @$pb.TagNumber(15)
  void clearCommentsCount() => $_clearField(15);
}

class Tickets_Request extends $pb.GeneratedMessage {
  factory Tickets_Request({
    $core.int? offset,
    $core.int? limit,
  }) {
    final result = create();
    if (offset != null) result.offset = offset;
    if (limit != null) result.limit = limit;
    return result;
  }

  Tickets_Request._();

  factory Tickets_Request.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory Tickets_Request.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'Tickets.Request',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..aI(1, _omitFieldNames ? '' : 'offset')
    ..aI(2, _omitFieldNames ? '' : 'limit')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Tickets_Request clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Tickets_Request copyWith(void Function(Tickets_Request) updates) =>
      super.copyWith((message) => updates(message as Tickets_Request)) as Tickets_Request;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static Tickets_Request create() => Tickets_Request._();
  @$core.override
  Tickets_Request createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static Tickets_Request getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Tickets_Request>(create);
  static Tickets_Request? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get offset => $_getIZ(0);
  @$pb.TagNumber(1)
  set offset($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasOffset() => $_has(0);
  @$pb.TagNumber(1)
  void clearOffset() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get limit => $_getIZ(1);
  @$pb.TagNumber(2)
  set limit($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLimit() => $_has(1);
  @$pb.TagNumber(2)
  void clearLimit() => $_clearField(2);
}

/// Строка списка: без описания, переписки и ключей вложений.
class Tickets_Item extends $pb.GeneratedMessage {
  factory Tickets_Item({
    $core.List<$core.int>? id,
    $core.String? number,
    Ticket_Status? status,
    Ticket_Category? category,
    $core.String? subject,
    $core.bool? hasLog,
    $core.int? commentsCount,
    $0.Timestamp? createdAt,
    $0.Timestamp? updatedAt,
    $0.Timestamp? userActivityAt,
    $0.Timestamp? supportActivityAt,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (number != null) result.number = number;
    if (status != null) result.status = status;
    if (category != null) result.category = category;
    if (subject != null) result.subject = subject;
    if (hasLog != null) result.hasLog = hasLog;
    if (commentsCount != null) result.commentsCount = commentsCount;
    if (createdAt != null) result.createdAt = createdAt;
    if (updatedAt != null) result.updatedAt = updatedAt;
    if (userActivityAt != null) result.userActivityAt = userActivityAt;
    if (supportActivityAt != null) result.supportActivityAt = supportActivityAt;
    return result;
  }

  Tickets_Item._();

  factory Tickets_Item.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory Tickets_Item.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'Tickets.Item',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..a<$core.List<$core.int>>(1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'number')
    ..aE<Ticket_Status>(3, _omitFieldNames ? '' : 'status', enumValues: Ticket_Status.values)
    ..aE<Ticket_Category>(4, _omitFieldNames ? '' : 'category', enumValues: Ticket_Category.values)
    ..aOS(5, _omitFieldNames ? '' : 'subject')
    ..aOB(6, _omitFieldNames ? '' : 'hasLog', protoName: 'hasLog')
    ..aI(7, _omitFieldNames ? '' : 'commentsCount', protoName: 'commentsCount')
    ..aOM<$0.Timestamp>(8, _omitFieldNames ? '' : 'createdAt', protoName: 'createdAt', subBuilder: $0.Timestamp.create)
    ..aOM<$0.Timestamp>(9, _omitFieldNames ? '' : 'updatedAt', protoName: 'updatedAt', subBuilder: $0.Timestamp.create)
    ..aOM<$0.Timestamp>(10, _omitFieldNames ? '' : 'userActivityAt', protoName: 'userActivityAt', subBuilder: $0.Timestamp.create)
    ..aOM<$0.Timestamp>(11, _omitFieldNames ? '' : 'supportActivityAt', protoName: 'supportActivityAt', subBuilder: $0.Timestamp.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Tickets_Item clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Tickets_Item copyWith(void Function(Tickets_Item) updates) =>
      super.copyWith((message) => updates(message as Tickets_Item)) as Tickets_Item;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static Tickets_Item create() => Tickets_Item._();
  @$core.override
  Tickets_Item createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static Tickets_Item getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Tickets_Item>(create);
  static Tickets_Item? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get number => $_getSZ(1);
  @$pb.TagNumber(2)
  set number($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNumber() => $_has(1);
  @$pb.TagNumber(2)
  void clearNumber() => $_clearField(2);

  @$pb.TagNumber(3)
  Ticket_Status get status => $_getN(2);
  @$pb.TagNumber(3)
  set status(Ticket_Status value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasStatus() => $_has(2);
  @$pb.TagNumber(3)
  void clearStatus() => $_clearField(3);

  @$pb.TagNumber(4)
  Ticket_Category get category => $_getN(3);
  @$pb.TagNumber(4)
  set category(Ticket_Category value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasCategory() => $_has(3);
  @$pb.TagNumber(4)
  void clearCategory() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get subject => $_getSZ(4);
  @$pb.TagNumber(5)
  set subject($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSubject() => $_has(4);
  @$pb.TagNumber(5)
  void clearSubject() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get hasLog => $_getBF(5);
  @$pb.TagNumber(6)
  set hasLog($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasHasLog() => $_has(5);
  @$pb.TagNumber(6)
  void clearHasLog() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.int get commentsCount => $_getIZ(6);
  @$pb.TagNumber(7)
  set commentsCount($core.int value) => $_setSignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasCommentsCount() => $_has(6);
  @$pb.TagNumber(7)
  void clearCommentsCount() => $_clearField(7);

  @$pb.TagNumber(8)
  $0.Timestamp get createdAt => $_getN(7);
  @$pb.TagNumber(8)
  set createdAt($0.Timestamp value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasCreatedAt() => $_has(7);
  @$pb.TagNumber(8)
  void clearCreatedAt() => $_clearField(8);
  @$pb.TagNumber(8)
  $0.Timestamp ensureCreatedAt() => $_ensure(7);

  @$pb.TagNumber(9)
  $0.Timestamp get updatedAt => $_getN(8);
  @$pb.TagNumber(9)
  set updatedAt($0.Timestamp value) => $_setField(9, value);
  @$pb.TagNumber(9)
  $core.bool hasUpdatedAt() => $_has(8);
  @$pb.TagNumber(9)
  void clearUpdatedAt() => $_clearField(9);
  @$pb.TagNumber(9)
  $0.Timestamp ensureUpdatedAt() => $_ensure(8);

  @$pb.TagNumber(10)
  $0.Timestamp get userActivityAt => $_getN(9);
  @$pb.TagNumber(10)
  set userActivityAt($0.Timestamp value) => $_setField(10, value);
  @$pb.TagNumber(10)
  $core.bool hasUserActivityAt() => $_has(9);
  @$pb.TagNumber(10)
  void clearUserActivityAt() => $_clearField(10);
  @$pb.TagNumber(10)
  $0.Timestamp ensureUserActivityAt() => $_ensure(9);

  @$pb.TagNumber(11)
  $0.Timestamp get supportActivityAt => $_getN(10);
  @$pb.TagNumber(11)
  set supportActivityAt($0.Timestamp value) => $_setField(11, value);
  @$pb.TagNumber(11)
  $core.bool hasSupportActivityAt() => $_has(10);
  @$pb.TagNumber(11)
  void clearSupportActivityAt() => $_clearField(11);
  @$pb.TagNumber(11)
  $0.Timestamp ensureSupportActivityAt() => $_ensure(10);
}

class Tickets_Response extends $pb.GeneratedMessage {
  factory Tickets_Response({
    $core.Iterable<Tickets_Item>? items,
    $core.int? total,
  }) {
    final result = create();
    if (items != null) result.items.addAll(items);
    if (total != null) result.total = total;
    return result;
  }

  Tickets_Response._();

  factory Tickets_Response.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory Tickets_Response.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'Tickets.Response',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..pPM<Tickets_Item>(1, _omitFieldNames ? '' : 'items', subBuilder: Tickets_Item.create)
    ..aI(2, _omitFieldNames ? '' : 'total')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Tickets_Response clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Tickets_Response copyWith(void Function(Tickets_Response) updates) =>
      super.copyWith((message) => updates(message as Tickets_Response)) as Tickets_Response;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static Tickets_Response create() => Tickets_Response._();
  @$core.override
  Tickets_Response createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static Tickets_Response getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Tickets_Response>(create);
  static Tickets_Response? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Tickets_Item> get items => $_getList(0);

  @$pb.TagNumber(2)
  $core.int get total => $_getIZ(1);
  @$pb.TagNumber(2)
  set total($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTotal() => $_has(1);
  @$pb.TagNumber(2)
  void clearTotal() => $_clearField(2);
}

/// Список моих обращений — по последней активности, новые сверху.
class Tickets extends $pb.GeneratedMessage {
  factory Tickets() => create();

  Tickets._();

  factory Tickets.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory Tickets.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'Tickets',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Tickets clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Tickets copyWith(void Function(Tickets) updates) => super.copyWith((message) => updates(message as Tickets)) as Tickets;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static Tickets create() => Tickets._();
  @$core.override
  Tickets createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static Tickets getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Tickets>(create);
  static Tickets? _defaultInstance;
}

class TicketCreate_Request extends $pb.GeneratedMessage {
  factory TicketCreate_Request({
    Ticket_Category? category,
    $core.String? subject,
    $core.String? description,
    Ticket_Device? device,
    $core.Iterable<Ticket_Attachment>? attachments,
    Ticket_Attachment? log,
    $fixnum.Int64? randomID,
  }) {
    final result = create();
    if (category != null) result.category = category;
    if (subject != null) result.subject = subject;
    if (description != null) result.description = description;
    if (device != null) result.device = device;
    if (attachments != null) result.attachments.addAll(attachments);
    if (log != null) result.log = log;
    if (randomID != null) result.randomID = randomID;
    return result;
  }

  TicketCreate_Request._();

  factory TicketCreate_Request.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketCreate_Request.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketCreate.Request',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..aE<Ticket_Category>(1, _omitFieldNames ? '' : 'category', enumValues: Ticket_Category.values)
    ..aOS(2, _omitFieldNames ? '' : 'subject')
    ..aOS(3, _omitFieldNames ? '' : 'description')
    ..aOM<Ticket_Device>(4, _omitFieldNames ? '' : 'device', subBuilder: Ticket_Device.create)
    ..pPM<Ticket_Attachment>(5, _omitFieldNames ? '' : 'attachments', subBuilder: Ticket_Attachment.create)
    ..aOM<Ticket_Attachment>(6, _omitFieldNames ? '' : 'log', subBuilder: Ticket_Attachment.create)
    ..aInt64(7, _omitFieldNames ? '' : 'randomID', protoName: 'randomID')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketCreate_Request clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketCreate_Request copyWith(void Function(TicketCreate_Request) updates) =>
      super.copyWith((message) => updates(message as TicketCreate_Request)) as TicketCreate_Request;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketCreate_Request create() => TicketCreate_Request._();
  @$core.override
  TicketCreate_Request createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketCreate_Request getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketCreate_Request>(create);
  static TicketCreate_Request? _defaultInstance;

  @$pb.TagNumber(1)
  Ticket_Category get category => $_getN(0);
  @$pb.TagNumber(1)
  set category(Ticket_Category value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasCategory() => $_has(0);
  @$pb.TagNumber(1)
  void clearCategory() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get subject => $_getSZ(1);
  @$pb.TagNumber(2)
  set subject($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubject() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubject() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get description => $_getSZ(2);
  @$pb.TagNumber(3)
  set description($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDescription() => $_has(2);
  @$pb.TagNumber(3)
  void clearDescription() => $_clearField(3);

  @$pb.TagNumber(4)
  Ticket_Device get device => $_getN(3);
  @$pb.TagNumber(4)
  set device(Ticket_Device value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasDevice() => $_has(3);
  @$pb.TagNumber(4)
  void clearDevice() => $_clearField(4);
  @$pb.TagNumber(4)
  Ticket_Device ensureDevice() => $_ensure(3);

  @$pb.TagNumber(5)
  $pb.PbList<Ticket_Attachment> get attachments => $_getList(4);

  @$pb.TagNumber(6)
  Ticket_Attachment get log => $_getN(5);
  @$pb.TagNumber(6)
  set log(Ticket_Attachment value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasLog() => $_has(5);
  @$pb.TagNumber(6)
  void clearLog() => $_clearField(6);
  @$pb.TagNumber(6)
  Ticket_Attachment ensureLog() => $_ensure(5);

  /// Случайное число запроса: повтор того же запроса (рваная сеть) не
  /// заводит второе обращение, а возвращает уже созданное.
  @$pb.TagNumber(7)
  $fixnum.Int64 get randomID => $_getI64(6);
  @$pb.TagNumber(7)
  set randomID($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRandomID() => $_has(6);
  @$pb.TagNumber(7)
  void clearRandomID() => $_clearField(7);
}

class TicketCreate_Response extends $pb.GeneratedMessage {
  factory TicketCreate_Response({
    Ticket? ticket,
  }) {
    final result = create();
    if (ticket != null) result.ticket = ticket;
    return result;
  }

  TicketCreate_Response._();

  factory TicketCreate_Response.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketCreate_Response.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketCreate.Response',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..aOM<Ticket>(1, _omitFieldNames ? '' : 'ticket', subBuilder: Ticket.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketCreate_Response clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketCreate_Response copyWith(void Function(TicketCreate_Response) updates) =>
      super.copyWith((message) => updates(message as TicketCreate_Response)) as TicketCreate_Response;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketCreate_Response create() => TicketCreate_Response._();
  @$core.override
  TicketCreate_Response createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketCreate_Response getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketCreate_Response>(create);
  static TicketCreate_Response? _defaultInstance;

  @$pb.TagNumber(1)
  Ticket get ticket => $_getN(0);
  @$pb.TagNumber(1)
  set ticket(Ticket value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasTicket() => $_has(0);
  @$pb.TagNumber(1)
  void clearTicket() => $_clearField(1);
  @$pb.TagNumber(1)
  Ticket ensureTicket() => $_ensure(0);
}

/// Завести обращение. Лимиты: тема 1–100 символов, описание 1–5000, до 5
/// вложений по 20 МБ, не больше 10 открытых обращений, флуд-лимит.
class TicketCreate extends $pb.GeneratedMessage {
  factory TicketCreate() => create();

  TicketCreate._();

  factory TicketCreate.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketCreate.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketCreate',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketCreate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketCreate copyWith(void Function(TicketCreate) updates) =>
      super.copyWith((message) => updates(message as TicketCreate)) as TicketCreate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketCreate create() => TicketCreate._();
  @$core.override
  TicketCreate createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketCreate getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketCreate>(create);
  static TicketCreate? _defaultInstance;
}

class TicketGet_Request extends $pb.GeneratedMessage {
  factory TicketGet_Request({
    $core.List<$core.int>? id,
  }) {
    final result = create();
    if (id != null) result.id = id;
    return result;
  }

  TicketGet_Request._();

  factory TicketGet_Request.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketGet_Request.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketGet.Request',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..a<$core.List<$core.int>>(1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketGet_Request clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketGet_Request copyWith(void Function(TicketGet_Request) updates) =>
      super.copyWith((message) => updates(message as TicketGet_Request)) as TicketGet_Request;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketGet_Request create() => TicketGet_Request._();
  @$core.override
  TicketGet_Request createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketGet_Request getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketGet_Request>(create);
  static TicketGet_Request? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class TicketGet_Response extends $pb.GeneratedMessage {
  factory TicketGet_Response({
    Ticket? ticket,
    $core.Iterable<Ticket_Comment>? comments,
  }) {
    final result = create();
    if (ticket != null) result.ticket = ticket;
    if (comments != null) result.comments.addAll(comments);
    return result;
  }

  TicketGet_Response._();

  factory TicketGet_Response.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketGet_Response.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketGet.Response',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..aOM<Ticket>(1, _omitFieldNames ? '' : 'ticket', subBuilder: Ticket.create)
    ..pPM<Ticket_Comment>(2, _omitFieldNames ? '' : 'comments', subBuilder: Ticket_Comment.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketGet_Response clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketGet_Response copyWith(void Function(TicketGet_Response) updates) =>
      super.copyWith((message) => updates(message as TicketGet_Response)) as TicketGet_Response;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketGet_Response create() => TicketGet_Response._();
  @$core.override
  TicketGet_Response createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketGet_Response getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketGet_Response>(create);
  static TicketGet_Response? _defaultInstance;

  @$pb.TagNumber(1)
  Ticket get ticket => $_getN(0);
  @$pb.TagNumber(1)
  set ticket(Ticket value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasTicket() => $_has(0);
  @$pb.TagNumber(1)
  void clearTicket() => $_clearField(1);
  @$pb.TagNumber(1)
  Ticket ensureTicket() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbList<Ticket_Comment> get comments => $_getList(1);
}

/// Карточка обращения со всей перепиской.
class TicketGet extends $pb.GeneratedMessage {
  factory TicketGet() => create();

  TicketGet._();

  factory TicketGet.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketGet.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketGet',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketGet clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketGet copyWith(void Function(TicketGet) updates) => super.copyWith((message) => updates(message as TicketGet)) as TicketGet;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketGet create() => TicketGet._();
  @$core.override
  TicketGet createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketGet getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketGet>(create);
  static TicketGet? _defaultInstance;
}

class TicketCommentAdd_Request extends $pb.GeneratedMessage {
  factory TicketCommentAdd_Request({
    $core.List<$core.int>? id,
    $core.String? text,
    $core.Iterable<Ticket_Attachment>? attachments,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (text != null) result.text = text;
    if (attachments != null) result.attachments.addAll(attachments);
    return result;
  }

  TicketCommentAdd_Request._();

  factory TicketCommentAdd_Request.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketCommentAdd_Request.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketCommentAdd.Request',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..a<$core.List<$core.int>>(1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'text')
    ..pPM<Ticket_Attachment>(3, _omitFieldNames ? '' : 'attachments', subBuilder: Ticket_Attachment.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketCommentAdd_Request clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketCommentAdd_Request copyWith(void Function(TicketCommentAdd_Request) updates) =>
      super.copyWith((message) => updates(message as TicketCommentAdd_Request)) as TicketCommentAdd_Request;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketCommentAdd_Request create() => TicketCommentAdd_Request._();
  @$core.override
  TicketCommentAdd_Request createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketCommentAdd_Request getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketCommentAdd_Request>(create);
  static TicketCommentAdd_Request? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get text => $_getSZ(1);
  @$pb.TagNumber(2)
  set text($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasText() => $_has(1);
  @$pb.TagNumber(2)
  void clearText() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<Ticket_Attachment> get attachments => $_getList(2);
}

class TicketCommentAdd_Response extends $pb.GeneratedMessage {
  factory TicketCommentAdd_Response({
    Ticket? ticket,
    Ticket_Comment? comment,
  }) {
    final result = create();
    if (ticket != null) result.ticket = ticket;
    if (comment != null) result.comment = comment;
    return result;
  }

  TicketCommentAdd_Response._();

  factory TicketCommentAdd_Response.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketCommentAdd_Response.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketCommentAdd.Response',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..aOM<Ticket>(1, _omitFieldNames ? '' : 'ticket', subBuilder: Ticket.create)
    ..aOM<Ticket_Comment>(2, _omitFieldNames ? '' : 'comment', subBuilder: Ticket_Comment.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketCommentAdd_Response clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketCommentAdd_Response copyWith(void Function(TicketCommentAdd_Response) updates) =>
      super.copyWith((message) => updates(message as TicketCommentAdd_Response)) as TicketCommentAdd_Response;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketCommentAdd_Response create() => TicketCommentAdd_Response._();
  @$core.override
  TicketCommentAdd_Response createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketCommentAdd_Response getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketCommentAdd_Response>(create);
  static TicketCommentAdd_Response? _defaultInstance;

  @$pb.TagNumber(1)
  Ticket get ticket => $_getN(0);
  @$pb.TagNumber(1)
  set ticket(Ticket value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasTicket() => $_has(0);
  @$pb.TagNumber(1)
  void clearTicket() => $_clearField(1);
  @$pb.TagNumber(1)
  Ticket ensureTicket() => $_ensure(0);

  @$pb.TagNumber(2)
  Ticket_Comment get comment => $_getN(1);
  @$pb.TagNumber(2)
  set comment(Ticket_Comment value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasComment() => $_has(1);
  @$pb.TagNumber(2)
  void clearComment() => $_clearField(2);
  @$pb.TagNumber(2)
  Ticket_Comment ensureComment() => $_ensure(1);
}

/// Комментарий пользователя — только пока обращение не закрыто и не
/// выполнено (иначе FAILED_PRECONDITION ticket.closed). До 5 вложений.
class TicketCommentAdd extends $pb.GeneratedMessage {
  factory TicketCommentAdd() => create();

  TicketCommentAdd._();

  factory TicketCommentAdd.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketCommentAdd.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketCommentAdd',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketCommentAdd clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketCommentAdd copyWith(void Function(TicketCommentAdd) updates) =>
      super.copyWith((message) => updates(message as TicketCommentAdd)) as TicketCommentAdd;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketCommentAdd create() => TicketCommentAdd._();
  @$core.override
  TicketCommentAdd createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketCommentAdd getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketCommentAdd>(create);
  static TicketCommentAdd? _defaultInstance;
}

class TicketClose_Request extends $pb.GeneratedMessage {
  factory TicketClose_Request({
    $core.List<$core.int>? id,
  }) {
    final result = create();
    if (id != null) result.id = id;
    return result;
  }

  TicketClose_Request._();

  factory TicketClose_Request.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketClose_Request.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketClose.Request',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..a<$core.List<$core.int>>(1, _omitFieldNames ? '' : 'id', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketClose_Request clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketClose_Request copyWith(void Function(TicketClose_Request) updates) =>
      super.copyWith((message) => updates(message as TicketClose_Request)) as TicketClose_Request;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketClose_Request create() => TicketClose_Request._();
  @$core.override
  TicketClose_Request createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketClose_Request getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketClose_Request>(create);
  static TicketClose_Request? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get id => $_getN(0);
  @$pb.TagNumber(1)
  set id($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class TicketClose_Response extends $pb.GeneratedMessage {
  factory TicketClose_Response({
    Ticket? ticket,
  }) {
    final result = create();
    if (ticket != null) result.ticket = ticket;
    return result;
  }

  TicketClose_Response._();

  factory TicketClose_Response.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketClose_Response.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketClose.Response',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..aOM<Ticket>(1, _omitFieldNames ? '' : 'ticket', subBuilder: Ticket.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketClose_Response clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketClose_Response copyWith(void Function(TicketClose_Response) updates) =>
      super.copyWith((message) => updates(message as TicketClose_Response)) as TicketClose_Response;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketClose_Response create() => TicketClose_Response._();
  @$core.override
  TicketClose_Response createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketClose_Response getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketClose_Response>(create);
  static TicketClose_Response? _defaultInstance;

  @$pb.TagNumber(1)
  Ticket get ticket => $_getN(0);
  @$pb.TagNumber(1)
  set ticket(Ticket value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasTicket() => $_has(0);
  @$pb.TagNumber(1)
  void clearTicket() => $_clearField(1);
  @$pb.TagNumber(1)
  Ticket ensureTicket() => $_ensure(0);
}

/// Закрыть своё обращение (проблема отпала) — только на «Новом» и «В
/// обработке». «Закрыт» и «Выполнено» окончательны.
class TicketClose extends $pb.GeneratedMessage {
  factory TicketClose() => create();

  TicketClose._();

  factory TicketClose.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketClose.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketClose',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketClose clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketClose copyWith(void Function(TicketClose) updates) => super.copyWith((message) => updates(message as TicketClose)) as TicketClose;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketClose create() => TicketClose._();
  @$core.override
  TicketClose createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketClose getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketClose>(create);
  static TicketClose? _defaultInstance;
}

/// Пуш по стриму на все сессии пользователя: обращение изменилось. comments —
/// только что добавленные комментарии (пусто, если сменился только статус);
/// клиент обновляет карточку и добавляет комментарии по id.
class TicketUpdate extends $pb.GeneratedMessage {
  factory TicketUpdate({
    Ticket? ticket,
    $core.Iterable<Ticket_Comment>? comments,
  }) {
    final result = create();
    if (ticket != null) result.ticket = ticket;
    if (comments != null) result.comments.addAll(comments);
    return result;
  }

  TicketUpdate._();

  factory TicketUpdate.fromBuffer($core.List<$core.int> data, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TicketUpdate.fromJson($core.String json, [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'TicketUpdate',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'iperon.v1'), createEmptyInstance: create)
    ..aOM<Ticket>(1, _omitFieldNames ? '' : 'ticket', subBuilder: Ticket.create)
    ..pPM<Ticket_Comment>(2, _omitFieldNames ? '' : 'comments', subBuilder: Ticket_Comment.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketUpdate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TicketUpdate copyWith(void Function(TicketUpdate) updates) =>
      super.copyWith((message) => updates(message as TicketUpdate)) as TicketUpdate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TicketUpdate create() => TicketUpdate._();
  @$core.override
  TicketUpdate createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static TicketUpdate getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TicketUpdate>(create);
  static TicketUpdate? _defaultInstance;

  @$pb.TagNumber(1)
  Ticket get ticket => $_getN(0);
  @$pb.TagNumber(1)
  set ticket(Ticket value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasTicket() => $_has(0);
  @$pb.TagNumber(1)
  void clearTicket() => $_clearField(1);
  @$pb.TagNumber(1)
  Ticket ensureTicket() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbList<Ticket_Comment> get comments => $_getList(1);
}

const $core.bool _omitFieldNames = $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames = $core.bool.fromEnvironment('protobuf.omit_message_names');
