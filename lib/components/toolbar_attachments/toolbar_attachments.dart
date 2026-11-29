import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart' show showModalBottomSheet, Colors, BoxConstraints;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../di.dart';
import '../../logger.dart';
import '../../platform.dart';
import 'toolbar_attachments_cupertino.dart';
import 'toolbar_attachments_material.dart';

export 'toolbar_attachments_cupertino.dart';
export 'toolbar_attachments_material.dart';

/// Встроенные табы источника медиа. Функционал каждого таба фиксирован внутри
/// компонента; снаружи выбирается только набор доступных табов.
enum ToolbarAttachmentTabKind { camera, gallery, file, emoji, link, poll }

/// Какие типы медиа показывать в галерее. Для аватара — только фото
/// ([image]); для вложений в чат — фото и видео ([all]).
enum ToolbarAttachmentMediaType { image, video, all }

/// Результат выбора, который компонент возвращает наружу.
sealed class ToolbarAttachmentResult {
  const ToolbarAttachmentResult();
}

/// Выбрано одно медиа — фото или видео (камера / галерея / файл).
class ToolbarAttachmentImageResult extends ToolbarAttachmentResult {
  final XFile file;
  final ToolbarAttachmentTabKind source;
  const ToolbarAttachmentImageResult(this.file, this.source);
}

/// Выбрано несколько медиа (мультивыбор в галерее) или файлов (таб «Файл»,
/// [source] = [ToolbarAttachmentTabKind.file] — отправлять файлами, без
/// сжатия). [files] упорядочены в том порядке, в котором их выбирали.
class ToolbarAttachmentMultiImageResult extends ToolbarAttachmentResult {
  final List<XFile> files;
  final ToolbarAttachmentTabKind source;
  const ToolbarAttachmentMultiImageResult(this.files, {this.source = ToolbarAttachmentTabKind.gallery});
}

/// Таб «Файл»: системный выбор документов (iOS — «Файлы»/iCloud Drive, Android
/// — системный проводник), несколько сразу. Возвращает локальные пути: если
/// система отдала только `content://` (Android), файл копируется во временную
/// папку под своим именем.
Future<List<XFile>> pickAttachmentDocuments() async {
  final picked = await FilePicker.pickFiles();
  if (picked.isEmpty) return const [];
  final result = <XFile>[];
  Directory? copies;
  for (final file in picked) {
    final path = file.path;
    if (path != null) {
      result.add(XFile(path, name: file.name));
      continue;
    }
    copies ??= await Directory(
      p.join((await getTemporaryDirectory()).path, 'picked_files', '${DateTime.now().microsecondsSinceEpoch}'),
    ).create(recursive: true);
    final copy = File(p.join(copies.path, file.name));
    final sink = copy.openWrite();
    await sink.addStream(file.readAsByteStream());
    await sink.close();
    result.add(XFile(copy.path, name: file.name));
  }
  return result;
}

/// Таб «Файл» → «Фото или видео без сжатия»: системная галерея, файлы как есть.
Future<List<XFile>> pickAttachmentMediaAsFiles() => ImagePicker().pickMultipleMedia(requestFullMetadata: false);

/// Сколько ждать `asset.file`: iCloud-оригинал может качаться минуты, но
/// ждать вечно нельзя — спиннер плитки заблокирует повторный тап. Дольше —
/// таймаут: пользователь увидит «проверьте сеть и попробуйте ещё раз».
const _assetExportTimeout = Duration(minutes: 2);

/// Разворачивает ассет галереи в файл для отправки. `asset.file` может уйти в
/// неявную докачку оригинала из iCloud («Оптимизация хранилища») — долго или
/// с отказом PhotoKit (`PHPhotosErrorDomain` 3303 и родственные, см.
/// Crashlytics `501d8733`): ошибка не должна ронять лист вложений. `null` —
/// файла нет (ассет удалён, PhotoKit отказал либо докачка не уложилась в
/// [_assetExportTimeout]): вызывающий код показывает «проверьте сеть и
/// попробуйте ещё раз», лист остаётся открытым с сохранённым выбором.
Future<XFile?> exportGalleryAsset(AssetEntity asset) async {
  try {
    final file = await asset.file.timeout(_assetExportTimeout);
    return file == null ? null : XFile(file.path);
  } catch (error, stackTrace) {
    getIt.get<Logger>().handle(error, stackTrace);
    return null;
  }
}

/// Выбран эмодзи.
class ToolbarAttachmentEmojiResult extends ToolbarAttachmentResult {
  final String emoji;
  const ToolbarAttachmentEmojiResult(this.emoji);
}

/// Таб «Опрос» (чат): лист закрывается сразу — дальше экран создания опроса.
class ToolbarAttachmentPollResult extends ToolbarAttachmentResult {
  const ToolbarAttachmentPollResult();
}

/// Введена / выбрана ссылка.
class ToolbarAttachmentLinkResult extends ToolbarAttachmentResult {
  final String url;
  const ToolbarAttachmentLinkResult(this.url);
}

/// Показывает лист выбора источника медиа (аватар, вложение и т.п.).
///
/// [tabs] — какие табы показать, в этом же порядке. Если передан ровно один
/// таб, нижнее меню-переключатель не отображается.
///
/// [media] фильтрует галерею по типу (фото / видео / всё). [multiSelect]
/// включает мультивыбор: тап по превью отмечает медиа порядковым номером, а
/// кнопка «Готово» возвращает [ToolbarAttachmentMultiImageResult] со всеми
/// отмеченными файлами (в одиночном режиме тап сразу возвращает
/// [ToolbarAttachmentImageResult]).
///
/// Результат приходит двумя путями: как значение возвращаемого [Future] (по
/// закрытию листа) и через необязательный [onResult] (вызывается перед
/// закрытием). Процессы внутри таба (список файлов/картинок и т.д.)
/// реализуются в теле таба и по готовности вызывают возврат результата.
///
/// [processImage] — необязательный шаг обработки одиночного фото прямо внутри
/// листа (напр. кроп аватара). Вызывается после выбора фото из галереи/камеры;
/// если возвращает `null` (обработка отменена) — лист **не закрывается**, и
/// пользователь остаётся в галерее. Успешный результат закрывает лист с
/// обработанным файлом. Для мультивыбора (вложения в чат) не применяется.
///
/// Cupertino-first: когда появится Material-интерфейс, здесь добавится
/// ветвление на `ToolbarAttachmentsMaterial` по активному дизайну.
///
/// Пример — все табы, результат из [Future] через switch по sealed-типу:
/// ```dart
/// final result = await showToolbarAttachments(
///   context,
///   tabs: const [
///     ToolbarAttachmentTabKind.camera,
///     ToolbarAttachmentTabKind.gallery,
///     ToolbarAttachmentTabKind.file,
///     ToolbarAttachmentTabKind.emoji,
///   ],
/// );
/// if (result == null) return; // лист закрыт без выбора
/// switch (result) {
///   case ToolbarAttachmentImageResult(:final file):  // camera / gallery / file
///     await uploadAvatar(file);
///   case ToolbarAttachmentEmojiResult(:final emoji):
///     setEmojiAvatar(emoji);
///   case ToolbarAttachmentLinkResult(:final url):
///     setAvatarByUrl(url);
/// }
/// ```
///
/// Пример — один таб (меню-переключатель скрывается) + callback вместо Future:
/// ```dart
/// await showToolbarAttachments(
///   context,
///   tabs: const [ToolbarAttachmentTabKind.gallery],
///   onResult: (result) {
///     if (result case ToolbarAttachmentImageResult(:final file)) attach(file);
///   },
/// );
/// ```
Future<ToolbarAttachmentResult?> showToolbarAttachments(
  BuildContext context, {
  required List<ToolbarAttachmentTabKind> tabs,
  ToolbarAttachmentTabKind? initial,
  ToolbarAttachmentMediaType media = ToolbarAttachmentMediaType.image,
  bool multiSelect = false,
  double minChildSize = 0.6,
  double maxChildSize = 0.9,
  ValueChanged<ToolbarAttachmentResult>? onResult,
  Future<XFile?> Function(XFile file)? processImage,
}) {
  assert(tabs.isNotEmpty, 'Нужен хотя бы один таб');
  final resolvedInitial = initial != null && tabs.contains(initial) ? initial : tabs.first;

  // Десктоп: галереи и камеры нет (photo_manager полез бы в «Фото» macOS) —
  // сразу системный выбор файла; картинка проходит [processImage] (кадрирование).
  if (AppPlatform.isDesktop) return _pickDesktop(tabs: tabs, media: media, multiSelect: multiSelect, processImage: processImage);

  // Выбор дизайна — по платформе, как и весь app-scaffolding (см. main.dart):
  // iOS → Cupertino-лист, Android → Material-лист.
  if (Platform.isIOS) {
    return showCupertinoModalPopup<ToolbarAttachmentResult>(
      context: context,
      builder: (context) => ToolbarAttachmentsCupertino(
        tabs: tabs,
        initial: resolvedInitial,
        media: media,
        multiSelect: multiSelect,
        minChildSize: minChildSize,
        maxChildSize: maxChildSize,
        onResult: onResult,
        processImage: processImage,
      ),
    );
  }

  // Material: DraggableScrollableSheet сам управляет высотой, поэтому лист —
  // на всю высоту (`isScrollControlled`) и без своего фона (`transparent`).
  // constraints снимают дефолтный M3-лимит ширины (~640dp c центрированием),
  // из-за которого в ландшафте лист не растягивался на всю ширину экрана.
  return showModalBottomSheet<ToolbarAttachmentResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: double.infinity),
    builder: (context) => ToolbarAttachmentsMaterial(
      tabs: tabs,
      initial: resolvedInitial,
      media: media,
      multiSelect: multiSelect,
      minChildSize: minChildSize,
      maxChildSize: maxChildSize,
      onResult: onResult,
      processImage: processImage,
    ),
  );
}

/// [showToolbarAttachments] на десктопе: одно или несколько изображений / видео
/// из системного выбора файлов (у аватаров — одно и через [processImage]).
Future<ToolbarAttachmentResult?> _pickDesktop({
  required List<ToolbarAttachmentTabKind> tabs,
  required ToolbarAttachmentMediaType media,
  required bool multiSelect,
  Future<XFile?> Function(XFile file)? processImage,
}) async {
  final type = switch (media) {
    ToolbarAttachmentMediaType.image => FileType.image,
    ToolbarAttachmentMediaType.video => FileType.video,
    ToolbarAttachmentMediaType.all => FileType.media,
  };
  final single = !multiSelect || processImage != null;
  final picked = single ? [?await FilePicker.pickFile(type: type)] : await FilePicker.pickFiles(type: type);
  final files = [
    for (final file in picked)
      if (file.path != null) XFile(file.path!, name: file.name),
  ];
  if (files.isEmpty) return null;
  final source = tabs.contains(ToolbarAttachmentTabKind.gallery) ? ToolbarAttachmentTabKind.gallery : tabs.first;
  if (files.length > 1) return ToolbarAttachmentMultiImageResult(files, source: source);
  final process = processImage;
  final file = process == null ? files.first : await process(files.first);
  return file == null ? null : ToolbarAttachmentImageResult(file, source);
}
