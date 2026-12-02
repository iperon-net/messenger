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

import 'package:protobuf/protobuf.dart' as $pb;

class Ticket_Status extends $pb.ProtobufEnum {
  static const Ticket_Status STATUS_UNKNOWN = Ticket_Status._(0, _omitEnumNames ? '' : 'STATUS_UNKNOWN');
  static const Ticket_Status STATUS_NEW = Ticket_Status._(1, _omitEnumNames ? '' : 'STATUS_NEW');
  static const Ticket_Status STATUS_IN_PROGRESS = Ticket_Status._(2, _omitEnumNames ? '' : 'STATUS_IN_PROGRESS');
  static const Ticket_Status STATUS_CLOSED = Ticket_Status._(3, _omitEnumNames ? '' : 'STATUS_CLOSED');
  static const Ticket_Status STATUS_DONE = Ticket_Status._(4, _omitEnumNames ? '' : 'STATUS_DONE');

  static const $core.List<Ticket_Status> values = <Ticket_Status>[
    STATUS_UNKNOWN,
    STATUS_NEW,
    STATUS_IN_PROGRESS,
    STATUS_CLOSED,
    STATUS_DONE,
  ];

  static final $core.List<Ticket_Status?> _byValue = $pb.ProtobufEnum.$_initByValueList(values, 4);
  static Ticket_Status? valueOf($core.int value) => value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Ticket_Status._(super.value, super.name);
}

class Ticket_Category extends $pb.ProtobufEnum {
  static const Ticket_Category CATEGORY_UNKNOWN = Ticket_Category._(0, _omitEnumNames ? '' : 'CATEGORY_UNKNOWN');
  static const Ticket_Category CATEGORY_BUG = Ticket_Category._(1, _omitEnumNames ? '' : 'CATEGORY_BUG');
  static const Ticket_Category CATEGORY_FEATURE = Ticket_Category._(2, _omitEnumNames ? '' : 'CATEGORY_FEATURE');
  static const Ticket_Category CATEGORY_QUESTION = Ticket_Category._(3, _omitEnumNames ? '' : 'CATEGORY_QUESTION');

  static const $core.List<Ticket_Category> values = <Ticket_Category>[
    CATEGORY_UNKNOWN,
    CATEGORY_BUG,
    CATEGORY_FEATURE,
    CATEGORY_QUESTION,
  ];

  static final $core.List<Ticket_Category?> _byValue = $pb.ProtobufEnum.$_initByValueList(values, 3);
  static Ticket_Category? valueOf($core.int value) => value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Ticket_Category._(super.value, super.name);
}

const $core.bool _omitEnumNames = $core.bool.fromEnvironment('protobuf.omit_enum_names');
