// This is a generated file - do not edit.
//
// Generated from protos/v1.proto.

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

import 'package:protobuf/well_known_types/google/protobuf/timestamp.pbjson.dart' as $0;

@$core.Deprecated('Use messageTypeDescriptor instead')
const MessageType$json = {
  '1': 'MessageType',
  '2': [
    {'1': 'HEALTHCHECK', '2': 0},
    {'1': 'META_DATA_INFO', '2': 1},
    {'1': 'AUTH_CALL_PASSWORD', '2': 2},
    {'1': 'AUTH_CALL_PASSWORD_CONFIRMATION', '2': 3},
    {'1': 'AUTH_MODERATION_APPLICATION_STORE', '2': 4},
    {'1': 'AUTH_MODERATION_APPLICATION_STORE_CONFIRMATION', '2': 5},
    {'1': 'DEVICE_SESSIONS', '2': 6},
    {'1': 'LOGOUT', '2': 7},
    {'1': 'SUBSCRIBE', '2': 8},
    {'1': 'DEVICE_SESSIONS_TERMINATE', '2': 9},
    {'1': 'AUTH_CONFIRMATION', '2': 10},
    {'1': 'MY_PROFILE', '2': 11},
    {'1': 'MY_PROFILE_UPDATE', '2': 12},
    {'1': 'DEVICE_INFO_UPDATE', '2': 13},
    {'1': 'MY_PROFILE_AVATAR_UPDATE', '2': 14},
    {'1': 'UPLOAD_CONFIRM', '2': 15},
    {'1': 'CALL_HANGUP', '2': 19},
    {'1': 'CALL_REJECT', '2': 20},
    {'1': 'MY_PROFILE_USERNAME_UPDATE', '2': 22},
    {'1': 'PROFILE', '2': 23},
    {'1': 'CONTACTS_DISCOVERY_EVALUATE', '2': 24},
    {'1': 'CONTACTS_DISCOVERY_MATCH', '2': 25},
    {'1': 'REGISTER_PUSH_TOKEN', '2': 26},
    {'1': 'CALL_TOKEN', '2': 27},
    {'1': 'CALL_RING', '2': 28},
    {'1': 'CALL_ACCEPT', '2': 48},
    {'1': 'CONTACTS_UPSERT', '2': 29},
    {'1': 'CONTACTS_REMOVE', '2': 30},
    {'1': 'PRIVACY_SETTINGS', '2': 31},
    {'1': 'PRIVACY_SETTINGS_UPDATE', '2': 32},
    {'1': 'CONTACTS_LIST', '2': 33},
    {'1': 'CONTACTS_UPDATED', '2': 34},
    {'1': 'PRESENCE', '2': 35},
    {'1': 'PRIVACY_CALLS_ALLOW_UPDATE', '2': 36},
    {'1': 'PRIVACY_CALLS_DENY_UPDATE', '2': 37},
    {'1': 'PRIVACY_BIRTHDAY_UPDATE', '2': 38},
    {'1': 'PRIVACY_BIRTHDAY_ALLOW_UPDATE', '2': 39},
    {'1': 'PRIVACY_BIRTHDAY_DENY_UPDATE', '2': 40},
    {'1': 'PRIVACY_HIDE_BIRTH_YEAR_UPDATE', '2': 41},
    {'1': 'PRIVACY_ABOUT_ME_UPDATE', '2': 42},
    {'1': 'PRIVACY_ABOUT_ME_ALLOW_UPDATE', '2': 43},
    {'1': 'PRIVACY_ABOUT_ME_DENY_UPDATE', '2': 44},
    {'1': 'PRIVACY_LAST_SEEN_UPDATE', '2': 45},
    {'1': 'PRIVACY_LAST_SEEN_ALLOW_UPDATE', '2': 46},
    {'1': 'PRIVACY_LAST_SEEN_DENY_UPDATE', '2': 47},
    {'1': 'AUTH_CLOUD_PASSWORD_RECOVERY', '2': 50},
    {'1': 'AUTH_CLOUD_PASSWORD_RECOVERY_CONFIRM', '2': 51},
    {'1': 'CLOUD_PASSWORD_INFO', '2': 52},
    {'1': 'CLOUD_PASSWORD_DISABLE', '2': 54},
    {'1': 'CLOUD_PASSWORD_EMAIL_SET', '2': 55},
    {'1': 'CLOUD_PASSWORD_EMAIL_VERIFY', '2': 56},
    {'1': 'CLOUD_PASSWORD_RECOVERY_SEND', '2': 58},
    {'1': 'CLOUD_PASSWORD_RESET', '2': 59},
    {'1': 'PASSKEY_REGISTER_BEGIN', '2': 60},
    {'1': 'PASSKEY_REGISTER_FINISH', '2': 61},
    {'1': 'PASSKEY_LIST', '2': 62},
    {'1': 'PASSKEY_DELETE', '2': 63},
    {'1': 'PASSKEY_LOGIN_BEGIN', '2': 64},
    {'1': 'PASSKEY_LOGIN_FINISH', '2': 65},
    {'1': 'AUTH_YANDEX', '2': 66},
    {'1': 'PUSH_TEST', '2': 67},
    {'1': 'APP_STATE', '2': 68},
    {'1': 'NOTIFY_SETTINGS', '2': 69},
    {'1': 'NOTIFY_SETTINGS_UPDATE', '2': 70},
    {'1': 'CHATS', '2': 71},
    {'1': 'MESSAGES', '2': 72},
    {'1': 'UPDATES', '2': 73},
    {'1': 'GET_DIFFERENCE', '2': 74},
    {'1': 'PRIVACY_MESSAGES_UPDATE', '2': 75},
    {'1': 'PRIVACY_MESSAGES_ALLOW_UPDATE', '2': 76},
    {'1': 'PRIVACY_MESSAGES_DENY_UPDATE', '2': 77},
    {'1': 'PRIVACY_HIDE_READ_TIME_UPDATE', '2': 78},
    {'1': 'PRIVACY_FORWARDS_UPDATE', '2': 79},
    {'1': 'PRIVACY_FORWARDS_ALLOW_UPDATE', '2': 80},
    {'1': 'PRIVACY_FORWARDS_DENY_UPDATE', '2': 81},
    {'1': 'CHAT_TYPING', '2': 82},
    {'1': 'PRIVACY_MESSAGES_TTL_UPDATE', '2': 83},
    {'1': 'SECRET_CHATS', '2': 84},
    {'1': 'SECRET_UPDATES', '2': 85},
    {'1': 'PRIVACY_BLOCK_UPDATE', '2': 86},
    {'1': 'PRIVACY_PHONE_NUMBER_UPDATE', '2': 87},
    {'1': 'PRIVACY_PHONE_NUMBER_ALLOW_UPDATE', '2': 88},
    {'1': 'PRIVACY_PHONE_NUMBER_DENY_UPDATE', '2': 89},
    {'1': 'PRIVACY_PHONE_NUMBER_FIND_UPDATE', '2': 90},
    {'1': 'PRIVACY_GROUP_INVITES_UPDATE', '2': 91},
    {'1': 'PRIVACY_GROUP_INVITES_ALLOW_UPDATE', '2': 92},
    {'1': 'PRIVACY_GROUP_INVITES_DENY_UPDATE', '2': 93},
    {'1': 'CRASH_REPORT', '2': 94},
    {'1': 'AUTH_QR', '2': 95},
    {'1': 'AUTH_QR_CONFIRM', '2': 96},
    {'1': 'REPORT', '2': 97},
    {'1': 'CLIENT_CONFIG', '2': 98},
    {'1': 'AUTH_CLOUD_PASSWORD_START', '2': 99},
    {'1': 'AUTH_CLOUD_PASSWORD_FINISH', '2': 100},
    {'1': 'AUTH_CLOUD_PASSWORD_REGISTER_START', '2': 101},
    {'1': 'AUTH_CLOUD_PASSWORD_REGISTER_FINISH', '2': 102},
    {'1': 'CLOUD_PASSWORD_AUTH_START', '2': 103},
    {'1': 'CLOUD_PASSWORD_AUTH_FINISH', '2': 104},
    {'1': 'CLOUD_PASSWORD_REGISTER_START', '2': 105},
    {'1': 'CLOUD_PASSWORD_REGISTER_FINISH', '2': 106},
    {'1': 'MY_PROFILE_STATUS_UPDATE', '2': 107},
    {'1': 'PRIVACY_AUTO_DELETE_UPDATE', '2': 108},
    {'1': 'ACCOUNT_DELETION_REQUEST', '2': 109},
    {'1': 'ACCOUNT_DELETION_CANCEL', '2': 110},
    {'1': 'ACCOUNT_DELETION_STATUS', '2': 111},
    {'1': 'ACCOUNT_ACTIVITY', '2': 112},
    {'1': 'AUTH_VK', '2': 113},
    {'1': 'TICKETS', '2': 114},
    {'1': 'TICKET_CREATE', '2': 115},
    {'1': 'TICKET_GET', '2': 116},
    {'1': 'TICKET_COMMENT_ADD', '2': 117},
    {'1': 'TICKET_CLOSE', '2': 118},
    {'1': 'TICKET_UPDATE', '2': 119},
    {'1': 'SESSION_KEY_ROTATE', '2': 120},
    {'1': 'DEVICE_SESSIONS_UPDATE', '2': 121},
  ],
  '4': [
    {'1': 16, '2': 16},
    {'1': 17, '2': 17},
    {'1': 18, '2': 18},
    {'1': 21, '2': 21},
    {'1': 49, '2': 49},
    {'1': 53, '2': 53},
    {'1': 57, '2': 57},
  ],
};

/// Descriptor for `MessageType`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List messageTypeDescriptor =
    $convert.base64Decode('CgtNZXNzYWdlVHlwZRIPCgtIRUFMVEhDSEVDSxAAEhIKDk1FVEFfREFUQV9JTkZPEAESFgoSQV'
        'VUSF9DQUxMX1BBU1NXT1JEEAISIwofQVVUSF9DQUxMX1BBU1NXT1JEX0NPTkZJUk1BVElPThAD'
        'EiUKIUFVVEhfTU9ERVJBVElPTl9BUFBMSUNBVElPTl9TVE9SRRAEEjIKLkFVVEhfTU9ERVJBVE'
        'lPTl9BUFBMSUNBVElPTl9TVE9SRV9DT05GSVJNQVRJT04QBRITCg9ERVZJQ0VfU0VTU0lPTlMQ'
        'BhIKCgZMT0dPVVQQBxINCglTVUJTQ1JJQkUQCBIdChlERVZJQ0VfU0VTU0lPTlNfVEVSTUlOQV'
        'RFEAkSFQoRQVVUSF9DT05GSVJNQVRJT04QChIOCgpNWV9QUk9GSUxFEAsSFQoRTVlfUFJPRklM'
        'RV9VUERBVEUQDBIWChJERVZJQ0VfSU5GT19VUERBVEUQDRIcChhNWV9QUk9GSUxFX0FWQVRBUl'
        '9VUERBVEUQDhISCg5VUExPQURfQ09ORklSTRAPEg8KC0NBTExfSEFOR1VQEBMSDwoLQ0FMTF9S'
        'RUpFQ1QQFBIeChpNWV9QUk9GSUxFX1VTRVJOQU1FX1VQREFURRAWEgsKB1BST0ZJTEUQFxIfCh'
        'tDT05UQUNUU19ESVNDT1ZFUllfRVZBTFVBVEUQGBIcChhDT05UQUNUU19ESVNDT1ZFUllfTUFU'
        'Q0gQGRIXChNSRUdJU1RFUl9QVVNIX1RPS0VOEBoSDgoKQ0FMTF9UT0tFThAbEg0KCUNBTExfUk'
        'lORxAcEg8KC0NBTExfQUNDRVBUEDASEwoPQ09OVEFDVFNfVVBTRVJUEB0SEwoPQ09OVEFDVFNf'
        'UkVNT1ZFEB4SFAoQUFJJVkFDWV9TRVRUSU5HUxAfEhsKF1BSSVZBQ1lfU0VUVElOR1NfVVBEQV'
        'RFECASEQoNQ09OVEFDVFNfTElTVBAhEhQKEENPTlRBQ1RTX1VQREFURUQQIhIMCghQUkVTRU5D'
        'RRAjEh4KGlBSSVZBQ1lfQ0FMTFNfQUxMT1dfVVBEQVRFECQSHQoZUFJJVkFDWV9DQUxMU19ERU'
        '5ZX1VQREFURRAlEhsKF1BSSVZBQ1lfQklSVEhEQVlfVVBEQVRFECYSIQodUFJJVkFDWV9CSVJU'
        'SERBWV9BTExPV19VUERBVEUQJxIgChxQUklWQUNZX0JJUlRIREFZX0RFTllfVVBEQVRFECgSIg'
        'oeUFJJVkFDWV9ISURFX0JJUlRIX1lFQVJfVVBEQVRFECkSGwoXUFJJVkFDWV9BQk9VVF9NRV9V'
        'UERBVEUQKhIhCh1QUklWQUNZX0FCT1VUX01FX0FMTE9XX1VQREFURRArEiAKHFBSSVZBQ1lfQU'
        'JPVVRfTUVfREVOWV9VUERBVEUQLBIcChhQUklWQUNZX0xBU1RfU0VFTl9VUERBVEUQLRIiCh5Q'
        'UklWQUNZX0xBU1RfU0VFTl9BTExPV19VUERBVEUQLhIhCh1QUklWQUNZX0xBU1RfU0VFTl9ERU'
        '5ZX1VQREFURRAvEiAKHEFVVEhfQ0xPVURfUEFTU1dPUkRfUkVDT1ZFUlkQMhIoCiRBVVRIX0NM'
        'T1VEX1BBU1NXT1JEX1JFQ09WRVJZX0NPTkZJUk0QMxIXChNDTE9VRF9QQVNTV09SRF9JTkZPED'
        'QSGgoWQ0xPVURfUEFTU1dPUkRfRElTQUJMRRA2EhwKGENMT1VEX1BBU1NXT1JEX0VNQUlMX1NF'
        'VBA3Eh8KG0NMT1VEX1BBU1NXT1JEX0VNQUlMX1ZFUklGWRA4EiAKHENMT1VEX1BBU1NXT1JEX1'
        'JFQ09WRVJZX1NFTkQQOhIYChRDTE9VRF9QQVNTV09SRF9SRVNFVBA7EhoKFlBBU1NLRVlfUkVH'
        'SVNURVJfQkVHSU4QPBIbChdQQVNTS0VZX1JFR0lTVEVSX0ZJTklTSBA9EhAKDFBBU1NLRVlfTE'
        'lTVBA+EhIKDlBBU1NLRVlfREVMRVRFED8SFwoTUEFTU0tFWV9MT0dJTl9CRUdJThBAEhgKFFBB'
        'U1NLRVlfTE9HSU5fRklOSVNIEEESDwoLQVVUSF9ZQU5ERVgQQhINCglQVVNIX1RFU1QQQxINCg'
        'lBUFBfU1RBVEUQRBITCg9OT1RJRllfU0VUVElOR1MQRRIaChZOT1RJRllfU0VUVElOR1NfVVBE'
        'QVRFEEYSCQoFQ0hBVFMQRxIMCghNRVNTQUdFUxBIEgsKB1VQREFURVMQSRISCg5HRVRfRElGRk'
        'VSRU5DRRBKEhsKF1BSSVZBQ1lfTUVTU0FHRVNfVVBEQVRFEEsSIQodUFJJVkFDWV9NRVNTQUdF'
        'U19BTExPV19VUERBVEUQTBIgChxQUklWQUNZX01FU1NBR0VTX0RFTllfVVBEQVRFEE0SIQodUF'
        'JJVkFDWV9ISURFX1JFQURfVElNRV9VUERBVEUQThIbChdQUklWQUNZX0ZPUldBUkRTX1VQREFU'
        'RRBPEiEKHVBSSVZBQ1lfRk9SV0FSRFNfQUxMT1dfVVBEQVRFEFASIAocUFJJVkFDWV9GT1JXQV'
        'JEU19ERU5ZX1VQREFURRBREg8KC0NIQVRfVFlQSU5HEFISHwobUFJJVkFDWV9NRVNTQUdFU19U'
        'VExfVVBEQVRFEFMSEAoMU0VDUkVUX0NIQVRTEFQSEgoOU0VDUkVUX1VQREFURVMQVRIYChRQUk'
        'lWQUNZX0JMT0NLX1VQREFURRBWEh8KG1BSSVZBQ1lfUEhPTkVfTlVNQkVSX1VQREFURRBXEiUK'
        'IVBSSVZBQ1lfUEhPTkVfTlVNQkVSX0FMTE9XX1VQREFURRBYEiQKIFBSSVZBQ1lfUEhPTkVfTl'
        'VNQkVSX0RFTllfVVBEQVRFEFkSJAogUFJJVkFDWV9QSE9ORV9OVU1CRVJfRklORF9VUERBVEUQ'
        'WhIgChxQUklWQUNZX0dST1VQX0lOVklURVNfVVBEQVRFEFsSJgoiUFJJVkFDWV9HUk9VUF9JTl'
        'ZJVEVTX0FMTE9XX1VQREFURRBcEiUKIVBSSVZBQ1lfR1JPVVBfSU5WSVRFU19ERU5ZX1VQREFU'
        'RRBdEhAKDENSQVNIX1JFUE9SVBBeEgsKB0FVVEhfUVIQXxITCg9BVVRIX1FSX0NPTkZJUk0QYB'
        'IKCgZSRVBPUlQQYRIRCg1DTElFTlRfQ09ORklHEGISHQoZQVVUSF9DTE9VRF9QQVNTV09SRF9T'
        'VEFSVBBjEh4KGkFVVEhfQ0xPVURfUEFTU1dPUkRfRklOSVNIEGQSJgoiQVVUSF9DTE9VRF9QQV'
        'NTV09SRF9SRUdJU1RFUl9TVEFSVBBlEicKI0FVVEhfQ0xPVURfUEFTU1dPUkRfUkVHSVNURVJf'
        'RklOSVNIEGYSHQoZQ0xPVURfUEFTU1dPUkRfQVVUSF9TVEFSVBBnEh4KGkNMT1VEX1BBU1NXT1'
        'JEX0FVVEhfRklOSVNIEGgSIQodQ0xPVURfUEFTU1dPUkRfUkVHSVNURVJfU1RBUlQQaRIiCh5D'
        'TE9VRF9QQVNTV09SRF9SRUdJU1RFUl9GSU5JU0gQahIcChhNWV9QUk9GSUxFX1NUQVRVU19VUE'
        'RBVEUQaxIeChpQUklWQUNZX0FVVE9fREVMRVRFX1VQREFURRBsEhwKGEFDQ09VTlRfREVMRVRJ'
        'T05fUkVRVUVTVBBtEhsKF0FDQ09VTlRfREVMRVRJT05fQ0FOQ0VMEG4SGwoXQUNDT1VOVF9ERU'
        'xFVElPTl9TVEFUVVMQbxIUChBBQ0NPVU5UX0FDVElWSVRZEHASCwoHQVVUSF9WSxBxEgsKB1RJ'
        'Q0tFVFMQchIRCg1USUNLRVRfQ1JFQVRFEHMSDgoKVElDS0VUX0dFVBB0EhYKElRJQ0tFVF9DT0'
        '1NRU5UX0FERBB1EhAKDFRJQ0tFVF9DTE9TRRB2EhEKDVRJQ0tFVF9VUERBVEUQdxIWChJTRVNT'
        'SU9OX0tFWV9ST1RBVEUQeBIaChZERVZJQ0VfU0VTU0lPTlNfVVBEQVRFEHkiBAgQEBAiBAgREB'
        'EiBAgSEBIiBAgVEBUiBAgxEDEiBAg1EDUiBAg5EDk=');

@$core.Deprecated('Use messageDescriptor instead')
const Message$json = {
  '1': 'Message',
  '2': [
    {'1': 'messageType', '3': 1, '4': 1, '5': 14, '6': '.v1.MessageType', '10': 'messageType'},
    {'1': 'message', '3': 2, '4': 1, '5': 12, '10': 'message'},
    {'1': 'currentAt', '3': 3, '4': 1, '5': 11, '6': '.google.protobuf.Timestamp', '10': 'currentAt'},
  ],
};

/// Descriptor for `Message`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List messageDescriptor =
    $convert.base64Decode('CgdNZXNzYWdlEjEKC21lc3NhZ2VUeXBlGAEgASgOMg8udjEuTWVzc2FnZVR5cGVSC21lc3NhZ2'
        'VUeXBlEhgKB21lc3NhZ2UYAiABKAxSB21lc3NhZ2USOAoJY3VycmVudEF0GAMgASgLMhouZ29v'
        'Z2xlLnByb3RvYnVmLlRpbWVzdGFtcFIJY3VycmVudEF0');

@$core.Deprecated('Use uploadDescriptor instead')
const Upload$json = {
  '1': 'Upload',
  '3': [
    Upload_Init$json,
    Upload_Chunk$json,
    Upload_Done$json,
    Upload_InitAck$json,
    Upload_ChunkAck$json,
    Upload_CompleteAck$json,
    Upload_Request$json,
    Upload_Response$json
  ],
};

@$core.Deprecated('Use uploadDescriptor instead')
const Upload_Init$json = {
  '1': 'Init',
  '2': [
    {'1': 'sessionId', '3': 1, '4': 1, '5': 9, '10': 'sessionId'},
    {'1': 'fileSize', '3': 2, '4': 1, '5': 3, '10': 'fileSize'},
    {'1': 'resumeUploadId', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'resumeUploadId', '17': true},
  ],
  '8': [
    {'1': '_resumeUploadId'},
  ],
};

@$core.Deprecated('Use uploadDescriptor instead')
const Upload_Chunk$json = {
  '1': 'Chunk',
  '2': [
    {'1': 'data', '3': 1, '4': 1, '5': 12, '10': 'data'},
  ],
};

@$core.Deprecated('Use uploadDescriptor instead')
const Upload_Done$json = {
  '1': 'Done',
};

@$core.Deprecated('Use uploadDescriptor instead')
const Upload_InitAck$json = {
  '1': 'InitAck',
  '2': [
    {'1': 'uploadId', '3': 1, '4': 1, '5': 9, '10': 'uploadId'},
    {'1': 'receivedBytes', '3': 2, '4': 1, '5': 3, '10': 'receivedBytes'},
  ],
};

@$core.Deprecated('Use uploadDescriptor instead')
const Upload_ChunkAck$json = {
  '1': 'ChunkAck',
  '2': [
    {'1': 'receivedBytes', '3': 1, '4': 1, '5': 3, '10': 'receivedBytes'},
  ],
};

@$core.Deprecated('Use uploadDescriptor instead')
const Upload_CompleteAck$json = {
  '1': 'CompleteAck',
  '2': [
    {'1': 'uploadId', '3': 1, '4': 1, '5': 9, '10': 'uploadId'},
    {'1': 'receivedBytes', '3': 2, '4': 1, '5': 3, '10': 'receivedBytes'},
  ],
};

@$core.Deprecated('Use uploadDescriptor instead')
const Upload_Request$json = {
  '1': 'Request',
  '2': [
    {'1': 'init', '3': 1, '4': 1, '5': 11, '6': '.v1.Upload.Init', '9': 0, '10': 'init'},
    {'1': 'chunk', '3': 2, '4': 1, '5': 11, '6': '.v1.Upload.Chunk', '9': 0, '10': 'chunk'},
    {'1': 'done', '3': 3, '4': 1, '5': 11, '6': '.v1.Upload.Done', '9': 0, '10': 'done'},
  ],
  '8': [
    {'1': 'payload'},
  ],
};

@$core.Deprecated('Use uploadDescriptor instead')
const Upload_Response$json = {
  '1': 'Response',
  '2': [
    {'1': 'initAck', '3': 1, '4': 1, '5': 11, '6': '.v1.Upload.InitAck', '9': 0, '10': 'initAck'},
    {'1': 'chunkAck', '3': 2, '4': 1, '5': 11, '6': '.v1.Upload.ChunkAck', '9': 0, '10': 'chunkAck'},
    {'1': 'completeAck', '3': 3, '4': 1, '5': 11, '6': '.v1.Upload.CompleteAck', '9': 0, '10': 'completeAck'},
  ],
  '8': [
    {'1': 'payload'},
  ],
};

/// Descriptor for `Upload`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List uploadDescriptor =
    $convert.base64Decode('CgZVcGxvYWQagAEKBEluaXQSHAoJc2Vzc2lvbklkGAEgASgJUglzZXNzaW9uSWQSGgoIZmlsZV'
        'NpemUYAiABKANSCGZpbGVTaXplEisKDnJlc3VtZVVwbG9hZElkGAMgASgJSABSDnJlc3VtZVVw'
        'bG9hZElkiAEBQhEKD19yZXN1bWVVcGxvYWRJZBobCgVDaHVuaxISCgRkYXRhGAEgASgMUgRkYX'
        'RhGgYKBERvbmUaSwoHSW5pdEFjaxIaCgh1cGxvYWRJZBgBIAEoCVIIdXBsb2FkSWQSJAoNcmVj'
        'ZWl2ZWRCeXRlcxgCIAEoA1INcmVjZWl2ZWRCeXRlcxowCghDaHVua0FjaxIkCg1yZWNlaXZlZE'
        'J5dGVzGAEgASgDUg1yZWNlaXZlZEJ5dGVzGk8KC0NvbXBsZXRlQWNrEhoKCHVwbG9hZElkGAEg'
        'ASgJUgh1cGxvYWRJZBIkCg1yZWNlaXZlZEJ5dGVzGAIgASgDUg1yZWNlaXZlZEJ5dGVzGowBCg'
        'dSZXF1ZXN0EiUKBGluaXQYASABKAsyDy52MS5VcGxvYWQuSW5pdEgAUgRpbml0EigKBWNodW5r'
        'GAIgASgLMhAudjEuVXBsb2FkLkNodW5rSABSBWNodW5rEiUKBGRvbmUYAyABKAsyDy52MS5VcG'
        'xvYWQuRG9uZUgAUgRkb25lQgkKB3BheWxvYWQatAEKCFJlc3BvbnNlEi4KB2luaXRBY2sYASAB'
        'KAsyEi52MS5VcGxvYWQuSW5pdEFja0gAUgdpbml0QWNrEjEKCGNodW5rQWNrGAIgASgLMhMudj'
        'EuVXBsb2FkLkNodW5rQWNrSABSCGNodW5rQWNrEjoKC2NvbXBsZXRlQWNrGAMgASgLMhYudjEu'
        'VXBsb2FkLkNvbXBsZXRlQWNrSABSC2NvbXBsZXRlQWNrQgkKB3BheWxvYWQ=');

const $core.Map<$core.String, $core.dynamic> IperonServiceBase$json = {
  '1': 'Iperon',
  '2': [
    {'1': 'Unary', '2': '.v1.Message', '3': '.v1.Message', '4': {}},
    {'1': 'Stream', '2': '.v1.Message', '3': '.v1.Message', '4': {}, '5': true, '6': true},
    {'1': 'Upload', '2': '.v1.Upload.Request', '3': '.v1.Upload.Response', '4': {}, '5': true, '6': true},
  ],
};

@$core.Deprecated('Use iperonServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>> IperonServiceBase$messageJson = {
  '.v1.Message': Message$json,
  '.google.protobuf.Timestamp': $0.Timestamp$json,
  '.v1.Upload.Request': Upload_Request$json,
  '.v1.Upload.Init': Upload_Init$json,
  '.v1.Upload.Chunk': Upload_Chunk$json,
  '.v1.Upload.Done': Upload_Done$json,
  '.v1.Upload.Response': Upload_Response$json,
  '.v1.Upload.InitAck': Upload_InitAck$json,
  '.v1.Upload.ChunkAck': Upload_ChunkAck$json,
  '.v1.Upload.CompleteAck': Upload_CompleteAck$json,
};

/// Descriptor for `Iperon`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List iperonServiceDescriptor =
    $convert.base64Decode('CgZJcGVyb24SIwoFVW5hcnkSCy52MS5NZXNzYWdlGgsudjEuTWVzc2FnZSIAEigKBlN0cmVhbR'
        'ILLnYxLk1lc3NhZ2UaCy52MS5NZXNzYWdlIgAoATABEjcKBlVwbG9hZBISLnYxLlVwbG9hZC5S'
        'ZXF1ZXN0GhMudjEuVXBsb2FkLlJlc3BvbnNlIgAoATAB');
