import 'dart:async';

import '../../account_scope.dart';
import '../../chats/chats_remote_data_source.dart';
import '../../chats/media_prepare.dart' show thumbhashDecoded;
import '../../di.dart';
import '../../logger.dart';
import 'avatar_images.dart';
import 'chat_tile_cupertino.dart' show ChatTileCupertino;
import 'chat_tile_material.dart' show ChatTileMaterial;

/// Декодированные аватары верхних строк списка чатов — заранее, вскоре после
/// входа в аккаунт. Список, открытый по пушу сразу в чат, за запуск ещё ни
/// разу не верстался: при возврате «назад» его строки создавались впервые, и
/// фото-аватары на время декодирования были пустыми
/// (план 07-avatar-persistent-storage). Прогрев даёт строкам готовые
/// превью и декоды (`AvatarImages`, `thumbhashDecoded`) — те живут дольше
/// `ImageCache` и попадают в первый кадр синхронно. Сервис аккаунта
/// (`AccountScope`); запускается в `startAccountServices`.
class AvatarPreviews implements AccountService {
  AvatarPreviews._();

  static AvatarPreviews get instance => AccountScope.current.resolve(AvatarPreviews._);

  /// Старт — не мешать запуску: список читается из БД, а аватары
  /// декодируются, когда первые экраны уже нарисованы.
  static const _delay = Duration(seconds: 3);

  /// Сколько верхних строк с аватарами прогреть (экран-два списка).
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
        thumbhashDecoded(chat.avatarThumbhash);
        // Фото нет или оно ещё не скачано: прогреется при следующем запуске,
        // а строка покажет превью или заглушку.
        if (chat.avatarPath.startsWith('assets/') || !chat.avatarPath.startsWith('/')) continue;
        // Оба размера: строка списка на iOS и на Android/десктопе.
        for (final size in {ChatTileCupertino.avatarSize, ChatTileMaterial.avatarSize}) {
          AvatarImages.instance.warm(chat.avatarPath, size: size);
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
    AvatarImages.instance.clear();
  }
}
