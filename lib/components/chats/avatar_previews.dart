import 'dart:async';

import '../../account_scope.dart';
import '../../chats/chats_remote_data_source.dart';
import '../../di.dart';
import '../../logger.dart';
import 'chat_avatar.dart';
import 'chat_tile_cupertino.dart' show ChatTileCupertino;
import 'chat_tile_material.dart' show ChatTileMaterial;

/// Декодированные аватары верхних строк списка чатов — заранее, вскоре после
/// входа в аккаунт. Список, открытый по пушу сразу в чат, за запуск ещё ни
/// разу не верстался: при возврате «назад» его строки создавались впервые, и
/// фото-аватары на время декодирования были пустыми
/// (план 07-avatar-persistent-storage). Прогрев кладёт картинки в
/// `ImageCache` под теми же ключами, что строит `ChatAvatar`, — первый кадр
/// списка получает их синхронно. Сервис аккаунта
/// (`AccountScope`); запускается в `startAccountServices`.
class AvatarPreviews implements AccountService {
  AvatarPreviews._();

  static AvatarPreviews get instance => AccountScope.current.resolve(AvatarPreviews._);

  /// Старт — не мешать запуску: список читается из БД, а аватары
  /// декодируются, когда первые экраны уже нарисованы.
  static const _delay = Duration(seconds: 3);

  /// Сколько верхних строк с фото-аватарами прогреть (экран-два списка).
  static const _limit = 30;

  Timer? _timer;

  void start() {
    _timer ??= Timer(_delay, () => unawaited(warm()));
  }

  Future<void> warm() async {
    _timer = null;
    final logger = getIt.get<Logger>();
    try {
      var left = _limit;
      for (final chat in await ChatsRemoteDataSource.instance.loadChats()) {
        if (left == 0) break;
        // Аватара нет или он ещё не скачан (`AvatarPreviews` повторится при
        // следующем запуске; список покажет превью или заглушку).
        if (chat.avatarPath.isEmpty) continue;
        // Оба размера: строка списка на iOS и на Android/десктопе.
        for (final size in {ChatTileCupertino.avatarSize, ChatTileMaterial.avatarSize}) {
          ChatAvatar.warm(chat.avatarPath, size: size);
        }
        left--;
      }
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  @override
  Future<void> dispose() async {
    _timer?.cancel();
    _timer = null;
  }
}
