import 'package:dart_mappable/dart_mappable.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:messenger/tickets/ticket_error.dart';
import 'package:messenger/tickets/ticket_files.dart';

part 'ticket_create_state.mapper.dart';

/// Форма нового обращения. Тема и описание остаются в полях экрана (кубит
/// получает их при отправке — при отказе формы, в том числе без сети, ничего не
/// сбрасывается); здесь — тип, вложения, журнал и ход отправки.
@MappableClass()
class TicketCreateState with TicketCreateStateMappable {
  final Ticket_Category category;

  /// Выбранные файлы (до [ticketMaxAttachments]).
  final List<TicketFile> files;

  /// Прикрепить журнал приложения (по умолчанию да).
  final bool attachLog;

  /// Сведения об устройстве — собираются один раз при открытии формы (подпись
  /// под чекбоксом журнала); уходят в обращение.
  final Ticket_Device? device;

  final bool sending;

  /// Доля отправки файлов (вложения и журнал) в CDN, 0..1.
  final double progress;

  /// Последний отказ и счётчик отказов (растёт с каждым — экран показывает
  /// пояснение один раз на отказ).
  final TicketError? error;
  final int errorNotice;

  /// Через сколько секунд можно повторить ([TicketError.flood]).
  final int floodSeconds;

  /// Заведено: hex ObjectID обращения — экран закрывается.
  final String? createdID;

  const TicketCreateState({
    this.category = Ticket_Category.CATEGORY_BUG,
    this.files = const [],
    this.attachLog = true,
    this.device,
    this.sending = false,
    this.progress = 0,
    this.error,
    this.errorNotice = 0,
    this.floodSeconds = 0,
    this.createdID,
  });
}
