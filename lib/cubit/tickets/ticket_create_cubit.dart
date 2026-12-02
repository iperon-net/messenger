import 'dart:math';
import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:fixnum/fixnum.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import '../../api.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../protobuf.dart';
import '../../repositories.dart';
import '../../tickets/ticket_error.dart';
import '../../tickets/ticket_files.dart';
import '../../tickets/ticket_uploads.dart';
import '../../utils.dart';
import 'ticket_create_state.dart';

/// Локальная проверка формы (тема 1–100, описание 1–5000 символов — как на
/// сервере); null — можно отправлять.
TicketError? ticketFormError({required String subject, required String description}) {
  final subjectLength = subject.trim().runes.length;
  if (subjectLength == 0 || subjectLength > ticketSubjectMaxRunes) return TicketError.subject;
  final descriptionLength = description.trim().runes.length;
  if (descriptionLength == 0 || descriptionLength > ticketDescriptionMaxRunes) return TicketError.description;
  return null;
}

/// Завести обращение: проверка формы → сеть → вложения в CDN → журнал →
/// `TICKET_CREATE` → кэш → [TicketCreateState.createdID] (экран закрывается).
/// При любом отказе форма остаётся заполненной.
class TicketCreateCubit extends Cubit<TicketCreateState> {
  TicketCreateCubit({API? api, Repositories? repositories, Logger? logger, Utils? utils, TicketUploadSource? uploads, Random? random})
    : api = api ?? getIt.get<API>(),
      repositories = repositories ?? getIt.get<Repositories>(),
      logger = logger ?? getIt.get<Logger>(),
      utils = utils ?? getIt.get<Utils>(),
      uploads = uploads ?? AppTicketUploadSource(),
      _random = random ?? Random.secure(),
      super(const TicketCreateState()) {
    _randomID = _newRandomID();
  }

  final API api;
  final Repositories repositories;
  final Logger logger;
  final Utils utils;
  final TicketUploadSource uploads;
  final Random _random;

  /// Номер запроса: повтор отправки (рваная сеть, повторное нажатие после
  /// таймаута) с тем же номером не заводит второе обращение, а возвращает уже
  /// созданное. Новый — только после успеха.
  late Int64 _randomID;

  Int64 _newRandomID() => Int64.fromInts(_random.nextInt(1 << 32), _random.nextInt(1 << 32));

  /// Сведения об устройстве для подписи в форме и для обращения.
  Future<void> initialization({required String locale}) async {
    _locale = locale;
    try {
      final device = await uploads.collectDevice(locale: locale);
      if (!isClosed && state.device == null) emit(state.copyWith(device: device));
    } catch (error, stackTrace) {
      // Без сведений форма работает: подпись скрыта, при отправке — ещё попытка.
      logger.handle(error, stackTrace, 'tickets: device info failed');
    }
  }

  /// Язык приложения (`ru` / `en`) — в сведениях об устройстве.
  String _locale = '';

  void setCategory(Ticket_Category category) => emit(state.copyWith(category: category));

  void setAttachLog(bool value) => emit(state.copyWith(attachLog: value));

  void removeFile(TicketFile file) {
    _uploaded.remove(file.file.path);
    emit(state.copyWith(files: [...state.files]..remove(file)));
  }

  /// Добавить выбранные файлы в пределах лимитов; первый не прошедший —
  /// [TicketError.tooManyFiles] / [TicketError.fileTooLarge] (остальные до
  /// него добавляются).
  Future<void> addFiles(List<XFile> picked) async {
    final files = [...state.files];
    for (final file in picked) {
      // Файл мог исчезнуть между выбором и чтением — не падать, а объяснить.
      final ({TicketFile? file, TicketError? error}) accepted;
      try {
        accepted = await TicketFile.accept(file, alreadySelected: files.length);
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace, 'tickets: file read failed');
        return _reject(TicketError.unknown);
      }
      if (accepted.error != null) return _reject(accepted.error!);
      files.add(accepted.file!);
    }
    if (isClosed) return;
    emit(state.copyWith(files: files));
  }

  Future<void> submit({required String subject, required String description}) async {
    if (state.sending) return;
    final formError = ticketFormError(subject: subject, description: description);
    if (formError != null) return _reject(formError);
    // Без сети обращение не заводим — форма остаётся как есть.
    if (!await utils.hasNetwork()) return _reject(TicketError.offline);
    // За время проверки кубит мог закрыться, а второй тап — начать отправку.
    if (isClosed || state.sending) return;

    // Снимок формы на момент отправки: пока грузятся вложения, состояние не
    // меняется, а если менялось бы — ушло бы одно, а закрылось другое.
    final category = state.category;
    final files = [...state.files];
    final withLog = state.attachLog;
    final total = files.length + (withLog ? 1 : 0);
    emit(state.copyWith(sending: true, progress: 0, error: null, floodSeconds: 0, createdID: null));
    try {
      final device = state.device ?? await uploads.collectDevice(locale: _locale);
      if (isClosed) return;
      emit(state.copyWith(device: device));
      final attachments = <Ticket_Attachment>[];
      for (var i = 0; i < files.length; i++) {
        // Повтор отправки использует уже загруженные файлы (те же ключи).
        final attachment =
            _uploaded[files[i].file.path] ?? await _uploadFile(files[i], onProgress: (sent, bytes) => _progress(i, sent, bytes, total));
        if (attachment == null) return;
        _uploaded[files[i].file.path] = attachment;
        attachments.add(attachment);
      }
      Ticket_Attachment? log;
      if (withLog) {
        log = _uploadedLog ??= await _uploadLog(device, index: files.length, total: total);
        if (log == null) return;
      }

      final request = TicketCreate_Request(
        category: category,
        subject: subject.trim(),
        description: description.trim(),
        device: device,
        attachments: attachments,
        log: log,
        randomID: _randomID,
      );
      final (status, payload) = await api.unaryEncodedWithResponse(MessageType.TICKET_CREATE, request.writeToBuffer());
      final failure = TicketFailure.of(status);
      if (failure != null) {
        _fail(failure.error, floodSeconds: failure.floodSeconds);
        return;
      }

      final response = TicketCreate_Response.fromBuffer(payload ?? Uint8List(0));
      if (!response.hasTicket()) {
        _fail(TicketError.unknown);
        return;
      }
      await repositories.tickets.upsertCard(response.ticket);
      if (isClosed) return;
      _randomID = _newRandomID();
      emit(state.copyWith(sending: false, progress: 1, createdID: TicketsRepository.idHex(response.ticket.id)));
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      _fail(TicketError.unknown);
    }
  }

  /// Уже загруженные файлы повтора отправки: путь → вложение.
  final _uploaded = <String, Ticket_Attachment>{};
  Ticket_Attachment? _uploadedLog;

  /// Файл в CDN; null — не загрузился (ошибка уже в состоянии).
  Future<Ticket_Attachment?> _uploadFile(TicketFile file, {void Function(int sent, int total)? onProgress}) async {
    try {
      final cdn = await uploads.upload(file.file, contentType: file.contentType, onProgress: onProgress);
      return ticketAttachment(fileName: file.name, contentType: file.contentType, size: file.size, cdn: cdn);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace, 'tickets: file upload failed');
      _fail(TicketError.upload);
      return null;
    }
  }

  /// Журнал приложения: собрать (шапка + gzip) и загрузить. Временный файл
  /// удалён после загрузки — повтор отправки берёт уже загруженное вложение.
  Future<Ticket_Attachment?> _uploadLog(Ticket_Device device, {required int index, required int total}) async {
    try {
      final log = await uploads.buildLog(device);
      try {
        final cdn = await uploads.upload(
          log.file,
          contentType: 'application/gzip',
          onProgress: (sent, bytes) => _progress(index, sent, bytes, total),
        );
        return ticketAttachment(fileName: log.name, contentType: 'application/gzip', size: log.size, cdn: cdn);
      } finally {
        try {
          await log.file.delete();
        } catch (error, stackTrace) {
          logger.handle(error, stackTrace);
        }
      }
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace, 'tickets: log upload failed');
      _fail(TicketError.upload);
      return null;
    }
  }

  void _progress(int index, int sent, int total, int count) {
    if (isClosed) return;
    final share = total <= 0 ? 1.0 : (sent / total).clamp(0.0, 1.0);
    emit(state.copyWith(progress: count == 0 ? 1 : (index + share) / count));
  }

  /// Отказ до начала отправки (проверка формы, нет сети) — то же, что [_fail].
  void _reject(TicketError error) => _fail(error);

  void _fail(TicketError error, {int floodSeconds = 0}) {
    if (isClosed) return;
    emit(state.copyWith(sending: false, progress: 0, error: error, floodSeconds: floodSeconds, errorNotice: state.errorNotice + 1));
  }
}
