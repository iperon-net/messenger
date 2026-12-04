import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bloc/bloc.dart';
import 'package:fixnum/fixnum.dart';
import 'package:messenger/cdn.dart';
import 'package:messenger/cubit.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/protobuf/protos/models.pb.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:messenger/repositories/repositories.dart';
import 'package:messenger/tickets/ticket_files.dart';
import 'package:messenger/tickets/ticket_log.dart';
import 'package:messenger/tickets/ticket_uploads.dart';
import 'package:messenger/utils.dart';
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart';
import 'package:sqlite_async/sqlite_async.dart';

/// Подделки для кубитов обращений (план 15): настоящий кэш (временная БД с
/// миграциями аккаунта), сеть и загрузка файлов — переключаемые.

final class TicketRepositories implements Repositories {
  TicketRepositories(this.db) : tickets = TicketsRepository(logger: Logger(), db: db);

  @override
  final SqliteDatabase db;

  @override
  final TicketsRepository tickets;

  @override
  final DeviceSessions deviceSessions = _NoDeviceSessions();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// `CommonCubit` для экранов с обоями «Тем для чатов» (карточка обращения):
/// настоящему нужны сервисы getIt, экрану — только состояние устройства, где
/// лежат узор, цвет и интенсивность обоев.
final class FakeCommonCubit extends Cubit<CommonState> implements CommonCubit {
  FakeCommonCubit({models.SettingsDeviceModel settingsDevice = const models.SettingsDeviceModel()})
    : super(CommonState(settingsDevice: settingsDevice));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _NoDeviceSessions implements DeviceSessions {
  @override
  Future<List<models.DeviceSessionsModel>> getAll() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeUtils implements Utils {
  FakeUtils({this.online = true});

  bool online;

  @override
  Future<bool> hasNetwork() async => online;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Загрузки пишутся в журнал [uploaded] (путь → тип), каждая возвращает CDN с
/// номером [models.CDN.cdnID] по порядку.
final class FakeUploadSource implements TicketUploadSource {
  FakeUploadSource({required this.tempDir, this.failUploads = false});

  final Directory tempDir;
  bool failUploads;

  /// true — сведения об устройстве собрать не удалось (плагин не ответил).
  bool failDevice = false;

  /// Не null — каждая загрузка ждёт его: форма остаётся «отправляется».
  Completer<void>? uploadGate;
  final logs = <File>[];
  final uploaded = <({String path, String contentType})>[];

  @override
  Future<Ticket_Device> collectDevice({required String locale}) async {
    if (failDevice) throw StateError('test: device info failed');
    return Ticket_Device(
      kind: 'phone',
      platform: 'ios',
      model: 'iPhone 15 Pro',
      osVersion: '17.5',
      appVersion: '1.2.3',
      appBuildNumber: '456',
      locale: locale,
      isPhysicalDevice: true,
    );
  }

  @override
  Future<TicketLog> buildLog(Ticket_Device device) async {
    final file = File('${tempDir.path}/${ticketLogFileName(DateTime(2026, 12, 2, 14, 30))}');
    await file.writeAsString('журнал');
    logs.add(file);
    // Размер — файла (как у настоящего gzip-журнала), не открытого текста.
    return TicketLog(file: file, size: file.lengthSync());
  }

  @override
  Future<models.CDN> upload(File file, {required String contentType, void Function(int sentBytes, int totalBytes)? onProgress}) async {
    await uploadGate?.future;
    if (failUploads) throw const UploadException('test: upload failed');
    uploaded.add((path: file.path, contentType: contentType));
    onProgress?.call(file.lengthSync(), file.lengthSync());
    return fakeCDN(uploaded.length);
  }
}

models.CDN fakeCDN(int number) => models.CDN(
  cdnID: Uint8List.fromList(List.filled(12, number)),
  url: 'https://cdn.example/$number',
  hashSumEncrypted: Uint8List.fromList([number]),
  contentType: 'application/octet-stream',
  encryptionKey: Uint8List.fromList([1, 2, 3, number]),
  hkdfSalt: Uint8List.fromList([9, number]),
  createAt: DateTime(2026, 12, 2),
);

Timestamp at(int seconds) => Timestamp.fromDateTime(DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true));

Ticket card(
  List<int> id, {
  Ticket_Status status = Ticket_Status.STATUS_NEW,
  String subject = 'Не приходят уведомления',
  String description = 'Описание обращения',
  int updatedAt = 2000,
  Timestamp? supportActivityAt,
  int commentsCount = 0,
  List<Ticket_Attachment> attachments = const [],
  Ticket_Attachment? log,
}) => Ticket(
  id: id,
  number: 'IPR-K7M2Q9',
  status: status,
  category: Ticket_Category.CATEGORY_BUG,
  subject: subject,
  description: description,
  device: Ticket_Device(kind: 'phone', platform: 'ios', model: 'iPhone 15 Pro', osVersion: '17.5'),
  createdAt: at(1000),
  updatedAt: at(updatedAt),
  userActivityAt: at(1000),
  supportActivityAt: supportActivityAt,
  commentsCount: commentsCount,
  attachments: attachments,
  log: log,
);

Tickets_Item item(
  List<int> id, {
  String subject = 'Не приходят уведомления',
  Ticket_Status status = Ticket_Status.STATUS_NEW,
  int updatedAt = 2000,
  Timestamp? supportActivityAt,
  int commentsCount = 0,
}) => Tickets_Item(
  id: id,
  number: 'IPR-K7M2Q9',
  status: status,
  category: Ticket_Category.CATEGORY_BUG,
  subject: subject,
  createdAt: at(1000),
  updatedAt: at(updatedAt),
  supportActivityAt: supportActivityAt,
  commentsCount: commentsCount,
);

Ticket_Comment comment(
  List<int> id,
  String text, {
  bool byAdmin = false,
  int seconds = 1500,
  List<Ticket_Attachment> attachments = const [],
}) => Ticket_Comment(id: id, byAdmin: byAdmin, text: text, createdAt: at(seconds), attachments: attachments);

/// Загруженное вложение (как в карточке с сервера): [cdnID] — 12 байт, описание
/// CDN прилагается — без него файл не открыть.
Ticket_Attachment attachment(List<int> cdnID, String fileName, String contentType, int size) => Ticket_Attachment(
  cdnID: cdnID,
  fileName: fileName,
  contentType: contentType,
  size: Int64(size),
  cdn: CDN(cdnID: cdnID, url: 'https://cdn.example/${cdnID.first}'),
);

/// PNG-«фотография» [width]×[height] с градиентом — для миниатюр в тестах
/// экранов (декодирование — в `tester.runAsync`).
Future<Uint8List> testPng(int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()
      ..shader = ui.Gradient.linear(ui.Offset.zero, ui.Offset(width.toDouble(), height.toDouble()), const [
        ui.Color(0xFFE17076),
        ui.Color(0xFF5A6AE8),
      ]),
  );
  final image = await recorder.endRecording().toImage(width, height);
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);

    return bytes!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// Ждёт [condition], опрашивая каждые 5 мс: сообщения `db.onChange` приходят
/// из изолята БД и `unawaited`-запросы завершаются не в ближайших микрозадачах.
Future<void> until(bool Function() condition, {Duration timeout = const Duration(seconds: 5)}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) throw TimeoutException('until: условие не выполнено за $timeout');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

TicketFile localTicketFile(File file, {String name = '', String contentType = 'image/png'}) =>
    TicketFile(file: file, name: name.isEmpty ? file.uri.pathSegments.last : name, size: file.lengthSync(), contentType: contentType);
