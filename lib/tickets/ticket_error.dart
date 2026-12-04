import 'package:grpc/grpc.dart' show StatusCode;

import '../api.dart';
import '../chats/chats_sync.dart';

/// Отказ по обращению — чем его объяснить пользователю. `offline` — нет сети
/// (ничего не отправлено), `flood` — лимит частоты (через сколько — отдельно),
/// `upload` — не загрузился файл, `download` — не скачался; `closed`, `limit`, `invalid`, `notFound`,
/// `disabled` — отказы сервиса (`internal/services/tickets.go`); `subject`,
/// `description`, `commentTooLong`, `tooManyFiles`, `fileTooLarge` — локальные
/// проверки формы; `unknown` — прочая ошибка сервера.
enum TicketError {
  offline,
  flood,
  upload,
  attachment,
  closed,
  limit,
  invalid,
  notFound,
  disabled,
  unknown,
  download,
  subject,
  description,
  commentTooLong,
  tooManyFiles,
  fileTooLarge,
}

/// Разобранный отказ сервера по unary-вызову: ошибка и, для `flood`, через
/// сколько секунд можно повторить.
class TicketFailure {
  const TicketFailure(this.error, {this.floodSeconds = 0});

  final TicketError error;
  final int floodSeconds;

  /// Разбор статуса unary-вызова; null — успех.
  static TicketFailure? of(APICallStatus status) {
    if (status.status == APIStatus.success) return null;

    final flood = ChatsFloodException.parse(status.statusCode, status.error);
    if (flood != null) return TicketFailure(TicketError.flood, floodSeconds: flood.seconds);
    // Нет сети — как в `sendReport`: unavailable / deadlineExceeded / unknown
    // (`API.call` переводит их в «grpcError.…ConnectServer»).
    if (const [StatusCode.unavailable, StatusCode.deadlineExceeded, StatusCode.unknown].contains(status.statusCode) ||
        const ['grpcError.errorConnectingServer', 'grpcError.unableConnectServer'].contains(status.error)) {
      return const TicketFailure(TicketError.offline);
    }
    return TicketFailure(switch (status.error) {
      'ticket.closed' => TicketError.closed,
      'ticket.limit' => TicketError.limit,
      'ticket.invalid' => TicketError.invalid,
      'ticket.notFound' => TicketError.notFound,
      'ticket.attachment' => TicketError.attachment,
      'tickets.disabled' => TicketError.disabled,
      _ => TicketError.unknown,
    });
  }
}

/// Файл обращения не был скачан раньше, а сети нет (`TicketCubit.file`):
/// миниатюра показывается строкой файла, открытие — «Нет соединения».
class TicketFileOfflineException implements Exception {
  const TicketFileOfflineException();
}
