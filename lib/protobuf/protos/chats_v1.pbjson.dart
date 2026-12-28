// This is a generated file - do not edit.
//
// Generated from protos/chats_v1.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use chatTypeDescriptor instead')
const ChatType$json = {
  '1': 'ChatType',
  '2': [
    {'1': 'CHAT_TYPE_PRIVATE', '2': 0},
    {'1': 'CHAT_TYPE_GROUP', '2': 1},
    {'1': 'CHAT_TYPE_CHANNEL', '2': 2},
    {'1': 'CHAT_TYPE_COMMUNITY', '2': 3},
    {'1': 'CHAT_TYPE_THREAD', '2': 4},
  ],
};

/// Descriptor for `ChatType`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List chatTypeDescriptor =
    $convert.base64Decode('CghDaGF0VHlwZRIVChFDSEFUX1RZUEVfUFJJVkFURRAAEhMKD0NIQVRfVFlQRV9HUk9VUBABEh'
        'UKEUNIQVRfVFlQRV9DSEFOTkVMEAISFwoTQ0hBVF9UWVBFX0NPTU1VTklUWRADEhQKEENIQVRf'
        'VFlQRV9USFJFQUQQBA==');

@$core.Deprecated('Use chatCommentsWhoDescriptor instead')
const ChatCommentsWho$json = {
  '1': 'ChatCommentsWho',
  '2': [
    {'1': 'CHAT_COMMENTS_WHO_ALL', '2': 0},
    {'1': 'CHAT_COMMENTS_WHO_SUBSCRIBERS', '2': 1},
  ],
};

/// Descriptor for `ChatCommentsWho`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List chatCommentsWhoDescriptor =
    $convert.base64Decode('Cg9DaGF0Q29tbWVudHNXaG8SGQoVQ0hBVF9DT01NRU5UU19XSE9fQUxMEAASIQodQ0hBVF9DT0'
        '1NRU5UU19XSE9fU1VCU0NSSUJFUlMQAQ==');

@$core.Deprecated('Use chatRoleDescriptor instead')
const ChatRole$json = {
  '1': 'ChatRole',
  '2': [
    {'1': 'CHAT_ROLE_NONE', '2': 0},
    {'1': 'CHAT_ROLE_READER', '2': 1},
    {'1': 'CHAT_ROLE_WRITER', '2': 2},
    {'1': 'CHAT_ROLE_ADMIN', '2': 3},
    {'1': 'CHAT_ROLE_OWNER', '2': 4},
  ],
};

/// Descriptor for `ChatRole`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List chatRoleDescriptor =
    $convert.base64Decode('CghDaGF0Um9sZRISCg5DSEFUX1JPTEVfTk9ORRAAEhQKEENIQVRfUk9MRV9SRUFERVIQARIUCh'
        'BDSEFUX1JPTEVfV1JJVEVSEAISEwoPQ0hBVF9ST0xFX0FETUlOEAMSEwoPQ0hBVF9ST0xFX09X'
        'TkVSEAQ=');

@$core.Deprecated('Use chatJoinModeDescriptor instead')
const ChatJoinMode$json = {
  '1': 'ChatJoinMode',
  '2': [
    {'1': 'CHAT_JOIN_LINK', '2': 0},
    {'1': 'CHAT_JOIN_OPEN', '2': 1},
    {'1': 'CHAT_JOIN_REQUEST', '2': 2},
    {'1': 'CHAT_JOIN_ADMINS', '2': 3},
  ],
};

/// Descriptor for `ChatJoinMode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List chatJoinModeDescriptor =
    $convert.base64Decode('CgxDaGF0Sm9pbk1vZGUSEgoOQ0hBVF9KT0lOX0xJTksQABISCg5DSEFUX0pPSU5fT1BFThABEh'
        'UKEUNIQVRfSk9JTl9SRVFVRVNUEAISFAoQQ0hBVF9KT0lOX0FETUlOUxAD');

@$core.Deprecated('Use chatReactionsModeDescriptor instead')
const ChatReactionsMode$json = {
  '1': 'ChatReactionsMode',
  '2': [
    {'1': 'CHAT_REACTIONS_ALL', '2': 0},
    {'1': 'CHAT_REACTIONS_SOME', '2': 1},
    {'1': 'CHAT_REACTIONS_NONE', '2': 2},
  ],
};

/// Descriptor for `ChatReactionsMode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List chatReactionsModeDescriptor =
    $convert.base64Decode('ChFDaGF0UmVhY3Rpb25zTW9kZRIWChJDSEFUX1JFQUNUSU9OU19BTEwQABIXChNDSEFUX1JFQU'
        'NUSU9OU19TT01FEAESFwoTQ0hBVF9SRUFDVElPTlNfTk9ORRAC');

@$core.Deprecated('Use messageKindDescriptor instead')
const MessageKind$json = {
  '1': 'MessageKind',
  '2': [
    {'1': 'MESSAGE_KIND_TEXT', '2': 0},
    {'1': 'MESSAGE_KIND_PHOTO', '2': 1},
    {'1': 'MESSAGE_KIND_VIDEO', '2': 2},
    {'1': 'MESSAGE_KIND_FILE', '2': 3},
    {'1': 'MESSAGE_KIND_VOICE', '2': 4},
    {'1': 'MESSAGE_KIND_POLL', '2': 5},
  ],
};

/// Descriptor for `MessageKind`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List messageKindDescriptor =
    $convert.base64Decode('CgtNZXNzYWdlS2luZBIVChFNRVNTQUdFX0tJTkRfVEVYVBAAEhYKEk1FU1NBR0VfS0lORF9QSE'
        '9UTxABEhYKEk1FU1NBR0VfS0lORF9WSURFTxACEhUKEU1FU1NBR0VfS0lORF9GSUxFEAMSFgoS'
        'TUVTU0FHRV9LSU5EX1ZPSUNFEAQSFQoRTUVTU0FHRV9LSU5EX1BPTEwQBQ==');

@$core.Deprecated('Use videoMessageShapeDescriptor instead')
const VideoMessageShape$json = {
  '1': 'VideoMessageShape',
  '2': [
    {'1': 'VIDEO_MESSAGE_SHAPE_UNSPECIFIED', '2': 0},
    {'1': 'VIDEO_MESSAGE_SHAPE_CIRCLE', '2': 1},
    {'1': 'VIDEO_MESSAGE_SHAPE_ROUNDED_SQUARE', '2': 2},
    {'1': 'VIDEO_MESSAGE_SHAPE_STAR', '2': 3},
    {'1': 'VIDEO_MESSAGE_SHAPE_POOP', '2': 4},
    {'1': 'VIDEO_MESSAGE_SHAPE_HEART', '2': 5},
  ],
};

/// Descriptor for `VideoMessageShape`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List videoMessageShapeDescriptor =
    $convert.base64Decode('ChFWaWRlb01lc3NhZ2VTaGFwZRIjCh9WSURFT19NRVNTQUdFX1NIQVBFX1VOU1BFQ0lGSUVEEA'
        'ASHgoaVklERU9fTUVTU0FHRV9TSEFQRV9DSVJDTEUQARImCiJWSURFT19NRVNTQUdFX1NIQVBF'
        'X1JPVU5ERURfU1FVQVJFEAISHAoYVklERU9fTUVTU0FHRV9TSEFQRV9TVEFSEAMSHAoYVklERU'
        '9fTUVTU0FHRV9TSEFQRV9QT09QEAQSHQoZVklERU9fTUVTU0FHRV9TSEFQRV9IRUFSVBAF');

@$core.Deprecated('Use chatInfoDescriptor instead')
const ChatInfo$json = {
  '1': 'ChatInfo',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'type', '3': 2, '4': 1, '5': 14, '6': '.iperon.v1.ChatType', '10': 'type'},
    {'1': 'title', '3': 3, '4': 1, '5': 9, '10': 'title'},
    {'1': 'about', '3': 4, '4': 1, '5': 9, '10': 'about'},
    {'1': 'avatarCdnID', '3': 5, '4': 1, '5': 12, '10': 'avatarCdnID'},
    {'1': 'avatar', '3': 6, '4': 1, '5': 11, '6': '.iperon.v1.CDN', '10': 'avatar'},
    {'1': 'membersCount', '3': 7, '4': 1, '5': 5, '10': 'membersCount'},
    {'1': 'ownerUserID', '3': 8, '4': 1, '5': 12, '10': 'ownerUserID'},
    {'1': 'pts', '3': 9, '4': 1, '5': 3, '10': 'pts'},
    {'1': 'createdAt', '3': 10, '4': 1, '5': 3, '10': 'createdAt'},
    {'1': 'defaultRole', '3': 11, '4': 1, '5': 14, '6': '.iperon.v1.ChatRole', '10': 'defaultRole'},
    {'1': 'username', '3': 12, '4': 1, '5': 9, '10': 'username'},
    {'1': 'joinMode', '3': 13, '4': 1, '5': 14, '6': '.iperon.v1.ChatJoinMode', '10': 'joinMode'},
    {'1': 'historyHidden', '3': 14, '4': 1, '5': 8, '10': 'historyHidden'},
    {'1': 'slowMode', '3': 15, '4': 1, '5': 5, '10': 'slowMode'},
    {'1': 'newcomerMediaDelay', '3': 16, '4': 1, '5': 5, '10': 'newcomerMediaDelay'},
    {'1': 'membersHidden', '3': 17, '4': 1, '5': 8, '10': 'membersHidden'},
    {'1': 'reactionsMode', '3': 18, '4': 1, '5': 14, '6': '.iperon.v1.ChatReactionsMode', '10': 'reactionsMode'},
    {'1': 'reactions', '3': 19, '4': 3, '5': 9, '10': 'reactions'},
    {'1': 'noForwards', '3': 20, '4': 1, '5': 8, '10': 'noForwards'},
    {'1': 'signMessages', '3': 21, '4': 1, '5': 8, '10': 'signMessages'},
    {'1': 'maxReactions', '3': 22, '4': 1, '5': 5, '10': 'maxReactions'},
    {'1': 'commentsEnabled', '3': 23, '4': 1, '5': 8, '10': 'commentsEnabled'},
    {'1': 'commentsTimeLimit', '3': 24, '4': 1, '5': 5, '10': 'commentsTimeLimit'},
    {'1': 'commentsWho', '3': 25, '4': 1, '5': 14, '6': '.iperon.v1.ChatCommentsWho', '10': 'commentsWho'},
    {'1': 'commentsMinSubscription', '3': 26, '4': 1, '5': 5, '10': 'commentsMinSubscription'},
    {'1': 'parentChatID', '3': 27, '4': 1, '5': 12, '10': 'parentChatID'},
    {'1': 'postID', '3': 28, '4': 1, '5': 3, '10': 'postID'},
    {'1': 'commentsCloseDate', '3': 29, '4': 1, '5': 3, '10': 'commentsCloseDate'},
    {'1': 'avatarThumbhash', '3': 30, '4': 1, '5': 9, '10': 'avatarThumbhash'},
    {'1': 'moderationBlocked', '3': 31, '4': 1, '5': 8, '10': 'moderationBlocked'},
    {'1': 'verified', '3': 32, '4': 1, '5': 8, '10': 'verified'},
  ],
};

/// Descriptor for `ChatInfo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatInfoDescriptor =
    $convert.base64Decode('CghDaGF0SW5mbxIWCgZjaGF0SUQYASABKAxSBmNoYXRJRBInCgR0eXBlGAIgASgOMhMuaXBlcm'
        '9uLnYxLkNoYXRUeXBlUgR0eXBlEhQKBXRpdGxlGAMgASgJUgV0aXRsZRIUCgVhYm91dBgEIAEo'
        'CVIFYWJvdXQSIAoLYXZhdGFyQ2RuSUQYBSABKAxSC2F2YXRhckNkbklEEiYKBmF2YXRhchgGIA'
        'EoCzIOLmlwZXJvbi52MS5DRE5SBmF2YXRhchIiCgxtZW1iZXJzQ291bnQYByABKAVSDG1lbWJl'
        'cnNDb3VudBIgCgtvd25lclVzZXJJRBgIIAEoDFILb3duZXJVc2VySUQSEAoDcHRzGAkgASgDUg'
        'NwdHMSHAoJY3JlYXRlZEF0GAogASgDUgljcmVhdGVkQXQSNQoLZGVmYXVsdFJvbGUYCyABKA4y'
        'Ey5pcGVyb24udjEuQ2hhdFJvbGVSC2RlZmF1bHRSb2xlEhoKCHVzZXJuYW1lGAwgASgJUgh1c2'
        'VybmFtZRIzCghqb2luTW9kZRgNIAEoDjIXLmlwZXJvbi52MS5DaGF0Sm9pbk1vZGVSCGpvaW5N'
        'b2RlEiQKDWhpc3RvcnlIaWRkZW4YDiABKAhSDWhpc3RvcnlIaWRkZW4SGgoIc2xvd01vZGUYDy'
        'ABKAVSCHNsb3dNb2RlEi4KEm5ld2NvbWVyTWVkaWFEZWxheRgQIAEoBVISbmV3Y29tZXJNZWRp'
        'YURlbGF5EiQKDW1lbWJlcnNIaWRkZW4YESABKAhSDW1lbWJlcnNIaWRkZW4SQgoNcmVhY3Rpb2'
        '5zTW9kZRgSIAEoDjIcLmlwZXJvbi52MS5DaGF0UmVhY3Rpb25zTW9kZVINcmVhY3Rpb25zTW9k'
        'ZRIcCglyZWFjdGlvbnMYEyADKAlSCXJlYWN0aW9ucxIeCgpub0ZvcndhcmRzGBQgASgIUgpub0'
        'ZvcndhcmRzEiIKDHNpZ25NZXNzYWdlcxgVIAEoCFIMc2lnbk1lc3NhZ2VzEiIKDG1heFJlYWN0'
        'aW9ucxgWIAEoBVIMbWF4UmVhY3Rpb25zEigKD2NvbW1lbnRzRW5hYmxlZBgXIAEoCFIPY29tbW'
        'VudHNFbmFibGVkEiwKEWNvbW1lbnRzVGltZUxpbWl0GBggASgFUhFjb21tZW50c1RpbWVMaW1p'
        'dBI8Cgtjb21tZW50c1dobxgZIAEoDjIaLmlwZXJvbi52MS5DaGF0Q29tbWVudHNXaG9SC2NvbW'
        '1lbnRzV2hvEjgKF2NvbW1lbnRzTWluU3Vic2NyaXB0aW9uGBogASgFUhdjb21tZW50c01pblN1'
        'YnNjcmlwdGlvbhIiCgxwYXJlbnRDaGF0SUQYGyABKAxSDHBhcmVudENoYXRJRBIWCgZwb3N0SU'
        'QYHCABKANSBnBvc3RJRBIsChFjb21tZW50c0Nsb3NlRGF0ZRgdIAEoA1IRY29tbWVudHNDbG9z'
        'ZURhdGUSKAoPYXZhdGFyVGh1bWJoYXNoGB4gASgJUg9hdmF0YXJUaHVtYmhhc2gSLAoRbW9kZX'
        'JhdGlvbkJsb2NrZWQYHyABKAhSEW1vZGVyYXRpb25CbG9ja2VkEhoKCHZlcmlmaWVkGCAgASgI'
        'Ugh2ZXJpZmllZA==');

@$core.Deprecated('Use chatInviteLinkDescriptor instead')
const ChatInviteLink$json = {
  '1': 'ChatInviteLink',
  '2': [
    {'1': 'code', '3': 1, '4': 1, '5': 9, '10': 'code'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
    {'1': 'primary', '3': 3, '4': 1, '5': 8, '10': 'primary'},
    {'1': 'revoked', '3': 4, '4': 1, '5': 8, '10': 'revoked'},
    {'1': 'expireDate', '3': 5, '4': 1, '5': 3, '10': 'expireDate'},
    {'1': 'usageLimit', '3': 6, '4': 1, '5': 5, '10': 'usageLimit'},
    {'1': 'usage', '3': 7, '4': 1, '5': 5, '10': 'usage'},
    {'1': 'requestApproval', '3': 8, '4': 1, '5': 8, '10': 'requestApproval'},
    {'1': 'createdAt', '3': 9, '4': 1, '5': 3, '10': 'createdAt'},
    {'1': 'creatorUserID', '3': 10, '4': 1, '5': 12, '10': 'creatorUserID'},
    {'1': 'pendingCount', '3': 11, '4': 1, '5': 5, '10': 'pendingCount'},
  ],
};

/// Descriptor for `ChatInviteLink`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatInviteLinkDescriptor =
    $convert.base64Decode('Cg5DaGF0SW52aXRlTGluaxISCgRjb2RlGAEgASgJUgRjb2RlEhQKBXRpdGxlGAIgASgJUgV0aX'
        'RsZRIYCgdwcmltYXJ5GAMgASgIUgdwcmltYXJ5EhgKB3Jldm9rZWQYBCABKAhSB3Jldm9rZWQS'
        'HgoKZXhwaXJlRGF0ZRgFIAEoA1IKZXhwaXJlRGF0ZRIeCgp1c2FnZUxpbWl0GAYgASgFUgp1c2'
        'FnZUxpbWl0EhQKBXVzYWdlGAcgASgFUgV1c2FnZRIoCg9yZXF1ZXN0QXBwcm92YWwYCCABKAhS'
        'D3JlcXVlc3RBcHByb3ZhbBIcCgljcmVhdGVkQXQYCSABKANSCWNyZWF0ZWRBdBIkCg1jcmVhdG'
        '9yVXNlcklEGAogASgMUg1jcmVhdG9yVXNlcklEEiIKDHBlbmRpbmdDb3VudBgLIAEoBVIMcGVu'
        'ZGluZ0NvdW50');

@$core.Deprecated('Use chatJoinRequestDescriptor instead')
const ChatJoinRequest$json = {
  '1': 'ChatJoinRequest',
  '2': [
    {'1': 'userID', '3': 1, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'date', '3': 2, '4': 1, '5': 3, '10': 'date'},
    {'1': 'inviteCode', '3': 3, '4': 1, '5': 9, '10': 'inviteCode'},
    {'1': 'inviteTitle', '3': 4, '4': 1, '5': 9, '10': 'inviteTitle'},
  ],
};

/// Descriptor for `ChatJoinRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatJoinRequestDescriptor =
    $convert.base64Decode('Cg9DaGF0Sm9pblJlcXVlc3QSFgoGdXNlcklEGAEgASgMUgZ1c2VySUQSEgoEZGF0ZRgCIAEoA1'
        'IEZGF0ZRIeCgppbnZpdGVDb2RlGAMgASgJUgppbnZpdGVDb2RlEiAKC2ludml0ZVRpdGxlGAQg'
        'ASgJUgtpbnZpdGVUaXRsZQ==');

@$core.Deprecated('Use chatPreviewDescriptor instead')
const ChatPreview$json = {
  '1': 'ChatPreview',
  '2': [
    {'1': 'chat', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatInfo', '10': 'chat'},
    {'1': 'requestNeeded', '3': 2, '4': 1, '5': 8, '10': 'requestNeeded'},
    {'1': 'requested', '3': 3, '4': 1, '5': 8, '10': 'requested'},
    {'1': 'canViewHistory', '3': 4, '4': 1, '5': 8, '10': 'canViewHistory'},
    {'1': 'members', '3': 5, '4': 3, '5': 11, '6': '.iperon.v1.Profile.Response', '10': 'members'},
  ],
};

/// Descriptor for `ChatPreview`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatPreviewDescriptor =
    $convert.base64Decode('CgtDaGF0UHJldmlldxInCgRjaGF0GAEgASgLMhMuaXBlcm9uLnYxLkNoYXRJbmZvUgRjaGF0Ei'
        'QKDXJlcXVlc3ROZWVkZWQYAiABKAhSDXJlcXVlc3ROZWVkZWQSHAoJcmVxdWVzdGVkGAMgASgI'
        'UglyZXF1ZXN0ZWQSJgoOY2FuVmlld0hpc3RvcnkYBCABKAhSDmNhblZpZXdIaXN0b3J5EjUKB2'
        '1lbWJlcnMYBSADKAsyGy5pcGVyb24udjEuUHJvZmlsZS5SZXNwb25zZVIHbWVtYmVycw==');

@$core.Deprecated('Use chatAdminRightsDescriptor instead')
const ChatAdminRights$json = {
  '1': 'ChatAdminRights',
  '2': [
    {'1': 'changeInfo', '3': 1, '4': 1, '5': 8, '10': 'changeInfo'},
    {'1': 'postMessages', '3': 2, '4': 1, '5': 8, '10': 'postMessages'},
    {'1': 'editMessages', '3': 3, '4': 1, '5': 8, '10': 'editMessages'},
    {'1': 'deleteMessages', '3': 4, '4': 1, '5': 8, '10': 'deleteMessages'},
    {'1': 'banUsers', '3': 5, '4': 1, '5': 8, '10': 'banUsers'},
    {'1': 'inviteUsers', '3': 6, '4': 1, '5': 8, '10': 'inviteUsers'},
    {'1': 'pinMessages', '3': 7, '4': 1, '5': 8, '10': 'pinMessages'},
    {'1': 'manageCalls', '3': 8, '4': 1, '5': 8, '10': 'manageCalls'},
    {'1': 'anonymous', '3': 9, '4': 1, '5': 8, '10': 'anonymous'},
    {'1': 'addAdmins', '3': 10, '4': 1, '5': 8, '10': 'addAdmins'},
  ],
};

/// Descriptor for `ChatAdminRights`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatAdminRightsDescriptor =
    $convert.base64Decode('Cg9DaGF0QWRtaW5SaWdodHMSHgoKY2hhbmdlSW5mbxgBIAEoCFIKY2hhbmdlSW5mbxIiCgxwb3'
        'N0TWVzc2FnZXMYAiABKAhSDHBvc3RNZXNzYWdlcxIiCgxlZGl0TWVzc2FnZXMYAyABKAhSDGVk'
        'aXRNZXNzYWdlcxImCg5kZWxldGVNZXNzYWdlcxgEIAEoCFIOZGVsZXRlTWVzc2FnZXMSGgoIYm'
        'FuVXNlcnMYBSABKAhSCGJhblVzZXJzEiAKC2ludml0ZVVzZXJzGAYgASgIUgtpbnZpdGVVc2Vy'
        'cxIgCgtwaW5NZXNzYWdlcxgHIAEoCFILcGluTWVzc2FnZXMSIAoLbWFuYWdlQ2FsbHMYCCABKA'
        'hSC21hbmFnZUNhbGxzEhwKCWFub255bW91cxgJIAEoCFIJYW5vbnltb3VzEhwKCWFkZEFkbWlu'
        'cxgKIAEoCFIJYWRkQWRtaW5z');

@$core.Deprecated('Use chatMemberDescriptor instead')
const ChatMember$json = {
  '1': 'ChatMember',
  '2': [
    {'1': 'userID', '3': 1, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'role', '3': 2, '4': 1, '5': 14, '6': '.iperon.v1.ChatRole', '10': 'role'},
    {'1': 'joinedAt', '3': 3, '4': 1, '5': 3, '10': 'joinedAt'},
    {'1': 'inviterUserID', '3': 4, '4': 1, '5': 12, '10': 'inviterUserID'},
    {'1': 'rights', '3': 5, '4': 1, '5': 11, '6': '.iperon.v1.ChatAdminRights', '10': 'rights'},
    {'1': 'rank', '3': 6, '4': 1, '5': 9, '10': 'rank'},
    {'1': 'promotedByUserID', '3': 7, '4': 1, '5': 12, '10': 'promotedByUserID'},
  ],
};

/// Descriptor for `ChatMember`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatMemberDescriptor =
    $convert.base64Decode('CgpDaGF0TWVtYmVyEhYKBnVzZXJJRBgBIAEoDFIGdXNlcklEEicKBHJvbGUYAiABKA4yEy5pcG'
        'Vyb24udjEuQ2hhdFJvbGVSBHJvbGUSGgoIam9pbmVkQXQYAyABKANSCGpvaW5lZEF0EiQKDWlu'
        'dml0ZXJVc2VySUQYBCABKAxSDWludml0ZXJVc2VySUQSMgoGcmlnaHRzGAUgASgLMhouaXBlcm'
        '9uLnYxLkNoYXRBZG1pblJpZ2h0c1IGcmlnaHRzEhIKBHJhbmsYBiABKAlSBHJhbmsSKgoQcHJv'
        'bW90ZWRCeVVzZXJJRBgHIAEoDFIQcHJvbW90ZWRCeVVzZXJJRA==');

@$core.Deprecated('Use chatBannedMemberDescriptor instead')
const ChatBannedMember$json = {
  '1': 'ChatBannedMember',
  '2': [
    {'1': 'userID', '3': 1, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'bannedByUserID', '3': 2, '4': 1, '5': 12, '10': 'bannedByUserID'},
    {'1': 'date', '3': 3, '4': 1, '5': 3, '10': 'date'},
  ],
};

/// Descriptor for `ChatBannedMember`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatBannedMemberDescriptor =
    $convert.base64Decode('ChBDaGF0QmFubmVkTWVtYmVyEhYKBnVzZXJJRBgBIAEoDFIGdXNlcklEEiYKDmJhbm5lZEJ5VX'
        'NlcklEGAIgASgMUg5iYW5uZWRCeVVzZXJJRBISCgRkYXRlGAMgASgDUgRkYXRl');

@$core.Deprecated('Use messageChatActionDescriptor instead')
const MessageChatAction$json = {
  '1': 'MessageChatAction',
  '2': [
    {'1': 'kind', '3': 1, '4': 1, '5': 14, '6': '.iperon.v1.MessageChatAction.Kind', '10': 'kind'},
    {'1': 'userIDs', '3': 2, '4': 3, '5': 12, '10': 'userIDs'},
    {'1': 'title', '3': 3, '4': 1, '5': 9, '10': 'title'},
  ],
  '4': [MessageChatAction_Kind$json],
};

@$core.Deprecated('Use messageChatActionDescriptor instead')
const MessageChatAction_Kind$json = {
  '1': 'Kind',
  '2': [
    {'1': 'CREATED', '2': 0},
    {'1': 'ADDED', '2': 1},
    {'1': 'JOINED', '2': 2},
    {'1': 'LEFT', '2': 3},
    {'1': 'REMOVED', '2': 4},
    {'1': 'TITLE_CHANGED', '2': 5},
    {'1': 'PHOTO_CHANGED', '2': 6},
    {'1': 'PHOTO_REMOVED', '2': 7},
    {'1': 'OWNER_CHANGED', '2': 8},
  ],
};

/// Descriptor for `MessageChatAction`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageChatActionDescriptor =
    $convert.base64Decode('ChFNZXNzYWdlQ2hhdEFjdGlvbhI1CgRraW5kGAEgASgOMiEuaXBlcm9uLnYxLk1lc3NhZ2VDaG'
        'F0QWN0aW9uLktpbmRSBGtpbmQSGAoHdXNlcklEcxgCIAMoDFIHdXNlcklEcxIUCgV0aXRsZRgD'
        'IAEoCVIFdGl0bGUijQEKBEtpbmQSCwoHQ1JFQVRFRBAAEgkKBUFEREVEEAESCgoGSk9JTkVEEA'
        'ISCAoETEVGVBADEgsKB1JFTU9WRUQQBBIRCg1USVRMRV9DSEFOR0VEEAUSEQoNUEhPVE9fQ0hB'
        'TkdFRBAGEhEKDVBIT1RPX1JFTU9WRUQQBxIRCg1PV05FUl9DSEFOR0VEEAg=');

@$core.Deprecated('Use messageSystemNoticeDescriptor instead')
const MessageSystemNotice$json = {
  '1': 'MessageSystemNotice',
  '2': [
    {'1': 'kind', '3': 1, '4': 1, '5': 14, '6': '.iperon.v1.MessageSystemNotice.Kind', '10': 'kind'},
    {'1': 'sessionID', '3': 2, '4': 1, '5': 12, '10': 'sessionID'},
    {'1': 'deviceModel', '3': 3, '4': 1, '5': 9, '10': 'deviceModel'},
    {'1': 'os', '3': 4, '4': 1, '5': 5, '10': 'os'},
    {'1': 'osVersion', '3': 5, '4': 1, '5': 9, '10': 'osVersion'},
    {'1': 'appVersion', '3': 6, '4': 1, '5': 9, '10': 'appVersion'},
    {'1': 'ip', '3': 7, '4': 1, '5': 9, '10': 'ip'},
    {'1': 'locationEnglish', '3': 8, '4': 1, '5': 9, '10': 'locationEnglish'},
    {'1': 'locationRussian', '3': 9, '4': 1, '5': 9, '10': 'locationRussian'},
    {'1': 'loginMethod', '3': 10, '4': 1, '5': 14, '6': '.iperon.v1.MessageSystemNotice.LoginMethod', '10': 'loginMethod'},
    {'1': 'email', '3': 11, '4': 1, '5': 9, '10': 'email'},
    {'1': 'passkeyLabel', '3': 12, '4': 1, '5': 9, '10': 'passkeyLabel'},
    {'1': 'deletionAfter', '3': 13, '4': 1, '5': 11, '6': '.google.protobuf.Timestamp', '10': 'deletionAfter'},
  ],
  '4': [MessageSystemNotice_Kind$json, MessageSystemNotice_LoginMethod$json],
};

@$core.Deprecated('Use messageSystemNoticeDescriptor instead')
const MessageSystemNotice_Kind$json = {
  '1': 'Kind',
  '2': [
    {'1': 'UNKNOWN', '2': 0},
    {'1': 'NEW_LOGIN', '2': 1},
    {'1': 'CLOUD_PASSWORD_SET', '2': 2},
    {'1': 'CLOUD_PASSWORD_CHANGED', '2': 3},
    {'1': 'CLOUD_PASSWORD_DISABLED', '2': 4},
    {'1': 'CLOUD_PASSWORD_RESET', '2': 5},
    {'1': 'CLOUD_PASSWORD_WRONG', '2': 6},
    {'1': 'RECOVERY_EMAIL_SET', '2': 7},
    {'1': 'PASSKEY_ADDED', '2': 8},
    {'1': 'PASSKEY_REMOVED', '2': 9},
    {'1': 'ACCOUNT_DELETION_SCHEDULED', '2': 10},
    {'1': 'ACCOUNT_DELETION_CANCELLED', '2': 11},
    {'1': 'ACCOUNT_AUTO_DELETE_WARNING', '2': 12},
    {'1': 'ACCOUNT_AUTO_DELETE_EXTENDED', '2': 13},
  ],
};

@$core.Deprecated('Use messageSystemNoticeDescriptor instead')
const MessageSystemNotice_LoginMethod$json = {
  '1': 'LoginMethod',
  '2': [
    {'1': 'LOGIN_METHOD_UNKNOWN', '2': 0},
    {'1': 'CALL_PASSWORD', '2': 1},
    {'1': 'SMS', '2': 2},
    {'1': 'PASSKEY', '2': 3},
    {'1': 'YANDEX', '2': 4},
    {'1': 'VK', '2': 5},
  ],
};

/// Descriptor for `MessageSystemNotice`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageSystemNoticeDescriptor =
    $convert.base64Decode('ChNNZXNzYWdlU3lzdGVtTm90aWNlEjcKBGtpbmQYASABKA4yIy5pcGVyb24udjEuTWVzc2FnZV'
        'N5c3RlbU5vdGljZS5LaW5kUgRraW5kEhwKCXNlc3Npb25JRBgCIAEoDFIJc2Vzc2lvbklEEiAK'
        'C2RldmljZU1vZGVsGAMgASgJUgtkZXZpY2VNb2RlbBIOCgJvcxgEIAEoBVICb3MSHAoJb3NWZX'
        'JzaW9uGAUgASgJUglvc1ZlcnNpb24SHgoKYXBwVmVyc2lvbhgGIAEoCVIKYXBwVmVyc2lvbhIO'
        'CgJpcBgHIAEoCVICaXASKAoPbG9jYXRpb25FbmdsaXNoGAggASgJUg9sb2NhdGlvbkVuZ2xpc2'
        'gSKAoPbG9jYXRpb25SdXNzaWFuGAkgASgJUg9sb2NhdGlvblJ1c3NpYW4STAoLbG9naW5NZXRo'
        'b2QYCiABKA4yKi5pcGVyb24udjEuTWVzc2FnZVN5c3RlbU5vdGljZS5Mb2dpbk1ldGhvZFILbG'
        '9naW5NZXRob2QSFAoFZW1haWwYCyABKAlSBWVtYWlsEiIKDHBhc3NrZXlMYWJlbBgMIAEoCVIM'
        'cGFzc2tleUxhYmVsEkAKDWRlbGV0aW9uQWZ0ZXIYDSABKAsyGi5nb29nbGUucHJvdG9idWYuVG'
        'ltZXN0YW1wUg1kZWxldGlvbkFmdGVyIuoCCgRLaW5kEgsKB1VOS05PV04QABINCglORVdfTE9H'
        'SU4QARIWChJDTE9VRF9QQVNTV09SRF9TRVQQAhIaChZDTE9VRF9QQVNTV09SRF9DSEFOR0VEEA'
        'MSGwoXQ0xPVURfUEFTU1dPUkRfRElTQUJMRUQQBBIYChRDTE9VRF9QQVNTV09SRF9SRVNFVBAF'
        'EhgKFENMT1VEX1BBU1NXT1JEX1dST05HEAYSFgoSUkVDT1ZFUllfRU1BSUxfU0VUEAcSEQoNUE'
        'FTU0tFWV9BRERFRBAIEhMKD1BBU1NLRVlfUkVNT1ZFRBAJEh4KGkFDQ09VTlRfREVMRVRJT05f'
        'U0NIRURVTEVEEAoSHgoaQUNDT1VOVF9ERUxFVElPTl9DQU5DRUxMRUQQCxIfChtBQ0NPVU5UX0'
        'FVVE9fREVMRVRFX1dBUk5JTkcQDBIgChxBQ0NPVU5UX0FVVE9fREVMRVRFX0VYVEVOREVEEA0i'
        'ZAoLTG9naW5NZXRob2QSGAoUTE9HSU5fTUVUSE9EX1VOS05PV04QABIRCg1DQUxMX1BBU1NXT1'
        'JEEAESBwoDU01TEAISCwoHUEFTU0tFWRADEgoKBllBTkRFWBAEEgYKAlZLEAU=');

@$core.Deprecated('Use messageEntityDescriptor instead')
const MessageEntity$json = {
  '1': 'MessageEntity',
  '2': [
    {'1': 'type', '3': 1, '4': 1, '5': 14, '6': '.iperon.v1.MessageEntity.Type', '10': 'type'},
    {'1': 'offset', '3': 2, '4': 1, '5': 5, '10': 'offset'},
    {'1': 'length', '3': 3, '4': 1, '5': 5, '10': 'length'},
    {'1': 'url', '3': 4, '4': 1, '5': 9, '10': 'url'},
    {'1': 'userID', '3': 5, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'expandable', '3': 6, '4': 1, '5': 8, '10': 'expandable'},
  ],
  '4': [MessageEntity_Type$json],
};

@$core.Deprecated('Use messageEntityDescriptor instead')
const MessageEntity_Type$json = {
  '1': 'Type',
  '2': [
    {'1': 'BOLD', '2': 0},
    {'1': 'ITALIC', '2': 1},
    {'1': 'UNDERLINE', '2': 2},
    {'1': 'STRIKE', '2': 3},
    {'1': 'SPOILER', '2': 4},
    {'1': 'CODE', '2': 5},
    {'1': 'PRE', '2': 6},
    {'1': 'TEXT_URL', '2': 7},
    {'1': 'URL', '2': 8},
    {'1': 'MENTION', '2': 9},
    {'1': 'MENTION_NAME', '2': 10},
    {'1': 'HASHTAG', '2': 11},
    {'1': 'EMAIL', '2': 12},
    {'1': 'PHONE', '2': 13},
    {'1': 'BLOCKQUOTE', '2': 14},
  ],
};

/// Descriptor for `MessageEntity`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageEntityDescriptor =
    $convert.base64Decode('Cg1NZXNzYWdlRW50aXR5EjEKBHR5cGUYASABKA4yHS5pcGVyb24udjEuTWVzc2FnZUVudGl0eS'
        '5UeXBlUgR0eXBlEhYKBm9mZnNldBgCIAEoBVIGb2Zmc2V0EhYKBmxlbmd0aBgDIAEoBVIGbGVu'
        'Z3RoEhAKA3VybBgEIAEoCVIDdXJsEhYKBnVzZXJJRBgFIAEoDFIGdXNlcklEEh4KCmV4cGFuZG'
        'FibGUYBiABKAhSCmV4cGFuZGFibGUiwAEKBFR5cGUSCAoEQk9MRBAAEgoKBklUQUxJQxABEg0K'
        'CVVOREVSTElORRACEgoKBlNUUklLRRADEgsKB1NQT0lMRVIQBBIICgRDT0RFEAUSBwoDUFJFEA'
        'YSDAoIVEVYVF9VUkwQBxIHCgNVUkwQCBILCgdNRU5USU9OEAkSEAoMTUVOVElPTl9OQU1FEAoS'
        'CwoHSEFTSFRBRxALEgkKBUVNQUlMEAwSCQoFUEhPTkUQDRIOCgpCTE9DS1FVT1RFEA4=');

@$core.Deprecated('Use messageMediaDescriptor instead')
const MessageMedia$json = {
  '1': 'MessageMedia',
  '2': [
    {'1': 'kind', '3': 1, '4': 1, '5': 14, '6': '.iperon.v1.MessageKind', '10': 'kind'},
    {'1': 'cdnID', '3': 2, '4': 1, '5': 12, '10': 'cdnID'},
    {'1': 'width', '3': 3, '4': 1, '5': 5, '10': 'width'},
    {'1': 'height', '3': 4, '4': 1, '5': 5, '10': 'height'},
    {'1': 'size', '3': 5, '4': 1, '5': 3, '10': 'size'},
    {'1': 'thumbhash', '3': 6, '4': 1, '5': 9, '10': 'thumbhash'},
    {'1': 'spoiler', '3': 7, '4': 1, '5': 8, '10': 'spoiler'},
    {'1': 'duration', '3': 8, '4': 1, '5': 5, '10': 'duration'},
    {'1': 'fileName', '3': 9, '4': 1, '5': 9, '10': 'fileName'},
    {'1': 'mimeType', '3': 10, '4': 1, '5': 9, '10': 'mimeType'},
    {'1': 'waveform', '3': 11, '4': 1, '5': 12, '10': 'waveform'},
    {'1': 'file', '3': 12, '4': 1, '5': 11, '6': '.iperon.v1.CDN', '10': 'file'},
    {'1': 'thumbCdnID', '3': 13, '4': 1, '5': 12, '10': 'thumbCdnID'},
    {'1': 'thumbFile', '3': 14, '4': 1, '5': 11, '6': '.iperon.v1.CDN', '10': 'thumbFile'},
    {'1': 'videoMessageShape', '3': 15, '4': 1, '5': 14, '6': '.iperon.v1.VideoMessageShape', '10': 'videoMessageShape'},
  ],
};

/// Descriptor for `MessageMedia`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageMediaDescriptor =
    $convert.base64Decode('CgxNZXNzYWdlTWVkaWESKgoEa2luZBgBIAEoDjIWLmlwZXJvbi52MS5NZXNzYWdlS2luZFIEa2'
        'luZBIUCgVjZG5JRBgCIAEoDFIFY2RuSUQSFAoFd2lkdGgYAyABKAVSBXdpZHRoEhYKBmhlaWdo'
        'dBgEIAEoBVIGaGVpZ2h0EhIKBHNpemUYBSABKANSBHNpemUSHAoJdGh1bWJoYXNoGAYgASgJUg'
        'l0aHVtYmhhc2gSGAoHc3BvaWxlchgHIAEoCFIHc3BvaWxlchIaCghkdXJhdGlvbhgIIAEoBVII'
        'ZHVyYXRpb24SGgoIZmlsZU5hbWUYCSABKAlSCGZpbGVOYW1lEhoKCG1pbWVUeXBlGAogASgJUg'
        'htaW1lVHlwZRIaCgh3YXZlZm9ybRgLIAEoDFIId2F2ZWZvcm0SIgoEZmlsZRgMIAEoCzIOLmlw'
        'ZXJvbi52MS5DRE5SBGZpbGUSHgoKdGh1bWJDZG5JRBgNIAEoDFIKdGh1bWJDZG5JRBIsCgl0aH'
        'VtYkZpbGUYDiABKAsyDi5pcGVyb24udjEuQ0ROUgl0aHVtYkZpbGUSSgoRdmlkZW9NZXNzYWdl'
        'U2hhcGUYDyABKA4yHC5pcGVyb24udjEuVmlkZW9NZXNzYWdlU2hhcGVSEXZpZGVvTWVzc2FnZV'
        'NoYXBl');

@$core.Deprecated('Use messageReplyToDescriptor instead')
const MessageReplyTo$json = {
  '1': 'MessageReplyTo',
  '2': [
    {'1': 'messageID', '3': 1, '4': 1, '5': 3, '10': 'messageID'},
    {'1': 'quoteText', '3': 2, '4': 1, '5': 9, '10': 'quoteText'},
    {'1': 'quoteEntities', '3': 3, '4': 3, '5': 11, '6': '.iperon.v1.MessageEntity', '10': 'quoteEntities'},
    {'1': 'quoteOffset', '3': 4, '4': 1, '5': 5, '10': 'quoteOffset'},
  ],
};

/// Descriptor for `MessageReplyTo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageReplyToDescriptor =
    $convert.base64Decode('Cg5NZXNzYWdlUmVwbHlUbxIcCgltZXNzYWdlSUQYASABKANSCW1lc3NhZ2VJRBIcCglxdW90ZV'
        'RleHQYAiABKAlSCXF1b3RlVGV4dBI+Cg1xdW90ZUVudGl0aWVzGAMgAygLMhguaXBlcm9uLnYx'
        'Lk1lc3NhZ2VFbnRpdHlSDXF1b3RlRW50aXRpZXMSIAoLcXVvdGVPZmZzZXQYBCABKAVSC3F1b3'
        'RlT2Zmc2V0');

@$core.Deprecated('Use messageForwardDescriptor instead')
const MessageForward$json = {
  '1': 'MessageForward',
  '2': [
    {'1': 'fromUserID', '3': 1, '4': 1, '5': 12, '10': 'fromUserID'},
    {'1': 'fromName', '3': 2, '4': 1, '5': 9, '10': 'fromName'},
    {'1': 'date', '3': 3, '4': 1, '5': 3, '10': 'date'},
    {'1': 'fromChatID', '3': 4, '4': 1, '5': 12, '10': 'fromChatID'},
    {'1': 'fromMessageID', '3': 5, '4': 1, '5': 3, '10': 'fromMessageID'},
    {'1': 'fromSignature', '3': 6, '4': 1, '5': 9, '10': 'fromSignature'},
    {'1': 'fromUsername', '3': 7, '4': 1, '5': 9, '10': 'fromUsername'},
  ],
};

/// Descriptor for `MessageForward`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageForwardDescriptor =
    $convert.base64Decode('Cg5NZXNzYWdlRm9yd2FyZBIeCgpmcm9tVXNlcklEGAEgASgMUgpmcm9tVXNlcklEEhoKCGZyb2'
        '1OYW1lGAIgASgJUghmcm9tTmFtZRISCgRkYXRlGAMgASgDUgRkYXRlEh4KCmZyb21DaGF0SUQY'
        'BCABKAxSCmZyb21DaGF0SUQSJAoNZnJvbU1lc3NhZ2VJRBgFIAEoA1INZnJvbU1lc3NhZ2VJRB'
        'IkCg1mcm9tU2lnbmF0dXJlGAYgASgJUg1mcm9tU2lnbmF0dXJlEiIKDGZyb21Vc2VybmFtZRgH'
        'IAEoCVIMZnJvbVVzZXJuYW1l');

@$core.Deprecated('Use messageCallDescriptor instead')
const MessageCall$json = {
  '1': 'MessageCall',
  '2': [
    {'1': 'callID', '3': 1, '4': 1, '5': 9, '10': 'callID'},
    {'1': 'video', '3': 2, '4': 1, '5': 8, '10': 'video'},
    {'1': 'outcome', '3': 3, '4': 1, '5': 14, '6': '.iperon.v1.MessageCall.Outcome', '10': 'outcome'},
    {'1': 'duration', '3': 4, '4': 1, '5': 5, '10': 'duration'},
  ],
  '4': [MessageCall_Outcome$json],
};

@$core.Deprecated('Use messageCallDescriptor instead')
const MessageCall_Outcome$json = {
  '1': 'Outcome',
  '2': [
    {'1': 'ENDED', '2': 0},
    {'1': 'MISSED', '2': 1},
    {'1': 'DECLINED', '2': 2},
    {'1': 'BUSY', '2': 3},
  ],
};

/// Descriptor for `MessageCall`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageCallDescriptor =
    $convert.base64Decode('CgtNZXNzYWdlQ2FsbBIWCgZjYWxsSUQYASABKAlSBmNhbGxJRBIUCgV2aWRlbxgCIAEoCFIFdm'
        'lkZW8SOAoHb3V0Y29tZRgDIAEoDjIeLmlwZXJvbi52MS5NZXNzYWdlQ2FsbC5PdXRjb21lUgdv'
        'dXRjb21lEhoKCGR1cmF0aW9uGAQgASgFUghkdXJhdGlvbiI4CgdPdXRjb21lEgkKBUVOREVEEA'
        'ASCgoGTUlTU0VEEAESDAoIREVDTElORUQQAhIICgRCVVNZEAM=');

@$core.Deprecated('Use messagePinDescriptor instead')
const MessagePin$json = {
  '1': 'MessagePin',
  '2': [
    {'1': 'messageID', '3': 1, '4': 1, '5': 3, '10': 'messageID'},
  ],
};

/// Descriptor for `MessagePin`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messagePinDescriptor = $convert.base64Decode('CgpNZXNzYWdlUGluEhwKCW1lc3NhZ2VJRBgBIAEoA1IJbWVzc2FnZUlE');

@$core.Deprecated('Use messageTTLChangedDescriptor instead')
const MessageTTLChanged$json = {
  '1': 'MessageTTLChanged',
  '2': [
    {'1': 'period', '3': 1, '4': 1, '5': 5, '10': 'period'},
    {'1': 'auto', '3': 2, '4': 1, '5': 8, '10': 'auto'},
  ],
};

/// Descriptor for `MessageTTLChanged`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageTTLChangedDescriptor =
    $convert.base64Decode('ChFNZXNzYWdlVFRMQ2hhbmdlZBIWCgZwZXJpb2QYASABKAVSBnBlcmlvZBISCgRhdXRvGAIgAS'
        'gIUgRhdXRv');

@$core.Deprecated('Use messageNoForwardsDescriptor instead')
const MessageNoForwards$json = {
  '1': 'MessageNoForwards',
  '2': [
    {'1': 'prevValue', '3': 1, '4': 1, '5': 8, '10': 'prevValue'},
    {'1': 'newValue', '3': 2, '4': 1, '5': 8, '10': 'newValue'},
    {'1': 'requestID', '3': 3, '4': 1, '5': 3, '10': 'requestID'},
  ],
};

/// Descriptor for `MessageNoForwards`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageNoForwardsDescriptor =
    $convert.base64Decode('ChFNZXNzYWdlTm9Gb3J3YXJkcxIcCglwcmV2VmFsdWUYASABKAhSCXByZXZWYWx1ZRIaCghuZX'
        'dWYWx1ZRgCIAEoCFIIbmV3VmFsdWUSHAoJcmVxdWVzdElEGAMgASgDUglyZXF1ZXN0SUQ=');

@$core.Deprecated('Use messageNoForwardsRequestDescriptor instead')
const MessageNoForwardsRequest$json = {
  '1': 'MessageNoForwardsRequest',
  '2': [
    {'1': 'prevValue', '3': 1, '4': 1, '5': 8, '10': 'prevValue'},
    {'1': 'newValue', '3': 2, '4': 1, '5': 8, '10': 'newValue'},
  ],
};

/// Descriptor for `MessageNoForwardsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageNoForwardsRequestDescriptor =
    $convert.base64Decode('ChhNZXNzYWdlTm9Gb3J3YXJkc1JlcXVlc3QSHAoJcHJldlZhbHVlGAEgASgIUglwcmV2VmFsdW'
        'USGgoIbmV3VmFsdWUYAiABKAhSCG5ld1ZhbHVl');

@$core.Deprecated('Use chatTypingDescriptor instead')
const ChatTyping$json = {
  '1': 'ChatTyping',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'userID', '3': 2, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'action', '3': 3, '4': 1, '5': 14, '6': '.iperon.v1.ChatTyping.Action', '10': 'action'},
  ],
  '4': [ChatTyping_Action$json],
};

@$core.Deprecated('Use chatTypingDescriptor instead')
const ChatTyping_Action$json = {
  '1': 'Action',
  '2': [
    {'1': 'CANCEL', '2': 0},
    {'1': 'TYPING', '2': 1},
    {'1': 'RECORD_VOICE', '2': 2},
    {'1': 'UPLOAD_PHOTO', '2': 3},
    {'1': 'UPLOAD_VIDEO', '2': 4},
    {'1': 'UPLOAD_FILE', '2': 5},
    {'1': 'RECORD_VIDEO', '2': 6},
  ],
};

/// Descriptor for `ChatTyping`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatTypingDescriptor =
    $convert.base64Decode('CgpDaGF0VHlwaW5nEhYKBmNoYXRJRBgBIAEoDFIGY2hhdElEEhYKBnVzZXJJRBgCIAEoDFIGdX'
        'NlcklEEjQKBmFjdGlvbhgDIAEoDjIcLmlwZXJvbi52MS5DaGF0VHlwaW5nLkFjdGlvblIGYWN0'
        'aW9uInkKBkFjdGlvbhIKCgZDQU5DRUwQABIKCgZUWVBJTkcQARIQCgxSRUNPUkRfVk9JQ0UQAh'
        'IQCgxVUExPQURfUEhPVE8QAxIQCgxVUExPQURfVklERU8QBBIPCgtVUExPQURfRklMRRAFEhAK'
        'DFJFQ09SRF9WSURFTxAG');

@$core.Deprecated('Use messagePollDescriptor instead')
const MessagePoll$json = {
  '1': 'MessagePoll',
  '2': [
    {'1': 'question', '3': 1, '4': 1, '5': 9, '10': 'question'},
    {'1': 'options', '3': 2, '4': 3, '5': 9, '10': 'options'},
    {'1': 'anonymous', '3': 3, '4': 1, '5': 8, '10': 'anonymous'},
    {'1': 'multiple', '3': 4, '4': 1, '5': 8, '10': 'multiple'},
    {'1': 'quiz', '3': 5, '4': 1, '5': 8, '10': 'quiz'},
    {'1': 'correctOption', '3': 6, '4': 1, '5': 5, '10': 'correctOption'},
    {'1': 'explanation', '3': 7, '4': 1, '5': 9, '10': 'explanation'},
  ],
};

/// Descriptor for `MessagePoll`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messagePollDescriptor =
    $convert.base64Decode('CgtNZXNzYWdlUG9sbBIaCghxdWVzdGlvbhgBIAEoCVIIcXVlc3Rpb24SGAoHb3B0aW9ucxgCIA'
        'MoCVIHb3B0aW9ucxIcCglhbm9ueW1vdXMYAyABKAhSCWFub255bW91cxIaCghtdWx0aXBsZRgE'
        'IAEoCFIIbXVsdGlwbGUSEgoEcXVpehgFIAEoCFIEcXVpehIkCg1jb3JyZWN0T3B0aW9uGAYgAS'
        'gFUg1jb3JyZWN0T3B0aW9uEiAKC2V4cGxhbmF0aW9uGAcgASgJUgtleHBsYW5hdGlvbg==');

@$core.Deprecated('Use pollResultsDescriptor instead')
const PollResults$json = {
  '1': 'PollResults',
  '2': [
    {'1': 'votes', '3': 1, '4': 3, '5': 5, '10': 'votes'},
    {'1': 'chosen', '3': 2, '4': 3, '5': 5, '10': 'chosen'},
    {'1': 'totalVoters', '3': 3, '4': 1, '5': 5, '10': 'totalVoters'},
    {'1': 'closed', '3': 4, '4': 1, '5': 8, '10': 'closed'},
    {'1': 'correctOption', '3': 5, '4': 1, '5': 5, '10': 'correctOption'},
    {'1': 'explanation', '3': 6, '4': 1, '5': 9, '10': 'explanation'},
  ],
};

/// Descriptor for `PollResults`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pollResultsDescriptor =
    $convert.base64Decode('CgtQb2xsUmVzdWx0cxIUCgV2b3RlcxgBIAMoBVIFdm90ZXMSFgoGY2hvc2VuGAIgAygFUgZjaG'
        '9zZW4SIAoLdG90YWxWb3RlcnMYAyABKAVSC3RvdGFsVm90ZXJzEhYKBmNsb3NlZBgEIAEoCFIG'
        'Y2xvc2VkEiQKDWNvcnJlY3RPcHRpb24YBSABKAVSDWNvcnJlY3RPcHRpb24SIAoLZXhwbGFuYX'
        'Rpb24YBiABKAlSC2V4cGxhbmF0aW9u');

@$core.Deprecated('Use messageContentDescriptor instead')
const MessageContent$json = {
  '1': 'MessageContent',
  '2': [
    {'1': 'text', '3': 1, '4': 1, '5': 9, '10': 'text'},
    {'1': 'entities', '3': 2, '4': 3, '5': 11, '6': '.iperon.v1.MessageEntity', '10': 'entities'},
    {'1': 'media', '3': 3, '4': 3, '5': 11, '6': '.iperon.v1.MessageMedia', '10': 'media'},
    {'1': 'replyTo', '3': 4, '4': 1, '5': 11, '6': '.iperon.v1.MessageReplyTo', '10': 'replyTo'},
    {'1': 'forward', '3': 5, '4': 1, '5': 11, '6': '.iperon.v1.MessageForward', '10': 'forward'},
    {'1': 'noLinkPreview', '3': 6, '4': 1, '5': 8, '10': 'noLinkPreview'},
    {'1': 'call', '3': 7, '4': 1, '5': 11, '6': '.iperon.v1.MessageCall', '10': 'call'},
    {'1': 'pin', '3': 8, '4': 1, '5': 11, '6': '.iperon.v1.MessagePin', '10': 'pin'},
    {'1': 'ttlChanged', '3': 9, '4': 1, '5': 11, '6': '.iperon.v1.MessageTTLChanged', '10': 'ttlChanged'},
    {'1': 'noForwards', '3': 10, '4': 1, '5': 11, '6': '.iperon.v1.MessageNoForwards', '10': 'noForwards'},
    {'1': 'noForwardsRequest', '3': 11, '4': 1, '5': 11, '6': '.iperon.v1.MessageNoForwardsRequest', '10': 'noForwardsRequest'},
    {'1': 'chatAction', '3': 12, '4': 1, '5': 11, '6': '.iperon.v1.MessageChatAction', '10': 'chatAction'},
    {'1': 'poll', '3': 13, '4': 1, '5': 11, '6': '.iperon.v1.MessagePoll', '10': 'poll'},
    {'1': 'systemNotice', '3': 14, '4': 1, '5': 11, '6': '.iperon.v1.MessageSystemNotice', '10': 'systemNotice'},
  ],
};

/// Descriptor for `MessageContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageContentDescriptor =
    $convert.base64Decode('Cg5NZXNzYWdlQ29udGVudBISCgR0ZXh0GAEgASgJUgR0ZXh0EjQKCGVudGl0aWVzGAIgAygLMh'
        'guaXBlcm9uLnYxLk1lc3NhZ2VFbnRpdHlSCGVudGl0aWVzEi0KBW1lZGlhGAMgAygLMhcuaXBl'
        'cm9uLnYxLk1lc3NhZ2VNZWRpYVIFbWVkaWESMwoHcmVwbHlUbxgEIAEoCzIZLmlwZXJvbi52MS'
        '5NZXNzYWdlUmVwbHlUb1IHcmVwbHlUbxIzCgdmb3J3YXJkGAUgASgLMhkuaXBlcm9uLnYxLk1l'
        'c3NhZ2VGb3J3YXJkUgdmb3J3YXJkEiQKDW5vTGlua1ByZXZpZXcYBiABKAhSDW5vTGlua1ByZX'
        'ZpZXcSKgoEY2FsbBgHIAEoCzIWLmlwZXJvbi52MS5NZXNzYWdlQ2FsbFIEY2FsbBInCgNwaW4Y'
        'CCABKAsyFS5pcGVyb24udjEuTWVzc2FnZVBpblIDcGluEjwKCnR0bENoYW5nZWQYCSABKAsyHC'
        '5pcGVyb24udjEuTWVzc2FnZVRUTENoYW5nZWRSCnR0bENoYW5nZWQSPAoKbm9Gb3J3YXJkcxgK'
        'IAEoCzIcLmlwZXJvbi52MS5NZXNzYWdlTm9Gb3J3YXJkc1IKbm9Gb3J3YXJkcxJRChFub0Zvcn'
        'dhcmRzUmVxdWVzdBgLIAEoCzIjLmlwZXJvbi52MS5NZXNzYWdlTm9Gb3J3YXJkc1JlcXVlc3RS'
        'EW5vRm9yd2FyZHNSZXF1ZXN0EjwKCmNoYXRBY3Rpb24YDCABKAsyHC5pcGVyb24udjEuTWVzc2'
        'FnZUNoYXRBY3Rpb25SCmNoYXRBY3Rpb24SKgoEcG9sbBgNIAEoCzIWLmlwZXJvbi52MS5NZXNz'
        'YWdlUG9sbFIEcG9sbBJCCgxzeXN0ZW1Ob3RpY2UYDiABKAsyHi5pcGVyb24udjEuTWVzc2FnZV'
        'N5c3RlbU5vdGljZVIMc3lzdGVtTm90aWNl');

@$core.Deprecated('Use messageReactionDescriptor instead')
const MessageReaction$json = {
  '1': 'MessageReaction',
  '2': [
    {'1': 'userID', '3': 1, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'emoji', '3': 2, '4': 1, '5': 9, '10': 'emoji'},
    {'1': 'date', '3': 3, '4': 1, '5': 3, '10': 'date'},
  ],
};

/// Descriptor for `MessageReaction`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageReactionDescriptor =
    $convert.base64Decode('Cg9NZXNzYWdlUmVhY3Rpb24SFgoGdXNlcklEGAEgASgMUgZ1c2VySUQSFAoFZW1vamkYAiABKA'
        'lSBWVtb2ppEhIKBGRhdGUYAyABKANSBGRhdGU=');

@$core.Deprecated('Use reactionCountDescriptor instead')
const ReactionCount$json = {
  '1': 'ReactionCount',
  '2': [
    {'1': 'emoji', '3': 1, '4': 1, '5': 9, '10': 'emoji'},
    {'1': 'count', '3': 2, '4': 1, '5': 5, '10': 'count'},
    {'1': 'chosenOrder', '3': 3, '4': 1, '5': 5, '10': 'chosenOrder'},
  ],
};

/// Descriptor for `ReactionCount`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List reactionCountDescriptor =
    $convert.base64Decode('Cg1SZWFjdGlvbkNvdW50EhQKBWVtb2ppGAEgASgJUgVlbW9qaRIUCgVjb3VudBgCIAEoBVIFY2'
        '91bnQSIAoLY2hvc2VuT3JkZXIYAyABKAVSC2Nob3Nlbk9yZGVy');

@$core.Deprecated('Use messageReactionsDescriptor instead')
const MessageReactions$json = {
  '1': 'MessageReactions',
  '2': [
    {'1': 'reactions', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.MessageReaction', '10': 'reactions'},
    {'1': 'counts', '3': 2, '4': 3, '5': 11, '6': '.iperon.v1.ReactionCount', '10': 'counts'},
  ],
};

/// Descriptor for `MessageReactions`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageReactionsDescriptor =
    $convert.base64Decode('ChBNZXNzYWdlUmVhY3Rpb25zEjgKCXJlYWN0aW9ucxgBIAMoCzIaLmlwZXJvbi52MS5NZXNzYW'
        'dlUmVhY3Rpb25SCXJlYWN0aW9ucxIwCgZjb3VudHMYAiADKAsyGC5pcGVyb24udjEuUmVhY3Rp'
        'b25Db3VudFIGY291bnRz');

@$core.Deprecated('Use chatMessageDescriptor instead')
const ChatMessage$json = {
  '1': 'ChatMessage',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
    {'1': 'fromUserID', '3': 3, '4': 1, '5': 12, '10': 'fromUserID'},
    {'1': 'date', '3': 4, '4': 1, '5': 3, '10': 'date'},
    {'1': 'editDate', '3': 5, '4': 1, '5': 3, '10': 'editDate'},
    {'1': 'content', '3': 6, '4': 1, '5': 11, '6': '.iperon.v1.MessageContent', '10': 'content'},
    {'1': 'mediaUnread', '3': 7, '4': 1, '5': 8, '10': 'mediaUnread'},
    {'1': 'silent', '3': 8, '4': 1, '5': 8, '10': 'silent'},
    {'1': 'randomID', '3': 9, '4': 1, '5': 3, '10': 'randomID'},
    {'1': 'reactions', '3': 10, '4': 1, '5': 11, '6': '.iperon.v1.MessageReactions', '10': 'reactions'},
    {'1': 'reactionsUnread', '3': 11, '4': 1, '5': 8, '10': 'reactionsUnread'},
    {'1': 'ttlPeriod', '3': 12, '4': 1, '5': 5, '10': 'ttlPeriod'},
    {'1': 'mentionUnread', '3': 13, '4': 1, '5': 8, '10': 'mentionUnread'},
    {'1': 'poll', '3': 14, '4': 1, '5': 11, '6': '.iperon.v1.PollResults', '10': 'poll'},
    {'1': 'authorSignature', '3': 15, '4': 1, '5': 9, '10': 'authorSignature'},
    {'1': 'postOut', '3': 16, '4': 1, '5': 8, '10': 'postOut'},
    {'1': 'views', '3': 17, '4': 1, '5': 5, '10': 'views'},
    {'1': 'comments', '3': 18, '4': 1, '5': 11, '6': '.iperon.v1.MessageComments', '10': 'comments'},
  ],
};

/// Descriptor for `ChatMessage`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatMessageDescriptor =
    $convert.base64Decode('CgtDaGF0TWVzc2FnZRIWCgZjaGF0SUQYASABKAxSBmNoYXRJRBIcCgltZXNzYWdlSUQYAiABKA'
        'NSCW1lc3NhZ2VJRBIeCgpmcm9tVXNlcklEGAMgASgMUgpmcm9tVXNlcklEEhIKBGRhdGUYBCAB'
        'KANSBGRhdGUSGgoIZWRpdERhdGUYBSABKANSCGVkaXREYXRlEjMKB2NvbnRlbnQYBiABKAsyGS'
        '5pcGVyb24udjEuTWVzc2FnZUNvbnRlbnRSB2NvbnRlbnQSIAoLbWVkaWFVbnJlYWQYByABKAhS'
        'C21lZGlhVW5yZWFkEhYKBnNpbGVudBgIIAEoCFIGc2lsZW50EhoKCHJhbmRvbUlEGAkgASgDUg'
        'hyYW5kb21JRBI5CglyZWFjdGlvbnMYCiABKAsyGy5pcGVyb24udjEuTWVzc2FnZVJlYWN0aW9u'
        'c1IJcmVhY3Rpb25zEigKD3JlYWN0aW9uc1VucmVhZBgLIAEoCFIPcmVhY3Rpb25zVW5yZWFkEh'
        'wKCXR0bFBlcmlvZBgMIAEoBVIJdHRsUGVyaW9kEiQKDW1lbnRpb25VbnJlYWQYDSABKAhSDW1l'
        'bnRpb25VbnJlYWQSKgoEcG9sbBgOIAEoCzIWLmlwZXJvbi52MS5Qb2xsUmVzdWx0c1IEcG9sbB'
        'IoCg9hdXRob3JTaWduYXR1cmUYDyABKAlSD2F1dGhvclNpZ25hdHVyZRIYCgdwb3N0T3V0GBAg'
        'ASgIUgdwb3N0T3V0EhQKBXZpZXdzGBEgASgFUgV2aWV3cxI2Cghjb21tZW50cxgSIAEoCzIaLm'
        'lwZXJvbi52MS5NZXNzYWdlQ29tbWVudHNSCGNvbW1lbnRz');

@$core.Deprecated('Use threadReplyDescriptor instead')
const ThreadReply$json = {
  '1': 'ThreadReply',
  '2': [
    {'1': 'replyID', '3': 1, '4': 1, '5': 3, '10': 'replyID'},
    {'1': 'message', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.ChatMessage', '10': 'message'},
    {'1': 'channelID', '3': 3, '4': 1, '5': 12, '10': 'channelID'},
    {'1': 'postID', '3': 4, '4': 1, '5': 3, '10': 'postID'},
    {'1': 'mention', '3': 5, '4': 1, '5': 8, '10': 'mention'},
    {'1': 'read', '3': 6, '4': 1, '5': 8, '10': 'read'},
  ],
};

/// Descriptor for `ThreadReply`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List threadReplyDescriptor =
    $convert.base64Decode('CgtUaHJlYWRSZXBseRIYCgdyZXBseUlEGAEgASgDUgdyZXBseUlEEjAKB21lc3NhZ2UYAiABKA'
        'syFi5pcGVyb24udjEuQ2hhdE1lc3NhZ2VSB21lc3NhZ2USHAoJY2hhbm5lbElEGAMgASgMUglj'
        'aGFubmVsSUQSFgoGcG9zdElEGAQgASgDUgZwb3N0SUQSGAoHbWVudGlvbhgFIAEoCFIHbWVudG'
        'lvbhISCgRyZWFkGAYgASgIUgRyZWFk');

@$core.Deprecated('Use messageCommentsDescriptor instead')
const MessageComments$json = {
  '1': 'MessageComments',
  '2': [
    {'1': 'count', '3': 1, '4': 1, '5': 5, '10': 'count'},
    {'1': 'recentUserIDs', '3': 2, '4': 3, '5': 12, '10': 'recentUserIDs'},
    {'1': 'closeDate', '3': 3, '4': 1, '5': 3, '10': 'closeDate'},
    {'1': 'threadChatID', '3': 4, '4': 1, '5': 12, '10': 'threadChatID'},
    {'1': 'readMaxID', '3': 5, '4': 1, '5': 3, '10': 'readMaxID'},
    {'1': 'maxID', '3': 6, '4': 1, '5': 3, '10': 'maxID'},
  ],
};

/// Descriptor for `MessageComments`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageCommentsDescriptor =
    $convert.base64Decode('Cg9NZXNzYWdlQ29tbWVudHMSFAoFY291bnQYASABKAVSBWNvdW50EiQKDXJlY2VudFVzZXJJRH'
        'MYAiADKAxSDXJlY2VudFVzZXJJRHMSHAoJY2xvc2VEYXRlGAMgASgDUgljbG9zZURhdGUSIgoM'
        'dGhyZWFkQ2hhdElEGAQgASgMUgx0aHJlYWRDaGF0SUQSHAoJcmVhZE1heElEGAUgASgDUglyZW'
        'FkTWF4SUQSFAoFbWF4SUQYBiABKANSBW1heElE');

@$core.Deprecated('Use dialogDescriptor instead')
const Dialog$json = {
  '1': 'Dialog',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'type', '3': 2, '4': 1, '5': 14, '6': '.iperon.v1.ChatType', '10': 'type'},
    {'1': 'peerUserID', '3': 3, '4': 1, '5': 12, '10': 'peerUserID'},
    {'1': 'topMessage', '3': 4, '4': 1, '5': 11, '6': '.iperon.v1.ChatMessage', '10': 'topMessage'},
    {'1': 'readInboxMaxID', '3': 5, '4': 1, '5': 3, '10': 'readInboxMaxID'},
    {'1': 'readOutboxMaxID', '3': 6, '4': 1, '5': 3, '10': 'readOutboxMaxID'},
    {'1': 'unreadCount', '3': 7, '4': 1, '5': 5, '10': 'unreadCount'},
    {'1': 'pinned', '3': 8, '4': 1, '5': 8, '10': 'pinned'},
    {'1': 'archived', '3': 9, '4': 1, '5': 8, '10': 'archived'},
    {'1': 'markedUnread', '3': 10, '4': 1, '5': 8, '10': 'markedUnread'},
    {'1': 'mutedUntil', '3': 11, '4': 1, '5': 3, '10': 'mutedUntil'},
    {'1': 'createdAt', '3': 12, '4': 1, '5': 3, '10': 'createdAt'},
    {'1': 'unreadReactionsCount', '3': 13, '4': 1, '5': 5, '10': 'unreadReactionsCount'},
    {'1': 'draft', '3': 14, '4': 1, '5': 9, '10': 'draft'},
    {'1': 'draftDate', '3': 15, '4': 1, '5': 3, '10': 'draftDate'},
    {'1': 'ttlPeriod', '3': 16, '4': 1, '5': 5, '10': 'ttlPeriod'},
    {'1': 'noForwards', '3': 17, '4': 1, '5': 8, '10': 'noForwards'},
    {'1': 'noForwardsMine', '3': 18, '4': 1, '5': 8, '10': 'noForwardsMine'},
    {'1': 'chat', '3': 19, '4': 1, '5': 11, '6': '.iperon.v1.ChatInfo', '10': 'chat'},
    {'1': 'role', '3': 20, '4': 1, '5': 14, '6': '.iperon.v1.ChatRole', '10': 'role'},
    {'1': 'rights', '3': 21, '4': 1, '5': 11, '6': '.iperon.v1.ChatAdminRights', '10': 'rights'},
    {'1': 'rank', '3': 22, '4': 1, '5': 9, '10': 'rank'},
    {'1': 'inviteCode', '3': 23, '4': 1, '5': 9, '10': 'inviteCode'},
    {'1': 'pendingRequests', '3': 24, '4': 1, '5': 5, '10': 'pendingRequests'},
    {'1': 'unreadMentionsCount', '3': 25, '4': 1, '5': 5, '10': 'unreadMentionsCount'},
    {'1': 'slowModeUntil', '3': 26, '4': 1, '5': 3, '10': 'slowModeUntil'},
    {'1': 'joinedAt', '3': 27, '4': 1, '5': 3, '10': 'joinedAt'},
  ],
};

/// Descriptor for `Dialog`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List dialogDescriptor =
    $convert.base64Decode('CgZEaWFsb2cSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSJwoEdHlwZRgCIAEoDjITLmlwZXJvbi'
        '52MS5DaGF0VHlwZVIEdHlwZRIeCgpwZWVyVXNlcklEGAMgASgMUgpwZWVyVXNlcklEEjYKCnRv'
        'cE1lc3NhZ2UYBCABKAsyFi5pcGVyb24udjEuQ2hhdE1lc3NhZ2VSCnRvcE1lc3NhZ2USJgoOcm'
        'VhZEluYm94TWF4SUQYBSABKANSDnJlYWRJbmJveE1heElEEigKD3JlYWRPdXRib3hNYXhJRBgG'
        'IAEoA1IPcmVhZE91dGJveE1heElEEiAKC3VucmVhZENvdW50GAcgASgFUgt1bnJlYWRDb3VudB'
        'IWCgZwaW5uZWQYCCABKAhSBnBpbm5lZBIaCghhcmNoaXZlZBgJIAEoCFIIYXJjaGl2ZWQSIgoM'
        'bWFya2VkVW5yZWFkGAogASgIUgxtYXJrZWRVbnJlYWQSHgoKbXV0ZWRVbnRpbBgLIAEoA1IKbX'
        'V0ZWRVbnRpbBIcCgljcmVhdGVkQXQYDCABKANSCWNyZWF0ZWRBdBIyChR1bnJlYWRSZWFjdGlv'
        'bnNDb3VudBgNIAEoBVIUdW5yZWFkUmVhY3Rpb25zQ291bnQSFAoFZHJhZnQYDiABKAlSBWRyYW'
        'Z0EhwKCWRyYWZ0RGF0ZRgPIAEoA1IJZHJhZnREYXRlEhwKCXR0bFBlcmlvZBgQIAEoBVIJdHRs'
        'UGVyaW9kEh4KCm5vRm9yd2FyZHMYESABKAhSCm5vRm9yd2FyZHMSJgoObm9Gb3J3YXJkc01pbm'
        'UYEiABKAhSDm5vRm9yd2FyZHNNaW5lEicKBGNoYXQYEyABKAsyEy5pcGVyb24udjEuQ2hhdElu'
        'Zm9SBGNoYXQSJwoEcm9sZRgUIAEoDjITLmlwZXJvbi52MS5DaGF0Um9sZVIEcm9sZRIyCgZyaW'
        'dodHMYFSABKAsyGi5pcGVyb24udjEuQ2hhdEFkbWluUmlnaHRzUgZyaWdodHMSEgoEcmFuaxgW'
        'IAEoCVIEcmFuaxIeCgppbnZpdGVDb2RlGBcgASgJUgppbnZpdGVDb2RlEigKD3BlbmRpbmdSZX'
        'F1ZXN0cxgYIAEoBVIPcGVuZGluZ1JlcXVlc3RzEjAKE3VucmVhZE1lbnRpb25zQ291bnQYGSAB'
        'KAVSE3VucmVhZE1lbnRpb25zQ291bnQSJAoNc2xvd01vZGVVbnRpbBgaIAEoA1INc2xvd01vZG'
        'VVbnRpbBIaCghqb2luZWRBdBgbIAEoA1IIam9pbmVkQXQ=');

@$core.Deprecated('Use scheduledMessageDescriptor instead')
const ScheduledMessage$json = {
  '1': 'ScheduledMessage',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'scheduledID', '3': 2, '4': 1, '5': 3, '10': 'scheduledID'},
    {'1': 'date', '3': 3, '4': 1, '5': 3, '10': 'date'},
    {'1': 'content', '3': 4, '4': 1, '5': 11, '6': '.iperon.v1.MessageContent', '10': 'content'},
    {'1': 'silent', '3': 5, '4': 1, '5': 8, '10': 'silent'},
    {'1': 'randomID', '3': 6, '4': 1, '5': 3, '10': 'randomID'},
  ],
};

/// Descriptor for `ScheduledMessage`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List scheduledMessageDescriptor =
    $convert.base64Decode('ChBTY2hlZHVsZWRNZXNzYWdlEhYKBmNoYXRJRBgBIAEoDFIGY2hhdElEEiAKC3NjaGVkdWxlZE'
        'lEGAIgASgDUgtzY2hlZHVsZWRJRBISCgRkYXRlGAMgASgDUgRkYXRlEjMKB2NvbnRlbnQYBCAB'
        'KAsyGS5pcGVyb24udjEuTWVzc2FnZUNvbnRlbnRSB2NvbnRlbnQSFgoGc2lsZW50GAUgASgIUg'
        'ZzaWxlbnQSGgoIcmFuZG9tSUQYBiABKANSCHJhbmRvbUlE');

@$core.Deprecated('Use chatFolderDescriptor instead')
const ChatFolder$json = {
  '1': 'ChatFolder',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 5, '10': 'id'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
    {'1': 'includeContacts', '3': 3, '4': 1, '5': 8, '10': 'includeContacts'},
    {'1': 'includeNonContacts', '3': 4, '4': 1, '5': 8, '10': 'includeNonContacts'},
    {'1': 'includeGroups', '3': 5, '4': 1, '5': 8, '10': 'includeGroups'},
    {'1': 'includeChannels', '3': 6, '4': 1, '5': 8, '10': 'includeChannels'},
    {'1': 'includeCommunities', '3': 7, '4': 1, '5': 8, '10': 'includeCommunities'},
    {'1': 'includeChatIDs', '3': 8, '4': 3, '5': 12, '10': 'includeChatIDs'},
    {'1': 'excludeChatIDs', '3': 9, '4': 3, '5': 12, '10': 'excludeChatIDs'},
    {'1': 'excludeMuted', '3': 10, '4': 1, '5': 8, '10': 'excludeMuted'},
    {'1': 'excludeRead', '3': 11, '4': 1, '5': 8, '10': 'excludeRead'},
  ],
};

/// Descriptor for `ChatFolder`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatFolderDescriptor =
    $convert.base64Decode('CgpDaGF0Rm9sZGVyEg4KAmlkGAEgASgFUgJpZBIUCgV0aXRsZRgCIAEoCVIFdGl0bGUSKAoPaW'
        '5jbHVkZUNvbnRhY3RzGAMgASgIUg9pbmNsdWRlQ29udGFjdHMSLgoSaW5jbHVkZU5vbkNvbnRh'
        'Y3RzGAQgASgIUhJpbmNsdWRlTm9uQ29udGFjdHMSJAoNaW5jbHVkZUdyb3VwcxgFIAEoCFINaW'
        '5jbHVkZUdyb3VwcxIoCg9pbmNsdWRlQ2hhbm5lbHMYBiABKAhSD2luY2x1ZGVDaGFubmVscxIu'
        'ChJpbmNsdWRlQ29tbXVuaXRpZXMYByABKAhSEmluY2x1ZGVDb21tdW5pdGllcxImCg5pbmNsdW'
        'RlQ2hhdElEcxgIIAMoDFIOaW5jbHVkZUNoYXRJRHMSJgoOZXhjbHVkZUNoYXRJRHMYCSADKAxS'
        'DmV4Y2x1ZGVDaGF0SURzEiIKDGV4Y2x1ZGVNdXRlZBgKIAEoCFIMZXhjbHVkZU11dGVkEiAKC2'
        'V4Y2x1ZGVSZWFkGAsgASgIUgtleGNsdWRlUmVhZA==');

@$core.Deprecated('Use chatFoldersDescriptor instead')
const ChatFolders$json = {
  '1': 'ChatFolders',
  '2': [
    {'1': 'folders', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.ChatFolder', '10': 'folders'},
    {'1': 'version', '3': 2, '4': 1, '5': 3, '10': 'version'},
  ],
};

/// Descriptor for `ChatFolders`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatFoldersDescriptor =
    $convert.base64Decode('CgtDaGF0Rm9sZGVycxIvCgdmb2xkZXJzGAEgAygLMhUuaXBlcm9uLnYxLkNoYXRGb2xkZXJSB2'
        'ZvbGRlcnMSGAoHdmVyc2lvbhgCIAEoA1IHdmVyc2lvbg==');

@$core.Deprecated('Use updatesStateDescriptor instead')
const UpdatesState$json = {
  '1': 'UpdatesState',
  '2': [
    {'1': 'pts', '3': 1, '4': 1, '5': 3, '10': 'pts'},
    {'1': 'date', '3': 2, '4': 1, '5': 3, '10': 'date'},
  ],
};

/// Descriptor for `UpdatesState`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updatesStateDescriptor =
    $convert.base64Decode('CgxVcGRhdGVzU3RhdGUSEAoDcHRzGAEgASgDUgNwdHMSEgoEZGF0ZRgCIAEoA1IEZGF0ZQ==');

@$core.Deprecated('Use updateDescriptor instead')
const Update$json = {
  '1': 'Update',
  '2': [
    {'1': 'pts', '3': 1, '4': 1, '5': 3, '10': 'pts'},
    {'1': 'date', '3': 2, '4': 1, '5': 3, '10': 'date'},
    {'1': 'chatPts', '3': 50, '4': 1, '5': 3, '10': 'chatPts'},
    {'1': 'chatID', '3': 51, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'newMessage', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.Update.NewMessage', '9': 0, '10': 'newMessage'},
    {'1': 'editMessage', '3': 4, '4': 1, '5': 11, '6': '.iperon.v1.Update.EditMessage', '9': 0, '10': 'editMessage'},
    {'1': 'deleteMessages', '3': 5, '4': 1, '5': 11, '6': '.iperon.v1.Update.DeleteMessages', '9': 0, '10': 'deleteMessages'},
    {'1': 'readInbox', '3': 6, '4': 1, '5': 11, '6': '.iperon.v1.Update.ReadInbox', '9': 0, '10': 'readInbox'},
    {'1': 'readOutbox', '3': 7, '4': 1, '5': 11, '6': '.iperon.v1.Update.ReadOutbox', '9': 0, '10': 'readOutbox'},
    {'1': 'readContents', '3': 8, '4': 1, '5': 11, '6': '.iperon.v1.Update.ReadContents', '9': 0, '10': 'readContents'},
    {'1': 'dialogSettings', '3': 9, '4': 1, '5': 11, '6': '.iperon.v1.Update.DialogSettings', '9': 0, '10': 'dialogSettings'},
    {'1': 'dialogDeleted', '3': 10, '4': 1, '5': 11, '6': '.iperon.v1.Update.DialogDeleted', '9': 0, '10': 'dialogDeleted'},
    {'1': 'pinnedMessages', '3': 11, '4': 1, '5': 11, '6': '.iperon.v1.Update.PinnedMessages', '9': 0, '10': 'pinnedMessages'},
    {'1': 'messageReactions', '3': 12, '4': 1, '5': 11, '6': '.iperon.v1.Update.MessageReactionsChanged', '9': 0, '10': 'messageReactions'},
    {'1': 'readReactions', '3': 13, '4': 1, '5': 11, '6': '.iperon.v1.Update.ReadReactions', '9': 0, '10': 'readReactions'},
    {'1': 'folders', '3': 14, '4': 1, '5': 11, '6': '.iperon.v1.ChatFolders', '9': 0, '10': 'folders'},
    {'1': 'scheduledMessage', '3': 15, '4': 1, '5': 11, '6': '.iperon.v1.Update.ScheduledMessageChanged', '9': 0, '10': 'scheduledMessage'},
    {'1': 'scheduledDeleted', '3': 16, '4': 1, '5': 11, '6': '.iperon.v1.Update.ScheduledDeleted', '9': 0, '10': 'scheduledDeleted'},
    {'1': 'chatInfo', '3': 17, '4': 1, '5': 11, '6': '.iperon.v1.Update.ChatInfoChanged', '9': 0, '10': 'chatInfo'},
    {'1': 'chatMembers', '3': 18, '4': 1, '5': 11, '6': '.iperon.v1.Update.ChatMembersChanged', '9': 0, '10': 'chatMembers'},
    {'1': 'dialogNew', '3': 19, '4': 1, '5': 11, '6': '.iperon.v1.Update.DialogNew', '9': 0, '10': 'dialogNew'},
    {'1': 'joinRequests', '3': 20, '4': 1, '5': 11, '6': '.iperon.v1.Update.JoinRequestsChanged', '9': 0, '10': 'joinRequests'},
    {'1': 'mentions', '3': 21, '4': 1, '5': 11, '6': '.iperon.v1.Update.MentionsChanged', '9': 0, '10': 'mentions'},
    {'1': 'messagePoll', '3': 22, '4': 1, '5': 11, '6': '.iperon.v1.Update.MessagePollChanged', '9': 0, '10': 'messagePoll'},
    {'1': 'postComments', '3': 23, '4': 1, '5': 11, '6': '.iperon.v1.Update.PostCommentsChanged', '9': 0, '10': 'postComments'},
    {'1': 'replies', '3': 24, '4': 1, '5': 11, '6': '.iperon.v1.Update.RepliesChanged', '9': 0, '10': 'replies'},
  ],
  '3': [
    Update_NewMessage$json,
    Update_EditMessage$json,
    Update_DeleteMessages$json,
    Update_ReadInbox$json,
    Update_ReadOutbox$json,
    Update_ReadContents$json,
    Update_DialogSettings$json,
    Update_DialogDeleted$json,
    Update_PinnedMessages$json,
    Update_MessageReactionsChanged$json,
    Update_ReadReactions$json,
    Update_ScheduledMessageChanged$json,
    Update_ScheduledDeleted$json,
    Update_ChatInfoChanged$json,
    Update_ChatMembersChanged$json,
    Update_JoinRequestsChanged$json,
    Update_MentionsChanged$json,
    Update_MessagePollChanged$json,
    Update_DialogNew$json,
    Update_RepliesChanged$json,
    Update_PostCommentsChanged$json
  ],
  '8': [
    {'1': 'update'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_NewMessage$json = {
  '1': 'NewMessage',
  '2': [
    {'1': 'message', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatMessage', '10': 'message'},
    {'1': 'dialog', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.Dialog', '10': 'dialog'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_EditMessage$json = {
  '1': 'EditMessage',
  '2': [
    {'1': 'message', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatMessage', '10': 'message'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_DeleteMessages$json = {
  '1': 'DeleteMessages',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageIDs', '3': 2, '4': 3, '5': 3, '10': 'messageIDs'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_ReadInbox$json = {
  '1': 'ReadInbox',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'maxID', '3': 2, '4': 1, '5': 3, '10': 'maxID'},
    {'1': 'unreadCount', '3': 3, '4': 1, '5': 5, '10': 'unreadCount'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_ReadOutbox$json = {
  '1': 'ReadOutbox',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'maxID', '3': 2, '4': 1, '5': 3, '10': 'maxID'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_ReadContents$json = {
  '1': 'ReadContents',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageIDs', '3': 2, '4': 3, '5': 3, '10': 'messageIDs'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_DialogSettings$json = {
  '1': 'DialogSettings',
  '2': [
    {'1': 'dialog', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Dialog', '10': 'dialog'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_DialogDeleted$json = {
  '1': 'DialogDeleted',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_PinnedMessages$json = {
  '1': 'PinnedMessages',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageIDs', '3': 2, '4': 3, '5': 3, '10': 'messageIDs'},
    {'1': 'pinned', '3': 3, '4': 1, '5': 8, '10': 'pinned'},
    {'1': 'shared', '3': 4, '4': 1, '5': 8, '10': 'shared'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_MessageReactionsChanged$json = {
  '1': 'MessageReactionsChanged',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
    {'1': 'reactions', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.MessageReactions', '10': 'reactions'},
    {'1': 'unreadReactionsCount', '3': 4, '4': 1, '5': 5, '10': 'unreadReactionsCount'},
    {'1': 'reactionsUnread', '3': 5, '4': 1, '5': 8, '10': 'reactionsUnread'},
    {'1': 'actorUserID', '3': 6, '4': 1, '5': 12, '10': 'actorUserID'},
    {'1': 'actorEmojis', '3': 7, '4': 3, '5': 9, '10': 'actorEmojis'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_ReadReactions$json = {
  '1': 'ReadReactions',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageIDs', '3': 2, '4': 3, '5': 3, '10': 'messageIDs'},
    {'1': 'unreadReactionsCount', '3': 3, '4': 1, '5': 5, '10': 'unreadReactionsCount'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_ScheduledMessageChanged$json = {
  '1': 'ScheduledMessageChanged',
  '2': [
    {'1': 'message', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ScheduledMessage', '10': 'message'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_ScheduledDeleted$json = {
  '1': 'ScheduledDeleted',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'scheduledIDs', '3': 2, '4': 3, '5': 3, '10': 'scheduledIDs'},
    {'1': 'reason', '3': 3, '4': 1, '5': 14, '6': '.iperon.v1.Update.ScheduledDeleted.Reason', '10': 'reason'},
  ],
  '4': [Update_ScheduledDeleted_Reason$json],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_ScheduledDeleted_Reason$json = {
  '1': 'Reason',
  '2': [
    {'1': 'DELETED', '2': 0},
    {'1': 'SENT', '2': 1},
    {'1': 'FAILED', '2': 2},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_ChatInfoChanged$json = {
  '1': 'ChatInfoChanged',
  '2': [
    {'1': 'chat', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatInfo', '10': 'chat'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_ChatMembersChanged$json = {
  '1': 'ChatMembersChanged',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'added', '3': 2, '4': 3, '5': 11, '6': '.iperon.v1.ChatMember', '10': 'added'},
    {'1': 'removedUserIDs', '3': 3, '4': 3, '5': 12, '10': 'removedUserIDs'},
    {'1': 'membersCount', '3': 4, '4': 1, '5': 5, '10': 'membersCount'},
    {'1': 'updated', '3': 5, '4': 3, '5': 11, '6': '.iperon.v1.ChatMember', '10': 'updated'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_JoinRequestsChanged$json = {
  '1': 'JoinRequestsChanged',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'pendingCount', '3': 2, '4': 1, '5': 5, '10': 'pendingCount'},
    {'1': 'recentUserIDs', '3': 3, '4': 3, '5': 12, '10': 'recentUserIDs'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_MentionsChanged$json = {
  '1': 'MentionsChanged',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageIDs', '3': 2, '4': 3, '5': 3, '10': 'messageIDs'},
    {'1': 'unread', '3': 3, '4': 1, '5': 8, '10': 'unread'},
    {'1': 'unreadMentionsCount', '3': 4, '4': 1, '5': 5, '10': 'unreadMentionsCount'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_MessagePollChanged$json = {
  '1': 'MessagePollChanged',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
    {'1': 'results', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.PollResults', '10': 'results'},
    {'1': 'actorUserID', '3': 4, '4': 1, '5': 12, '10': 'actorUserID'},
    {'1': 'actorOptions', '3': 5, '4': 3, '5': 5, '10': 'actorOptions'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_DialogNew$json = {
  '1': 'DialogNew',
  '2': [
    {'1': 'dialog', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Dialog', '10': 'dialog'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_RepliesChanged$json = {
  '1': 'RepliesChanged',
  '2': [
    {'1': 'reply', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ThreadReply', '10': 'reply'},
    {'1': 'readMaxID', '3': 2, '4': 1, '5': 3, '10': 'readMaxID'},
    {'1': 'deletedIDs', '3': 3, '4': 3, '5': 3, '10': 'deletedIDs'},
    {'1': 'unreadCount', '3': 4, '4': 1, '5': 5, '10': 'unreadCount'},
    {'1': 'readIDs', '3': 5, '4': 3, '5': 3, '10': 'readIDs'},
  ],
};

@$core.Deprecated('Use updateDescriptor instead')
const Update_PostCommentsChanged$json = {
  '1': 'PostCommentsChanged',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'postID', '3': 2, '4': 1, '5': 3, '10': 'postID'},
    {'1': 'comments', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.MessageComments', '10': 'comments'},
  ],
};

/// Descriptor for `Update`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updateDescriptor =
    $convert.base64Decode('CgZVcGRhdGUSEAoDcHRzGAEgASgDUgNwdHMSEgoEZGF0ZRgCIAEoA1IEZGF0ZRIYCgdjaGF0UH'
        'RzGDIgASgDUgdjaGF0UHRzEhYKBmNoYXRJRBgzIAEoDFIGY2hhdElEEj4KCm5ld01lc3NhZ2UY'
        'AyABKAsyHC5pcGVyb24udjEuVXBkYXRlLk5ld01lc3NhZ2VIAFIKbmV3TWVzc2FnZRJBCgtlZG'
        'l0TWVzc2FnZRgEIAEoCzIdLmlwZXJvbi52MS5VcGRhdGUuRWRpdE1lc3NhZ2VIAFILZWRpdE1l'
        'c3NhZ2USSgoOZGVsZXRlTWVzc2FnZXMYBSABKAsyIC5pcGVyb24udjEuVXBkYXRlLkRlbGV0ZU'
        '1lc3NhZ2VzSABSDmRlbGV0ZU1lc3NhZ2VzEjsKCXJlYWRJbmJveBgGIAEoCzIbLmlwZXJvbi52'
        'MS5VcGRhdGUuUmVhZEluYm94SABSCXJlYWRJbmJveBI+CgpyZWFkT3V0Ym94GAcgASgLMhwuaX'
        'Blcm9uLnYxLlVwZGF0ZS5SZWFkT3V0Ym94SABSCnJlYWRPdXRib3gSRAoMcmVhZENvbnRlbnRz'
        'GAggASgLMh4uaXBlcm9uLnYxLlVwZGF0ZS5SZWFkQ29udGVudHNIAFIMcmVhZENvbnRlbnRzEk'
        'oKDmRpYWxvZ1NldHRpbmdzGAkgASgLMiAuaXBlcm9uLnYxLlVwZGF0ZS5EaWFsb2dTZXR0aW5n'
        'c0gAUg5kaWFsb2dTZXR0aW5ncxJHCg1kaWFsb2dEZWxldGVkGAogASgLMh8uaXBlcm9uLnYxLl'
        'VwZGF0ZS5EaWFsb2dEZWxldGVkSABSDWRpYWxvZ0RlbGV0ZWQSSgoOcGlubmVkTWVzc2FnZXMY'
        'CyABKAsyIC5pcGVyb24udjEuVXBkYXRlLlBpbm5lZE1lc3NhZ2VzSABSDnBpbm5lZE1lc3NhZ2'
        'VzElcKEG1lc3NhZ2VSZWFjdGlvbnMYDCABKAsyKS5pcGVyb24udjEuVXBkYXRlLk1lc3NhZ2VS'
        'ZWFjdGlvbnNDaGFuZ2VkSABSEG1lc3NhZ2VSZWFjdGlvbnMSRwoNcmVhZFJlYWN0aW9ucxgNIA'
        'EoCzIfLmlwZXJvbi52MS5VcGRhdGUuUmVhZFJlYWN0aW9uc0gAUg1yZWFkUmVhY3Rpb25zEjIK'
        'B2ZvbGRlcnMYDiABKAsyFi5pcGVyb24udjEuQ2hhdEZvbGRlcnNIAFIHZm9sZGVycxJXChBzY2'
        'hlZHVsZWRNZXNzYWdlGA8gASgLMikuaXBlcm9uLnYxLlVwZGF0ZS5TY2hlZHVsZWRNZXNzYWdl'
        'Q2hhbmdlZEgAUhBzY2hlZHVsZWRNZXNzYWdlElAKEHNjaGVkdWxlZERlbGV0ZWQYECABKAsyIi'
        '5pcGVyb24udjEuVXBkYXRlLlNjaGVkdWxlZERlbGV0ZWRIAFIQc2NoZWR1bGVkRGVsZXRlZBI/'
        'CghjaGF0SW5mbxgRIAEoCzIhLmlwZXJvbi52MS5VcGRhdGUuQ2hhdEluZm9DaGFuZ2VkSABSCG'
        'NoYXRJbmZvEkgKC2NoYXRNZW1iZXJzGBIgASgLMiQuaXBlcm9uLnYxLlVwZGF0ZS5DaGF0TWVt'
        'YmVyc0NoYW5nZWRIAFILY2hhdE1lbWJlcnMSOwoJZGlhbG9nTmV3GBMgASgLMhsuaXBlcm9uLn'
        'YxLlVwZGF0ZS5EaWFsb2dOZXdIAFIJZGlhbG9nTmV3EksKDGpvaW5SZXF1ZXN0cxgUIAEoCzIl'
        'LmlwZXJvbi52MS5VcGRhdGUuSm9pblJlcXVlc3RzQ2hhbmdlZEgAUgxqb2luUmVxdWVzdHMSPw'
        'oIbWVudGlvbnMYFSABKAsyIS5pcGVyb24udjEuVXBkYXRlLk1lbnRpb25zQ2hhbmdlZEgAUght'
        'ZW50aW9ucxJICgttZXNzYWdlUG9sbBgWIAEoCzIkLmlwZXJvbi52MS5VcGRhdGUuTWVzc2FnZV'
        'BvbGxDaGFuZ2VkSABSC21lc3NhZ2VQb2xsEksKDHBvc3RDb21tZW50cxgXIAEoCzIlLmlwZXJv'
        'bi52MS5VcGRhdGUuUG9zdENvbW1lbnRzQ2hhbmdlZEgAUgxwb3N0Q29tbWVudHMSPAoHcmVwbG'
        'llcxgYIAEoCzIgLmlwZXJvbi52MS5VcGRhdGUuUmVwbGllc0NoYW5nZWRIAFIHcmVwbGllcxpp'
        'CgpOZXdNZXNzYWdlEjAKB21lc3NhZ2UYASABKAsyFi5pcGVyb24udjEuQ2hhdE1lc3NhZ2VSB2'
        '1lc3NhZ2USKQoGZGlhbG9nGAIgASgLMhEuaXBlcm9uLnYxLkRpYWxvZ1IGZGlhbG9nGj8KC0Vk'
        'aXRNZXNzYWdlEjAKB21lc3NhZ2UYASABKAsyFi5pcGVyb24udjEuQ2hhdE1lc3NhZ2VSB21lc3'
        'NhZ2UaSAoORGVsZXRlTWVzc2FnZXMSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSHgoKbWVzc2Fn'
        'ZUlEcxgCIAMoA1IKbWVzc2FnZUlEcxpbCglSZWFkSW5ib3gSFgoGY2hhdElEGAEgASgMUgZjaG'
        'F0SUQSFAoFbWF4SUQYAiABKANSBW1heElEEiAKC3VucmVhZENvdW50GAMgASgFUgt1bnJlYWRD'
        'b3VudBo6CgpSZWFkT3V0Ym94EhYKBmNoYXRJRBgBIAEoDFIGY2hhdElEEhQKBW1heElEGAIgAS'
        'gDUgVtYXhJRBpGCgxSZWFkQ29udGVudHMSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSHgoKbWVz'
        'c2FnZUlEcxgCIAMoA1IKbWVzc2FnZUlEcxo7Cg5EaWFsb2dTZXR0aW5ncxIpCgZkaWFsb2cYAS'
        'ABKAsyES5pcGVyb24udjEuRGlhbG9nUgZkaWFsb2caJwoNRGlhbG9nRGVsZXRlZBIWCgZjaGF0'
        'SUQYASABKAxSBmNoYXRJRBp4Cg5QaW5uZWRNZXNzYWdlcxIWCgZjaGF0SUQYASABKAxSBmNoYX'
        'RJRBIeCgptZXNzYWdlSURzGAIgAygDUgptZXNzYWdlSURzEhYKBnBpbm5lZBgDIAEoCFIGcGlu'
        'bmVkEhYKBnNoYXJlZBgEIAEoCFIGc2hhcmVkGqwCChdNZXNzYWdlUmVhY3Rpb25zQ2hhbmdlZB'
        'IWCgZjaGF0SUQYASABKAxSBmNoYXRJRBIcCgltZXNzYWdlSUQYAiABKANSCW1lc3NhZ2VJRBI5'
        'CglyZWFjdGlvbnMYAyABKAsyGy5pcGVyb24udjEuTWVzc2FnZVJlYWN0aW9uc1IJcmVhY3Rpb2'
        '5zEjIKFHVucmVhZFJlYWN0aW9uc0NvdW50GAQgASgFUhR1bnJlYWRSZWFjdGlvbnNDb3VudBIo'
        'Cg9yZWFjdGlvbnNVbnJlYWQYBSABKAhSD3JlYWN0aW9uc1VucmVhZBIgCgthY3RvclVzZXJJRB'
        'gGIAEoDFILYWN0b3JVc2VySUQSIAoLYWN0b3JFbW9qaXMYByADKAlSC2FjdG9yRW1vamlzGnsK'
        'DVJlYWRSZWFjdGlvbnMSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSHgoKbWVzc2FnZUlEcxgCIA'
        'MoA1IKbWVzc2FnZUlEcxIyChR1bnJlYWRSZWFjdGlvbnNDb3VudBgDIAEoBVIUdW5yZWFkUmVh'
        'Y3Rpb25zQ291bnQaUAoXU2NoZWR1bGVkTWVzc2FnZUNoYW5nZWQSNQoHbWVzc2FnZRgBIAEoCz'
        'IbLmlwZXJvbi52MS5TY2hlZHVsZWRNZXNzYWdlUgdtZXNzYWdlGr4BChBTY2hlZHVsZWREZWxl'
        'dGVkEhYKBmNoYXRJRBgBIAEoDFIGY2hhdElEEiIKDHNjaGVkdWxlZElEcxgCIAMoA1IMc2NoZW'
        'R1bGVkSURzEkEKBnJlYXNvbhgDIAEoDjIpLmlwZXJvbi52MS5VcGRhdGUuU2NoZWR1bGVkRGVs'
        'ZXRlZC5SZWFzb25SBnJlYXNvbiIrCgZSZWFzb24SCwoHREVMRVRFRBAAEggKBFNFTlQQARIKCg'
        'ZGQUlMRUQQAho6Cg9DaGF0SW5mb0NoYW5nZWQSJwoEY2hhdBgBIAEoCzITLmlwZXJvbi52MS5D'
        'aGF0SW5mb1IEY2hhdBrWAQoSQ2hhdE1lbWJlcnNDaGFuZ2VkEhYKBmNoYXRJRBgBIAEoDFIGY2'
        'hhdElEEisKBWFkZGVkGAIgAygLMhUuaXBlcm9uLnYxLkNoYXRNZW1iZXJSBWFkZGVkEiYKDnJl'
        'bW92ZWRVc2VySURzGAMgAygMUg5yZW1vdmVkVXNlcklEcxIiCgxtZW1iZXJzQ291bnQYBCABKA'
        'VSDG1lbWJlcnNDb3VudBIvCgd1cGRhdGVkGAUgAygLMhUuaXBlcm9uLnYxLkNoYXRNZW1iZXJS'
        'B3VwZGF0ZWQadwoTSm9pblJlcXVlc3RzQ2hhbmdlZBIWCgZjaGF0SUQYASABKAxSBmNoYXRJRB'
        'IiCgxwZW5kaW5nQ291bnQYAiABKAVSDHBlbmRpbmdDb3VudBIkCg1yZWNlbnRVc2VySURzGAMg'
        'AygMUg1yZWNlbnRVc2VySURzGpMBCg9NZW50aW9uc0NoYW5nZWQSFgoGY2hhdElEGAEgASgMUg'
        'ZjaGF0SUQSHgoKbWVzc2FnZUlEcxgCIAMoA1IKbWVzc2FnZUlEcxIWCgZ1bnJlYWQYAyABKAhS'
        'BnVucmVhZBIwChN1bnJlYWRNZW50aW9uc0NvdW50GAQgASgFUhN1bnJlYWRNZW50aW9uc0NvdW'
        '50GsIBChJNZXNzYWdlUG9sbENoYW5nZWQSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSHAoJbWVz'
        'c2FnZUlEGAIgASgDUgltZXNzYWdlSUQSMAoHcmVzdWx0cxgDIAEoCzIWLmlwZXJvbi52MS5Qb2'
        'xsUmVzdWx0c1IHcmVzdWx0cxIgCgthY3RvclVzZXJJRBgEIAEoDFILYWN0b3JVc2VySUQSIgoM'
        'YWN0b3JPcHRpb25zGAUgAygFUgxhY3Rvck9wdGlvbnMaNgoJRGlhbG9nTmV3EikKBmRpYWxvZx'
        'gBIAEoCzIRLmlwZXJvbi52MS5EaWFsb2dSBmRpYWxvZxq4AQoOUmVwbGllc0NoYW5nZWQSLAoF'
        'cmVwbHkYASABKAsyFi5pcGVyb24udjEuVGhyZWFkUmVwbHlSBXJlcGx5EhwKCXJlYWRNYXhJRB'
        'gCIAEoA1IJcmVhZE1heElEEh4KCmRlbGV0ZWRJRHMYAyADKANSCmRlbGV0ZWRJRHMSIAoLdW5y'
        'ZWFkQ291bnQYBCABKAVSC3VucmVhZENvdW50EhgKB3JlYWRJRHMYBSADKANSB3JlYWRJRHMafQ'
        'oTUG9zdENvbW1lbnRzQ2hhbmdlZBIWCgZjaGF0SUQYASABKAxSBmNoYXRJRBIWCgZwb3N0SUQY'
        'AiABKANSBnBvc3RJRBI2Cghjb21tZW50cxgDIAEoCzIaLmlwZXJvbi52MS5NZXNzYWdlQ29tbW'
        'VudHNSCGNvbW1lbnRzQggKBnVwZGF0ZQ==');

@$core.Deprecated('Use updatesDescriptor instead')
const Updates$json = {
  '1': 'Updates',
  '2': [
    {'1': 'updates', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.Update', '10': 'updates'},
    {'1': 'state', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.UpdatesState', '10': 'state'},
  ],
};

/// Descriptor for `Updates`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updatesDescriptor =
    $convert.base64Decode('CgdVcGRhdGVzEisKB3VwZGF0ZXMYASADKAsyES5pcGVyb24udjEuVXBkYXRlUgd1cGRhdGVzEi'
        '0KBXN0YXRlGAIgASgLMhcuaXBlcm9uLnYxLlVwZGF0ZXNTdGF0ZVIFc3RhdGU=');

@$core.Deprecated('Use chatsDescriptor instead')
const Chats$json = {
  '1': 'Chats',
  '3': [
    Chats_List$json,
    Chats_ListResult$json,
    Chats_OpenPrivate$json,
    Chats_OpenPrivateResult$json,
    Chats_ReadHistory$json,
    Chats_ReadHistoryResult$json,
    Chats_SetDialog$json,
    Chats_SetDialogResult$json,
    Chats_DeleteDialog$json,
    Chats_DeleteDialogResult$json,
    Chats_ReadDate$json,
    Chats_ReadDateResult$json,
    Chats_CanWrite$json,
    Chats_CanWriteResult$json,
    Chats_SaveDraft$json,
    Chats_SaveDraftResult$json,
    Chats_GetFolders$json,
    Chats_GetFoldersResult$json,
    Chats_SaveFolder$json,
    Chats_SaveFolderResult$json,
    Chats_DeleteFolder$json,
    Chats_DeleteFolderResult$json,
    Chats_ReorderFolders$json,
    Chats_ReorderFoldersResult$json,
    Chats_ResolveUsername$json,
    Chats_ResolveUsernameResult$json,
    Chats_SetTTL$json,
    Chats_SetTTLResult$json,
    Chats_SetNoForwards$json,
    Chats_SetNoForwardsResult$json,
    Chats_SearchUsers$json,
    Chats_SearchUsersResult$json,
    Chats_SearchChats$json,
    Chats_FoundChat$json,
    Chats_Watch$json,
    Chats_WatchResult$json,
    Chats_SearchChatsResult$json,
    Chats_CreateGroup$json,
    Chats_CreateGroupResult$json,
    Chats_EditChat$json,
    Chats_ChatReactionsSettings$json,
    Chats_EditChatResult$json,
    Chats_AddMembers$json,
    Chats_AddMembersResult$json,
    Chats_LeaveChat$json,
    Chats_LeaveChatResult$json,
    Chats_DeleteChat$json,
    Chats_DeleteChatResult$json,
    Chats_Members$json,
    Chats_MembersResult$json,
    Chats_GetChatsState$json,
    Chats_ChatPts$json,
    Chats_GetChatsStateResult$json,
    Chats_GetChatDifference$json,
    Chats_GetChatDifferenceResult$json,
    Chats_SetMemberRole$json,
    Chats_SetMemberRoleResult$json,
    Chats_RemoveMember$json,
    Chats_RemoveMemberResult$json,
    Chats_Banned$json,
    Chats_BannedResult$json,
    Chats_Unban$json,
    Chats_UnbanResult$json,
    Chats_SetAdmin$json,
    Chats_SetAdminResult$json,
    Chats_RemoveAdmin$json,
    Chats_RemoveAdminResult$json,
    Chats_TransferOwnership$json,
    Chats_TransferOwnershipResult$json,
    Chats_CheckUsername$json,
    Chats_CheckUsernameResult$json,
    Chats_ResolveLink$json,
    Chats_ResolveLinkResult$json,
    Chats_JoinChat$json,
    Chats_JoinChatResult$json,
    Chats_InviteLinks$json,
    Chats_InviteLinksResult$json,
    Chats_CreateInviteLink$json,
    Chats_CreateInviteLinkResult$json,
    Chats_EditInviteLink$json,
    Chats_EditInviteLinkResult$json,
    Chats_RevokeInviteLink$json,
    Chats_RevokeInviteLinkResult$json,
    Chats_DeleteRevokedInviteLinks$json,
    Chats_DeleteRevokedInviteLinksResult$json,
    Chats_JoinRequests$json,
    Chats_JoinRequestsResult$json,
    Chats_AnswerJoinRequest$json,
    Chats_AnswerJoinRequestResult$json,
    Chats_Request$json,
    Chats_Response$json
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_List$json = {
  '1': 'List',
  '2': [
    {'1': 'offsetDate', '3': 1, '4': 1, '5': 3, '10': 'offsetDate'},
    {'1': 'offsetChatID', '3': 2, '4': 1, '5': 12, '10': 'offsetChatID'},
    {'1': 'limit', '3': 3, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ListResult$json = {
  '1': 'ListResult',
  '2': [
    {'1': 'dialogs', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.Dialog', '10': 'dialogs'},
    {'1': 'hasMore', '3': 2, '4': 1, '5': 8, '10': 'hasMore'},
    {'1': 'state', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.UpdatesState', '10': 'state'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_OpenPrivate$json = {
  '1': 'OpenPrivate',
  '2': [
    {'1': 'userID', '3': 1, '4': 1, '5': 12, '10': 'userID'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_OpenPrivateResult$json = {
  '1': 'OpenPrivateResult',
  '2': [
    {'1': 'dialog', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Dialog', '10': 'dialog'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ReadHistory$json = {
  '1': 'ReadHistory',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'maxID', '3': 2, '4': 1, '5': 3, '10': 'maxID'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ReadHistoryResult$json = {
  '1': 'ReadHistoryResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SetDialog$json = {
  '1': 'SetDialog',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'pinned', '3': 2, '4': 1, '5': 8, '9': 0, '10': 'pinned', '17': true},
    {'1': 'archived', '3': 3, '4': 1, '5': 8, '9': 1, '10': 'archived', '17': true},
    {'1': 'markedUnread', '3': 4, '4': 1, '5': 8, '9': 2, '10': 'markedUnread', '17': true},
    {'1': 'mutedUntil', '3': 5, '4': 1, '5': 3, '9': 3, '10': 'mutedUntil', '17': true},
  ],
  '8': [
    {'1': '_pinned'},
    {'1': '_archived'},
    {'1': '_markedUnread'},
    {'1': '_mutedUntil'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SetDialogResult$json = {
  '1': 'SetDialogResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_DeleteDialog$json = {
  '1': 'DeleteDialog',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'forEveryone', '3': 2, '4': 1, '5': 8, '10': 'forEveryone'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_DeleteDialogResult$json = {
  '1': 'DeleteDialogResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ReadDate$json = {
  '1': 'ReadDate',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ReadDateResult$json = {
  '1': 'ReadDateResult',
  '2': [
    {'1': 'status', '3': 1, '4': 1, '5': 14, '6': '.iperon.v1.Chats.ReadDateResult.Status', '10': 'status'},
    {'1': 'date', '3': 2, '4': 1, '5': 3, '10': 'date'},
  ],
  '4': [Chats_ReadDateResult_Status$json],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ReadDateResult_Status$json = {
  '1': 'Status',
  '2': [
    {'1': 'READ', '2': 0},
    {'1': 'NOT_READ', '2': 1},
    {'1': 'HIDDEN', '2': 2},
    {'1': 'UNAVAILABLE', '2': 3},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_CanWrite$json = {
  '1': 'CanWrite',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_CanWriteResult$json = {
  '1': 'CanWriteResult',
  '2': [
    {'1': 'allowed', '3': 1, '4': 1, '5': 8, '10': 'allowed'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SaveDraft$json = {
  '1': 'SaveDraft',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'text', '3': 2, '4': 1, '5': 9, '10': 'text'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SaveDraftResult$json = {
  '1': 'SaveDraftResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_GetFolders$json = {
  '1': 'GetFolders',
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_GetFoldersResult$json = {
  '1': 'GetFoldersResult',
  '2': [
    {'1': 'folders', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatFolders', '10': 'folders'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SaveFolder$json = {
  '1': 'SaveFolder',
  '2': [
    {'1': 'folder', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatFolder', '10': 'folder'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SaveFolderResult$json = {
  '1': 'SaveFolderResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
    {'1': 'id', '3': 2, '4': 1, '5': 5, '10': 'id'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_DeleteFolder$json = {
  '1': 'DeleteFolder',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 5, '10': 'id'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_DeleteFolderResult$json = {
  '1': 'DeleteFolderResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ReorderFolders$json = {
  '1': 'ReorderFolders',
  '2': [
    {'1': 'ids', '3': 1, '4': 3, '5': 5, '10': 'ids'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ReorderFoldersResult$json = {
  '1': 'ReorderFoldersResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ResolveUsername$json = {
  '1': 'ResolveUsername',
  '2': [
    {'1': 'username', '3': 1, '4': 1, '5': 9, '10': 'username'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ResolveUsernameResult$json = {
  '1': 'ResolveUsernameResult',
  '2': [
    {'1': 'dialog', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Dialog', '10': 'dialog'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SetTTL$json = {
  '1': 'SetTTL',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'period', '3': 2, '4': 1, '5': 5, '10': 'period'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SetTTLResult$json = {
  '1': 'SetTTLResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SetNoForwards$json = {
  '1': 'SetNoForwards',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'enabled', '3': 2, '4': 1, '5': 8, '10': 'enabled'},
    {'1': 'requestID', '3': 3, '4': 1, '5': 3, '10': 'requestID'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SetNoForwardsResult$json = {
  '1': 'SetNoForwardsResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SearchUsers$json = {
  '1': 'SearchUsers',
  '2': [
    {'1': 'query', '3': 1, '4': 1, '5': 9, '10': 'query'},
    {'1': 'limit', '3': 2, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SearchUsersResult$json = {
  '1': 'SearchUsersResult',
  '2': [
    {'1': 'profiles', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.Profile.Response', '10': 'profiles'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SearchChats$json = {
  '1': 'SearchChats',
  '2': [
    {'1': 'query', '3': 1, '4': 1, '5': 9, '10': 'query'},
    {'1': 'limit', '3': 2, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_FoundChat$json = {
  '1': 'FoundChat',
  '2': [
    {'1': 'chat', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatInfo', '10': 'chat'},
    {'1': 'member', '3': 2, '4': 1, '5': 8, '10': 'member'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_Watch$json = {
  '1': 'Watch',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'on', '3': 2, '4': 1, '5': 8, '10': 'on'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_WatchResult$json = {
  '1': 'WatchResult',
  '2': [
    {'1': 'chat', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatInfo', '10': 'chat'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SearchChatsResult$json = {
  '1': 'SearchChatsResult',
  '2': [
    {'1': 'chats', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.Chats.FoundChat', '10': 'chats'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_CreateGroup$json = {
  '1': 'CreateGroup',
  '2': [
    {'1': 'title', '3': 1, '4': 1, '5': 9, '10': 'title'},
    {'1': 'about', '3': 2, '4': 1, '5': 9, '10': 'about'},
    {'1': 'memberUserIDs', '3': 3, '4': 3, '5': 12, '10': 'memberUserIDs'},
    {'1': 'avatarCdnID', '3': 4, '4': 1, '5': 12, '10': 'avatarCdnID'},
    {'1': 'randomID', '3': 5, '4': 1, '5': 3, '10': 'randomID'},
    {'1': 'username', '3': 6, '4': 1, '5': 9, '10': 'username'},
    {'1': 'joinMode', '3': 7, '4': 1, '5': 14, '6': '.iperon.v1.ChatJoinMode', '10': 'joinMode'},
    {'1': 'historyHidden', '3': 8, '4': 1, '5': 8, '10': 'historyHidden'},
    {'1': 'channel', '3': 9, '4': 1, '5': 8, '10': 'channel'},
    {'1': 'commentsEnabled', '3': 10, '4': 1, '5': 8, '10': 'commentsEnabled'},
    {'1': 'commentsTimeLimit', '3': 11, '4': 1, '5': 5, '10': 'commentsTimeLimit'},
    {'1': 'commentsWho', '3': 12, '4': 1, '5': 14, '6': '.iperon.v1.ChatCommentsWho', '10': 'commentsWho'},
    {'1': 'commentsMinSubscription', '3': 13, '4': 1, '5': 5, '10': 'commentsMinSubscription'},
    {'1': 'avatarThumbhash', '3': 14, '4': 1, '5': 9, '10': 'avatarThumbhash'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_CreateGroupResult$json = {
  '1': 'CreateGroupResult',
  '2': [
    {'1': 'dialog', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Dialog', '10': 'dialog'},
    {'1': 'restrictedUserIDs', '3': 2, '4': 3, '5': 12, '10': 'restrictedUserIDs'},
    {'1': 'updates', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_EditChat$json = {
  '1': 'EditChat',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'title', '17': true},
    {'1': 'about', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'about', '17': true},
    {'1': 'avatarCdnID', '3': 4, '4': 1, '5': 12, '9': 2, '10': 'avatarCdnID', '17': true},
    {'1': 'defaultRole', '3': 5, '4': 1, '5': 14, '6': '.iperon.v1.ChatRole', '9': 3, '10': 'defaultRole', '17': true},
    {'1': 'username', '3': 6, '4': 1, '5': 9, '9': 4, '10': 'username', '17': true},
    {'1': 'joinMode', '3': 7, '4': 1, '5': 14, '6': '.iperon.v1.ChatJoinMode', '9': 5, '10': 'joinMode', '17': true},
    {'1': 'historyHidden', '3': 8, '4': 1, '5': 8, '9': 6, '10': 'historyHidden', '17': true},
    {'1': 'slowMode', '3': 9, '4': 1, '5': 5, '9': 7, '10': 'slowMode', '17': true},
    {'1': 'newcomerMediaDelay', '3': 10, '4': 1, '5': 5, '9': 8, '10': 'newcomerMediaDelay', '17': true},
    {'1': 'membersHidden', '3': 11, '4': 1, '5': 8, '9': 9, '10': 'membersHidden', '17': true},
    {'1': 'reactions', '3': 12, '4': 1, '5': 11, '6': '.iperon.v1.Chats.ChatReactionsSettings', '9': 10, '10': 'reactions', '17': true},
    {'1': 'noForwards', '3': 13, '4': 1, '5': 8, '9': 11, '10': 'noForwards', '17': true},
    {'1': 'signMessages', '3': 14, '4': 1, '5': 8, '9': 12, '10': 'signMessages', '17': true},
    {'1': 'commentsEnabled', '3': 15, '4': 1, '5': 8, '9': 13, '10': 'commentsEnabled', '17': true},
    {'1': 'commentsTimeLimit', '3': 16, '4': 1, '5': 5, '9': 14, '10': 'commentsTimeLimit', '17': true},
    {'1': 'commentsWho', '3': 17, '4': 1, '5': 14, '6': '.iperon.v1.ChatCommentsWho', '9': 15, '10': 'commentsWho', '17': true},
    {'1': 'commentsMinSubscription', '3': 18, '4': 1, '5': 5, '9': 16, '10': 'commentsMinSubscription', '17': true},
    {'1': 'avatarThumbhash', '3': 19, '4': 1, '5': 9, '9': 17, '10': 'avatarThumbhash', '17': true},
  ],
  '8': [
    {'1': '_title'},
    {'1': '_about'},
    {'1': '_avatarCdnID'},
    {'1': '_defaultRole'},
    {'1': '_username'},
    {'1': '_joinMode'},
    {'1': '_historyHidden'},
    {'1': '_slowMode'},
    {'1': '_newcomerMediaDelay'},
    {'1': '_membersHidden'},
    {'1': '_reactions'},
    {'1': '_noForwards'},
    {'1': '_signMessages'},
    {'1': '_commentsEnabled'},
    {'1': '_commentsTimeLimit'},
    {'1': '_commentsWho'},
    {'1': '_commentsMinSubscription'},
    {'1': '_avatarThumbhash'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ChatReactionsSettings$json = {
  '1': 'ChatReactionsSettings',
  '2': [
    {'1': 'mode', '3': 1, '4': 1, '5': 14, '6': '.iperon.v1.ChatReactionsMode', '10': 'mode'},
    {'1': 'emojis', '3': 2, '4': 3, '5': 9, '10': 'emojis'},
    {'1': 'maxReactions', '3': 3, '4': 1, '5': 5, '10': 'maxReactions'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_EditChatResult$json = {
  '1': 'EditChatResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_AddMembers$json = {
  '1': 'AddMembers',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'userIDs', '3': 2, '4': 3, '5': 12, '10': 'userIDs'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_AddMembersResult$json = {
  '1': 'AddMembersResult',
  '2': [
    {'1': 'restrictedUserIDs', '3': 1, '4': 3, '5': 12, '10': 'restrictedUserIDs'},
    {'1': 'updates', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_LeaveChat$json = {
  '1': 'LeaveChat',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_LeaveChatResult$json = {
  '1': 'LeaveChatResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_DeleteChat$json = {
  '1': 'DeleteChat',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_DeleteChatResult$json = {
  '1': 'DeleteChatResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_Members$json = {
  '1': 'Members',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'offset', '3': 2, '4': 1, '5': 12, '10': 'offset'},
    {'1': 'limit', '3': 3, '4': 1, '5': 5, '10': 'limit'},
    {'1': 'query', '3': 4, '4': 1, '5': 9, '10': 'query'},
    {'1': 'admins', '3': 5, '4': 1, '5': 8, '10': 'admins'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_MembersResult$json = {
  '1': 'MembersResult',
  '2': [
    {'1': 'members', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.ChatMember', '10': 'members'},
    {'1': 'profiles', '3': 2, '4': 3, '5': 11, '6': '.iperon.v1.Profile.Response', '10': 'profiles'},
    {'1': 'nextOffset', '3': 3, '4': 1, '5': 12, '10': 'nextOffset'},
    {'1': 'total', '3': 4, '4': 1, '5': 5, '10': 'total'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_GetChatsState$json = {
  '1': 'GetChatsState',
  '2': [
    {'1': 'chats', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.Chats.ChatPts', '10': 'chats'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ChatPts$json = {
  '1': 'ChatPts',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'pts', '3': 2, '4': 1, '5': 3, '10': 'pts'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_GetChatsStateResult$json = {
  '1': 'GetChatsStateResult',
  '2': [
    {'1': 'changed', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.Chats.ChatPts', '10': 'changed'},
    {'1': 'gone', '3': 2, '4': 3, '5': 12, '10': 'gone'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_GetChatDifference$json = {
  '1': 'GetChatDifference',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'pts', '3': 2, '4': 1, '5': 3, '10': 'pts'},
    {'1': 'limit', '3': 3, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_GetChatDifferenceResult$json = {
  '1': 'GetChatDifferenceResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.Update', '10': 'updates'},
    {'1': 'pts', '3': 2, '4': 1, '5': 3, '10': 'pts'},
    {'1': 'hasMore', '3': 3, '4': 1, '5': 8, '10': 'hasMore'},
    {'1': 'tooLong', '3': 4, '4': 1, '5': 8, '10': 'tooLong'},
    {'1': 'dialog', '3': 5, '4': 1, '5': 11, '6': '.iperon.v1.Dialog', '10': 'dialog'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SetMemberRole$json = {
  '1': 'SetMemberRole',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'userID', '3': 2, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'role', '3': 3, '4': 1, '5': 14, '6': '.iperon.v1.ChatRole', '10': 'role'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SetMemberRoleResult$json = {
  '1': 'SetMemberRoleResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_RemoveMember$json = {
  '1': 'RemoveMember',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'userID', '3': 2, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'ban', '3': 3, '4': 1, '5': 8, '10': 'ban'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_RemoveMemberResult$json = {
  '1': 'RemoveMemberResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_Banned$json = {
  '1': 'Banned',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'offset', '3': 2, '4': 1, '5': 12, '10': 'offset'},
    {'1': 'limit', '3': 3, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_BannedResult$json = {
  '1': 'BannedResult',
  '2': [
    {'1': 'banned', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.ChatBannedMember', '10': 'banned'},
    {'1': 'profiles', '3': 2, '4': 3, '5': 11, '6': '.iperon.v1.Profile.Response', '10': 'profiles'},
    {'1': 'nextOffset', '3': 3, '4': 1, '5': 12, '10': 'nextOffset'},
    {'1': 'total', '3': 4, '4': 1, '5': 5, '10': 'total'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_Unban$json = {
  '1': 'Unban',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'userID', '3': 2, '4': 1, '5': 12, '10': 'userID'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_UnbanResult$json = {
  '1': 'UnbanResult',
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SetAdmin$json = {
  '1': 'SetAdmin',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'userID', '3': 2, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'rights', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.ChatAdminRights', '10': 'rights'},
    {'1': 'rank', '3': 4, '4': 1, '5': 9, '10': 'rank'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_SetAdminResult$json = {
  '1': 'SetAdminResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_RemoveAdmin$json = {
  '1': 'RemoveAdmin',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'userID', '3': 2, '4': 1, '5': 12, '10': 'userID'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_RemoveAdminResult$json = {
  '1': 'RemoveAdminResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_TransferOwnership$json = {
  '1': 'TransferOwnership',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'userID', '3': 2, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'token', '3': 4, '4': 1, '5': 12, '10': 'token'},
  ],
  '9': [
    {'1': 3, '2': 4},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_TransferOwnershipResult$json = {
  '1': 'TransferOwnershipResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_CheckUsername$json = {
  '1': 'CheckUsername',
  '2': [
    {'1': 'username', '3': 1, '4': 1, '5': 9, '10': 'username'},
    {'1': 'exceptChatID', '3': 2, '4': 1, '5': 12, '10': 'exceptChatID'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_CheckUsernameResult$json = {
  '1': 'CheckUsernameResult',
  '2': [
    {'1': 'available', '3': 1, '4': 1, '5': 8, '10': 'available'},
    {'1': 'invalid', '3': 2, '4': 1, '5': 8, '10': 'invalid'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ResolveLink$json = {
  '1': 'ResolveLink',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_ResolveLinkResult$json = {
  '1': 'ResolveLinkResult',
  '2': [
    {'1': 'dialog', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Dialog', '10': 'dialog'},
    {'1': 'preview', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.ChatPreview', '10': 'preview'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_JoinChat$json = {
  '1': 'JoinChat',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_JoinChatResult$json = {
  '1': 'JoinChatResult',
  '2': [
    {'1': 'dialog', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Dialog', '10': 'dialog'},
    {'1': 'requested', '3': 2, '4': 1, '5': 8, '10': 'requested'},
    {'1': 'updates', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_InviteLinks$json = {
  '1': 'InviteLinks',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_InviteLinksResult$json = {
  '1': 'InviteLinksResult',
  '2': [
    {'1': 'links', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.ChatInviteLink', '10': 'links'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_CreateInviteLink$json = {
  '1': 'CreateInviteLink',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
    {'1': 'expireDate', '3': 3, '4': 1, '5': 3, '10': 'expireDate'},
    {'1': 'usageLimit', '3': 4, '4': 1, '5': 5, '10': 'usageLimit'},
    {'1': 'requestApproval', '3': 5, '4': 1, '5': 8, '10': 'requestApproval'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_CreateInviteLinkResult$json = {
  '1': 'CreateInviteLinkResult',
  '2': [
    {'1': 'link', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatInviteLink', '10': 'link'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_EditInviteLink$json = {
  '1': 'EditInviteLink',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'code', '3': 2, '4': 1, '5': 9, '10': 'code'},
    {'1': 'title', '3': 3, '4': 1, '5': 9, '10': 'title'},
    {'1': 'expireDate', '3': 4, '4': 1, '5': 3, '10': 'expireDate'},
    {'1': 'usageLimit', '3': 5, '4': 1, '5': 5, '10': 'usageLimit'},
    {'1': 'requestApproval', '3': 6, '4': 1, '5': 8, '10': 'requestApproval'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_EditInviteLinkResult$json = {
  '1': 'EditInviteLinkResult',
  '2': [
    {'1': 'link', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatInviteLink', '10': 'link'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_RevokeInviteLink$json = {
  '1': 'RevokeInviteLink',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'code', '3': 2, '4': 1, '5': 9, '10': 'code'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_RevokeInviteLinkResult$json = {
  '1': 'RevokeInviteLinkResult',
  '2': [
    {'1': 'revoked', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatInviteLink', '10': 'revoked'},
    {'1': 'primary', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.ChatInviteLink', '10': 'primary'},
    {'1': 'updates', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_DeleteRevokedInviteLinks$json = {
  '1': 'DeleteRevokedInviteLinks',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_DeleteRevokedInviteLinksResult$json = {
  '1': 'DeleteRevokedInviteLinksResult',
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_JoinRequests$json = {
  '1': 'JoinRequests',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'offset', '3': 2, '4': 1, '5': 12, '10': 'offset'},
    {'1': 'limit', '3': 3, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_JoinRequestsResult$json = {
  '1': 'JoinRequestsResult',
  '2': [
    {'1': 'requests', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.ChatJoinRequest', '10': 'requests'},
    {'1': 'profiles', '3': 2, '4': 3, '5': 11, '6': '.iperon.v1.Profile.Response', '10': 'profiles'},
    {'1': 'nextOffset', '3': 3, '4': 1, '5': 12, '10': 'nextOffset'},
    {'1': 'total', '3': 4, '4': 1, '5': 5, '10': 'total'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_AnswerJoinRequest$json = {
  '1': 'AnswerJoinRequest',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'userID', '3': 2, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'approve', '3': 3, '4': 1, '5': 8, '10': 'approve'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_AnswerJoinRequestResult$json = {
  '1': 'AnswerJoinRequestResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_Request$json = {
  '1': 'Request',
  '2': [
    {'1': 'list', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Chats.List', '9': 0, '10': 'list'},
    {'1': 'openPrivate', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.Chats.OpenPrivate', '9': 0, '10': 'openPrivate'},
    {'1': 'readHistory', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.Chats.ReadHistory', '9': 0, '10': 'readHistory'},
    {'1': 'setDialog', '3': 4, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SetDialog', '9': 0, '10': 'setDialog'},
    {'1': 'deleteDialog', '3': 5, '4': 1, '5': 11, '6': '.iperon.v1.Chats.DeleteDialog', '9': 0, '10': 'deleteDialog'},
    {'1': 'readDate', '3': 6, '4': 1, '5': 11, '6': '.iperon.v1.Chats.ReadDate', '9': 0, '10': 'readDate'},
    {'1': 'canWrite', '3': 7, '4': 1, '5': 11, '6': '.iperon.v1.Chats.CanWrite', '9': 0, '10': 'canWrite'},
    {'1': 'saveDraft', '3': 8, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SaveDraft', '9': 0, '10': 'saveDraft'},
    {'1': 'getFolders', '3': 9, '4': 1, '5': 11, '6': '.iperon.v1.Chats.GetFolders', '9': 0, '10': 'getFolders'},
    {'1': 'saveFolder', '3': 10, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SaveFolder', '9': 0, '10': 'saveFolder'},
    {'1': 'deleteFolder', '3': 11, '4': 1, '5': 11, '6': '.iperon.v1.Chats.DeleteFolder', '9': 0, '10': 'deleteFolder'},
    {'1': 'reorderFolders', '3': 12, '4': 1, '5': 11, '6': '.iperon.v1.Chats.ReorderFolders', '9': 0, '10': 'reorderFolders'},
    {'1': 'resolveUsername', '3': 13, '4': 1, '5': 11, '6': '.iperon.v1.Chats.ResolveUsername', '9': 0, '10': 'resolveUsername'},
    {'1': 'setTTL', '3': 14, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SetTTL', '9': 0, '10': 'setTTL'},
    {'1': 'setNoForwards', '3': 15, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SetNoForwards', '9': 0, '10': 'setNoForwards'},
    {'1': 'searchUsers', '3': 16, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SearchUsers', '9': 0, '10': 'searchUsers'},
    {'1': 'createGroup', '3': 17, '4': 1, '5': 11, '6': '.iperon.v1.Chats.CreateGroup', '9': 0, '10': 'createGroup'},
    {'1': 'editChat', '3': 18, '4': 1, '5': 11, '6': '.iperon.v1.Chats.EditChat', '9': 0, '10': 'editChat'},
    {'1': 'addMembers', '3': 19, '4': 1, '5': 11, '6': '.iperon.v1.Chats.AddMembers', '9': 0, '10': 'addMembers'},
    {'1': 'leaveChat', '3': 20, '4': 1, '5': 11, '6': '.iperon.v1.Chats.LeaveChat', '9': 0, '10': 'leaveChat'},
    {'1': 'deleteChat', '3': 21, '4': 1, '5': 11, '6': '.iperon.v1.Chats.DeleteChat', '9': 0, '10': 'deleteChat'},
    {'1': 'members', '3': 22, '4': 1, '5': 11, '6': '.iperon.v1.Chats.Members', '9': 0, '10': 'members'},
    {'1': 'getChatsState', '3': 23, '4': 1, '5': 11, '6': '.iperon.v1.Chats.GetChatsState', '9': 0, '10': 'getChatsState'},
    {'1': 'getChatDifference', '3': 24, '4': 1, '5': 11, '6': '.iperon.v1.Chats.GetChatDifference', '9': 0, '10': 'getChatDifference'},
    {'1': 'setMemberRole', '3': 25, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SetMemberRole', '9': 0, '10': 'setMemberRole'},
    {'1': 'removeMember', '3': 26, '4': 1, '5': 11, '6': '.iperon.v1.Chats.RemoveMember', '9': 0, '10': 'removeMember'},
    {'1': 'banned', '3': 27, '4': 1, '5': 11, '6': '.iperon.v1.Chats.Banned', '9': 0, '10': 'banned'},
    {'1': 'unban', '3': 28, '4': 1, '5': 11, '6': '.iperon.v1.Chats.Unban', '9': 0, '10': 'unban'},
    {'1': 'setAdmin', '3': 29, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SetAdmin', '9': 0, '10': 'setAdmin'},
    {'1': 'removeAdmin', '3': 30, '4': 1, '5': 11, '6': '.iperon.v1.Chats.RemoveAdmin', '9': 0, '10': 'removeAdmin'},
    {'1': 'transferOwnership', '3': 31, '4': 1, '5': 11, '6': '.iperon.v1.Chats.TransferOwnership', '9': 0, '10': 'transferOwnership'},
    {'1': 'checkUsername', '3': 32, '4': 1, '5': 11, '6': '.iperon.v1.Chats.CheckUsername', '9': 0, '10': 'checkUsername'},
    {'1': 'resolveLink', '3': 33, '4': 1, '5': 11, '6': '.iperon.v1.Chats.ResolveLink', '9': 0, '10': 'resolveLink'},
    {'1': 'joinChat', '3': 34, '4': 1, '5': 11, '6': '.iperon.v1.Chats.JoinChat', '9': 0, '10': 'joinChat'},
    {'1': 'inviteLinks', '3': 35, '4': 1, '5': 11, '6': '.iperon.v1.Chats.InviteLinks', '9': 0, '10': 'inviteLinks'},
    {'1': 'createInviteLink', '3': 36, '4': 1, '5': 11, '6': '.iperon.v1.Chats.CreateInviteLink', '9': 0, '10': 'createInviteLink'},
    {'1': 'editInviteLink', '3': 37, '4': 1, '5': 11, '6': '.iperon.v1.Chats.EditInviteLink', '9': 0, '10': 'editInviteLink'},
    {'1': 'revokeInviteLink', '3': 38, '4': 1, '5': 11, '6': '.iperon.v1.Chats.RevokeInviteLink', '9': 0, '10': 'revokeInviteLink'},
    {
      '1': 'deleteRevokedInviteLinks',
      '3': 39,
      '4': 1,
      '5': 11,
      '6': '.iperon.v1.Chats.DeleteRevokedInviteLinks',
      '9': 0,
      '10': 'deleteRevokedInviteLinks'
    },
    {'1': 'joinRequests', '3': 40, '4': 1, '5': 11, '6': '.iperon.v1.Chats.JoinRequests', '9': 0, '10': 'joinRequests'},
    {'1': 'answerJoinRequest', '3': 41, '4': 1, '5': 11, '6': '.iperon.v1.Chats.AnswerJoinRequest', '9': 0, '10': 'answerJoinRequest'},
    {'1': 'searchChats', '3': 42, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SearchChats', '9': 0, '10': 'searchChats'},
    {'1': 'watch', '3': 43, '4': 1, '5': 11, '6': '.iperon.v1.Chats.Watch', '9': 0, '10': 'watch'},
  ],
  '8': [
    {'1': 'request'},
  ],
};

@$core.Deprecated('Use chatsDescriptor instead')
const Chats_Response$json = {
  '1': 'Response',
  '2': [
    {'1': 'list', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Chats.ListResult', '9': 0, '10': 'list'},
    {'1': 'openPrivate', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.Chats.OpenPrivateResult', '9': 0, '10': 'openPrivate'},
    {'1': 'readHistory', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.Chats.ReadHistoryResult', '9': 0, '10': 'readHistory'},
    {'1': 'setDialog', '3': 4, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SetDialogResult', '9': 0, '10': 'setDialog'},
    {'1': 'deleteDialog', '3': 5, '4': 1, '5': 11, '6': '.iperon.v1.Chats.DeleteDialogResult', '9': 0, '10': 'deleteDialog'},
    {'1': 'readDate', '3': 6, '4': 1, '5': 11, '6': '.iperon.v1.Chats.ReadDateResult', '9': 0, '10': 'readDate'},
    {'1': 'canWrite', '3': 7, '4': 1, '5': 11, '6': '.iperon.v1.Chats.CanWriteResult', '9': 0, '10': 'canWrite'},
    {'1': 'saveDraft', '3': 8, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SaveDraftResult', '9': 0, '10': 'saveDraft'},
    {'1': 'getFolders', '3': 9, '4': 1, '5': 11, '6': '.iperon.v1.Chats.GetFoldersResult', '9': 0, '10': 'getFolders'},
    {'1': 'saveFolder', '3': 10, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SaveFolderResult', '9': 0, '10': 'saveFolder'},
    {'1': 'deleteFolder', '3': 11, '4': 1, '5': 11, '6': '.iperon.v1.Chats.DeleteFolderResult', '9': 0, '10': 'deleteFolder'},
    {'1': 'reorderFolders', '3': 12, '4': 1, '5': 11, '6': '.iperon.v1.Chats.ReorderFoldersResult', '9': 0, '10': 'reorderFolders'},
    {'1': 'resolveUsername', '3': 13, '4': 1, '5': 11, '6': '.iperon.v1.Chats.ResolveUsernameResult', '9': 0, '10': 'resolveUsername'},
    {'1': 'setTTL', '3': 14, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SetTTLResult', '9': 0, '10': 'setTTL'},
    {'1': 'setNoForwards', '3': 15, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SetNoForwardsResult', '9': 0, '10': 'setNoForwards'},
    {'1': 'searchUsers', '3': 16, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SearchUsersResult', '9': 0, '10': 'searchUsers'},
    {'1': 'createGroup', '3': 17, '4': 1, '5': 11, '6': '.iperon.v1.Chats.CreateGroupResult', '9': 0, '10': 'createGroup'},
    {'1': 'editChat', '3': 18, '4': 1, '5': 11, '6': '.iperon.v1.Chats.EditChatResult', '9': 0, '10': 'editChat'},
    {'1': 'addMembers', '3': 19, '4': 1, '5': 11, '6': '.iperon.v1.Chats.AddMembersResult', '9': 0, '10': 'addMembers'},
    {'1': 'leaveChat', '3': 20, '4': 1, '5': 11, '6': '.iperon.v1.Chats.LeaveChatResult', '9': 0, '10': 'leaveChat'},
    {'1': 'deleteChat', '3': 21, '4': 1, '5': 11, '6': '.iperon.v1.Chats.DeleteChatResult', '9': 0, '10': 'deleteChat'},
    {'1': 'members', '3': 22, '4': 1, '5': 11, '6': '.iperon.v1.Chats.MembersResult', '9': 0, '10': 'members'},
    {'1': 'getChatsState', '3': 23, '4': 1, '5': 11, '6': '.iperon.v1.Chats.GetChatsStateResult', '9': 0, '10': 'getChatsState'},
    {
      '1': 'getChatDifference',
      '3': 24,
      '4': 1,
      '5': 11,
      '6': '.iperon.v1.Chats.GetChatDifferenceResult',
      '9': 0,
      '10': 'getChatDifference'
    },
    {'1': 'setMemberRole', '3': 25, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SetMemberRoleResult', '9': 0, '10': 'setMemberRole'},
    {'1': 'removeMember', '3': 26, '4': 1, '5': 11, '6': '.iperon.v1.Chats.RemoveMemberResult', '9': 0, '10': 'removeMember'},
    {'1': 'banned', '3': 27, '4': 1, '5': 11, '6': '.iperon.v1.Chats.BannedResult', '9': 0, '10': 'banned'},
    {'1': 'unban', '3': 28, '4': 1, '5': 11, '6': '.iperon.v1.Chats.UnbanResult', '9': 0, '10': 'unban'},
    {'1': 'setAdmin', '3': 29, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SetAdminResult', '9': 0, '10': 'setAdmin'},
    {'1': 'removeAdmin', '3': 30, '4': 1, '5': 11, '6': '.iperon.v1.Chats.RemoveAdminResult', '9': 0, '10': 'removeAdmin'},
    {
      '1': 'transferOwnership',
      '3': 31,
      '4': 1,
      '5': 11,
      '6': '.iperon.v1.Chats.TransferOwnershipResult',
      '9': 0,
      '10': 'transferOwnership'
    },
    {'1': 'checkUsername', '3': 32, '4': 1, '5': 11, '6': '.iperon.v1.Chats.CheckUsernameResult', '9': 0, '10': 'checkUsername'},
    {'1': 'resolveLink', '3': 33, '4': 1, '5': 11, '6': '.iperon.v1.Chats.ResolveLinkResult', '9': 0, '10': 'resolveLink'},
    {'1': 'joinChat', '3': 34, '4': 1, '5': 11, '6': '.iperon.v1.Chats.JoinChatResult', '9': 0, '10': 'joinChat'},
    {'1': 'inviteLinks', '3': 35, '4': 1, '5': 11, '6': '.iperon.v1.Chats.InviteLinksResult', '9': 0, '10': 'inviteLinks'},
    {'1': 'createInviteLink', '3': 36, '4': 1, '5': 11, '6': '.iperon.v1.Chats.CreateInviteLinkResult', '9': 0, '10': 'createInviteLink'},
    {'1': 'editInviteLink', '3': 37, '4': 1, '5': 11, '6': '.iperon.v1.Chats.EditInviteLinkResult', '9': 0, '10': 'editInviteLink'},
    {'1': 'revokeInviteLink', '3': 38, '4': 1, '5': 11, '6': '.iperon.v1.Chats.RevokeInviteLinkResult', '9': 0, '10': 'revokeInviteLink'},
    {
      '1': 'deleteRevokedInviteLinks',
      '3': 39,
      '4': 1,
      '5': 11,
      '6': '.iperon.v1.Chats.DeleteRevokedInviteLinksResult',
      '9': 0,
      '10': 'deleteRevokedInviteLinks'
    },
    {'1': 'joinRequests', '3': 40, '4': 1, '5': 11, '6': '.iperon.v1.Chats.JoinRequestsResult', '9': 0, '10': 'joinRequests'},
    {
      '1': 'answerJoinRequest',
      '3': 41,
      '4': 1,
      '5': 11,
      '6': '.iperon.v1.Chats.AnswerJoinRequestResult',
      '9': 0,
      '10': 'answerJoinRequest'
    },
    {'1': 'searchChats', '3': 42, '4': 1, '5': 11, '6': '.iperon.v1.Chats.SearchChatsResult', '9': 0, '10': 'searchChats'},
    {'1': 'watch', '3': 43, '4': 1, '5': 11, '6': '.iperon.v1.Chats.WatchResult', '9': 0, '10': 'watch'},
  ],
  '8': [
    {'1': 'response'},
  ],
};

/// Descriptor for `Chats`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatsDescriptor =
    $convert.base64Decode('CgVDaGF0cxpgCgRMaXN0Eh4KCm9mZnNldERhdGUYASABKANSCm9mZnNldERhdGUSIgoMb2Zmc2'
        'V0Q2hhdElEGAIgASgMUgxvZmZzZXRDaGF0SUQSFAoFbGltaXQYAyABKAVSBWxpbWl0GoIBCgpM'
        'aXN0UmVzdWx0EisKB2RpYWxvZ3MYASADKAsyES5pcGVyb24udjEuRGlhbG9nUgdkaWFsb2dzEh'
        'gKB2hhc01vcmUYAiABKAhSB2hhc01vcmUSLQoFc3RhdGUYAyABKAsyFy5pcGVyb24udjEuVXBk'
        'YXRlc1N0YXRlUgVzdGF0ZRolCgtPcGVuUHJpdmF0ZRIWCgZ1c2VySUQYASABKAxSBnVzZXJJRB'
        'o+ChFPcGVuUHJpdmF0ZVJlc3VsdBIpCgZkaWFsb2cYASABKAsyES5pcGVyb24udjEuRGlhbG9n'
        'UgZkaWFsb2caOwoLUmVhZEhpc3RvcnkSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSFAoFbWF4SU'
        'QYAiABKANSBW1heElEGkEKEVJlYWRIaXN0b3J5UmVzdWx0EiwKB3VwZGF0ZXMYASABKAsyEi5p'
        'cGVyb24udjEuVXBkYXRlc1IHdXBkYXRlcxrnAQoJU2V0RGlhbG9nEhYKBmNoYXRJRBgBIAEoDF'
        'IGY2hhdElEEhsKBnBpbm5lZBgCIAEoCEgAUgZwaW5uZWSIAQESHwoIYXJjaGl2ZWQYAyABKAhI'
        'AVIIYXJjaGl2ZWSIAQESJwoMbWFya2VkVW5yZWFkGAQgASgISAJSDG1hcmtlZFVucmVhZIgBAR'
        'IjCgptdXRlZFVudGlsGAUgASgDSANSCm11dGVkVW50aWyIAQFCCQoHX3Bpbm5lZEILCglfYXJj'
        'aGl2ZWRCDwoNX21hcmtlZFVucmVhZEINCgtfbXV0ZWRVbnRpbBo/Cg9TZXREaWFsb2dSZXN1bH'
        'QSLAoHdXBkYXRlcxgBIAEoCzISLmlwZXJvbi52MS5VcGRhdGVzUgd1cGRhdGVzGkgKDERlbGV0'
        'ZURpYWxvZxIWCgZjaGF0SUQYASABKAxSBmNoYXRJRBIgCgtmb3JFdmVyeW9uZRgCIAEoCFILZm'
        '9yRXZlcnlvbmUaQgoSRGVsZXRlRGlhbG9nUmVzdWx0EiwKB3VwZGF0ZXMYASABKAsyEi5pcGVy'
        'b24udjEuVXBkYXRlc1IHdXBkYXRlcxpACghSZWFkRGF0ZRIWCgZjaGF0SUQYASABKAxSBmNoYX'
        'RJRBIcCgltZXNzYWdlSUQYAiABKANSCW1lc3NhZ2VJRBqjAQoOUmVhZERhdGVSZXN1bHQSPgoG'
        'c3RhdHVzGAEgASgOMiYuaXBlcm9uLnYxLkNoYXRzLlJlYWREYXRlUmVzdWx0LlN0YXR1c1IGc3'
        'RhdHVzEhIKBGRhdGUYAiABKANSBGRhdGUiPQoGU3RhdHVzEggKBFJFQUQQABIMCghOT1RfUkVB'
        'RBABEgoKBkhJRERFThACEg8KC1VOQVZBSUxBQkxFEAMaIgoIQ2FuV3JpdGUSFgoGY2hhdElEGA'
        'EgASgMUgZjaGF0SUQaKgoOQ2FuV3JpdGVSZXN1bHQSGAoHYWxsb3dlZBgBIAEoCFIHYWxsb3dl'
        'ZBo3CglTYXZlRHJhZnQSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSEgoEdGV4dBgCIAEoCVIEdG'
        'V4dBo/Cg9TYXZlRHJhZnRSZXN1bHQSLAoHdXBkYXRlcxgBIAEoCzISLmlwZXJvbi52MS5VcGRh'
        'dGVzUgd1cGRhdGVzGgwKCkdldEZvbGRlcnMaRAoQR2V0Rm9sZGVyc1Jlc3VsdBIwCgdmb2xkZX'
        'JzGAEgASgLMhYuaXBlcm9uLnYxLkNoYXRGb2xkZXJzUgdmb2xkZXJzGjsKClNhdmVGb2xkZXIS'
        'LQoGZm9sZGVyGAEgASgLMhUuaXBlcm9uLnYxLkNoYXRGb2xkZXJSBmZvbGRlchpQChBTYXZlRm'
        '9sZGVyUmVzdWx0EiwKB3VwZGF0ZXMYASABKAsyEi5pcGVyb24udjEuVXBkYXRlc1IHdXBkYXRl'
        'cxIOCgJpZBgCIAEoBVICaWQaHgoMRGVsZXRlRm9sZGVyEg4KAmlkGAEgASgFUgJpZBpCChJEZW'
        'xldGVGb2xkZXJSZXN1bHQSLAoHdXBkYXRlcxgBIAEoCzISLmlwZXJvbi52MS5VcGRhdGVzUgd1'
        'cGRhdGVzGiIKDlJlb3JkZXJGb2xkZXJzEhAKA2lkcxgBIAMoBVIDaWRzGkQKFFJlb3JkZXJGb2'
        'xkZXJzUmVzdWx0EiwKB3VwZGF0ZXMYASABKAsyEi5pcGVyb24udjEuVXBkYXRlc1IHdXBkYXRl'
        'cxotCg9SZXNvbHZlVXNlcm5hbWUSGgoIdXNlcm5hbWUYASABKAlSCHVzZXJuYW1lGkIKFVJlc2'
        '9sdmVVc2VybmFtZVJlc3VsdBIpCgZkaWFsb2cYASABKAsyES5pcGVyb24udjEuRGlhbG9nUgZk'
        'aWFsb2caOAoGU2V0VFRMEhYKBmNoYXRJRBgBIAEoDFIGY2hhdElEEhYKBnBlcmlvZBgCIAEoBV'
        'IGcGVyaW9kGjwKDFNldFRUTFJlc3VsdBIsCgd1cGRhdGVzGAEgASgLMhIuaXBlcm9uLnYxLlVw'
        'ZGF0ZXNSB3VwZGF0ZXMaXwoNU2V0Tm9Gb3J3YXJkcxIWCgZjaGF0SUQYASABKAxSBmNoYXRJRB'
        'IYCgdlbmFibGVkGAIgASgIUgdlbmFibGVkEhwKCXJlcXVlc3RJRBgDIAEoA1IJcmVxdWVzdElE'
        'GkMKE1NldE5vRm9yd2FyZHNSZXN1bHQSLAoHdXBkYXRlcxgBIAEoCzISLmlwZXJvbi52MS5VcG'
        'RhdGVzUgd1cGRhdGVzGjkKC1NlYXJjaFVzZXJzEhQKBXF1ZXJ5GAEgASgJUgVxdWVyeRIUCgVs'
        'aW1pdBgCIAEoBVIFbGltaXQaTAoRU2VhcmNoVXNlcnNSZXN1bHQSNwoIcHJvZmlsZXMYASADKA'
        'syGy5pcGVyb24udjEuUHJvZmlsZS5SZXNwb25zZVIIcHJvZmlsZXMaOQoLU2VhcmNoQ2hhdHMS'
        'FAoFcXVlcnkYASABKAlSBXF1ZXJ5EhQKBWxpbWl0GAIgASgFUgVsaW1pdBpMCglGb3VuZENoYX'
        'QSJwoEY2hhdBgBIAEoCzITLmlwZXJvbi52MS5DaGF0SW5mb1IEY2hhdBIWCgZtZW1iZXIYAiAB'
        'KAhSBm1lbWJlchovCgVXYXRjaBIWCgZjaGF0SUQYASABKAxSBmNoYXRJRBIOCgJvbhgCIAEoCF'
        'ICb24aNgoLV2F0Y2hSZXN1bHQSJwoEY2hhdBgBIAEoCzITLmlwZXJvbi52MS5DaGF0SW5mb1IE'
        'Y2hhdBpFChFTZWFyY2hDaGF0c1Jlc3VsdBIwCgVjaGF0cxgBIAMoCzIaLmlwZXJvbi52MS5DaG'
        'F0cy5Gb3VuZENoYXRSBWNoYXRzGqgECgtDcmVhdGVHcm91cBIUCgV0aXRsZRgBIAEoCVIFdGl0'
        'bGUSFAoFYWJvdXQYAiABKAlSBWFib3V0EiQKDW1lbWJlclVzZXJJRHMYAyADKAxSDW1lbWJlcl'
        'VzZXJJRHMSIAoLYXZhdGFyQ2RuSUQYBCABKAxSC2F2YXRhckNkbklEEhoKCHJhbmRvbUlEGAUg'
        'ASgDUghyYW5kb21JRBIaCgh1c2VybmFtZRgGIAEoCVIIdXNlcm5hbWUSMwoIam9pbk1vZGUYBy'
        'ABKA4yFy5pcGVyb24udjEuQ2hhdEpvaW5Nb2RlUghqb2luTW9kZRIkCg1oaXN0b3J5SGlkZGVu'
        'GAggASgIUg1oaXN0b3J5SGlkZGVuEhgKB2NoYW5uZWwYCSABKAhSB2NoYW5uZWwSKAoPY29tbW'
        'VudHNFbmFibGVkGAogASgIUg9jb21tZW50c0VuYWJsZWQSLAoRY29tbWVudHNUaW1lTGltaXQY'
        'CyABKAVSEWNvbW1lbnRzVGltZUxpbWl0EjwKC2NvbW1lbnRzV2hvGAwgASgOMhouaXBlcm9uLn'
        'YxLkNoYXRDb21tZW50c1dob1ILY29tbWVudHNXaG8SOAoXY29tbWVudHNNaW5TdWJzY3JpcHRp'
        'b24YDSABKAVSF2NvbW1lbnRzTWluU3Vic2NyaXB0aW9uEigKD2F2YXRhclRodW1iaGFzaBgOIA'
        'EoCVIPYXZhdGFyVGh1bWJoYXNoGpoBChFDcmVhdGVHcm91cFJlc3VsdBIpCgZkaWFsb2cYASAB'
        'KAsyES5pcGVyb24udjEuRGlhbG9nUgZkaWFsb2cSLAoRcmVzdHJpY3RlZFVzZXJJRHMYAiADKA'
        'xSEXJlc3RyaWN0ZWRVc2VySURzEiwKB3VwZGF0ZXMYAyABKAsyEi5pcGVyb24udjEuVXBkYXRl'
        'c1IHdXBkYXRlcxqcCQoIRWRpdENoYXQSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSGQoFdGl0bG'
        'UYAiABKAlIAFIFdGl0bGWIAQESGQoFYWJvdXQYAyABKAlIAVIFYWJvdXSIAQESJQoLYXZhdGFy'
        'Q2RuSUQYBCABKAxIAlILYXZhdGFyQ2RuSUSIAQESOgoLZGVmYXVsdFJvbGUYBSABKA4yEy5pcG'
        'Vyb24udjEuQ2hhdFJvbGVIA1ILZGVmYXVsdFJvbGWIAQESHwoIdXNlcm5hbWUYBiABKAlIBFII'
        'dXNlcm5hbWWIAQESOAoIam9pbk1vZGUYByABKA4yFy5pcGVyb24udjEuQ2hhdEpvaW5Nb2RlSA'
        'VSCGpvaW5Nb2RliAEBEikKDWhpc3RvcnlIaWRkZW4YCCABKAhIBlINaGlzdG9yeUhpZGRlbogB'
        'ARIfCghzbG93TW9kZRgJIAEoBUgHUghzbG93TW9kZYgBARIzChJuZXdjb21lck1lZGlhRGVsYX'
        'kYCiABKAVICFISbmV3Y29tZXJNZWRpYURlbGF5iAEBEikKDW1lbWJlcnNIaWRkZW4YCyABKAhI'
        'CVINbWVtYmVyc0hpZGRlbogBARJJCglyZWFjdGlvbnMYDCABKAsyJi5pcGVyb24udjEuQ2hhdH'
        'MuQ2hhdFJlYWN0aW9uc1NldHRpbmdzSApSCXJlYWN0aW9uc4gBARIjCgpub0ZvcndhcmRzGA0g'
        'ASgISAtSCm5vRm9yd2FyZHOIAQESJwoMc2lnbk1lc3NhZ2VzGA4gASgISAxSDHNpZ25NZXNzYW'
        'dlc4gBARItCg9jb21tZW50c0VuYWJsZWQYDyABKAhIDVIPY29tbWVudHNFbmFibGVkiAEBEjEK'
        'EWNvbW1lbnRzVGltZUxpbWl0GBAgASgFSA5SEWNvbW1lbnRzVGltZUxpbWl0iAEBEkEKC2NvbW'
        '1lbnRzV2hvGBEgASgOMhouaXBlcm9uLnYxLkNoYXRDb21tZW50c1dob0gPUgtjb21tZW50c1do'
        'b4gBARI9Chdjb21tZW50c01pblN1YnNjcmlwdGlvbhgSIAEoBUgQUhdjb21tZW50c01pblN1Yn'
        'NjcmlwdGlvbogBARItCg9hdmF0YXJUaHVtYmhhc2gYEyABKAlIEVIPYXZhdGFyVGh1bWJoYXNo'
        'iAEBQggKBl90aXRsZUIICgZfYWJvdXRCDgoMX2F2YXRhckNkbklEQg4KDF9kZWZhdWx0Um9sZU'
        'ILCglfdXNlcm5hbWVCCwoJX2pvaW5Nb2RlQhAKDl9oaXN0b3J5SGlkZGVuQgsKCV9zbG93TW9k'
        'ZUIVChNfbmV3Y29tZXJNZWRpYURlbGF5QhAKDl9tZW1iZXJzSGlkZGVuQgwKCl9yZWFjdGlvbn'
        'NCDQoLX25vRm9yd2FyZHNCDwoNX3NpZ25NZXNzYWdlc0ISChBfY29tbWVudHNFbmFibGVkQhQK'
        'El9jb21tZW50c1RpbWVMaW1pdEIOCgxfY29tbWVudHNXaG9CGgoYX2NvbW1lbnRzTWluU3Vic2'
        'NyaXB0aW9uQhIKEF9hdmF0YXJUaHVtYmhhc2gahQEKFUNoYXRSZWFjdGlvbnNTZXR0aW5ncxIw'
        'CgRtb2RlGAEgASgOMhwuaXBlcm9uLnYxLkNoYXRSZWFjdGlvbnNNb2RlUgRtb2RlEhYKBmVtb2'
        'ppcxgCIAMoCVIGZW1vamlzEiIKDG1heFJlYWN0aW9ucxgDIAEoBVIMbWF4UmVhY3Rpb25zGj4K'
        'DkVkaXRDaGF0UmVzdWx0EiwKB3VwZGF0ZXMYASABKAsyEi5pcGVyb24udjEuVXBkYXRlc1IHdX'
        'BkYXRlcxo+CgpBZGRNZW1iZXJzEhYKBmNoYXRJRBgBIAEoDFIGY2hhdElEEhgKB3VzZXJJRHMY'
        'AiADKAxSB3VzZXJJRHMabgoQQWRkTWVtYmVyc1Jlc3VsdBIsChFyZXN0cmljdGVkVXNlcklEcx'
        'gBIAMoDFIRcmVzdHJpY3RlZFVzZXJJRHMSLAoHdXBkYXRlcxgCIAEoCzISLmlwZXJvbi52MS5V'
        'cGRhdGVzUgd1cGRhdGVzGiMKCUxlYXZlQ2hhdBIWCgZjaGF0SUQYASABKAxSBmNoYXRJRBo/Cg'
        '9MZWF2ZUNoYXRSZXN1bHQSLAoHdXBkYXRlcxgBIAEoCzISLmlwZXJvbi52MS5VcGRhdGVzUgd1'
        'cGRhdGVzGiQKCkRlbGV0ZUNoYXQSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQaQAoQRGVsZXRlQ2'
        'hhdFJlc3VsdBIsCgd1cGRhdGVzGAEgASgLMhIuaXBlcm9uLnYxLlVwZGF0ZXNSB3VwZGF0ZXMa'
        'fQoHTWVtYmVycxIWCgZjaGF0SUQYASABKAxSBmNoYXRJRBIWCgZvZmZzZXQYAiABKAxSBm9mZn'
        'NldBIUCgVsaW1pdBgDIAEoBVIFbGltaXQSFAoFcXVlcnkYBCABKAlSBXF1ZXJ5EhYKBmFkbWlu'
        'cxgFIAEoCFIGYWRtaW5zGq8BCg1NZW1iZXJzUmVzdWx0Ei8KB21lbWJlcnMYASADKAsyFS5pcG'
        'Vyb24udjEuQ2hhdE1lbWJlclIHbWVtYmVycxI3Cghwcm9maWxlcxgCIAMoCzIbLmlwZXJvbi52'
        'MS5Qcm9maWxlLlJlc3BvbnNlUghwcm9maWxlcxIeCgpuZXh0T2Zmc2V0GAMgASgMUgpuZXh0T2'
        'Zmc2V0EhQKBXRvdGFsGAQgASgFUgV0b3RhbBo/Cg1HZXRDaGF0c1N0YXRlEi4KBWNoYXRzGAEg'
        'AygLMhguaXBlcm9uLnYxLkNoYXRzLkNoYXRQdHNSBWNoYXRzGjMKB0NoYXRQdHMSFgoGY2hhdE'
        'lEGAEgASgMUgZjaGF0SUQSEAoDcHRzGAIgASgDUgNwdHMaXQoTR2V0Q2hhdHNTdGF0ZVJlc3Vs'
        'dBIyCgdjaGFuZ2VkGAEgAygLMhguaXBlcm9uLnYxLkNoYXRzLkNoYXRQdHNSB2NoYW5nZWQSEg'
        'oEZ29uZRgCIAMoDFIEZ29uZRpTChFHZXRDaGF0RGlmZmVyZW5jZRIWCgZjaGF0SUQYASABKAxS'
        'BmNoYXRJRBIQCgNwdHMYAiABKANSA3B0cxIUCgVsaW1pdBgDIAEoBVIFbGltaXQatwEKF0dldE'
        'NoYXREaWZmZXJlbmNlUmVzdWx0EisKB3VwZGF0ZXMYASADKAsyES5pcGVyb24udjEuVXBkYXRl'
        'Ugd1cGRhdGVzEhAKA3B0cxgCIAEoA1IDcHRzEhgKB2hhc01vcmUYAyABKAhSB2hhc01vcmUSGA'
        'oHdG9vTG9uZxgEIAEoCFIHdG9vTG9uZxIpCgZkaWFsb2cYBSABKAsyES5pcGVyb24udjEuRGlh'
        'bG9nUgZkaWFsb2caaAoNU2V0TWVtYmVyUm9sZRIWCgZjaGF0SUQYASABKAxSBmNoYXRJRBIWCg'
        'Z1c2VySUQYAiABKAxSBnVzZXJJRBInCgRyb2xlGAMgASgOMhMuaXBlcm9uLnYxLkNoYXRSb2xl'
        'UgRyb2xlGkMKE1NldE1lbWJlclJvbGVSZXN1bHQSLAoHdXBkYXRlcxgBIAEoCzISLmlwZXJvbi'
        '52MS5VcGRhdGVzUgd1cGRhdGVzGlAKDFJlbW92ZU1lbWJlchIWCgZjaGF0SUQYASABKAxSBmNo'
        'YXRJRBIWCgZ1c2VySUQYAiABKAxSBnVzZXJJRBIQCgNiYW4YAyABKAhSA2JhbhpCChJSZW1vdm'
        'VNZW1iZXJSZXN1bHQSLAoHdXBkYXRlcxgBIAEoCzISLmlwZXJvbi52MS5VcGRhdGVzUgd1cGRh'
        'dGVzGk4KBkJhbm5lZBIWCgZjaGF0SUQYASABKAxSBmNoYXRJRBIWCgZvZmZzZXQYAiABKAxSBm'
        '9mZnNldBIUCgVsaW1pdBgDIAEoBVIFbGltaXQasgEKDEJhbm5lZFJlc3VsdBIzCgZiYW5uZWQY'
        'ASADKAsyGy5pcGVyb24udjEuQ2hhdEJhbm5lZE1lbWJlclIGYmFubmVkEjcKCHByb2ZpbGVzGA'
        'IgAygLMhsuaXBlcm9uLnYxLlByb2ZpbGUuUmVzcG9uc2VSCHByb2ZpbGVzEh4KCm5leHRPZmZz'
        'ZXQYAyABKAxSCm5leHRPZmZzZXQSFAoFdG90YWwYBCABKAVSBXRvdGFsGjcKBVVuYmFuEhYKBm'
        'NoYXRJRBgBIAEoDFIGY2hhdElEEhYKBnVzZXJJRBgCIAEoDFIGdXNlcklEGg0KC1VuYmFuUmVz'
        'dWx0GoIBCghTZXRBZG1pbhIWCgZjaGF0SUQYASABKAxSBmNoYXRJRBIWCgZ1c2VySUQYAiABKA'
        'xSBnVzZXJJRBIyCgZyaWdodHMYAyABKAsyGi5pcGVyb24udjEuQ2hhdEFkbWluUmlnaHRzUgZy'
        'aWdodHMSEgoEcmFuaxgEIAEoCVIEcmFuaxo+Cg5TZXRBZG1pblJlc3VsdBIsCgd1cGRhdGVzGA'
        'EgASgLMhIuaXBlcm9uLnYxLlVwZGF0ZXNSB3VwZGF0ZXMaPQoLUmVtb3ZlQWRtaW4SFgoGY2hh'
        'dElEGAEgASgMUgZjaGF0SUQSFgoGdXNlcklEGAIgASgMUgZ1c2VySUQaQQoRUmVtb3ZlQWRtaW'
        '5SZXN1bHQSLAoHdXBkYXRlcxgBIAEoCzISLmlwZXJvbi52MS5VcGRhdGVzUgd1cGRhdGVzGl8K'
        'EVRyYW5zZmVyT3duZXJzaGlwEhYKBmNoYXRJRBgBIAEoDFIGY2hhdElEEhYKBnVzZXJJRBgCIA'
        'EoDFIGdXNlcklEEhQKBXRva2VuGAQgASgMUgV0b2tlbkoECAMQBBpHChdUcmFuc2Zlck93bmVy'
        'c2hpcFJlc3VsdBIsCgd1cGRhdGVzGAEgASgLMhIuaXBlcm9uLnYxLlVwZGF0ZXNSB3VwZGF0ZX'
        'MaTwoNQ2hlY2tVc2VybmFtZRIaCgh1c2VybmFtZRgBIAEoCVIIdXNlcm5hbWUSIgoMZXhjZXB0'
        'Q2hhdElEGAIgASgMUgxleGNlcHRDaGF0SUQaTQoTQ2hlY2tVc2VybmFtZVJlc3VsdBIcCglhdm'
        'FpbGFibGUYASABKAhSCWF2YWlsYWJsZRIYCgdpbnZhbGlkGAIgASgIUgdpbnZhbGlkGiEKC1Jl'
        'c29sdmVMaW5rEhIKBHBhdGgYASABKAlSBHBhdGgacAoRUmVzb2x2ZUxpbmtSZXN1bHQSKQoGZG'
        'lhbG9nGAEgASgLMhEuaXBlcm9uLnYxLkRpYWxvZ1IGZGlhbG9nEjAKB3ByZXZpZXcYAiABKAsy'
        'Fi5pcGVyb24udjEuQ2hhdFByZXZpZXdSB3ByZXZpZXcaHgoISm9pbkNoYXQSEgoEcGF0aBgBIA'
        'EoCVIEcGF0aBqHAQoOSm9pbkNoYXRSZXN1bHQSKQoGZGlhbG9nGAEgASgLMhEuaXBlcm9uLnYx'
        'LkRpYWxvZ1IGZGlhbG9nEhwKCXJlcXVlc3RlZBgCIAEoCFIJcmVxdWVzdGVkEiwKB3VwZGF0ZX'
        'MYAyABKAsyEi5pcGVyb24udjEuVXBkYXRlc1IHdXBkYXRlcxolCgtJbnZpdGVMaW5rcxIWCgZj'
        'aGF0SUQYASABKAxSBmNoYXRJRBpEChFJbnZpdGVMaW5rc1Jlc3VsdBIvCgVsaW5rcxgBIAMoCz'
        'IZLmlwZXJvbi52MS5DaGF0SW52aXRlTGlua1IFbGlua3MaqgEKEENyZWF0ZUludml0ZUxpbmsS'
        'FgoGY2hhdElEGAEgASgMUgZjaGF0SUQSFAoFdGl0bGUYAiABKAlSBXRpdGxlEh4KCmV4cGlyZU'
        'RhdGUYAyABKANSCmV4cGlyZURhdGUSHgoKdXNhZ2VMaW1pdBgEIAEoBVIKdXNhZ2VMaW1pdBIo'
        'Cg9yZXF1ZXN0QXBwcm92YWwYBSABKAhSD3JlcXVlc3RBcHByb3ZhbBpHChZDcmVhdGVJbnZpdG'
        'VMaW5rUmVzdWx0Ei0KBGxpbmsYASABKAsyGS5pcGVyb24udjEuQ2hhdEludml0ZUxpbmtSBGxp'
        'bmsavAEKDkVkaXRJbnZpdGVMaW5rEhYKBmNoYXRJRBgBIAEoDFIGY2hhdElEEhIKBGNvZGUYAi'
        'ABKAlSBGNvZGUSFAoFdGl0bGUYAyABKAlSBXRpdGxlEh4KCmV4cGlyZURhdGUYBCABKANSCmV4'
        'cGlyZURhdGUSHgoKdXNhZ2VMaW1pdBgFIAEoBVIKdXNhZ2VMaW1pdBIoCg9yZXF1ZXN0QXBwcm'
        '92YWwYBiABKAhSD3JlcXVlc3RBcHByb3ZhbBpFChRFZGl0SW52aXRlTGlua1Jlc3VsdBItCgRs'
        'aW5rGAEgASgLMhkuaXBlcm9uLnYxLkNoYXRJbnZpdGVMaW5rUgRsaW5rGj4KEFJldm9rZUludm'
        'l0ZUxpbmsSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSEgoEY29kZRgCIAEoCVIEY29kZRqwAQoW'
        'UmV2b2tlSW52aXRlTGlua1Jlc3VsdBIzCgdyZXZva2VkGAEgASgLMhkuaXBlcm9uLnYxLkNoYX'
        'RJbnZpdGVMaW5rUgdyZXZva2VkEjMKB3ByaW1hcnkYAiABKAsyGS5pcGVyb24udjEuQ2hhdElu'
        'dml0ZUxpbmtSB3ByaW1hcnkSLAoHdXBkYXRlcxgDIAEoCzISLmlwZXJvbi52MS5VcGRhdGVzUg'
        'd1cGRhdGVzGjIKGERlbGV0ZVJldm9rZWRJbnZpdGVMaW5rcxIWCgZjaGF0SUQYASABKAxSBmNo'
        'YXRJRBogCh5EZWxldGVSZXZva2VkSW52aXRlTGlua3NSZXN1bHQaVAoMSm9pblJlcXVlc3RzEh'
        'YKBmNoYXRJRBgBIAEoDFIGY2hhdElEEhYKBm9mZnNldBgCIAEoDFIGb2Zmc2V0EhQKBWxpbWl0'
        'GAMgASgFUgVsaW1pdBq7AQoSSm9pblJlcXVlc3RzUmVzdWx0EjYKCHJlcXVlc3RzGAEgAygLMh'
        'ouaXBlcm9uLnYxLkNoYXRKb2luUmVxdWVzdFIIcmVxdWVzdHMSNwoIcHJvZmlsZXMYAiADKAsy'
        'Gy5pcGVyb24udjEuUHJvZmlsZS5SZXNwb25zZVIIcHJvZmlsZXMSHgoKbmV4dE9mZnNldBgDIA'
        'EoDFIKbmV4dE9mZnNldBIUCgV0b3RhbBgEIAEoBVIFdG90YWwaXQoRQW5zd2VySm9pblJlcXVl'
        'c3QSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSFgoGdXNlcklEGAIgASgMUgZ1c2VySUQSGAoHYX'
        'Bwcm92ZRgDIAEoCFIHYXBwcm92ZRpHChdBbnN3ZXJKb2luUmVxdWVzdFJlc3VsdBIsCgd1cGRh'
        'dGVzGAEgASgLMhIuaXBlcm9uLnYxLlVwZGF0ZXNSB3VwZGF0ZXMauRYKB1JlcXVlc3QSKwoEbG'
        'lzdBgBIAEoCzIVLmlwZXJvbi52MS5DaGF0cy5MaXN0SABSBGxpc3QSQAoLb3BlblByaXZhdGUY'
        'AiABKAsyHC5pcGVyb24udjEuQ2hhdHMuT3BlblByaXZhdGVIAFILb3BlblByaXZhdGUSQAoLcm'
        'VhZEhpc3RvcnkYAyABKAsyHC5pcGVyb24udjEuQ2hhdHMuUmVhZEhpc3RvcnlIAFILcmVhZEhp'
        'c3RvcnkSOgoJc2V0RGlhbG9nGAQgASgLMhouaXBlcm9uLnYxLkNoYXRzLlNldERpYWxvZ0gAUg'
        'lzZXREaWFsb2cSQwoMZGVsZXRlRGlhbG9nGAUgASgLMh0uaXBlcm9uLnYxLkNoYXRzLkRlbGV0'
        'ZURpYWxvZ0gAUgxkZWxldGVEaWFsb2cSNwoIcmVhZERhdGUYBiABKAsyGS5pcGVyb24udjEuQ2'
        'hhdHMuUmVhZERhdGVIAFIIcmVhZERhdGUSNwoIY2FuV3JpdGUYByABKAsyGS5pcGVyb24udjEu'
        'Q2hhdHMuQ2FuV3JpdGVIAFIIY2FuV3JpdGUSOgoJc2F2ZURyYWZ0GAggASgLMhouaXBlcm9uLn'
        'YxLkNoYXRzLlNhdmVEcmFmdEgAUglzYXZlRHJhZnQSPQoKZ2V0Rm9sZGVycxgJIAEoCzIbLmlw'
        'ZXJvbi52MS5DaGF0cy5HZXRGb2xkZXJzSABSCmdldEZvbGRlcnMSPQoKc2F2ZUZvbGRlchgKIA'
        'EoCzIbLmlwZXJvbi52MS5DaGF0cy5TYXZlRm9sZGVySABSCnNhdmVGb2xkZXISQwoMZGVsZXRl'
        'Rm9sZGVyGAsgASgLMh0uaXBlcm9uLnYxLkNoYXRzLkRlbGV0ZUZvbGRlckgAUgxkZWxldGVGb2'
        'xkZXISSQoOcmVvcmRlckZvbGRlcnMYDCABKAsyHy5pcGVyb24udjEuQ2hhdHMuUmVvcmRlckZv'
        'bGRlcnNIAFIOcmVvcmRlckZvbGRlcnMSTAoPcmVzb2x2ZVVzZXJuYW1lGA0gASgLMiAuaXBlcm'
        '9uLnYxLkNoYXRzLlJlc29sdmVVc2VybmFtZUgAUg9yZXNvbHZlVXNlcm5hbWUSMQoGc2V0VFRM'
        'GA4gASgLMhcuaXBlcm9uLnYxLkNoYXRzLlNldFRUTEgAUgZzZXRUVEwSRgoNc2V0Tm9Gb3J3YX'
        'JkcxgPIAEoCzIeLmlwZXJvbi52MS5DaGF0cy5TZXROb0ZvcndhcmRzSABSDXNldE5vRm9yd2Fy'
        'ZHMSQAoLc2VhcmNoVXNlcnMYECABKAsyHC5pcGVyb24udjEuQ2hhdHMuU2VhcmNoVXNlcnNIAF'
        'ILc2VhcmNoVXNlcnMSQAoLY3JlYXRlR3JvdXAYESABKAsyHC5pcGVyb24udjEuQ2hhdHMuQ3Jl'
        'YXRlR3JvdXBIAFILY3JlYXRlR3JvdXASNwoIZWRpdENoYXQYEiABKAsyGS5pcGVyb24udjEuQ2'
        'hhdHMuRWRpdENoYXRIAFIIZWRpdENoYXQSPQoKYWRkTWVtYmVycxgTIAEoCzIbLmlwZXJvbi52'
        'MS5DaGF0cy5BZGRNZW1iZXJzSABSCmFkZE1lbWJlcnMSOgoJbGVhdmVDaGF0GBQgASgLMhouaX'
        'Blcm9uLnYxLkNoYXRzLkxlYXZlQ2hhdEgAUglsZWF2ZUNoYXQSPQoKZGVsZXRlQ2hhdBgVIAEo'
        'CzIbLmlwZXJvbi52MS5DaGF0cy5EZWxldGVDaGF0SABSCmRlbGV0ZUNoYXQSNAoHbWVtYmVycx'
        'gWIAEoCzIYLmlwZXJvbi52MS5DaGF0cy5NZW1iZXJzSABSB21lbWJlcnMSRgoNZ2V0Q2hhdHNT'
        'dGF0ZRgXIAEoCzIeLmlwZXJvbi52MS5DaGF0cy5HZXRDaGF0c1N0YXRlSABSDWdldENoYXRzU3'
        'RhdGUSUgoRZ2V0Q2hhdERpZmZlcmVuY2UYGCABKAsyIi5pcGVyb24udjEuQ2hhdHMuR2V0Q2hh'
        'dERpZmZlcmVuY2VIAFIRZ2V0Q2hhdERpZmZlcmVuY2USRgoNc2V0TWVtYmVyUm9sZRgZIAEoCz'
        'IeLmlwZXJvbi52MS5DaGF0cy5TZXRNZW1iZXJSb2xlSABSDXNldE1lbWJlclJvbGUSQwoMcmVt'
        'b3ZlTWVtYmVyGBogASgLMh0uaXBlcm9uLnYxLkNoYXRzLlJlbW92ZU1lbWJlckgAUgxyZW1vdm'
        'VNZW1iZXISMQoGYmFubmVkGBsgASgLMhcuaXBlcm9uLnYxLkNoYXRzLkJhbm5lZEgAUgZiYW5u'
        'ZWQSLgoFdW5iYW4YHCABKAsyFi5pcGVyb24udjEuQ2hhdHMuVW5iYW5IAFIFdW5iYW4SNwoIc2'
        'V0QWRtaW4YHSABKAsyGS5pcGVyb24udjEuQ2hhdHMuU2V0QWRtaW5IAFIIc2V0QWRtaW4SQAoL'
        'cmVtb3ZlQWRtaW4YHiABKAsyHC5pcGVyb24udjEuQ2hhdHMuUmVtb3ZlQWRtaW5IAFILcmVtb3'
        'ZlQWRtaW4SUgoRdHJhbnNmZXJPd25lcnNoaXAYHyABKAsyIi5pcGVyb24udjEuQ2hhdHMuVHJh'
        'bnNmZXJPd25lcnNoaXBIAFIRdHJhbnNmZXJPd25lcnNoaXASRgoNY2hlY2tVc2VybmFtZRggIA'
        'EoCzIeLmlwZXJvbi52MS5DaGF0cy5DaGVja1VzZXJuYW1lSABSDWNoZWNrVXNlcm5hbWUSQAoL'
        'cmVzb2x2ZUxpbmsYISABKAsyHC5pcGVyb24udjEuQ2hhdHMuUmVzb2x2ZUxpbmtIAFILcmVzb2'
        'x2ZUxpbmsSNwoIam9pbkNoYXQYIiABKAsyGS5pcGVyb24udjEuQ2hhdHMuSm9pbkNoYXRIAFII'
        'am9pbkNoYXQSQAoLaW52aXRlTGlua3MYIyABKAsyHC5pcGVyb24udjEuQ2hhdHMuSW52aXRlTG'
        'lua3NIAFILaW52aXRlTGlua3MSTwoQY3JlYXRlSW52aXRlTGluaxgkIAEoCzIhLmlwZXJvbi52'
        'MS5DaGF0cy5DcmVhdGVJbnZpdGVMaW5rSABSEGNyZWF0ZUludml0ZUxpbmsSSQoOZWRpdEludm'
        'l0ZUxpbmsYJSABKAsyHy5pcGVyb24udjEuQ2hhdHMuRWRpdEludml0ZUxpbmtIAFIOZWRpdElu'
        'dml0ZUxpbmsSTwoQcmV2b2tlSW52aXRlTGluaxgmIAEoCzIhLmlwZXJvbi52MS5DaGF0cy5SZX'
        'Zva2VJbnZpdGVMaW5rSABSEHJldm9rZUludml0ZUxpbmsSZwoYZGVsZXRlUmV2b2tlZEludml0'
        'ZUxpbmtzGCcgASgLMikuaXBlcm9uLnYxLkNoYXRzLkRlbGV0ZVJldm9rZWRJbnZpdGVMaW5rc0'
        'gAUhhkZWxldGVSZXZva2VkSW52aXRlTGlua3MSQwoMam9pblJlcXVlc3RzGCggASgLMh0uaXBl'
        'cm9uLnYxLkNoYXRzLkpvaW5SZXF1ZXN0c0gAUgxqb2luUmVxdWVzdHMSUgoRYW5zd2VySm9pbl'
        'JlcXVlc3QYKSABKAsyIi5pcGVyb24udjEuQ2hhdHMuQW5zd2VySm9pblJlcXVlc3RIAFIRYW5z'
        'd2VySm9pblJlcXVlc3QSQAoLc2VhcmNoQ2hhdHMYKiABKAsyHC5pcGVyb24udjEuQ2hhdHMuU2'
        'VhcmNoQ2hhdHNIAFILc2VhcmNoQ2hhdHMSLgoFd2F0Y2gYKyABKAsyFi5pcGVyb24udjEuQ2hh'
        'dHMuV2F0Y2hIAFIFd2F0Y2hCCQoHcmVxdWVzdBq9GAoIUmVzcG9uc2USMQoEbGlzdBgBIAEoCz'
        'IbLmlwZXJvbi52MS5DaGF0cy5MaXN0UmVzdWx0SABSBGxpc3QSRgoLb3BlblByaXZhdGUYAiAB'
        'KAsyIi5pcGVyb24udjEuQ2hhdHMuT3BlblByaXZhdGVSZXN1bHRIAFILb3BlblByaXZhdGUSRg'
        'oLcmVhZEhpc3RvcnkYAyABKAsyIi5pcGVyb24udjEuQ2hhdHMuUmVhZEhpc3RvcnlSZXN1bHRI'
        'AFILcmVhZEhpc3RvcnkSQAoJc2V0RGlhbG9nGAQgASgLMiAuaXBlcm9uLnYxLkNoYXRzLlNldE'
        'RpYWxvZ1Jlc3VsdEgAUglzZXREaWFsb2cSSQoMZGVsZXRlRGlhbG9nGAUgASgLMiMuaXBlcm9u'
        'LnYxLkNoYXRzLkRlbGV0ZURpYWxvZ1Jlc3VsdEgAUgxkZWxldGVEaWFsb2cSPQoIcmVhZERhdG'
        'UYBiABKAsyHy5pcGVyb24udjEuQ2hhdHMuUmVhZERhdGVSZXN1bHRIAFIIcmVhZERhdGUSPQoI'
        'Y2FuV3JpdGUYByABKAsyHy5pcGVyb24udjEuQ2hhdHMuQ2FuV3JpdGVSZXN1bHRIAFIIY2FuV3'
        'JpdGUSQAoJc2F2ZURyYWZ0GAggASgLMiAuaXBlcm9uLnYxLkNoYXRzLlNhdmVEcmFmdFJlc3Vs'
        'dEgAUglzYXZlRHJhZnQSQwoKZ2V0Rm9sZGVycxgJIAEoCzIhLmlwZXJvbi52MS5DaGF0cy5HZX'
        'RGb2xkZXJzUmVzdWx0SABSCmdldEZvbGRlcnMSQwoKc2F2ZUZvbGRlchgKIAEoCzIhLmlwZXJv'
        'bi52MS5DaGF0cy5TYXZlRm9sZGVyUmVzdWx0SABSCnNhdmVGb2xkZXISSQoMZGVsZXRlRm9sZG'
        'VyGAsgASgLMiMuaXBlcm9uLnYxLkNoYXRzLkRlbGV0ZUZvbGRlclJlc3VsdEgAUgxkZWxldGVG'
        'b2xkZXISTwoOcmVvcmRlckZvbGRlcnMYDCABKAsyJS5pcGVyb24udjEuQ2hhdHMuUmVvcmRlck'
        'ZvbGRlcnNSZXN1bHRIAFIOcmVvcmRlckZvbGRlcnMSUgoPcmVzb2x2ZVVzZXJuYW1lGA0gASgL'
        'MiYuaXBlcm9uLnYxLkNoYXRzLlJlc29sdmVVc2VybmFtZVJlc3VsdEgAUg9yZXNvbHZlVXNlcm'
        '5hbWUSNwoGc2V0VFRMGA4gASgLMh0uaXBlcm9uLnYxLkNoYXRzLlNldFRUTFJlc3VsdEgAUgZz'
        'ZXRUVEwSTAoNc2V0Tm9Gb3J3YXJkcxgPIAEoCzIkLmlwZXJvbi52MS5DaGF0cy5TZXROb0Zvcn'
        'dhcmRzUmVzdWx0SABSDXNldE5vRm9yd2FyZHMSRgoLc2VhcmNoVXNlcnMYECABKAsyIi5pcGVy'
        'b24udjEuQ2hhdHMuU2VhcmNoVXNlcnNSZXN1bHRIAFILc2VhcmNoVXNlcnMSRgoLY3JlYXRlR3'
        'JvdXAYESABKAsyIi5pcGVyb24udjEuQ2hhdHMuQ3JlYXRlR3JvdXBSZXN1bHRIAFILY3JlYXRl'
        'R3JvdXASPQoIZWRpdENoYXQYEiABKAsyHy5pcGVyb24udjEuQ2hhdHMuRWRpdENoYXRSZXN1bH'
        'RIAFIIZWRpdENoYXQSQwoKYWRkTWVtYmVycxgTIAEoCzIhLmlwZXJvbi52MS5DaGF0cy5BZGRN'
        'ZW1iZXJzUmVzdWx0SABSCmFkZE1lbWJlcnMSQAoJbGVhdmVDaGF0GBQgASgLMiAuaXBlcm9uLn'
        'YxLkNoYXRzLkxlYXZlQ2hhdFJlc3VsdEgAUglsZWF2ZUNoYXQSQwoKZGVsZXRlQ2hhdBgVIAEo'
        'CzIhLmlwZXJvbi52MS5DaGF0cy5EZWxldGVDaGF0UmVzdWx0SABSCmRlbGV0ZUNoYXQSOgoHbW'
        'VtYmVycxgWIAEoCzIeLmlwZXJvbi52MS5DaGF0cy5NZW1iZXJzUmVzdWx0SABSB21lbWJlcnMS'
        'TAoNZ2V0Q2hhdHNTdGF0ZRgXIAEoCzIkLmlwZXJvbi52MS5DaGF0cy5HZXRDaGF0c1N0YXRlUm'
        'VzdWx0SABSDWdldENoYXRzU3RhdGUSWAoRZ2V0Q2hhdERpZmZlcmVuY2UYGCABKAsyKC5pcGVy'
        'b24udjEuQ2hhdHMuR2V0Q2hhdERpZmZlcmVuY2VSZXN1bHRIAFIRZ2V0Q2hhdERpZmZlcmVuY2'
        'USTAoNc2V0TWVtYmVyUm9sZRgZIAEoCzIkLmlwZXJvbi52MS5DaGF0cy5TZXRNZW1iZXJSb2xl'
        'UmVzdWx0SABSDXNldE1lbWJlclJvbGUSSQoMcmVtb3ZlTWVtYmVyGBogASgLMiMuaXBlcm9uLn'
        'YxLkNoYXRzLlJlbW92ZU1lbWJlclJlc3VsdEgAUgxyZW1vdmVNZW1iZXISNwoGYmFubmVkGBsg'
        'ASgLMh0uaXBlcm9uLnYxLkNoYXRzLkJhbm5lZFJlc3VsdEgAUgZiYW5uZWQSNAoFdW5iYW4YHC'
        'ABKAsyHC5pcGVyb24udjEuQ2hhdHMuVW5iYW5SZXN1bHRIAFIFdW5iYW4SPQoIc2V0QWRtaW4Y'
        'HSABKAsyHy5pcGVyb24udjEuQ2hhdHMuU2V0QWRtaW5SZXN1bHRIAFIIc2V0QWRtaW4SRgoLcm'
        'Vtb3ZlQWRtaW4YHiABKAsyIi5pcGVyb24udjEuQ2hhdHMuUmVtb3ZlQWRtaW5SZXN1bHRIAFIL'
        'cmVtb3ZlQWRtaW4SWAoRdHJhbnNmZXJPd25lcnNoaXAYHyABKAsyKC5pcGVyb24udjEuQ2hhdH'
        'MuVHJhbnNmZXJPd25lcnNoaXBSZXN1bHRIAFIRdHJhbnNmZXJPd25lcnNoaXASTAoNY2hlY2tV'
        'c2VybmFtZRggIAEoCzIkLmlwZXJvbi52MS5DaGF0cy5DaGVja1VzZXJuYW1lUmVzdWx0SABSDW'
        'NoZWNrVXNlcm5hbWUSRgoLcmVzb2x2ZUxpbmsYISABKAsyIi5pcGVyb24udjEuQ2hhdHMuUmVz'
        'b2x2ZUxpbmtSZXN1bHRIAFILcmVzb2x2ZUxpbmsSPQoIam9pbkNoYXQYIiABKAsyHy5pcGVyb2'
        '4udjEuQ2hhdHMuSm9pbkNoYXRSZXN1bHRIAFIIam9pbkNoYXQSRgoLaW52aXRlTGlua3MYIyAB'
        'KAsyIi5pcGVyb24udjEuQ2hhdHMuSW52aXRlTGlua3NSZXN1bHRIAFILaW52aXRlTGlua3MSVQ'
        'oQY3JlYXRlSW52aXRlTGluaxgkIAEoCzInLmlwZXJvbi52MS5DaGF0cy5DcmVhdGVJbnZpdGVM'
        'aW5rUmVzdWx0SABSEGNyZWF0ZUludml0ZUxpbmsSTwoOZWRpdEludml0ZUxpbmsYJSABKAsyJS'
        '5pcGVyb24udjEuQ2hhdHMuRWRpdEludml0ZUxpbmtSZXN1bHRIAFIOZWRpdEludml0ZUxpbmsS'
        'VQoQcmV2b2tlSW52aXRlTGluaxgmIAEoCzInLmlwZXJvbi52MS5DaGF0cy5SZXZva2VJbnZpdG'
        'VMaW5rUmVzdWx0SABSEHJldm9rZUludml0ZUxpbmsSbQoYZGVsZXRlUmV2b2tlZEludml0ZUxp'
        'bmtzGCcgASgLMi8uaXBlcm9uLnYxLkNoYXRzLkRlbGV0ZVJldm9rZWRJbnZpdGVMaW5rc1Jlc3'
        'VsdEgAUhhkZWxldGVSZXZva2VkSW52aXRlTGlua3MSSQoMam9pblJlcXVlc3RzGCggASgLMiMu'
        'aXBlcm9uLnYxLkNoYXRzLkpvaW5SZXF1ZXN0c1Jlc3VsdEgAUgxqb2luUmVxdWVzdHMSWAoRYW'
        '5zd2VySm9pblJlcXVlc3QYKSABKAsyKC5pcGVyb24udjEuQ2hhdHMuQW5zd2VySm9pblJlcXVl'
        'c3RSZXN1bHRIAFIRYW5zd2VySm9pblJlcXVlc3QSRgoLc2VhcmNoQ2hhdHMYKiABKAsyIi5pcG'
        'Vyb24udjEuQ2hhdHMuU2VhcmNoQ2hhdHNSZXN1bHRIAFILc2VhcmNoQ2hhdHMSNAoFd2F0Y2gY'
        'KyABKAsyHC5pcGVyb24udjEuQ2hhdHMuV2F0Y2hSZXN1bHRIAFIFd2F0Y2hCCgoIcmVzcG9uc2'
        'U=');

@$core.Deprecated('Use messagesDescriptor instead')
const Messages$json = {
  '1': 'Messages',
  '3': [
    Messages_History$json,
    Messages_HistoryResult$json,
    Messages_Send$json,
    Messages_ForwardFrom$json,
    Messages_SendResult$json,
    Messages_Scheduled$json,
    Messages_ScheduledResult$json,
    Messages_SendScheduledNow$json,
    Messages_SendScheduledNowResult$json,
    Messages_Reschedule$json,
    Messages_RescheduleResult$json,
    Messages_DeleteScheduled$json,
    Messages_DeleteScheduledResult$json,
    Messages_Edit$json,
    Messages_EditResult$json,
    Messages_Delete$json,
    Messages_DeleteResult$json,
    Messages_ReadContents$json,
    Messages_ReadContentsResult$json,
    Messages_Pin$json,
    Messages_PinResult$json,
    Messages_UnpinAll$json,
    Messages_UnpinAllResult$json,
    Messages_Pinned$json,
    Messages_PinnedResult$json,
    Messages_SetReactions$json,
    Messages_SetReactionsResult$json,
    Messages_ReadReactions$json,
    Messages_ReadReactionsResult$json,
    Messages_UnreadReactions$json,
    Messages_UnreadReactionsResult$json,
    Messages_Get$json,
    Messages_GetResult$json,
    Messages_ReadParticipants$json,
    Messages_ReadParticipant$json,
    Messages_ReadParticipantsResult$json,
    Messages_UnreadMentions$json,
    Messages_UnreadMentionsResult$json,
    Messages_ReadMentions$json,
    Messages_ReadMentionsResult$json,
    Messages_VotePoll$json,
    Messages_VotePollResult$json,
    Messages_ClosePoll$json,
    Messages_ClosePollResult$json,
    Messages_PollVoters$json,
    Messages_PollVoter$json,
    Messages_PollVotersResult$json,
    Messages_ReactionsList$json,
    Messages_ReactionsListResult$json,
    Messages_Search$json,
    Messages_GetViews$json,
    Messages_PostViews$json,
    Messages_GetViewsResult$json,
    Messages_OpenComments$json,
    Messages_OpenCommentsResult$json,
    Messages_SetCommentsClosed$json,
    Messages_Replies$json,
    Messages_RepliesResult$json,
    Messages_ReadReplies$json,
    Messages_ReadRepliesResult$json,
    Messages_SetCommentsClosedResult$json,
    Messages_SearchResult$json,
    Messages_Request$json,
    Messages_Response$json
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_History$json = {
  '1': 'History',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'offsetID', '3': 2, '4': 1, '5': 3, '10': 'offsetID'},
    {'1': 'limit', '3': 3, '4': 1, '5': 5, '10': 'limit'},
    {'1': 'aroundID', '3': 4, '4': 1, '5': 3, '10': 'aroundID'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_HistoryResult$json = {
  '1': 'HistoryResult',
  '2': [
    {'1': 'messages', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.ChatMessage', '10': 'messages'},
    {'1': 'hasMore', '3': 2, '4': 1, '5': 8, '10': 'hasMore'},
    {'1': 'hasNewer', '3': 3, '4': 1, '5': 8, '10': 'hasNewer'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_Send$json = {
  '1': 'Send',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'peerUserID', '3': 2, '4': 1, '5': 12, '10': 'peerUserID'},
    {'1': 'randomID', '3': 3, '4': 1, '5': 3, '10': 'randomID'},
    {'1': 'content', '3': 4, '4': 1, '5': 11, '6': '.iperon.v1.MessageContent', '10': 'content'},
    {'1': 'silent', '3': 5, '4': 1, '5': 8, '10': 'silent'},
    {'1': 'forwardFrom', '3': 6, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ForwardFrom', '10': 'forwardFrom'},
    {'1': 'scheduleDate', '3': 7, '4': 1, '5': 3, '10': 'scheduleDate'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ForwardFrom$json = {
  '1': 'ForwardFrom',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
    {'1': 'dropAuthor', '3': 3, '4': 1, '5': 8, '10': 'dropAuthor'},
    {'1': 'dropCaptions', '3': 4, '4': 1, '5': 8, '10': 'dropCaptions'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_SendResult$json = {
  '1': 'SendResult',
  '2': [
    {'1': 'message', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatMessage', '10': 'message'},
    {'1': 'updates', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
    {'1': 'scheduled', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.ScheduledMessage', '10': 'scheduled'},
    {'1': 'slowModeUntil', '3': 4, '4': 1, '5': 3, '10': 'slowModeUntil'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_Scheduled$json = {
  '1': 'Scheduled',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ScheduledResult$json = {
  '1': 'ScheduledResult',
  '2': [
    {'1': 'messages', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.ScheduledMessage', '10': 'messages'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_SendScheduledNow$json = {
  '1': 'SendScheduledNow',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'scheduledIDs', '3': 2, '4': 3, '5': 3, '10': 'scheduledIDs'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_SendScheduledNowResult$json = {
  '1': 'SendScheduledNowResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_Reschedule$json = {
  '1': 'Reschedule',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'scheduledID', '3': 2, '4': 1, '5': 3, '10': 'scheduledID'},
    {'1': 'date', '3': 3, '4': 1, '5': 3, '10': 'date'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_RescheduleResult$json = {
  '1': 'RescheduleResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_DeleteScheduled$json = {
  '1': 'DeleteScheduled',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'scheduledIDs', '3': 2, '4': 3, '5': 3, '10': 'scheduledIDs'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_DeleteScheduledResult$json = {
  '1': 'DeleteScheduledResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_Edit$json = {
  '1': 'Edit',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
    {'1': 'text', '3': 3, '4': 1, '5': 9, '10': 'text'},
    {'1': 'entities', '3': 4, '4': 3, '5': 11, '6': '.iperon.v1.MessageEntity', '10': 'entities'},
    {'1': 'replaceMedia', '3': 5, '4': 1, '5': 8, '10': 'replaceMedia'},
    {'1': 'media', '3': 6, '4': 3, '5': 11, '6': '.iperon.v1.MessageMedia', '10': 'media'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_EditResult$json = {
  '1': 'EditResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_Delete$json = {
  '1': 'Delete',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageIDs', '3': 2, '4': 3, '5': 3, '10': 'messageIDs'},
    {'1': 'forEveryone', '3': 3, '4': 1, '5': 8, '10': 'forEveryone'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_DeleteResult$json = {
  '1': 'DeleteResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReadContents$json = {
  '1': 'ReadContents',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageIDs', '3': 2, '4': 3, '5': 3, '10': 'messageIDs'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReadContentsResult$json = {
  '1': 'ReadContentsResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_Pin$json = {
  '1': 'Pin',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
    {'1': 'pinned', '3': 3, '4': 1, '5': 8, '10': 'pinned'},
    {'1': 'forEveryone', '3': 4, '4': 1, '5': 8, '10': 'forEveryone'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_PinResult$json = {
  '1': 'PinResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_UnpinAll$json = {
  '1': 'UnpinAll',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'forEveryone', '3': 2, '4': 1, '5': 8, '10': 'forEveryone'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_UnpinAllResult$json = {
  '1': 'UnpinAllResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_Pinned$json = {
  '1': 'Pinned',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_PinnedResult$json = {
  '1': 'PinnedResult',
  '2': [
    {'1': 'messages', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.ChatMessage', '10': 'messages'},
    {'1': 'sharedIDs', '3': 2, '4': 3, '5': 3, '10': 'sharedIDs'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_SetReactions$json = {
  '1': 'SetReactions',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
    {'1': 'emojis', '3': 3, '4': 3, '5': 9, '10': 'emojis'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_SetReactionsResult$json = {
  '1': 'SetReactionsResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReadReactions$json = {
  '1': 'ReadReactions',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageIDs', '3': 2, '4': 3, '5': 3, '10': 'messageIDs'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReadReactionsResult$json = {
  '1': 'ReadReactionsResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_UnreadReactions$json = {
  '1': 'UnreadReactions',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'limit', '3': 2, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_UnreadReactionsResult$json = {
  '1': 'UnreadReactionsResult',
  '2': [
    {'1': 'messages', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.ChatMessage', '10': 'messages'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_Get$json = {
  '1': 'Get',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageIDs', '3': 2, '4': 3, '5': 3, '10': 'messageIDs'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_GetResult$json = {
  '1': 'GetResult',
  '2': [
    {'1': 'messages', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.ChatMessage', '10': 'messages'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReadParticipants$json = {
  '1': 'ReadParticipants',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReadParticipant$json = {
  '1': 'ReadParticipant',
  '2': [
    {'1': 'userID', '3': 1, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'date', '3': 2, '4': 1, '5': 3, '10': 'date'},
    {'1': 'reaction', '3': 3, '4': 1, '5': 9, '10': 'reaction'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReadParticipantsResult$json = {
  '1': 'ReadParticipantsResult',
  '2': [
    {'1': 'status', '3': 1, '4': 1, '5': 14, '6': '.iperon.v1.Messages.ReadParticipantsResult.Status', '10': 'status'},
    {'1': 'readers', '3': 2, '4': 3, '5': 11, '6': '.iperon.v1.Messages.ReadParticipant', '10': 'readers'},
  ],
  '4': [Messages_ReadParticipantsResult_Status$json],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReadParticipantsResult_Status$json = {
  '1': 'Status',
  '2': [
    {'1': 'READ', '2': 0},
    {'1': 'NOT_READ', '2': 1},
    {'1': 'UNAVAILABLE', '2': 2},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_UnreadMentions$json = {
  '1': 'UnreadMentions',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'limit', '3': 2, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_UnreadMentionsResult$json = {
  '1': 'UnreadMentionsResult',
  '2': [
    {'1': 'messages', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.ChatMessage', '10': 'messages'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReadMentions$json = {
  '1': 'ReadMentions',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageIDs', '3': 2, '4': 3, '5': 3, '10': 'messageIDs'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReadMentionsResult$json = {
  '1': 'ReadMentionsResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_VotePoll$json = {
  '1': 'VotePoll',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
    {'1': 'options', '3': 3, '4': 3, '5': 5, '10': 'options'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_VotePollResult$json = {
  '1': 'VotePollResult',
  '2': [
    {'1': 'results', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.PollResults', '10': 'results'},
    {'1': 'updates', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ClosePoll$json = {
  '1': 'ClosePoll',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ClosePollResult$json = {
  '1': 'ClosePollResult',
  '2': [
    {'1': 'results', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.PollResults', '10': 'results'},
    {'1': 'updates', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_PollVoters$json = {
  '1': 'PollVoters',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
    {'1': 'option', '3': 3, '4': 1, '5': 5, '10': 'option'},
    {'1': 'offset', '3': 4, '4': 1, '5': 12, '10': 'offset'},
    {'1': 'limit', '3': 5, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_PollVoter$json = {
  '1': 'PollVoter',
  '2': [
    {'1': 'userID', '3': 1, '4': 1, '5': 12, '10': 'userID'},
    {'1': 'options', '3': 2, '4': 3, '5': 5, '10': 'options'},
    {'1': 'date', '3': 3, '4': 1, '5': 3, '10': 'date'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_PollVotersResult$json = {
  '1': 'PollVotersResult',
  '2': [
    {'1': 'voters', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.Messages.PollVoter', '10': 'voters'},
    {'1': 'nextOffset', '3': 2, '4': 1, '5': 12, '10': 'nextOffset'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReactionsList$json = {
  '1': 'ReactionsList',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageID', '3': 2, '4': 1, '5': 3, '10': 'messageID'},
    {'1': 'emoji', '3': 3, '4': 1, '5': 9, '10': 'emoji'},
    {'1': 'offset', '3': 4, '4': 1, '5': 12, '10': 'offset'},
    {'1': 'limit', '3': 5, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReactionsListResult$json = {
  '1': 'ReactionsListResult',
  '2': [
    {'1': 'reactions', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.MessageReaction', '10': 'reactions'},
    {'1': 'nextOffset', '3': 2, '4': 1, '5': 12, '10': 'nextOffset'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_Search$json = {
  '1': 'Search',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'query', '3': 2, '4': 1, '5': 9, '10': 'query'},
    {'1': 'offsetID', '3': 3, '4': 1, '5': 3, '10': 'offsetID'},
    {'1': 'limit', '3': 4, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_GetViews$json = {
  '1': 'GetViews',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'messageIDs', '3': 2, '4': 3, '5': 3, '10': 'messageIDs'},
    {'1': 'increment', '3': 3, '4': 1, '5': 8, '10': 'increment'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_PostViews$json = {
  '1': 'PostViews',
  '2': [
    {'1': 'messageID', '3': 1, '4': 1, '5': 3, '10': 'messageID'},
    {'1': 'views', '3': 2, '4': 1, '5': 5, '10': 'views'},
    {'1': 'comments', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.MessageComments', '10': 'comments'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_GetViewsResult$json = {
  '1': 'GetViewsResult',
  '2': [
    {'1': 'views', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.Messages.PostViews', '10': 'views'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_OpenComments$json = {
  '1': 'OpenComments',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'postID', '3': 2, '4': 1, '5': 3, '10': 'postID'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_OpenCommentsResult$json = {
  '1': 'OpenCommentsResult',
  '2': [
    {'1': 'thread', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.ChatInfo', '10': 'thread'},
    {'1': 'readInboxMaxID', '3': 2, '4': 1, '5': 3, '10': 'readInboxMaxID'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_SetCommentsClosed$json = {
  '1': 'SetCommentsClosed',
  '2': [
    {'1': 'chatID', '3': 1, '4': 1, '5': 12, '10': 'chatID'},
    {'1': 'postID', '3': 2, '4': 1, '5': 3, '10': 'postID'},
    {'1': 'closed', '3': 3, '4': 1, '5': 8, '10': 'closed'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_Replies$json = {
  '1': 'Replies',
  '2': [
    {'1': 'offsetID', '3': 1, '4': 1, '5': 3, '10': 'offsetID'},
    {'1': 'limit', '3': 2, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_RepliesResult$json = {
  '1': 'RepliesResult',
  '2': [
    {'1': 'replies', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.ThreadReply', '10': 'replies'},
    {'1': 'chats', '3': 2, '4': 3, '5': 11, '6': '.iperon.v1.ChatInfo', '10': 'chats'},
    {'1': 'nextOffsetID', '3': 3, '4': 1, '5': 3, '10': 'nextOffsetID'},
    {'1': 'unreadCount', '3': 4, '4': 1, '5': 5, '10': 'unreadCount'},
    {'1': 'readMaxID', '3': 5, '4': 1, '5': 3, '10': 'readMaxID'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReadReplies$json = {
  '1': 'ReadReplies',
  '2': [
    {'1': 'maxID', '3': 1, '4': 1, '5': 3, '10': 'maxID'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_ReadRepliesResult$json = {
  '1': 'ReadRepliesResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_SetCommentsClosedResult$json = {
  '1': 'SetCommentsClosedResult',
  '2': [
    {'1': 'updates', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Updates', '10': 'updates'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_SearchResult$json = {
  '1': 'SearchResult',
  '2': [
    {'1': 'status', '3': 1, '4': 1, '5': 14, '6': '.iperon.v1.Messages.SearchResult.Status', '10': 'status'},
    {'1': 'messages', '3': 2, '4': 3, '5': 11, '6': '.iperon.v1.ChatMessage', '10': 'messages'},
    {'1': 'nextOffsetID', '3': 3, '4': 1, '5': 3, '10': 'nextOffsetID'},
  ],
  '4': [Messages_SearchResult_Status$json],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_SearchResult_Status$json = {
  '1': 'Status',
  '2': [
    {'1': 'OK', '2': 0},
    {'1': 'QUERY_TOO_SHORT', '2': 1},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_Request$json = {
  '1': 'Request',
  '2': [
    {'1': 'history', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Messages.History', '9': 0, '10': 'history'},
    {'1': 'send', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.Messages.Send', '9': 0, '10': 'send'},
    {'1': 'edit', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.Messages.Edit', '9': 0, '10': 'edit'},
    {'1': 'delete', '3': 4, '4': 1, '5': 11, '6': '.iperon.v1.Messages.Delete', '9': 0, '10': 'delete'},
    {'1': 'readContents', '3': 5, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ReadContents', '9': 0, '10': 'readContents'},
    {'1': 'pin', '3': 6, '4': 1, '5': 11, '6': '.iperon.v1.Messages.Pin', '9': 0, '10': 'pin'},
    {'1': 'unpinAll', '3': 7, '4': 1, '5': 11, '6': '.iperon.v1.Messages.UnpinAll', '9': 0, '10': 'unpinAll'},
    {'1': 'pinned', '3': 8, '4': 1, '5': 11, '6': '.iperon.v1.Messages.Pinned', '9': 0, '10': 'pinned'},
    {'1': 'setReactions', '3': 9, '4': 1, '5': 11, '6': '.iperon.v1.Messages.SetReactions', '9': 0, '10': 'setReactions'},
    {'1': 'readReactions', '3': 10, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ReadReactions', '9': 0, '10': 'readReactions'},
    {'1': 'unreadReactions', '3': 11, '4': 1, '5': 11, '6': '.iperon.v1.Messages.UnreadReactions', '9': 0, '10': 'unreadReactions'},
    {'1': 'scheduled', '3': 12, '4': 1, '5': 11, '6': '.iperon.v1.Messages.Scheduled', '9': 0, '10': 'scheduled'},
    {'1': 'sendScheduledNow', '3': 13, '4': 1, '5': 11, '6': '.iperon.v1.Messages.SendScheduledNow', '9': 0, '10': 'sendScheduledNow'},
    {'1': 'reschedule', '3': 14, '4': 1, '5': 11, '6': '.iperon.v1.Messages.Reschedule', '9': 0, '10': 'reschedule'},
    {'1': 'deleteScheduled', '3': 15, '4': 1, '5': 11, '6': '.iperon.v1.Messages.DeleteScheduled', '9': 0, '10': 'deleteScheduled'},
    {'1': 'get', '3': 16, '4': 1, '5': 11, '6': '.iperon.v1.Messages.Get', '9': 0, '10': 'get'},
    {'1': 'readParticipants', '3': 17, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ReadParticipants', '9': 0, '10': 'readParticipants'},
    {'1': 'unreadMentions', '3': 18, '4': 1, '5': 11, '6': '.iperon.v1.Messages.UnreadMentions', '9': 0, '10': 'unreadMentions'},
    {'1': 'readMentions', '3': 19, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ReadMentions', '9': 0, '10': 'readMentions'},
    {'1': 'votePoll', '3': 20, '4': 1, '5': 11, '6': '.iperon.v1.Messages.VotePoll', '9': 0, '10': 'votePoll'},
    {'1': 'closePoll', '3': 21, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ClosePoll', '9': 0, '10': 'closePoll'},
    {'1': 'pollVoters', '3': 22, '4': 1, '5': 11, '6': '.iperon.v1.Messages.PollVoters', '9': 0, '10': 'pollVoters'},
    {'1': 'reactionsList', '3': 23, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ReactionsList', '9': 0, '10': 'reactionsList'},
    {'1': 'search', '3': 24, '4': 1, '5': 11, '6': '.iperon.v1.Messages.Search', '9': 0, '10': 'search'},
    {'1': 'getViews', '3': 25, '4': 1, '5': 11, '6': '.iperon.v1.Messages.GetViews', '9': 0, '10': 'getViews'},
    {'1': 'openComments', '3': 26, '4': 1, '5': 11, '6': '.iperon.v1.Messages.OpenComments', '9': 0, '10': 'openComments'},
    {'1': 'setCommentsClosed', '3': 27, '4': 1, '5': 11, '6': '.iperon.v1.Messages.SetCommentsClosed', '9': 0, '10': 'setCommentsClosed'},
    {'1': 'replies', '3': 28, '4': 1, '5': 11, '6': '.iperon.v1.Messages.Replies', '9': 0, '10': 'replies'},
    {'1': 'readReplies', '3': 29, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ReadReplies', '9': 0, '10': 'readReplies'},
  ],
  '8': [
    {'1': 'request'},
  ],
};

@$core.Deprecated('Use messagesDescriptor instead')
const Messages_Response$json = {
  '1': 'Response',
  '2': [
    {'1': 'history', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Messages.HistoryResult', '9': 0, '10': 'history'},
    {'1': 'send', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.Messages.SendResult', '9': 0, '10': 'send'},
    {'1': 'edit', '3': 3, '4': 1, '5': 11, '6': '.iperon.v1.Messages.EditResult', '9': 0, '10': 'edit'},
    {'1': 'delete', '3': 4, '4': 1, '5': 11, '6': '.iperon.v1.Messages.DeleteResult', '9': 0, '10': 'delete'},
    {'1': 'readContents', '3': 5, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ReadContentsResult', '9': 0, '10': 'readContents'},
    {'1': 'pin', '3': 6, '4': 1, '5': 11, '6': '.iperon.v1.Messages.PinResult', '9': 0, '10': 'pin'},
    {'1': 'unpinAll', '3': 7, '4': 1, '5': 11, '6': '.iperon.v1.Messages.UnpinAllResult', '9': 0, '10': 'unpinAll'},
    {'1': 'pinned', '3': 8, '4': 1, '5': 11, '6': '.iperon.v1.Messages.PinnedResult', '9': 0, '10': 'pinned'},
    {'1': 'setReactions', '3': 9, '4': 1, '5': 11, '6': '.iperon.v1.Messages.SetReactionsResult', '9': 0, '10': 'setReactions'},
    {'1': 'readReactions', '3': 10, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ReadReactionsResult', '9': 0, '10': 'readReactions'},
    {'1': 'unreadReactions', '3': 11, '4': 1, '5': 11, '6': '.iperon.v1.Messages.UnreadReactionsResult', '9': 0, '10': 'unreadReactions'},
    {'1': 'scheduled', '3': 12, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ScheduledResult', '9': 0, '10': 'scheduled'},
    {
      '1': 'sendScheduledNow',
      '3': 13,
      '4': 1,
      '5': 11,
      '6': '.iperon.v1.Messages.SendScheduledNowResult',
      '9': 0,
      '10': 'sendScheduledNow'
    },
    {'1': 'reschedule', '3': 14, '4': 1, '5': 11, '6': '.iperon.v1.Messages.RescheduleResult', '9': 0, '10': 'reschedule'},
    {'1': 'deleteScheduled', '3': 15, '4': 1, '5': 11, '6': '.iperon.v1.Messages.DeleteScheduledResult', '9': 0, '10': 'deleteScheduled'},
    {'1': 'get', '3': 16, '4': 1, '5': 11, '6': '.iperon.v1.Messages.GetResult', '9': 0, '10': 'get'},
    {
      '1': 'readParticipants',
      '3': 17,
      '4': 1,
      '5': 11,
      '6': '.iperon.v1.Messages.ReadParticipantsResult',
      '9': 0,
      '10': 'readParticipants'
    },
    {'1': 'unreadMentions', '3': 18, '4': 1, '5': 11, '6': '.iperon.v1.Messages.UnreadMentionsResult', '9': 0, '10': 'unreadMentions'},
    {'1': 'readMentions', '3': 19, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ReadMentionsResult', '9': 0, '10': 'readMentions'},
    {'1': 'votePoll', '3': 20, '4': 1, '5': 11, '6': '.iperon.v1.Messages.VotePollResult', '9': 0, '10': 'votePoll'},
    {'1': 'closePoll', '3': 21, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ClosePollResult', '9': 0, '10': 'closePoll'},
    {'1': 'pollVoters', '3': 22, '4': 1, '5': 11, '6': '.iperon.v1.Messages.PollVotersResult', '9': 0, '10': 'pollVoters'},
    {'1': 'reactionsList', '3': 23, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ReactionsListResult', '9': 0, '10': 'reactionsList'},
    {'1': 'search', '3': 24, '4': 1, '5': 11, '6': '.iperon.v1.Messages.SearchResult', '9': 0, '10': 'search'},
    {'1': 'getViews', '3': 25, '4': 1, '5': 11, '6': '.iperon.v1.Messages.GetViewsResult', '9': 0, '10': 'getViews'},
    {'1': 'openComments', '3': 26, '4': 1, '5': 11, '6': '.iperon.v1.Messages.OpenCommentsResult', '9': 0, '10': 'openComments'},
    {
      '1': 'setCommentsClosed',
      '3': 27,
      '4': 1,
      '5': 11,
      '6': '.iperon.v1.Messages.SetCommentsClosedResult',
      '9': 0,
      '10': 'setCommentsClosed'
    },
    {'1': 'replies', '3': 28, '4': 1, '5': 11, '6': '.iperon.v1.Messages.RepliesResult', '9': 0, '10': 'replies'},
    {'1': 'readReplies', '3': 29, '4': 1, '5': 11, '6': '.iperon.v1.Messages.ReadRepliesResult', '9': 0, '10': 'readReplies'},
  ],
  '8': [
    {'1': 'response'},
  ],
};

/// Descriptor for `Messages`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messagesDescriptor =
    $convert.base64Decode('CghNZXNzYWdlcxpvCgdIaXN0b3J5EhYKBmNoYXRJRBgBIAEoDFIGY2hhdElEEhoKCG9mZnNldE'
        'lEGAIgASgDUghvZmZzZXRJRBIUCgVsaW1pdBgDIAEoBVIFbGltaXQSGgoIYXJvdW5kSUQYBCAB'
        'KANSCGFyb3VuZElEGnkKDUhpc3RvcnlSZXN1bHQSMgoIbWVzc2FnZXMYASADKAsyFi5pcGVyb2'
        '4udjEuQ2hhdE1lc3NhZ2VSCG1lc3NhZ2VzEhgKB2hhc01vcmUYAiABKAhSB2hhc01vcmUSGgoI'
        'aGFzTmV3ZXIYAyABKAhSCGhhc05ld2VyGo4CCgRTZW5kEhYKBmNoYXRJRBgBIAEoDFIGY2hhdE'
        'lEEh4KCnBlZXJVc2VySUQYAiABKAxSCnBlZXJVc2VySUQSGgoIcmFuZG9tSUQYAyABKANSCHJh'
        'bmRvbUlEEjMKB2NvbnRlbnQYBCABKAsyGS5pcGVyb24udjEuTWVzc2FnZUNvbnRlbnRSB2Nvbn'
        'RlbnQSFgoGc2lsZW50GAUgASgIUgZzaWxlbnQSQQoLZm9yd2FyZEZyb20YBiABKAsyHy5pcGVy'
        'b24udjEuTWVzc2FnZXMuRm9yd2FyZEZyb21SC2ZvcndhcmRGcm9tEiIKDHNjaGVkdWxlRGF0ZR'
        'gHIAEoA1IMc2NoZWR1bGVEYXRlGocBCgtGb3J3YXJkRnJvbRIWCgZjaGF0SUQYASABKAxSBmNo'
        'YXRJRBIcCgltZXNzYWdlSUQYAiABKANSCW1lc3NhZ2VJRBIeCgpkcm9wQXV0aG9yGAMgASgIUg'
        'pkcm9wQXV0aG9yEiIKDGRyb3BDYXB0aW9ucxgEIAEoCFIMZHJvcENhcHRpb25zGs0BCgpTZW5k'
        'UmVzdWx0EjAKB21lc3NhZ2UYASABKAsyFi5pcGVyb24udjEuQ2hhdE1lc3NhZ2VSB21lc3NhZ2'
        'USLAoHdXBkYXRlcxgCIAEoCzISLmlwZXJvbi52MS5VcGRhdGVzUgd1cGRhdGVzEjkKCXNjaGVk'
        'dWxlZBgDIAEoCzIbLmlwZXJvbi52MS5TY2hlZHVsZWRNZXNzYWdlUglzY2hlZHVsZWQSJAoNc2'
        'xvd01vZGVVbnRpbBgEIAEoA1INc2xvd01vZGVVbnRpbBojCglTY2hlZHVsZWQSFgoGY2hhdElE'
        'GAEgASgMUgZjaGF0SUQaSgoPU2NoZWR1bGVkUmVzdWx0EjcKCG1lc3NhZ2VzGAEgAygLMhsuaX'
        'Blcm9uLnYxLlNjaGVkdWxlZE1lc3NhZ2VSCG1lc3NhZ2VzGk4KEFNlbmRTY2hlZHVsZWROb3cS'
        'FgoGY2hhdElEGAEgASgMUgZjaGF0SUQSIgoMc2NoZWR1bGVkSURzGAIgAygDUgxzY2hlZHVsZW'
        'RJRHMaRgoWU2VuZFNjaGVkdWxlZE5vd1Jlc3VsdBIsCgd1cGRhdGVzGAEgASgLMhIuaXBlcm9u'
        'LnYxLlVwZGF0ZXNSB3VwZGF0ZXMaWgoKUmVzY2hlZHVsZRIWCgZjaGF0SUQYASABKAxSBmNoYX'
        'RJRBIgCgtzY2hlZHVsZWRJRBgCIAEoA1ILc2NoZWR1bGVkSUQSEgoEZGF0ZRgDIAEoA1IEZGF0'
        'ZRpAChBSZXNjaGVkdWxlUmVzdWx0EiwKB3VwZGF0ZXMYASABKAsyEi5pcGVyb24udjEuVXBkYX'
        'Rlc1IHdXBkYXRlcxpNCg9EZWxldGVTY2hlZHVsZWQSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQS'
        'IgoMc2NoZWR1bGVkSURzGAIgAygDUgxzY2hlZHVsZWRJRHMaRQoVRGVsZXRlU2NoZWR1bGVkUm'
        'VzdWx0EiwKB3VwZGF0ZXMYASABKAsyEi5pcGVyb24udjEuVXBkYXRlc1IHdXBkYXRlcxrZAQoE'
        'RWRpdBIWCgZjaGF0SUQYASABKAxSBmNoYXRJRBIcCgltZXNzYWdlSUQYAiABKANSCW1lc3NhZ2'
        'VJRBISCgR0ZXh0GAMgASgJUgR0ZXh0EjQKCGVudGl0aWVzGAQgAygLMhguaXBlcm9uLnYxLk1l'
        'c3NhZ2VFbnRpdHlSCGVudGl0aWVzEiIKDHJlcGxhY2VNZWRpYRgFIAEoCFIMcmVwbGFjZU1lZG'
        'lhEi0KBW1lZGlhGAYgAygLMhcuaXBlcm9uLnYxLk1lc3NhZ2VNZWRpYVIFbWVkaWEaOgoKRWRp'
        'dFJlc3VsdBIsCgd1cGRhdGVzGAEgASgLMhIuaXBlcm9uLnYxLlVwZGF0ZXNSB3VwZGF0ZXMaYg'
        'oGRGVsZXRlEhYKBmNoYXRJRBgBIAEoDFIGY2hhdElEEh4KCm1lc3NhZ2VJRHMYAiADKANSCm1l'
        'c3NhZ2VJRHMSIAoLZm9yRXZlcnlvbmUYAyABKAhSC2ZvckV2ZXJ5b25lGjwKDERlbGV0ZVJlc3'
        'VsdBIsCgd1cGRhdGVzGAEgASgLMhIuaXBlcm9uLnYxLlVwZGF0ZXNSB3VwZGF0ZXMaRgoMUmVh'
        'ZENvbnRlbnRzEhYKBmNoYXRJRBgBIAEoDFIGY2hhdElEEh4KCm1lc3NhZ2VJRHMYAiADKANSCm'
        '1lc3NhZ2VJRHMaQgoSUmVhZENvbnRlbnRzUmVzdWx0EiwKB3VwZGF0ZXMYASABKAsyEi5pcGVy'
        'b24udjEuVXBkYXRlc1IHdXBkYXRlcxp1CgNQaW4SFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSHA'
        'oJbWVzc2FnZUlEGAIgASgDUgltZXNzYWdlSUQSFgoGcGlubmVkGAMgASgIUgZwaW5uZWQSIAoL'
        'Zm9yRXZlcnlvbmUYBCABKAhSC2ZvckV2ZXJ5b25lGjkKCVBpblJlc3VsdBIsCgd1cGRhdGVzGA'
        'EgASgLMhIuaXBlcm9uLnYxLlVwZGF0ZXNSB3VwZGF0ZXMaRAoIVW5waW5BbGwSFgoGY2hhdElE'
        'GAEgASgMUgZjaGF0SUQSIAoLZm9yRXZlcnlvbmUYAiABKAhSC2ZvckV2ZXJ5b25lGj4KDlVucG'
        'luQWxsUmVzdWx0EiwKB3VwZGF0ZXMYASABKAsyEi5pcGVyb24udjEuVXBkYXRlc1IHdXBkYXRl'
        'cxogCgZQaW5uZWQSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQaYAoMUGlubmVkUmVzdWx0EjIKCG'
        '1lc3NhZ2VzGAEgAygLMhYuaXBlcm9uLnYxLkNoYXRNZXNzYWdlUghtZXNzYWdlcxIcCglzaGFy'
        'ZWRJRHMYAiADKANSCXNoYXJlZElEcxpcCgxTZXRSZWFjdGlvbnMSFgoGY2hhdElEGAEgASgMUg'
        'ZjaGF0SUQSHAoJbWVzc2FnZUlEGAIgASgDUgltZXNzYWdlSUQSFgoGZW1vamlzGAMgAygJUgZl'
        'bW9qaXMaQgoSU2V0UmVhY3Rpb25zUmVzdWx0EiwKB3VwZGF0ZXMYASABKAsyEi5pcGVyb24udj'
        'EuVXBkYXRlc1IHdXBkYXRlcxpHCg1SZWFkUmVhY3Rpb25zEhYKBmNoYXRJRBgBIAEoDFIGY2hh'
        'dElEEh4KCm1lc3NhZ2VJRHMYAiADKANSCm1lc3NhZ2VJRHMaQwoTUmVhZFJlYWN0aW9uc1Jlc3'
        'VsdBIsCgd1cGRhdGVzGAEgASgLMhIuaXBlcm9uLnYxLlVwZGF0ZXNSB3VwZGF0ZXMaPwoPVW5y'
        'ZWFkUmVhY3Rpb25zEhYKBmNoYXRJRBgBIAEoDFIGY2hhdElEEhQKBWxpbWl0GAIgASgFUgVsaW'
        '1pdBpLChVVbnJlYWRSZWFjdGlvbnNSZXN1bHQSMgoIbWVzc2FnZXMYASADKAsyFi5pcGVyb24u'
        'djEuQ2hhdE1lc3NhZ2VSCG1lc3NhZ2VzGj0KA0dldBIWCgZjaGF0SUQYASABKAxSBmNoYXRJRB'
        'IeCgptZXNzYWdlSURzGAIgAygDUgptZXNzYWdlSURzGj8KCUdldFJlc3VsdBIyCghtZXNzYWdl'
        'cxgBIAMoCzIWLmlwZXJvbi52MS5DaGF0TWVzc2FnZVIIbWVzc2FnZXMaSAoQUmVhZFBhcnRpY2'
        'lwYW50cxIWCgZjaGF0SUQYASABKAxSBmNoYXRJRBIcCgltZXNzYWdlSUQYAiABKANSCW1lc3Nh'
        'Z2VJRBpZCg9SZWFkUGFydGljaXBhbnQSFgoGdXNlcklEGAEgASgMUgZ1c2VySUQSEgoEZGF0ZR'
        'gCIAEoA1IEZGF0ZRIaCghyZWFjdGlvbhgDIAEoCVIIcmVhY3Rpb24a1QEKFlJlYWRQYXJ0aWNp'
        'cGFudHNSZXN1bHQSSQoGc3RhdHVzGAEgASgOMjEuaXBlcm9uLnYxLk1lc3NhZ2VzLlJlYWRQYX'
        'J0aWNpcGFudHNSZXN1bHQuU3RhdHVzUgZzdGF0dXMSPQoHcmVhZGVycxgCIAMoCzIjLmlwZXJv'
        'bi52MS5NZXNzYWdlcy5SZWFkUGFydGljaXBhbnRSB3JlYWRlcnMiMQoGU3RhdHVzEggKBFJFQU'
        'QQABIMCghOT1RfUkVBRBABEg8KC1VOQVZBSUxBQkxFEAIaPgoOVW5yZWFkTWVudGlvbnMSFgoG'
        'Y2hhdElEGAEgASgMUgZjaGF0SUQSFAoFbGltaXQYAiABKAVSBWxpbWl0GkoKFFVucmVhZE1lbn'
        'Rpb25zUmVzdWx0EjIKCG1lc3NhZ2VzGAEgAygLMhYuaXBlcm9uLnYxLkNoYXRNZXNzYWdlUght'
        'ZXNzYWdlcxpGCgxSZWFkTWVudGlvbnMSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSHgoKbWVzc2'
        'FnZUlEcxgCIAMoA1IKbWVzc2FnZUlEcxpCChJSZWFkTWVudGlvbnNSZXN1bHQSLAoHdXBkYXRl'
        'cxgBIAEoCzISLmlwZXJvbi52MS5VcGRhdGVzUgd1cGRhdGVzGloKCFZvdGVQb2xsEhYKBmNoYX'
        'RJRBgBIAEoDFIGY2hhdElEEhwKCW1lc3NhZ2VJRBgCIAEoA1IJbWVzc2FnZUlEEhgKB29wdGlv'
        'bnMYAyADKAVSB29wdGlvbnMacAoOVm90ZVBvbGxSZXN1bHQSMAoHcmVzdWx0cxgBIAEoCzIWLm'
        'lwZXJvbi52MS5Qb2xsUmVzdWx0c1IHcmVzdWx0cxIsCgd1cGRhdGVzGAIgASgLMhIuaXBlcm9u'
        'LnYxLlVwZGF0ZXNSB3VwZGF0ZXMaQQoJQ2xvc2VQb2xsEhYKBmNoYXRJRBgBIAEoDFIGY2hhdE'
        'lEEhwKCW1lc3NhZ2VJRBgCIAEoA1IJbWVzc2FnZUlEGnEKD0Nsb3NlUG9sbFJlc3VsdBIwCgdy'
        'ZXN1bHRzGAEgASgLMhYuaXBlcm9uLnYxLlBvbGxSZXN1bHRzUgdyZXN1bHRzEiwKB3VwZGF0ZX'
        'MYAiABKAsyEi5pcGVyb24udjEuVXBkYXRlc1IHdXBkYXRlcxqIAQoKUG9sbFZvdGVycxIWCgZj'
        'aGF0SUQYASABKAxSBmNoYXRJRBIcCgltZXNzYWdlSUQYAiABKANSCW1lc3NhZ2VJRBIWCgZvcH'
        'Rpb24YAyABKAVSBm9wdGlvbhIWCgZvZmZzZXQYBCABKAxSBm9mZnNldBIUCgVsaW1pdBgFIAEo'
        'BVIFbGltaXQaUQoJUG9sbFZvdGVyEhYKBnVzZXJJRBgBIAEoDFIGdXNlcklEEhgKB29wdGlvbn'
        'MYAiADKAVSB29wdGlvbnMSEgoEZGF0ZRgDIAEoA1IEZGF0ZRppChBQb2xsVm90ZXJzUmVzdWx0'
        'EjUKBnZvdGVycxgBIAMoCzIdLmlwZXJvbi52MS5NZXNzYWdlcy5Qb2xsVm90ZXJSBnZvdGVycx'
        'IeCgpuZXh0T2Zmc2V0GAIgASgMUgpuZXh0T2Zmc2V0GokBCg1SZWFjdGlvbnNMaXN0EhYKBmNo'
        'YXRJRBgBIAEoDFIGY2hhdElEEhwKCW1lc3NhZ2VJRBgCIAEoA1IJbWVzc2FnZUlEEhQKBWVtb2'
        'ppGAMgASgJUgVlbW9qaRIWCgZvZmZzZXQYBCABKAxSBm9mZnNldBIUCgVsaW1pdBgFIAEoBVIF'
        'bGltaXQabwoTUmVhY3Rpb25zTGlzdFJlc3VsdBI4CglyZWFjdGlvbnMYASADKAsyGi5pcGVyb2'
        '4udjEuTWVzc2FnZVJlYWN0aW9uUglyZWFjdGlvbnMSHgoKbmV4dE9mZnNldBgCIAEoDFIKbmV4'
        'dE9mZnNldBpoCgZTZWFyY2gSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSFAoFcXVlcnkYAiABKA'
        'lSBXF1ZXJ5EhoKCG9mZnNldElEGAMgASgDUghvZmZzZXRJRBIUCgVsaW1pdBgEIAEoBVIFbGlt'
        'aXQaYAoIR2V0Vmlld3MSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQSHgoKbWVzc2FnZUlEcxgCIA'
        'MoA1IKbWVzc2FnZUlEcxIcCglpbmNyZW1lbnQYAyABKAhSCWluY3JlbWVudBp3CglQb3N0Vmll'
        'd3MSHAoJbWVzc2FnZUlEGAEgASgDUgltZXNzYWdlSUQSFAoFdmlld3MYAiABKAVSBXZpZXdzEj'
        'YKCGNvbW1lbnRzGAMgASgLMhouaXBlcm9uLnYxLk1lc3NhZ2VDb21tZW50c1IIY29tbWVudHMa'
        'RQoOR2V0Vmlld3NSZXN1bHQSMwoFdmlld3MYASADKAsyHS5pcGVyb24udjEuTWVzc2FnZXMuUG'
        '9zdFZpZXdzUgV2aWV3cxo+CgxPcGVuQ29tbWVudHMSFgoGY2hhdElEGAEgASgMUgZjaGF0SUQS'
        'FgoGcG9zdElEGAIgASgDUgZwb3N0SUQaaQoST3BlbkNvbW1lbnRzUmVzdWx0EisKBnRocmVhZB'
        'gBIAEoCzITLmlwZXJvbi52MS5DaGF0SW5mb1IGdGhyZWFkEiYKDnJlYWRJbmJveE1heElEGAIg'
        'ASgDUg5yZWFkSW5ib3hNYXhJRBpbChFTZXRDb21tZW50c0Nsb3NlZBIWCgZjaGF0SUQYASABKA'
        'xSBmNoYXRJRBIWCgZwb3N0SUQYAiABKANSBnBvc3RJRBIWCgZjbG9zZWQYAyABKAhSBmNsb3Nl'
        'ZBo7CgdSZXBsaWVzEhoKCG9mZnNldElEGAEgASgDUghvZmZzZXRJRBIUCgVsaW1pdBgCIAEoBV'
        'IFbGltaXQa0AEKDVJlcGxpZXNSZXN1bHQSMAoHcmVwbGllcxgBIAMoCzIWLmlwZXJvbi52MS5U'
        'aHJlYWRSZXBseVIHcmVwbGllcxIpCgVjaGF0cxgCIAMoCzITLmlwZXJvbi52MS5DaGF0SW5mb1'
        'IFY2hhdHMSIgoMbmV4dE9mZnNldElEGAMgASgDUgxuZXh0T2Zmc2V0SUQSIAoLdW5yZWFkQ291'
        'bnQYBCABKAVSC3VucmVhZENvdW50EhwKCXJlYWRNYXhJRBgFIAEoA1IJcmVhZE1heElEGiMKC1'
        'JlYWRSZXBsaWVzEhQKBW1heElEGAEgASgDUgVtYXhJRBpBChFSZWFkUmVwbGllc1Jlc3VsdBIs'
        'Cgd1cGRhdGVzGAEgASgLMhIuaXBlcm9uLnYxLlVwZGF0ZXNSB3VwZGF0ZXMaRwoXU2V0Q29tbW'
        'VudHNDbG9zZWRSZXN1bHQSLAoHdXBkYXRlcxgBIAEoCzISLmlwZXJvbi52MS5VcGRhdGVzUgd1'
        'cGRhdGVzGs4BCgxTZWFyY2hSZXN1bHQSPwoGc3RhdHVzGAEgASgOMicuaXBlcm9uLnYxLk1lc3'
        'NhZ2VzLlNlYXJjaFJlc3VsdC5TdGF0dXNSBnN0YXR1cxIyCghtZXNzYWdlcxgCIAMoCzIWLmlw'
        'ZXJvbi52MS5DaGF0TWVzc2FnZVIIbWVzc2FnZXMSIgoMbmV4dE9mZnNldElEGAMgASgDUgxuZX'
        'h0T2Zmc2V0SUQiJQoGU3RhdHVzEgYKAk9LEAASEwoPUVVFUllfVE9PX1NIT1JUEAEagg8KB1Jl'
        'cXVlc3QSNwoHaGlzdG9yeRgBIAEoCzIbLmlwZXJvbi52MS5NZXNzYWdlcy5IaXN0b3J5SABSB2'
        'hpc3RvcnkSLgoEc2VuZBgCIAEoCzIYLmlwZXJvbi52MS5NZXNzYWdlcy5TZW5kSABSBHNlbmQS'
        'LgoEZWRpdBgDIAEoCzIYLmlwZXJvbi52MS5NZXNzYWdlcy5FZGl0SABSBGVkaXQSNAoGZGVsZX'
        'RlGAQgASgLMhouaXBlcm9uLnYxLk1lc3NhZ2VzLkRlbGV0ZUgAUgZkZWxldGUSRgoMcmVhZENv'
        'bnRlbnRzGAUgASgLMiAuaXBlcm9uLnYxLk1lc3NhZ2VzLlJlYWRDb250ZW50c0gAUgxyZWFkQ2'
        '9udGVudHMSKwoDcGluGAYgASgLMhcuaXBlcm9uLnYxLk1lc3NhZ2VzLlBpbkgAUgNwaW4SOgoI'
        'dW5waW5BbGwYByABKAsyHC5pcGVyb24udjEuTWVzc2FnZXMuVW5waW5BbGxIAFIIdW5waW5BbG'
        'wSNAoGcGlubmVkGAggASgLMhouaXBlcm9uLnYxLk1lc3NhZ2VzLlBpbm5lZEgAUgZwaW5uZWQS'
        'RgoMc2V0UmVhY3Rpb25zGAkgASgLMiAuaXBlcm9uLnYxLk1lc3NhZ2VzLlNldFJlYWN0aW9uc0'
        'gAUgxzZXRSZWFjdGlvbnMSSQoNcmVhZFJlYWN0aW9ucxgKIAEoCzIhLmlwZXJvbi52MS5NZXNz'
        'YWdlcy5SZWFkUmVhY3Rpb25zSABSDXJlYWRSZWFjdGlvbnMSTwoPdW5yZWFkUmVhY3Rpb25zGA'
        'sgASgLMiMuaXBlcm9uLnYxLk1lc3NhZ2VzLlVucmVhZFJlYWN0aW9uc0gAUg91bnJlYWRSZWFj'
        'dGlvbnMSPQoJc2NoZWR1bGVkGAwgASgLMh0uaXBlcm9uLnYxLk1lc3NhZ2VzLlNjaGVkdWxlZE'
        'gAUglzY2hlZHVsZWQSUgoQc2VuZFNjaGVkdWxlZE5vdxgNIAEoCzIkLmlwZXJvbi52MS5NZXNz'
        'YWdlcy5TZW5kU2NoZWR1bGVkTm93SABSEHNlbmRTY2hlZHVsZWROb3cSQAoKcmVzY2hlZHVsZR'
        'gOIAEoCzIeLmlwZXJvbi52MS5NZXNzYWdlcy5SZXNjaGVkdWxlSABSCnJlc2NoZWR1bGUSTwoP'
        'ZGVsZXRlU2NoZWR1bGVkGA8gASgLMiMuaXBlcm9uLnYxLk1lc3NhZ2VzLkRlbGV0ZVNjaGVkdW'
        'xlZEgAUg9kZWxldGVTY2hlZHVsZWQSKwoDZ2V0GBAgASgLMhcuaXBlcm9uLnYxLk1lc3NhZ2Vz'
        'LkdldEgAUgNnZXQSUgoQcmVhZFBhcnRpY2lwYW50cxgRIAEoCzIkLmlwZXJvbi52MS5NZXNzYW'
        'dlcy5SZWFkUGFydGljaXBhbnRzSABSEHJlYWRQYXJ0aWNpcGFudHMSTAoOdW5yZWFkTWVudGlv'
        'bnMYEiABKAsyIi5pcGVyb24udjEuTWVzc2FnZXMuVW5yZWFkTWVudGlvbnNIAFIOdW5yZWFkTW'
        'VudGlvbnMSRgoMcmVhZE1lbnRpb25zGBMgASgLMiAuaXBlcm9uLnYxLk1lc3NhZ2VzLlJlYWRN'
        'ZW50aW9uc0gAUgxyZWFkTWVudGlvbnMSOgoIdm90ZVBvbGwYFCABKAsyHC5pcGVyb24udjEuTW'
        'Vzc2FnZXMuVm90ZVBvbGxIAFIIdm90ZVBvbGwSPQoJY2xvc2VQb2xsGBUgASgLMh0uaXBlcm9u'
        'LnYxLk1lc3NhZ2VzLkNsb3NlUG9sbEgAUgljbG9zZVBvbGwSQAoKcG9sbFZvdGVycxgWIAEoCz'
        'IeLmlwZXJvbi52MS5NZXNzYWdlcy5Qb2xsVm90ZXJzSABSCnBvbGxWb3RlcnMSSQoNcmVhY3Rp'
        'b25zTGlzdBgXIAEoCzIhLmlwZXJvbi52MS5NZXNzYWdlcy5SZWFjdGlvbnNMaXN0SABSDXJlYW'
        'N0aW9uc0xpc3QSNAoGc2VhcmNoGBggASgLMhouaXBlcm9uLnYxLk1lc3NhZ2VzLlNlYXJjaEgA'
        'UgZzZWFyY2gSOgoIZ2V0Vmlld3MYGSABKAsyHC5pcGVyb24udjEuTWVzc2FnZXMuR2V0Vmlld3'
        'NIAFIIZ2V0Vmlld3MSRgoMb3BlbkNvbW1lbnRzGBogASgLMiAuaXBlcm9uLnYxLk1lc3NhZ2Vz'
        'Lk9wZW5Db21tZW50c0gAUgxvcGVuQ29tbWVudHMSVQoRc2V0Q29tbWVudHNDbG9zZWQYGyABKA'
        'syJS5pcGVyb24udjEuTWVzc2FnZXMuU2V0Q29tbWVudHNDbG9zZWRIAFIRc2V0Q29tbWVudHND'
        'bG9zZWQSNwoHcmVwbGllcxgcIAEoCzIbLmlwZXJvbi52MS5NZXNzYWdlcy5SZXBsaWVzSABSB3'
        'JlcGxpZXMSQwoLcmVhZFJlcGxpZXMYHSABKAsyHy5pcGVyb24udjEuTWVzc2FnZXMuUmVhZFJl'
        'cGxpZXNIAFILcmVhZFJlcGxpZXNCCQoHcmVxdWVzdBqyEAoIUmVzcG9uc2USPQoHaGlzdG9yeR'
        'gBIAEoCzIhLmlwZXJvbi52MS5NZXNzYWdlcy5IaXN0b3J5UmVzdWx0SABSB2hpc3RvcnkSNAoE'
        'c2VuZBgCIAEoCzIeLmlwZXJvbi52MS5NZXNzYWdlcy5TZW5kUmVzdWx0SABSBHNlbmQSNAoEZW'
        'RpdBgDIAEoCzIeLmlwZXJvbi52MS5NZXNzYWdlcy5FZGl0UmVzdWx0SABSBGVkaXQSOgoGZGVs'
        'ZXRlGAQgASgLMiAuaXBlcm9uLnYxLk1lc3NhZ2VzLkRlbGV0ZVJlc3VsdEgAUgZkZWxldGUSTA'
        'oMcmVhZENvbnRlbnRzGAUgASgLMiYuaXBlcm9uLnYxLk1lc3NhZ2VzLlJlYWRDb250ZW50c1Jl'
        'c3VsdEgAUgxyZWFkQ29udGVudHMSMQoDcGluGAYgASgLMh0uaXBlcm9uLnYxLk1lc3NhZ2VzLl'
        'BpblJlc3VsdEgAUgNwaW4SQAoIdW5waW5BbGwYByABKAsyIi5pcGVyb24udjEuTWVzc2FnZXMu'
        'VW5waW5BbGxSZXN1bHRIAFIIdW5waW5BbGwSOgoGcGlubmVkGAggASgLMiAuaXBlcm9uLnYxLk'
        '1lc3NhZ2VzLlBpbm5lZFJlc3VsdEgAUgZwaW5uZWQSTAoMc2V0UmVhY3Rpb25zGAkgASgLMiYu'
        'aXBlcm9uLnYxLk1lc3NhZ2VzLlNldFJlYWN0aW9uc1Jlc3VsdEgAUgxzZXRSZWFjdGlvbnMSTw'
        'oNcmVhZFJlYWN0aW9ucxgKIAEoCzInLmlwZXJvbi52MS5NZXNzYWdlcy5SZWFkUmVhY3Rpb25z'
        'UmVzdWx0SABSDXJlYWRSZWFjdGlvbnMSVQoPdW5yZWFkUmVhY3Rpb25zGAsgASgLMikuaXBlcm'
        '9uLnYxLk1lc3NhZ2VzLlVucmVhZFJlYWN0aW9uc1Jlc3VsdEgAUg91bnJlYWRSZWFjdGlvbnMS'
        'QwoJc2NoZWR1bGVkGAwgASgLMiMuaXBlcm9uLnYxLk1lc3NhZ2VzLlNjaGVkdWxlZFJlc3VsdE'
        'gAUglzY2hlZHVsZWQSWAoQc2VuZFNjaGVkdWxlZE5vdxgNIAEoCzIqLmlwZXJvbi52MS5NZXNz'
        'YWdlcy5TZW5kU2NoZWR1bGVkTm93UmVzdWx0SABSEHNlbmRTY2hlZHVsZWROb3cSRgoKcmVzY2'
        'hlZHVsZRgOIAEoCzIkLmlwZXJvbi52MS5NZXNzYWdlcy5SZXNjaGVkdWxlUmVzdWx0SABSCnJl'
        'c2NoZWR1bGUSVQoPZGVsZXRlU2NoZWR1bGVkGA8gASgLMikuaXBlcm9uLnYxLk1lc3NhZ2VzLk'
        'RlbGV0ZVNjaGVkdWxlZFJlc3VsdEgAUg9kZWxldGVTY2hlZHVsZWQSMQoDZ2V0GBAgASgLMh0u'
        'aXBlcm9uLnYxLk1lc3NhZ2VzLkdldFJlc3VsdEgAUgNnZXQSWAoQcmVhZFBhcnRpY2lwYW50cx'
        'gRIAEoCzIqLmlwZXJvbi52MS5NZXNzYWdlcy5SZWFkUGFydGljaXBhbnRzUmVzdWx0SABSEHJl'
        'YWRQYXJ0aWNpcGFudHMSUgoOdW5yZWFkTWVudGlvbnMYEiABKAsyKC5pcGVyb24udjEuTWVzc2'
        'FnZXMuVW5yZWFkTWVudGlvbnNSZXN1bHRIAFIOdW5yZWFkTWVudGlvbnMSTAoMcmVhZE1lbnRp'
        'b25zGBMgASgLMiYuaXBlcm9uLnYxLk1lc3NhZ2VzLlJlYWRNZW50aW9uc1Jlc3VsdEgAUgxyZW'
        'FkTWVudGlvbnMSQAoIdm90ZVBvbGwYFCABKAsyIi5pcGVyb24udjEuTWVzc2FnZXMuVm90ZVBv'
        'bGxSZXN1bHRIAFIIdm90ZVBvbGwSQwoJY2xvc2VQb2xsGBUgASgLMiMuaXBlcm9uLnYxLk1lc3'
        'NhZ2VzLkNsb3NlUG9sbFJlc3VsdEgAUgljbG9zZVBvbGwSRgoKcG9sbFZvdGVycxgWIAEoCzIk'
        'LmlwZXJvbi52MS5NZXNzYWdlcy5Qb2xsVm90ZXJzUmVzdWx0SABSCnBvbGxWb3RlcnMSTwoNcm'
        'VhY3Rpb25zTGlzdBgXIAEoCzInLmlwZXJvbi52MS5NZXNzYWdlcy5SZWFjdGlvbnNMaXN0UmVz'
        'dWx0SABSDXJlYWN0aW9uc0xpc3QSOgoGc2VhcmNoGBggASgLMiAuaXBlcm9uLnYxLk1lc3NhZ2'
        'VzLlNlYXJjaFJlc3VsdEgAUgZzZWFyY2gSQAoIZ2V0Vmlld3MYGSABKAsyIi5pcGVyb24udjEu'
        'TWVzc2FnZXMuR2V0Vmlld3NSZXN1bHRIAFIIZ2V0Vmlld3MSTAoMb3BlbkNvbW1lbnRzGBogAS'
        'gLMiYuaXBlcm9uLnYxLk1lc3NhZ2VzLk9wZW5Db21tZW50c1Jlc3VsdEgAUgxvcGVuQ29tbWVu'
        'dHMSWwoRc2V0Q29tbWVudHNDbG9zZWQYGyABKAsyKy5pcGVyb24udjEuTWVzc2FnZXMuU2V0Q2'
        '9tbWVudHNDbG9zZWRSZXN1bHRIAFIRc2V0Q29tbWVudHNDbG9zZWQSPQoHcmVwbGllcxgcIAEo'
        'CzIhLmlwZXJvbi52MS5NZXNzYWdlcy5SZXBsaWVzUmVzdWx0SABSB3JlcGxpZXMSSQoLcmVhZF'
        'JlcGxpZXMYHSABKAsyJS5pcGVyb24udjEuTWVzc2FnZXMuUmVhZFJlcGxpZXNSZXN1bHRIAFIL'
        'cmVhZFJlcGxpZXNCCgoIcmVzcG9uc2U=');

@$core.Deprecated('Use getDifferenceDescriptor instead')
const GetDifference$json = {
  '1': 'GetDifference',
  '3': [GetDifference_Request$json, GetDifference_Response$json],
};

@$core.Deprecated('Use getDifferenceDescriptor instead')
const GetDifference_Request$json = {
  '1': 'Request',
  '2': [
    {'1': 'pts', '3': 1, '4': 1, '5': 3, '10': 'pts'},
    {'1': 'limit', '3': 2, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use getDifferenceDescriptor instead')
const GetDifference_Response$json = {
  '1': 'Response',
  '2': [
    {'1': 'updates', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.Update', '10': 'updates'},
    {'1': 'state', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.UpdatesState', '10': 'state'},
    {'1': 'hasMore', '3': 3, '4': 1, '5': 8, '10': 'hasMore'},
    {'1': 'tooLong', '3': 4, '4': 1, '5': 8, '10': 'tooLong'},
  ],
};

/// Descriptor for `GetDifference`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getDifferenceDescriptor =
    $convert.base64Decode('Cg1HZXREaWZmZXJlbmNlGjEKB1JlcXVlc3QSEAoDcHRzGAEgASgDUgNwdHMSFAoFbGltaXQYAi'
        'ABKAVSBWxpbWl0GpoBCghSZXNwb25zZRIrCgd1cGRhdGVzGAEgAygLMhEuaXBlcm9uLnYxLlVw'
        'ZGF0ZVIHdXBkYXRlcxItCgVzdGF0ZRgCIAEoCzIXLmlwZXJvbi52MS5VcGRhdGVzU3RhdGVSBX'
        'N0YXRlEhgKB2hhc01vcmUYAyABKAhSB2hhc01vcmUSGAoHdG9vTG9uZxgEIAEoCFIHdG9vTG9u'
        'Zw==');
