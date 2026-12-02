import 'package:dart_mappable/dart_mappable.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:messenger/tickets/ticket_error.dart';

import '../../constants.dart';

part 'ticket_state.mapper.dart';

/// Карточка обращения: кэш (описание, переписка — видны и без сети), при
/// открытии — свежая карточка с сервера.
@MappableClass()
class TicketState with TicketStateMappable {
  final Status status;

  /// Карточка из кэша; null — её ещё нет (запрос в полёте или не удался).
  final Ticket? ticket;

  /// Переписка по времени, старые сверху.
  final List<Ticket_Comment> comments;

  final bool refreshing;

  /// Карточку не удалось получить с сервера; когда в кэше её нет — «Повторить».
  final bool failed;

  /// Комментарий уходит (вложения, затем запрос).
  final bool sending;

  /// Обращение закрывается.
  final bool closing;

  /// Доля отправки вложений комментария, 0..1.
  final double progress;

  /// Последний отказ и счётчик отказов (растёт с каждым — экран показывает
  /// пояснение один раз на отказ).
  final TicketError? error;
  final int errorNotice;

  /// Через сколько секунд можно повторить ([TicketError.flood]).
  final int floodSeconds;

  const TicketState({
    this.status = Status.initialization,
    this.ticket,
    this.comments = const [],
    this.refreshing = false,
    this.failed = false,
    this.sending = false,
    this.closing = false,
    this.progress = 0,
    this.error,
    this.errorNotice = 0,
    this.floodSeconds = 0,
  });
}
