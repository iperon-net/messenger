import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart' show MaterialPageRoute;
import 'package:path/path.dart' as p;

import '../../di.dart';
import '../../logger.dart';
import 'camera_cupertino.dart';
import 'camera_material.dart';

export 'camera_cupertino.dart';
export 'camera_material.dart';
export 'safe_camera_preview.dart';

/// Соотношение сторон живого превью под текущую ориентацию устройства.
///
/// Кадр в превью ([SafeCameraPreview]) разворачивается по
/// [CameraValue.deviceOrientation], поэтому размер снаружи задаём как
/// `SizedBox(width: cameraPreviewAspectRatio(c), height: 1, child: SafeCameraPreview(c))`
/// внутри `FittedBox(fit: cover)`: коробка ровно с соотношением кадра —
/// с другим кадр растягивался бы.
double cameraPreviewAspectRatio(CameraController controller) {
  final orientation = controller.value.deviceOrientation;
  final landscape = orientation == DeviceOrientation.landscapeLeft || orientation == DeviceOrientation.landscapeRight;
  final ar = controller.value.aspectRatio;
  return landscape ? ar : 1 / ar;
}

/// Отзеркаливает JPEG [bytes] по горизонтали и кодирует обратно
/// (quality 95, 4:2:0). EXIF-ориентация перед переворотом запекается в
/// пиксели, а тег снимается — иначе `prepareChatPhoto` повернул бы кадр
/// второй раз. Не JPEG или ошибка декодирования — `null`.
Uint8List? mirrorJpeg(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final baked = img.bakeOrientation(decoded);
  img.flipHorizontal(baked);
  return img.encodeJpg(baked, quality: 95, chroma: img.JpegChroma.yuv420);
}

/// Пишет отзеркаленную копию снимка [sourcePath] рядом с исходником
/// (`<имя>-mirror.jpg`) и возвращает её путь. Исходник не трогается: при
/// неудаче вызывающая сторона вернёт его как есть. `null` — снимок не JPEG
/// или не декодировался.
Future<String?> writeMirroredShot(String sourcePath) async {
  final mirrored = mirrorJpeg(await File(sourcePath).readAsBytes());
  if (mirrored == null) return null;
  final path = '${p.withoutExtension(sourcePath)}-mirror${p.extension(sourcePath)}';
  await File(path).writeAsBytes(mirrored);
  return path;
}

/// Снимает кадр контроллером [controller]. Плагин (`package:camera`)
/// зеркалит только превью, файл пишет незеркальным (flutter/flutter#27650),
/// поэтому для фронтальной камеры снимок отзеркаливается — готовое фото
/// совпадает с видоискателем. Ошибка обработки не теряет снимок:
/// возвращается исходный файл плагина.
Future<XFile> takePictureMatchingPreview(CameraController controller) async {
  final shot = await controller.takePicture();
  if (controller.description.lensDirection != CameraLensDirection.front) return shot;
  try {
    final mirrored = await writeMirroredShot(shot.path);
    if (mirrored == null) return shot;
    return XFile(mirrored);
  } catch (e, s) {
    getIt.get<Logger>().handle(e, s, 'camera: mirror front shot');
    return shot;
  }
}

/// Открывает кастомный полноэкранный экран камеры и возвращает снятый кадр как
/// [XFile] (или `null`, если экран закрыли без съёмки). [allowVideo] — можно
/// переключиться на «Видео» и вернуть записанный ролик (`.mp4`).
///
/// Выбор дизайна — по платформе, как и весь app-scaffolding (см. main.dart):
/// iOS → [CameraScreenCupertino], Android → [CameraScreenMaterial]. Экран
/// пушится в корневой навигатор, чтобы перекрыть модальные листы поверх табов.
///
/// Пример:
/// ```dart
/// final file = await openCamera(context);
/// if (file != null) attach(file);
/// ```
Future<XFile?> openCamera(BuildContext context, {bool allowVideo = false}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  if (Platform.isIOS) {
    return navigator.push<XFile>(CupertinoPageRoute(fullscreenDialog: true, builder: (_) => CameraScreenCupertino(allowVideo: allowVideo)));
  }
  return navigator.push<XFile>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => CameraScreenMaterial(allowVideo: allowVideo)));
}
