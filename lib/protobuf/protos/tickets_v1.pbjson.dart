// This is a generated file - do not edit.
//
// Generated from protos/tickets_v1.proto.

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

@$core.Deprecated('Use ticketDescriptor instead')
const Ticket$json = {
  '1': 'Ticket',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'number', '3': 2, '4': 1, '5': 9, '10': 'number'},
    {'1': 'status', '3': 3, '4': 1, '5': 14, '6': '.iperon.v1.Ticket.Status', '10': 'status'},
    {'1': 'category', '3': 4, '4': 1, '5': 14, '6': '.iperon.v1.Ticket.Category', '10': 'category'},
    {'1': 'subject', '3': 5, '4': 1, '5': 9, '10': 'subject'},
    {'1': 'description', '3': 6, '4': 1, '5': 9, '10': 'description'},
    {'1': 'device', '3': 7, '4': 1, '5': 11, '6': '.iperon.v1.Ticket.Device', '10': 'device'},
    {'1': 'attachments', '3': 8, '4': 3, '5': 11, '6': '.iperon.v1.Ticket.Attachment', '10': 'attachments'},
    {'1': 'log', '3': 9, '4': 1, '5': 11, '6': '.iperon.v1.Ticket.Attachment', '10': 'log'},
    {'1': 'fixedInVersion', '3': 10, '4': 1, '5': 9, '10': 'fixedInVersion'},
    {'1': 'createdAt', '3': 11, '4': 1, '5': 11, '6': '.google.protobuf.Timestamp', '10': 'createdAt'},
    {'1': 'updatedAt', '3': 12, '4': 1, '5': 11, '6': '.google.protobuf.Timestamp', '10': 'updatedAt'},
    {'1': 'userActivityAt', '3': 13, '4': 1, '5': 11, '6': '.google.protobuf.Timestamp', '10': 'userActivityAt'},
    {'1': 'supportActivityAt', '3': 14, '4': 1, '5': 11, '6': '.google.protobuf.Timestamp', '10': 'supportActivityAt'},
    {'1': 'commentsCount', '3': 15, '4': 1, '5': 5, '10': 'commentsCount'},
  ],
  '3': [Ticket_Device$json, Ticket_Attachment$json, Ticket_Comment$json],
  '4': [Ticket_Status$json, Ticket_Category$json],
};

@$core.Deprecated('Use ticketDescriptor instead')
const Ticket_Device$json = {
  '1': 'Device',
  '2': [
    {'1': 'kind', '3': 1, '4': 1, '5': 9, '10': 'kind'},
    {'1': 'platform', '3': 2, '4': 1, '5': 9, '10': 'platform'},
    {'1': 'model', '3': 3, '4': 1, '5': 9, '10': 'model'},
    {'1': 'osVersion', '3': 4, '4': 1, '5': 9, '10': 'osVersion'},
    {'1': 'appVersion', '3': 5, '4': 1, '5': 9, '10': 'appVersion'},
    {'1': 'appBuildNumber', '3': 6, '4': 1, '5': 9, '10': 'appBuildNumber'},
    {'1': 'locale', '3': 7, '4': 1, '5': 9, '10': 'locale'},
    {'1': 'isPhysicalDevice', '3': 8, '4': 1, '5': 8, '10': 'isPhysicalDevice'},
  ],
};

@$core.Deprecated('Use ticketDescriptor instead')
const Ticket_Attachment$json = {
  '1': 'Attachment',
  '2': [
    {'1': 'cdnID', '3': 1, '4': 1, '5': 12, '10': 'cdnID'},
    {'1': 'fileName', '3': 2, '4': 1, '5': 9, '10': 'fileName'},
    {'1': 'contentType', '3': 3, '4': 1, '5': 9, '10': 'contentType'},
    {'1': 'size', '3': 4, '4': 1, '5': 3, '10': 'size'},
    {'1': 'encryptionKey', '3': 5, '4': 1, '5': 12, '10': 'encryptionKey'},
    {'1': 'hkdfSalt', '3': 6, '4': 1, '5': 12, '10': 'hkdfSalt'},
    {'1': 'cdn', '3': 7, '4': 1, '5': 11, '6': '.iperon.v1.CDN', '10': 'cdn'},
  ],
};

@$core.Deprecated('Use ticketDescriptor instead')
const Ticket_Comment$json = {
  '1': 'Comment',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'byAdmin', '3': 2, '4': 1, '5': 8, '10': 'byAdmin'},
    {'1': 'text', '3': 3, '4': 1, '5': 9, '10': 'text'},
    {'1': 'attachments', '3': 4, '4': 3, '5': 11, '6': '.iperon.v1.Ticket.Attachment', '10': 'attachments'},
    {'1': 'statusAfter', '3': 5, '4': 1, '5': 14, '6': '.iperon.v1.Ticket.Status', '10': 'statusAfter'},
    {'1': 'createdAt', '3': 6, '4': 1, '5': 11, '6': '.google.protobuf.Timestamp', '10': 'createdAt'},
  ],
};

@$core.Deprecated('Use ticketDescriptor instead')
const Ticket_Status$json = {
  '1': 'Status',
  '2': [
    {'1': 'STATUS_UNKNOWN', '2': 0},
    {'1': 'STATUS_NEW', '2': 1},
    {'1': 'STATUS_IN_PROGRESS', '2': 2},
    {'1': 'STATUS_CLOSED', '2': 3},
    {'1': 'STATUS_DONE', '2': 4},
  ],
};

@$core.Deprecated('Use ticketDescriptor instead')
const Ticket_Category$json = {
  '1': 'Category',
  '2': [
    {'1': 'CATEGORY_UNKNOWN', '2': 0},
    {'1': 'CATEGORY_BUG', '2': 1},
    {'1': 'CATEGORY_FEATURE', '2': 2},
    {'1': 'CATEGORY_QUESTION', '2': 3},
  ],
};

/// Descriptor for `Ticket`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ticketDescriptor =
    $convert.base64Decode('CgZUaWNrZXQSDgoCaWQYASABKAxSAmlkEhYKBm51bWJlchgCIAEoCVIGbnVtYmVyEjAKBnN0YX'
        'R1cxgDIAEoDjIYLmlwZXJvbi52MS5UaWNrZXQuU3RhdHVzUgZzdGF0dXMSNgoIY2F0ZWdvcnkY'
        'BCABKA4yGi5pcGVyb24udjEuVGlja2V0LkNhdGVnb3J5UghjYXRlZ29yeRIYCgdzdWJqZWN0GA'
        'UgASgJUgdzdWJqZWN0EiAKC2Rlc2NyaXB0aW9uGAYgASgJUgtkZXNjcmlwdGlvbhIwCgZkZXZp'
        'Y2UYByABKAsyGC5pcGVyb24udjEuVGlja2V0LkRldmljZVIGZGV2aWNlEj4KC2F0dGFjaG1lbn'
        'RzGAggAygLMhwuaXBlcm9uLnYxLlRpY2tldC5BdHRhY2htZW50UgthdHRhY2htZW50cxIuCgNs'
        'b2cYCSABKAsyHC5pcGVyb24udjEuVGlja2V0LkF0dGFjaG1lbnRSA2xvZxImCg5maXhlZEluVm'
        'Vyc2lvbhgKIAEoCVIOZml4ZWRJblZlcnNpb24SOAoJY3JlYXRlZEF0GAsgASgLMhouZ29vZ2xl'
        'LnByb3RvYnVmLlRpbWVzdGFtcFIJY3JlYXRlZEF0EjgKCXVwZGF0ZWRBdBgMIAEoCzIaLmdvb2'
        'dsZS5wcm90b2J1Zi5UaW1lc3RhbXBSCXVwZGF0ZWRBdBJCCg51c2VyQWN0aXZpdHlBdBgNIAEo'
        'CzIaLmdvb2dsZS5wcm90b2J1Zi5UaW1lc3RhbXBSDnVzZXJBY3Rpdml0eUF0EkgKEXN1cHBvcn'
        'RBY3Rpdml0eUF0GA4gASgLMhouZ29vZ2xlLnByb3RvYnVmLlRpbWVzdGFtcFIRc3VwcG9ydEFj'
        'dGl2aXR5QXQSJAoNY29tbWVudHNDb3VudBgPIAEoBVINY29tbWVudHNDb3VudBr4AQoGRGV2aW'
        'NlEhIKBGtpbmQYASABKAlSBGtpbmQSGgoIcGxhdGZvcm0YAiABKAlSCHBsYXRmb3JtEhQKBW1v'
        'ZGVsGAMgASgJUgVtb2RlbBIcCglvc1ZlcnNpb24YBCABKAlSCW9zVmVyc2lvbhIeCgphcHBWZX'
        'JzaW9uGAUgASgJUgphcHBWZXJzaW9uEiYKDmFwcEJ1aWxkTnVtYmVyGAYgASgJUg5hcHBCdWls'
        'ZE51bWJlchIWCgZsb2NhbGUYByABKAlSBmxvY2FsZRIqChBpc1BoeXNpY2FsRGV2aWNlGAggAS'
        'gIUhBpc1BoeXNpY2FsRGV2aWNlGtgBCgpBdHRhY2htZW50EhQKBWNkbklEGAEgASgMUgVjZG5J'
        'RBIaCghmaWxlTmFtZRgCIAEoCVIIZmlsZU5hbWUSIAoLY29udGVudFR5cGUYAyABKAlSC2Nvbn'
        'RlbnRUeXBlEhIKBHNpemUYBCABKANSBHNpemUSJAoNZW5jcnlwdGlvbktleRgFIAEoDFINZW5j'
        'cnlwdGlvbktleRIaCghoa2RmU2FsdBgGIAEoDFIIaGtkZlNhbHQSIAoDY2RuGAcgASgLMg4uaX'
        'Blcm9uLnYxLkNETlIDY2RuGv0BCgdDb21tZW50Eg4KAmlkGAEgASgMUgJpZBIYCgdieUFkbWlu'
        'GAIgASgIUgdieUFkbWluEhIKBHRleHQYAyABKAlSBHRleHQSPgoLYXR0YWNobWVudHMYBCADKA'
        'syHC5pcGVyb24udjEuVGlja2V0LkF0dGFjaG1lbnRSC2F0dGFjaG1lbnRzEjoKC3N0YXR1c0Fm'
        'dGVyGAUgASgOMhguaXBlcm9uLnYxLlRpY2tldC5TdGF0dXNSC3N0YXR1c0FmdGVyEjgKCWNyZW'
        'F0ZWRBdBgGIAEoCzIaLmdvb2dsZS5wcm90b2J1Zi5UaW1lc3RhbXBSCWNyZWF0ZWRBdCJoCgZT'
        'dGF0dXMSEgoOU1RBVFVTX1VOS05PV04QABIOCgpTVEFUVVNfTkVXEAESFgoSU1RBVFVTX0lOX1'
        'BST0dSRVNTEAISEQoNU1RBVFVTX0NMT1NFRBADEg8KC1NUQVRVU19ET05FEAQiXwoIQ2F0ZWdv'
        'cnkSFAoQQ0FURUdPUllfVU5LTk9XThAAEhAKDENBVEVHT1JZX0JVRxABEhQKEENBVEVHT1JZX0'
        'ZFQVRVUkUQAhIVChFDQVRFR09SWV9RVUVTVElPThAD');

@$core.Deprecated('Use ticketsDescriptor instead')
const Tickets$json = {
  '1': 'Tickets',
  '3': [Tickets_Request$json, Tickets_Item$json, Tickets_Response$json],
};

@$core.Deprecated('Use ticketsDescriptor instead')
const Tickets_Request$json = {
  '1': 'Request',
  '2': [
    {'1': 'offset', '3': 1, '4': 1, '5': 5, '10': 'offset'},
    {'1': 'limit', '3': 2, '4': 1, '5': 5, '10': 'limit'},
  ],
};

@$core.Deprecated('Use ticketsDescriptor instead')
const Tickets_Item$json = {
  '1': 'Item',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'number', '3': 2, '4': 1, '5': 9, '10': 'number'},
    {'1': 'status', '3': 3, '4': 1, '5': 14, '6': '.iperon.v1.Ticket.Status', '10': 'status'},
    {'1': 'category', '3': 4, '4': 1, '5': 14, '6': '.iperon.v1.Ticket.Category', '10': 'category'},
    {'1': 'subject', '3': 5, '4': 1, '5': 9, '10': 'subject'},
    {'1': 'hasLog', '3': 6, '4': 1, '5': 8, '10': 'hasLog'},
    {'1': 'commentsCount', '3': 7, '4': 1, '5': 5, '10': 'commentsCount'},
    {'1': 'createdAt', '3': 8, '4': 1, '5': 11, '6': '.google.protobuf.Timestamp', '10': 'createdAt'},
    {'1': 'updatedAt', '3': 9, '4': 1, '5': 11, '6': '.google.protobuf.Timestamp', '10': 'updatedAt'},
    {'1': 'userActivityAt', '3': 10, '4': 1, '5': 11, '6': '.google.protobuf.Timestamp', '10': 'userActivityAt'},
    {'1': 'supportActivityAt', '3': 11, '4': 1, '5': 11, '6': '.google.protobuf.Timestamp', '10': 'supportActivityAt'},
  ],
};

@$core.Deprecated('Use ticketsDescriptor instead')
const Tickets_Response$json = {
  '1': 'Response',
  '2': [
    {'1': 'items', '3': 1, '4': 3, '5': 11, '6': '.iperon.v1.Tickets.Item', '10': 'items'},
    {'1': 'total', '3': 2, '4': 1, '5': 5, '10': 'total'},
  ],
};

/// Descriptor for `Tickets`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ticketsDescriptor =
    $convert.base64Decode('CgdUaWNrZXRzGjcKB1JlcXVlc3QSFgoGb2Zmc2V0GAEgASgFUgZvZmZzZXQSFAoFbGltaXQYAi'
        'ABKAVSBWxpbWl0GvIDCgRJdGVtEg4KAmlkGAEgASgMUgJpZBIWCgZudW1iZXIYAiABKAlSBm51'
        'bWJlchIwCgZzdGF0dXMYAyABKA4yGC5pcGVyb24udjEuVGlja2V0LlN0YXR1c1IGc3RhdHVzEj'
        'YKCGNhdGVnb3J5GAQgASgOMhouaXBlcm9uLnYxLlRpY2tldC5DYXRlZ29yeVIIY2F0ZWdvcnkS'
        'GAoHc3ViamVjdBgFIAEoCVIHc3ViamVjdBIWCgZoYXNMb2cYBiABKAhSBmhhc0xvZxIkCg1jb2'
        '1tZW50c0NvdW50GAcgASgFUg1jb21tZW50c0NvdW50EjgKCWNyZWF0ZWRBdBgIIAEoCzIaLmdv'
        'b2dsZS5wcm90b2J1Zi5UaW1lc3RhbXBSCWNyZWF0ZWRBdBI4Cgl1cGRhdGVkQXQYCSABKAsyGi'
        '5nb29nbGUucHJvdG9idWYuVGltZXN0YW1wUgl1cGRhdGVkQXQSQgoOdXNlckFjdGl2aXR5QXQY'
        'CiABKAsyGi5nb29nbGUucHJvdG9idWYuVGltZXN0YW1wUg51c2VyQWN0aXZpdHlBdBJIChFzdX'
        'Bwb3J0QWN0aXZpdHlBdBgLIAEoCzIaLmdvb2dsZS5wcm90b2J1Zi5UaW1lc3RhbXBSEXN1cHBv'
        'cnRBY3Rpdml0eUF0Gk8KCFJlc3BvbnNlEi0KBWl0ZW1zGAEgAygLMhcuaXBlcm9uLnYxLlRpY2'
        'tldHMuSXRlbVIFaXRlbXMSFAoFdG90YWwYAiABKAVSBXRvdGFs');

@$core.Deprecated('Use ticketCreateDescriptor instead')
const TicketCreate$json = {
  '1': 'TicketCreate',
  '3': [TicketCreate_Request$json, TicketCreate_Response$json],
};

@$core.Deprecated('Use ticketCreateDescriptor instead')
const TicketCreate_Request$json = {
  '1': 'Request',
  '2': [
    {'1': 'category', '3': 1, '4': 1, '5': 14, '6': '.iperon.v1.Ticket.Category', '10': 'category'},
    {'1': 'subject', '3': 2, '4': 1, '5': 9, '10': 'subject'},
    {'1': 'description', '3': 3, '4': 1, '5': 9, '10': 'description'},
    {'1': 'device', '3': 4, '4': 1, '5': 11, '6': '.iperon.v1.Ticket.Device', '10': 'device'},
    {'1': 'attachments', '3': 5, '4': 3, '5': 11, '6': '.iperon.v1.Ticket.Attachment', '10': 'attachments'},
    {'1': 'log', '3': 6, '4': 1, '5': 11, '6': '.iperon.v1.Ticket.Attachment', '10': 'log'},
    {'1': 'randomID', '3': 7, '4': 1, '5': 3, '10': 'randomID'},
  ],
};

@$core.Deprecated('Use ticketCreateDescriptor instead')
const TicketCreate_Response$json = {
  '1': 'Response',
  '2': [
    {'1': 'ticket', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Ticket', '10': 'ticket'},
  ],
};

/// Descriptor for `TicketCreate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ticketCreateDescriptor =
    $convert.base64Decode('CgxUaWNrZXRDcmVhdGUauwIKB1JlcXVlc3QSNgoIY2F0ZWdvcnkYASABKA4yGi5pcGVyb24udj'
        'EuVGlja2V0LkNhdGVnb3J5UghjYXRlZ29yeRIYCgdzdWJqZWN0GAIgASgJUgdzdWJqZWN0EiAK'
        'C2Rlc2NyaXB0aW9uGAMgASgJUgtkZXNjcmlwdGlvbhIwCgZkZXZpY2UYBCABKAsyGC5pcGVyb2'
        '4udjEuVGlja2V0LkRldmljZVIGZGV2aWNlEj4KC2F0dGFjaG1lbnRzGAUgAygLMhwuaXBlcm9u'
        'LnYxLlRpY2tldC5BdHRhY2htZW50UgthdHRhY2htZW50cxIuCgNsb2cYBiABKAsyHC5pcGVyb2'
        '4udjEuVGlja2V0LkF0dGFjaG1lbnRSA2xvZxIaCghyYW5kb21JRBgHIAEoA1IIcmFuZG9tSUQa'
        'NQoIUmVzcG9uc2USKQoGdGlja2V0GAEgASgLMhEuaXBlcm9uLnYxLlRpY2tldFIGdGlja2V0');

@$core.Deprecated('Use ticketGetDescriptor instead')
const TicketGet$json = {
  '1': 'TicketGet',
  '3': [TicketGet_Request$json, TicketGet_Response$json],
};

@$core.Deprecated('Use ticketGetDescriptor instead')
const TicketGet_Request$json = {
  '1': 'Request',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

@$core.Deprecated('Use ticketGetDescriptor instead')
const TicketGet_Response$json = {
  '1': 'Response',
  '2': [
    {'1': 'ticket', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Ticket', '10': 'ticket'},
    {'1': 'comments', '3': 2, '4': 3, '5': 11, '6': '.iperon.v1.Ticket.Comment', '10': 'comments'},
  ],
};

/// Descriptor for `TicketGet`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ticketGetDescriptor =
    $convert.base64Decode('CglUaWNrZXRHZXQaGQoHUmVxdWVzdBIOCgJpZBgBIAEoDFICaWQabAoIUmVzcG9uc2USKQoGdG'
        'lja2V0GAEgASgLMhEuaXBlcm9uLnYxLlRpY2tldFIGdGlja2V0EjUKCGNvbW1lbnRzGAIgAygL'
        'MhkuaXBlcm9uLnYxLlRpY2tldC5Db21tZW50Ughjb21tZW50cw==');

@$core.Deprecated('Use ticketCommentAddDescriptor instead')
const TicketCommentAdd$json = {
  '1': 'TicketCommentAdd',
  '3': [TicketCommentAdd_Request$json, TicketCommentAdd_Response$json],
};

@$core.Deprecated('Use ticketCommentAddDescriptor instead')
const TicketCommentAdd_Request$json = {
  '1': 'Request',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
    {'1': 'text', '3': 2, '4': 1, '5': 9, '10': 'text'},
    {'1': 'attachments', '3': 3, '4': 3, '5': 11, '6': '.iperon.v1.Ticket.Attachment', '10': 'attachments'},
  ],
};

@$core.Deprecated('Use ticketCommentAddDescriptor instead')
const TicketCommentAdd_Response$json = {
  '1': 'Response',
  '2': [
    {'1': 'ticket', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Ticket', '10': 'ticket'},
    {'1': 'comment', '3': 2, '4': 1, '5': 11, '6': '.iperon.v1.Ticket.Comment', '10': 'comment'},
  ],
};

/// Descriptor for `TicketCommentAdd`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ticketCommentAddDescriptor =
    $convert.base64Decode('ChBUaWNrZXRDb21tZW50QWRkGm0KB1JlcXVlc3QSDgoCaWQYASABKAxSAmlkEhIKBHRleHQYAi'
        'ABKAlSBHRleHQSPgoLYXR0YWNobWVudHMYAyADKAsyHC5pcGVyb24udjEuVGlja2V0LkF0dGFj'
        'aG1lbnRSC2F0dGFjaG1lbnRzGmoKCFJlc3BvbnNlEikKBnRpY2tldBgBIAEoCzIRLmlwZXJvbi'
        '52MS5UaWNrZXRSBnRpY2tldBIzCgdjb21tZW50GAIgASgLMhkuaXBlcm9uLnYxLlRpY2tldC5D'
        'b21tZW50Ugdjb21tZW50');

@$core.Deprecated('Use ticketCloseDescriptor instead')
const TicketClose$json = {
  '1': 'TicketClose',
  '3': [TicketClose_Request$json, TicketClose_Response$json],
};

@$core.Deprecated('Use ticketCloseDescriptor instead')
const TicketClose_Request$json = {
  '1': 'Request',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 12, '10': 'id'},
  ],
};

@$core.Deprecated('Use ticketCloseDescriptor instead')
const TicketClose_Response$json = {
  '1': 'Response',
  '2': [
    {'1': 'ticket', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Ticket', '10': 'ticket'},
  ],
};

/// Descriptor for `TicketClose`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ticketCloseDescriptor =
    $convert.base64Decode('CgtUaWNrZXRDbG9zZRoZCgdSZXF1ZXN0Eg4KAmlkGAEgASgMUgJpZBo1CghSZXNwb25zZRIpCg'
        'Z0aWNrZXQYASABKAsyES5pcGVyb24udjEuVGlja2V0UgZ0aWNrZXQ=');

@$core.Deprecated('Use ticketUpdateDescriptor instead')
const TicketUpdate$json = {
  '1': 'TicketUpdate',
  '2': [
    {'1': 'ticket', '3': 1, '4': 1, '5': 11, '6': '.iperon.v1.Ticket', '10': 'ticket'},
    {'1': 'comments', '3': 2, '4': 3, '5': 11, '6': '.iperon.v1.Ticket.Comment', '10': 'comments'},
  ],
};

/// Descriptor for `TicketUpdate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ticketUpdateDescriptor =
    $convert.base64Decode('CgxUaWNrZXRVcGRhdGUSKQoGdGlja2V0GAEgASgLMhEuaXBlcm9uLnYxLlRpY2tldFIGdGlja2'
        'V0EjUKCGNvbW1lbnRzGAIgAygLMhkuaXBlcm9uLnYxLlRpY2tldC5Db21tZW50Ughjb21tZW50'
        'cw==');
