import 'dart:typed_data';

import 'package:messenger/api.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:messenger/protobuf/protos/v1.pb.dart' show MessageType;
import 'package:messenger/repositories.dart' show TicketsRepository;

/// Страница списка обращений — максимум, что отдаёт сервер (`ticketListMaxLimit`).
const ticketListPage = 100;

/// Потолок страниц за одно обновление — от бесконечного цикла на странном
/// `total`; 2000 обращений при лимите 10 в сутки не набирается и за год.
const ticketListMaxPages = 20;

/// Свежий список обращений с сервера — в кэш, все страницы: список целиком
/// работает офлайн, а изменения, пропущенные без сети (стрим был закрыт),
/// догоняются здесь. false — не удалось (сеть, обращения выключены на сервере):
/// в кэше остаётся прежнее.
Future<bool> fetchTicketList({required API api, required TicketsRepository tickets, Logger? logger}) async {
  var offset = 0;
  var pages = 0;
  while (true) {
    final (status, payload) = await api.unaryEncodedWithResponse(
      MessageType.TICKETS,
      Tickets_Request(offset: offset, limit: ticketListPage).writeToBuffer(),
    );
    if (status.status != APIStatus.success) return false;
    final response = Tickets_Response.fromBuffer(payload ?? Uint8List(0));
    await tickets.upsertItems(response.items);
    offset += response.items.length;
    pages++;
    if (response.items.isEmpty || offset >= response.total) return true;
    if (pages >= ticketListMaxPages) {
      (logger ?? getIt.get<Logger>()).warning('tickets: list stopped after $pages pages ($offset of ${response.total})');
      return true;
    }
  }
}
