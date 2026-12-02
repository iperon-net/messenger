import 'package:dart_mappable/dart_mappable.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';

import '../../constants.dart';

part 'tickets_state.mapper.dart';

/// «Обратная связь» → «Мои обращения».
@MappableClass()
class TicketsState with TicketsStateMappable {
  final Status status;

  /// Обращения — сначала кэш (виден и без сети), затем свежий список с
  /// сервера.
  final List<Tickets_Item> items;

  /// Обращения (hex ObjectID) с ответом поддержки, который пользователь ещё не
  /// открывал, — метка в строке списка.
  final Set<String> unread;

  /// Идёт запрос к серверу; кэш остаётся на экране.
  final bool refreshing;

  /// Последний запрос не удался (нет сети, ошибка) — «Повторить».
  final bool failed;

  const TicketsState({
    this.status = Status.initialization,
    this.items = const [],
    this.unread = const {},
    this.refreshing = false,
    this.failed = false,
  });
}
