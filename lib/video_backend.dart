import 'package:video_player_media_kit/video_player_media_kit.dart';

import 'di.dart';
import 'logger.dart';
import 'platform.dart';

/// Бэкенд `video_player` на Windows (docs/plans/39-windows-client.md, шаг 9).
///
/// У `video_player` нет Windows-реализации: без регистрации бэкенда
/// `VideoPlayerPlatform.instance` остаётся заглушкой, и первый
/// `VideoPlayerController` падает с `UnimplementedError` (просмотр видео,
/// редактор, видео-сообщения). Бэкенд — media_kit: libmpv приносит свои
/// декодеры, HEVC (видео с iPhone) играется без «Расширений видео HEVC».
///
/// Регистрируется до `runApp` и только на Windows. На остальных платформах
/// системные бэкенды (`video_player_avfoundation`, `video_player_android`)
/// регистрируются плагинами сами.
///
/// `MediaKit.ensureInitialized` грузит `libmpv-2.dll` и при сбое бросает.
/// Приложение при этом должно остаться без видео — ошибка при открытии
/// видео, как до этого шага, — а не закрыться на старте.
void initVideoPlayerBackend() {
  if (!AppPlatform.isWindows) return;

  try {
    VideoPlayerMediaKit.ensureInitialized(windows: true);
    // info, не debug: строка нужна и в release-логе (есть ли в сборке бэкенд).
    getIt.get<Logger>().info('video player: media_kit backend ready (libmpv)');
  } catch (error, stackTrace) {
    getIt.get<Logger>().handle(error, stackTrace, 'video player: media_kit backend unavailable');
  }
}
