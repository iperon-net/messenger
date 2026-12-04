import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../../api.dart';
import '../../cdn.dart';
import '../../constants.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../models.dart' as models;
import '../../protobuf.dart';
import '../../repositories.dart';
import '../../tickets/ticket_error.dart';
import '../../tickets/ticket_files.dart';
import '../../tickets/ticket_uploads.dart';
import '../../utils.dart';
import 'ticket_state.dart';

/// Скачанный и расшифрованный файл вложения обращения (из кэша CDN; нет в кэше —
/// скачивание) — миниатюры фотографий и открытие.
typedef TicketFileLoader = Future<File> Function(Ticket_Attachment attachment);

/// Карточка обращения ([id] — hex ObjectID из маршрута `/settings/tickets/:id`):
/// кэш → свежая карточка (`TICKET_GET`); комментарии и закрытие обращения.
/// Изменения приходят сами (`TICKET_UPDATE` → кэш → подписка на таблицы).
class TicketCubit extends Cubit<TicketState> {
  TicketCubit({required this.id, API? api, Repositories? repositories, Logger? logger, Utils? utils, this._uploads, this._loadFile})
    : api = api ?? getIt.get<API>(),
      repositories = repositories ?? getIt.get<Repositories>(),
      logger = logger ?? getIt.get<Logger>(),
      utils = utils ?? getIt.get<Utils>(),
      super(const TicketState());

  final String id;
  final API api;
  final Repositories repositories;
  final Logger logger;
  final Utils utils;
  // Берётся из getIt при первой отправке, а не при создании: карточку
  // открывают и без CDN (кэш без сети).
  TicketUploadSource? _uploads;
  TicketUploadSource get uploads => _uploads ??= AppTicketUploadSource();

  final TicketFileLoader? _loadFile;

  /// Файл вложения: подделка из теста или кэш CDN (так же лениво — карточку
  /// открывают и без него). Не скачан, а сети нет — сразу
  /// [TicketFileOfflineException], без попыток и пауз `CDNManager`.
  late final TicketFileLoader _fileLoader =
      _loadFile ??
      (attachment) async {
        final cdn = getIt.get<CDNManager>();
        final model = models.CDN.fromProto(attachment.cdn);
        final cached = await cdn.cachedFile(model.cdnID);
        if (cached != null) return cached;
        if (!await utils.hasNetwork()) throw const TicketFileOfflineException();

        return cdn.download(cdn: model, chatID: '', refresh: () => freshFile(attachment.cdnID));
      };

  StreamSubscription<void>? _changes;

  Future<void> initialization() async {
    emit(state.copyWith(status: Status.loading));
    _changes = repositories.db.onChange(const ['tickets', 'ticketComments'], triggerImmediately: false).listen((_) => unawaited(_reload()));
    await _load();
    if (isClosed) return;
    await refresh();
  }

  /// Перечитывание по подписке на таблицы: событие приходит и после закрытия
  /// кубита (окно троттлинга), когда БД уже может закрываться — ошибка только в
  /// журнал.
  Future<void> _reload() async {
    try {
      await _load();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  Future<void> _load() async {
    final ticket = await repositories.tickets.ticket(id);
    if (isClosed) return;
    final comments = ticket == null ? const <Ticket_Comment>[] : await repositories.tickets.comments(id);
    if (isClosed) return;
    emit(state.copyWith(status: Status.success, ticket: ticket, comments: comments));
    // Открытое обращение считается прочитанным (бейдж в настройках): отметка
    // догоняет последнюю активность поддержки.
    if (ticket != null && ticket.hasSupportActivityAt()) await repositories.tickets.markRead(id);
  }

  /// Свежая карточка с перепиской с сервера.
  Future<void> refresh() async {
    if (isClosed || state.refreshing) return;
    emit(state.copyWith(refreshing: true, failed: false));
    var failed = false;
    try {
      final (status, payload) = await api.unaryEncodedWithResponse(
        MessageType.TICKET_GET,
        TicketGet_Request(id: TicketsRepository.idBytes(id)).writeToBuffer(),
      );
      if (status.status == APIStatus.success) {
        final response = TicketGet_Response.fromBuffer(payload ?? Uint8List(0));
        if (response.hasTicket()) {
          await repositories.tickets.upsertCard(response.ticket, comments: response.comments, replaceComments: true);
          await _load();
        }
      } else {
        failed = true;
      }
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      failed = true;
    }
    if (!isClosed) emit(state.copyWith(refreshing: false, failed: failed));
  }

  /// Комментарий поддержке (только пока обращение открыто). Без сети ничего не
  /// отправляется — [TicketError.offline], текст остаётся на экране.
  Future<void> sendComment(String text, {List<TicketFile> files = const []}) async {
    if (state.sending || state.closing) return;
    final ticket = state.ticket;
    final content = text.trim();
    if (ticket == null || (content.isEmpty && files.isEmpty)) return;
    if (content.runes.length > ticketCommentMaxRunes) return _reject(TicketError.commentTooLong);
    if (!await utils.hasNetwork()) return _reject(TicketError.offline);
    // За время проверки кубит мог закрыться, а второй тап — начать отправку.
    if (isClosed || state.sending || state.closing) return;

    emit(state.copyWith(sending: true, progress: 0, error: null, floodSeconds: 0));
    try {
      final attachments = await _upload(files);
      if (attachments == null || isClosed) return;
      final (status, payload) = await api.unaryEncodedWithResponse(
        MessageType.TICKET_COMMENT_ADD,
        TicketCommentAdd_Request(id: ticket.id, text: content, attachments: attachments).writeToBuffer(),
      );
      final failure = TicketFailure.of(status);
      if (failure != null) {
        // Обращение закрыли в админке, а обновление до нас не дошло — карточка
        // перечитается и ввод скроется.
        if (failure.error == TicketError.closed) unawaited(refresh());
        _fail(failure.error, floodSeconds: failure.floodSeconds);
        return;
      }
      final response = TicketCommentAdd_Response.fromBuffer(payload ?? Uint8List(0));
      if (response.hasTicket()) {
        await repositories.tickets.upsertCard(response.ticket, comments: response.hasComment() ? [response.comment] : const []);
        await _load();
      }
      if (!isClosed) emit(state.copyWith(sending: false, progress: 1));
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      _fail(TicketError.unknown);
    }
  }

  /// Закрыть своё обращение (только «Новый» и «В обработке»).
  Future<void> closeTicket() async {
    if (state.sending || state.closing) return;
    final ticket = state.ticket;
    if (ticket == null || !ticket.status.isOpen) return;
    if (!await utils.hasNetwork()) return _reject(TicketError.offline);
    if (isClosed || state.sending || state.closing) return;

    emit(state.copyWith(closing: true, error: null, floodSeconds: 0));
    try {
      final (status, payload) = await api.unaryEncodedWithResponse(
        MessageType.TICKET_CLOSE,
        TicketClose_Request(id: ticket.id).writeToBuffer(),
      );
      final failure = TicketFailure.of(status);
      if (failure != null) {
        if (failure.error == TicketError.closed || failure.error == TicketError.notFound) unawaited(refresh());
        _fail(failure.error, floodSeconds: failure.floodSeconds);
        return;
      }
      final response = TicketClose_Response.fromBuffer(payload ?? Uint8List(0));
      if (response.hasTicket()) {
        await repositories.tickets.upsertCard(response.ticket);
        await _load();
      }
      if (!isClosed) emit(state.copyWith(closing: false));
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      _fail(TicketError.unknown);
    }
  }

  /// Свежее описание файла обращения (ссылка CDN истекает): карточка с сервера
  /// → вложение, журнал или вложение комментария с этим cdnID. null — файла
  /// больше нет или сеть не ответила.
  Future<models.CDN?> freshFile(List<int> cdnID) async {
    final ticket = state.ticket;
    if (ticket == null) return null;
    final (status, payload) = await api.unaryEncodedWithResponse(MessageType.TICKET_GET, TicketGet_Request(id: ticket.id).writeToBuffer());
    if (status.status != APIStatus.success) return null;
    final response = TicketGet_Response.fromBuffer(payload ?? Uint8List(0));
    final files = [
      ...response.ticket.attachments,
      if (response.ticket.hasLog()) response.ticket.log,
      for (final comment in response.comments) ...comment.attachments,
    ];
    for (final file in files) {
      if (listEquals(file.cdnID, cdnID)) return file.hasCdn() ? models.CDN.fromProto(file.cdn) : null;
    }
    return null;
  }

  /// Файл вложения ([TicketFileLoader]). У вложения без описания CDN брать
  /// нечего — StateError, экран показывает отказ «не удалось открыть».
  Future<File> file(Ticket_Attachment attachment) async {
    if (!attachment.hasCdn()) throw StateError('tickets: attachment without cdn');

    return _fileLoader(attachment);
  }

  /// Вложения в CDN по очереди; null — какое-то не загрузилось (ошибка уже в
  /// состоянии).
  Future<List<Ticket_Attachment>?> _upload(List<TicketFile> files) async {
    final attachments = <Ticket_Attachment>[];
    for (var i = 0; i < files.length; i++) {
      final file = files[i];
      try {
        final cdn = await uploads.upload(
          file.file,
          contentType: file.contentType,
          onProgress: (sent, total) => _progress(i, sent, total, files.length),
        );
        attachments.add(ticketAttachment(fileName: file.name, contentType: file.contentType, size: file.size, cdn: cdn));
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace, 'tickets: attachment upload failed');
        _fail(TicketError.upload);
        return null;
      }
    }
    return attachments;
  }

  void _progress(int index, int sent, int total, int count) {
    if (isClosed) return;
    final share = total <= 0 ? 1.0 : (sent / total).clamp(0.0, 1.0);
    emit(state.copyWith(progress: (index + share) / count));
  }

  /// Отказ до начала отправки (проверка, нет сети) — то же, что [_fail].
  void _reject(TicketError error) => _fail(error);

  void _fail(TicketError error, {int floodSeconds = 0}) {
    if (isClosed) return;
    emit(
      state.copyWith(
        sending: false,
        closing: false,
        progress: 0,
        error: error,
        floodSeconds: floodSeconds,
        errorNotice: state.errorNotice + 1,
      ),
    );
  }

  @override
  Future<void> close() {
    _changes?.cancel();
    return super.close();
  }
}
