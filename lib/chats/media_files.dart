import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as img;
import 'package:pasteboard/pasteboard.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../components/share_origin.dart';
import '../desktop.dart';
import '../di.dart';
import '../logger.dart';
import '../platform.dart';
import '../repositories.dart';

/// BMP → PNG в изоляте: `image` — чистый Dart, плагины не нужны.
Uint8List _bmpToPng(Uint8List bytes) {
  var image = img.decodeBmp(bytes);
  if (image == null) throw const FormatException('clipboard image is not a BMP');
  // 32-битный BMP из буфера (плагин читает CF_DIB) часто несёт альфу 0 у всех
  // пикселей — например, снимок экрана. Это непрозрачная картинка, а не
  // прозрачная: альфу убираем.
  if (image.hasAlpha && _fullyTransparent(image)) image = image.convert(numChannels: 3);
  return img.encodePng(image);
}

bool _fullyTransparent(img.Image image) {
  for (final pixel in image) {
    if (pixel.a != 0) return false;
  }
  return true;
}

/// Файл вложения для системы: [path] — где лежит (кэш скачанного / outbox),
/// [name] — как его назвать снаружи (имя файла из сообщения; пусто — как
/// есть), [video] — для галереи.
class MediaFile {
  final String path;
  final String name;
  final bool video;

  const MediaFile(this.path, {this.name = '', this.video = false});
}

/// Чем закончилось сохранение.
enum MediaSaveResult { saved, canceled, denied, failed }

/// Объект из буфера обмена, вставленный файлом во временный каталог: [path] —
/// файл на диске (уже с настоящим именем, если оно было в буфере), [video] —
/// видео, [file] — присылать файлом, как есть (не медиа), [name] — имя из
/// буфера (пусто — осталось `paste_…`).
class PastedFile {
  final String path;
  final bool video;
  final bool file;
  final String name;

  const PastedFile(this.path, {this.video = false, this.file = false, this.name = ''});
}

/// Куда уходит вставка с клавиатуры iOS (перехват `paste:` в поле ввода
/// движка, `ios/Runner/KeyboardPaste.swift`): активное поле чата. Ставится при
/// фокусе поля (ComposeFormatMenu), снимается при потере фокуса и в dispose;
/// цели нет — событие `keyboardPaste` игнорируется.
typedef KeyboardPasteTarget = Future<void> Function(List<PastedFile> pasted);

/// Вложения чата для системы: открыть в другом приложении, скопировать в буфер
/// обмена (вставить в другой мессенджер), сохранить в галерею / файлы,
/// поделиться. Нативная часть — канал `net.iperon.messenger/files`
/// (`ios/Runner/MediaFiles.swift`, `android/.../MediaFiles.kt`).
///
/// Скачанные вложения лежат в кэше под именем `<cdnID>.<расширение>`; наружу
/// (открыть, сохранить файл, поделиться) отдаём копию с настоящим именем —
/// приложение-просмотрщик и «Файлы» показывают его.
class MediaFiles {
  MediaFiles._();

  static const _channel = MethodChannel('net.iperon.messenger/files');

  static Logger get _logger => getIt.get<Logger>();

  /// Копии с настоящими именами старше этого удаляются при следующем экспорте.
  static const _exportTtl = Duration(hours: 1);

  /// Активное поле чата для вставки с клавиатуры iOS (см. [KeyboardPasteTarget]).
  static KeyboardPasteTarget? keyboardPasteTarget;

  /// Перехват вставки — только iOS: в остальных раннерах обработчика нет
  /// (Android отвечает пусто, macOS и Windows — без него). В тестах
  /// подменяется ([keyboardPasteSupportedForTest]) — сценарий фокуса поля
  /// прогоняется на любой платформе.
  static bool get keyboardPasteSupported => keyboardPasteSupportedForTest ?? Platform.isIOS;

  @visibleForTesting
  static bool? keyboardPasteSupportedForTest;

  /// Включить/выключить перехват вставки в поле ввода iOS (подсказка
  /// «Вставить из …» iOS 27, ⌘V с фото или файлом): пока включено, вложения
  /// из буфера приходят событием keyboardPaste в [keyboardPasteTarget].
  static Future<void> setKeyboardPaste(bool enabled) async {
    if (!keyboardPasteSupported) return;
    try {
      await _channel.invokeMethod<void>('setKeyboardPaste', {'dir': enabled ? await _pastePath() : null});
    } catch (error, stackTrace) {
      _logger.handle(error, stackTrace, 'media files: set keyboard paste');
    }
  }

  /// Событие перехвата: вложения уже в файлах — отдать активному полю чата.
  static Future<void> keyboardPaste(Object? arguments) async {
    final target = keyboardPasteTarget;
    final pasted = await parsePasted([
      if (arguments is List)
        for (final item in arguments)
          if (item is Map<Object?, Object?>) item,
    ]);
    if (target == null) return _logger.debug('media files: keyboard paste without target');
    await target(pasted);
  }

  /// Открыть: iOS — Quick Look (в нём же «Поделиться»), Android — приложение
  /// для этого типа, десктоп — программа по умолчанию для типа, из копии в
  /// папке загрузок (как Telegram Desktop: правки в открытом документе не
  /// пропадут вместе с временной копией). `false` — открыть нечем.
  static Future<bool> open(MediaFile file) async {
    if (AppPlatform.isDesktop) {
      final path = await _downloaded(file);
      return path != null && await launchUrl(Uri.file(path));
    }
    return await _channel.invokeMethod<bool>('open', {'path': await _named(file)}) ?? false;
  }

  /// Десктоп: «Показать в Finder» — копия в папке загрузок (уже есть — та
  /// же), выделенная в Finder / Проводнике. `false` — не вышло.
  static Future<bool> reveal(MediaFile file) async {
    final path = await _downloaded(file);
    return path != null && await Desktop.revealFile(path);
  }

  /// В буфер обмена (фото и видео — как файлы, их можно вставить в другой
  /// мессенджер). `false` — не вышло.
  static Future<bool> copy(List<MediaFile> files) async {
    try {
      if (AppPlatform.isDesktop) {
        // Файлами, как «Скопировать» в Finder / Проводнике.
        if (!await Pasteboard.writeFiles([for (final f in files) await _named(f)])) return false;
      } else {
        await _channel.invokeMethod<void>('copy', {
          'paths': [for (final f in files) f.path],
        });
      }
      _logger.info('media files: copied ${files.length} ${[for (final f in files) p.basename(f.path)]}');
      // Своё «Копировать» — «Вставить» в поле ввода уже знает про медиа.
      unawaited(ClipboardMedia.instance.refresh());
      return true;
    } catch (error, stackTrace) {
      _logger.handle(error, stackTrace, 'media files: copy');
      return false;
    }
  }

  /// Фото / видео — в галерею (iOS — «Фото», Android — Pictures|Movies/Iperon).
  static Future<MediaSaveResult> saveToGallery(List<MediaFile> files) async {
    if (AppPlatform.isDesktop) return _saveDesktop(files);
    for (final file in files) {
      final result = await _save('saveToGallery', {'path': await _named(file), 'video': file.video});
      if (result != MediaSaveResult.saved) return result;
    }
    return MediaSaveResult.saved;
  }

  /// Файл: iOS — «Сохранить в Файлы» (место выбирают), Android — в
  /// Download/Iperon.
  static Future<MediaSaveResult> saveFile(MediaFile file) async =>
      AppPlatform.isDesktop ? _saveDesktop([file]) : _save('saveFile', {'path': await _named(file)});

  /// Десктоп: галереи нет — фото, видео и файлы в папку загрузок
  /// («Загрузки/Iperon» или своя, как Android и Telegram Desktop), занятое
  /// имя — «имя (1).ext».
  static Future<MediaSaveResult> _saveDesktop(List<MediaFile> files) async {
    try {
      final dir = await _downloadsDir();
      if (dir == null) return MediaSaveResult.failed;
      for (final file in files) {
        _exported[file.path] = await _copyUnique(file, dir);
      }
      _logger.info('media files: saved ${files.length} to ${dir.path}');
      return MediaSaveResult.saved;
    } catch (error, stackTrace) {
      _logger.handle(error, stackTrace, 'media files: save');
      return MediaSaveResult.failed;
    }
  }

  /// Десктоп: копии в «Загрузках» за этот запуск — файл в кэше → копия.
  /// Повторные «Открыть» / «Показать в Finder» берут её, а не плодят
  /// «имя (1).ext».
  static final _exported = <String, String>{};

  /// Копия [file] в папку загрузок для «Открыть» / «Показать в Finder»:
  /// сделанная в этот запуск (ещё на месте), там же такой же файл (скачан
  /// раньше) или новая. `null` — не вышло.
  static Future<String?> _downloaded(MediaFile file) async {
    try {
      final dir = await _downloadsDir();
      if (dir == null) return null;
      // Папку в «Данных и памяти» сменили — копия в новую.
      final known = _exported[file.path];
      if (known != null && p.dirname(known) == dir.path && await File(known).exists()) return known;
      final same = File(p.join(dir.path, _exportName(file)));
      if (await _sameFile(File(file.path), same)) {
        return _exported[file.path] = same.path;
      }
      final path = await _copyUnique(file, dir);
      _logger.info('media files: exported ${p.basename(path)} to ${dir.path}');
      return _exported[file.path] = path;
    } catch (error, stackTrace) {
      _logger.handle(error, stackTrace, 'media files: export');
      return null;
    }
  }

  /// Десктоп: куда сохранять — папка из «Данных и памяти» (macOS; пропала —
  /// диск отключён, папку удалили — по умолчанию), иначе «Загрузки/Iperon».
  static Future<Directory?> _downloadsDir() async {
    final custom = await customDownloadsDir();
    if (custom != null) return Directory(custom);
    final path = await defaultDownloadsDir();
    return path == null ? null : Directory(path).create(recursive: true);
  }

  /// «Загрузки/Iperon» (папки может ещё не быть).
  static Future<String?> defaultDownloadsDir() async {
    final downloads = await getDownloadsDirectory();
    return downloads == null ? null : p.join(downloads.path, 'Iperon');
  }

  /// Выбранная в «Данных и памяти» папка, если она на месте; `null` — по
  /// умолчанию.
  static Future<String?> customDownloadsDir() async {
    if (!AppPlatform.isDesktop) return null;
    final path = (await getIt.get<DeviceRepositories>().settingsDevice.getAll()).downloadsDir;
    return path.isNotEmpty && await Directory(path).exists() ? path : null;
  }

  static String _exportName(MediaFile file) => safeName(file.name).isEmpty ? p.basename(file.path) : safeName(file.name);

  /// Сколько байт сравнивается у двух файлов с одним именем: у вложений это
  /// всегда хватает, а гигабайтовое видео не читается целиком ради «Открыть».
  static const _compareBytes = 8 * 1024 * 1024;

  /// Хвост длинного файла — тоже: начало у файлов одного имени часто общее
  /// (заголовок контейнера, тот же записанный ролик), а различие — в конце
  /// (метаданные видео пишутся после данных).
  static const _compareTailBytes = 64 * 1024;

  /// [copy] — тот же файл, что [source]: размер, первые [_compareBytes]
  /// байта, а у файла длиннее — и последние [_compareTailBytes] байта
  /// совпадают (нет такого — тоже `false`). Совпадения имени и размера мало:
  /// имя нормализуется ([safeName]), и под «photo.jpg» в загрузках мог
  /// оказаться чужой файл.
  static Future<bool> _sameFile(File source, File copy) async {
    try {
      final a = await source.open();
      try {
        // Не открылся — первый дескриптор не остаётся висеть.
        final b = await copy.open();
        try {
          final length = await a.length();
          if (length != await b.length()) return false;
          // Короче сравниваемого начала — целиком (чтение дойдёт до конца).
          if (!await _sameRegion(a, b, _compareBytes)) return false;
          if (length <= _compareBytes) return true;
          final tail = math.min(_compareTailBytes, length);
          await a.setPosition(length - tail);
          await b.setPosition(length - tail);
          // С ожиданием: finally закрывает файлы только после чтения хвоста.
          return await _sameRegion(a, b, tail);
        } finally {
          await b.close();
        }
      } finally {
        await a.close();
      }
    } on FileSystemException {
      return false;
    }
  }

  /// Следующие [bytes] (или до конца файла) с текущих позиций совпадают.
  /// Файлы одной длины: конец одного — конец другого.
  static Future<bool> _sameRegion(RandomAccessFile a, RandomAccessFile b, int bytes) async {
    var left = bytes;
    while (left > 0) {
      final chunk = await a.read(math.min(left, 256 * 1024));
      if (chunk.isEmpty) return true;
      final other = await b.read(chunk.length);
      if (other.length != chunk.length) return false;
      for (var i = 0; i < chunk.length; i++) {
        if (chunk[i] != other[i]) return false;
      }
      left -= chunk.length;
    }
    return true;
  }

  /// Копия [file] в [dir]; занятое имя — «имя (1).ext». Имя занимается
  /// созданием файла (exclusive): два одновременных сохранения одноимённых
  /// вложений не пишут в один файл. Не дописалась — недоделанная копия
  /// убирается.
  static Future<String> _copyUnique(MediaFile file, Directory dir) async {
    final name = _exportName(file);
    for (var i = 0; ; i++) {
      final target = File(
        i == 0 ? p.join(dir.path, name) : p.join(dir.path, '${p.basenameWithoutExtension(name)} ($i)${p.extension(name)}'),
      );
      try {
        await target.create(exclusive: true);
      } on FileSystemException {
        // Имя только что заняли — следующее; иное (нет прав, диск полон) —
        // ошибка наружу, а не бесконечный перебор имён.
        if (await target.exists()) continue;
        rethrow;
      }
      RandomAccessFile? output;
      RandomAccessFile? input;
      try {
        // Не открылся только что созданный файл — пустым он тоже не остаётся.
        output = await target.open(mode: FileMode.writeOnly);
        input = await File(file.path).open();
        while (true) {
          final chunk = await input.read(256 * 1024);
          if (chunk.isEmpty) break;
          await output.writeFrom(chunk);
        }
        await output.flush();
        await input.close();
        await output.close();
      } catch (_) {
        await _closeQuietly(input);
        await _closeQuietly(output);
        await target.delete();
        rethrow;
      }
      return target.path;
    }
  }

  static Future<void> _closeQuietly(RandomAccessFile? file) async {
    try {
      await file?.close();
    } on FileSystemException {
      // Уже закрыт.
    }
  }

  @visibleForTesting
  static Future<bool> sameContentForTest(File source, File copy) => _sameFile(source, copy);

  @visibleForTesting
  static Future<String> copyUniqueForTest(MediaFile file, Directory dir) => _copyUnique(file, dir);

  /// Есть ли в буфере обмена вложения (фото, видео или файл — без чтения
  /// содержимого).
  static Future<bool> clipboardHasAttachments() async {
    if (AppPlatform.isDesktop) return (await _desktopClipboard()) != null;
    try {
      return await _channel.invokeMethod<bool>('clipboardHasMedia') ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Вложения из буфера обмена — файлами во временном каталоге (пусто —
  /// там их нет).
  static Future<List<PastedFile>> pasteMedia() async {
    if (AppPlatform.isDesktop) return _pasteDesktop();
    try {
      final pasted = await _channel.invokeListMethod<Map<Object?, Object?>>('pasteMedia', {'dir': await _pasteDir()});
      final files = await parsePasted(pasted ?? const []);
      _logger.info('media files: pasted ${files.length} ${[for (final f in files) p.basename(f.path)]}');
      return files;
    } catch (error, stackTrace) {
      _logger.handle(error, stackTrace, 'media files: paste');
      return const [];
    }
  }

  /// Ответ канала `pasteMedia` → вставленные файлы: имя из буфера наводится
  /// на файле, занятое — «имя (1).ext».
  @visibleForTesting
  static Future<List<PastedFile>> parsePasted(List<Map<Object?, Object?>> pasted) async => [
    for (final item in pasted) await _pastedFile(item),
  ];

  /// Вставленный объект с настоящим именем: имя из буфера наводится на файле
  /// (занятое — «имя (1).ext»); без него файл остаётся `paste_…`.
  static Future<PastedFile> _pastedFile(Map<Object?, Object?> item) async {
    final name = safeName(item['name'] as String? ?? '');
    var path = item['path'] as String;
    if (name.isNotEmpty && name != p.basename(path)) {
      final dir = p.dirname(path);
      var target = p.join(dir, name);
      for (var i = 1; await File(target).exists(); i++) {
        target = p.join(dir, '${p.basenameWithoutExtension(name)} ($i)${p.extension(name)}');
      }
      path = (await File(path).rename(target)).path;
    }
    return PastedFile(path, video: item['video'] as bool? ?? false, file: item['file'] as bool? ?? false, name: name);
  }

  /// Десктоп (канала `files` нет): что вставлять из буфера — файлы (скопированные
  /// в Finder / Проводнике) или картинка (снимок экрана, «Скопировать
  /// изображение»), но картинку — только без текста: из браузера / редактора
  /// вместе с текстом копируется и её снимок, а вставить ждут текст. `null` —
  /// вставлять нечего (вставка текста — полем).
  static Future<({List<String> files, Uint8List? image})?> _desktopClipboard() async {
    try {
      final files = await Pasteboard.files();
      if (files.isNotEmpty) return (files: files, image: null);
      if (await Clipboard.hasStrings()) return null;
      final image = await Pasteboard.image;
      return image == null || image.isEmpty ? null : (files: const <String>[], image: image);
    } catch (error, stackTrace) {
      _logger.handle(error, stackTrace, 'media files: desktop clipboard');
      return null;
    }
  }

  static Future<List<PastedFile>> _pasteDesktop() async {
    final clipboard = await _desktopClipboard();
    if (clipboard == null) return const [];
    if (clipboard.files.isNotEmpty) {
      _logger.info('media files: pasted ${clipboard.files.length} files');
      return [for (final path in clipboard.files) PastedFile(path)];
    }
    final image = await clipboardImage(clipboard.image!);
    final path = await saveInserted(image.bytes, image.mimeType);
    return path == null ? const [] : [PastedFile(path)];
  }

  /// Картинка из буфера обмена как PNG. pasteboard на Windows отдаёт BMP
  /// (CF_DIB → файл .bmp), на macOS — PNG; BMP перекодируем в PNG в изоляте,
  /// чтобы вставленное было обычным фото, а не «image.png» с BMP внутри. Не BMP —
  /// [bytes] как есть; BMP, который не раскрылся, — тоже как есть, но с честным
  /// `image/bmp`.
  static Future<({Uint8List bytes, String mimeType})> clipboardImage(Uint8List bytes) async {
    const png = 'image/png';
    if (bytes.length < 2 || bytes[0] != 0x42 || bytes[1] != 0x4D) return (bytes: bytes, mimeType: png);
    try {
      return (bytes: await compute(_bmpToPng, bytes), mimeType: png);
    } catch (error, stackTrace) {
      _logger.handle(error, stackTrace, 'media files: clipboard bmp');
      return (bytes: bytes, mimeType: 'image/bmp');
    }
  }

  /// Картинка / видео с клавиатуры (Android: вставка из буфера Gboard,
  /// GIF-клавиатура) — файлом во временном каталоге; `null` — данных нет.
  static Future<String?> saveInserted(Uint8List? data, String mimeType) async {
    if (data == null || data.isEmpty) return null;
    final ext = switch (mimeType) {
      'image/png' => 'png',
      'image/gif' => 'gif',
      'image/webp' => 'webp',
      'image/bmp' => 'bmp',
      'image/heic' || 'image/heif' => 'heic',
      'video/mp4' => 'mp4',
      'video/3gpp' => '3gp',
      'video/webm' => 'webm',
      _ => mimeType.startsWith('video/') ? 'mp4' : 'jpg',
    };
    final file = File(p.join(await _pasteDir(), 'paste_${DateTime.now().microsecondsSinceEpoch}.$ext'));
    await file.writeAsBytes(data, flush: true);
    return file.path;
  }

  /// Путь каталога вставки; сам каталог создаёт натив при первой вставке
  /// (перехват не делает файлового I/O в момент включения).
  static Future<String> _pastePath() async => p.join((await getTemporaryDirectory()).path, 'media_paste');

  static Future<String> _pasteDir() async {
    final dir = Directory(await _pastePath());
    await _cleanExports(dir);
    await dir.create(recursive: true);
    return dir.path;
  }

  /// Системное «Поделиться»; [context] — откуда раскрыть popover на iPad.
  static Future<void> share(List<MediaFile> files, {BuildContext? context}) async {
    final origin = shareOrigin(context);
    final named = [for (final f in files) XFile(await _named(f))];
    await SharePlus.instance.share(ShareParams(files: named, sharePositionOrigin: origin));
  }

  static Future<MediaSaveResult> _save(String method, Map<String, Object> args, {bool retried = false}) async {
    try {
      final saved = await _channel.invokeMethod<bool>(method, args);
      return saved == false ? MediaSaveResult.canceled : MediaSaveResult.saved;
    } on PlatformException catch (error) {
      switch (error.code) {
        case 'denied':
          return MediaSaveResult.denied;
        // До Android 10 — запись в общую папку по разрешению: просим и повторяем.
        case 'permission' when !retried:
          if (!await Permission.storage.request().isGranted) return MediaSaveResult.denied;
          return _save(method, args, retried: true);
        case 'permission':
          return MediaSaveResult.denied;
        default:
          return MediaSaveResult.failed;
      }
    }
  }

  /// Путь с настоящим именем: имя совпадает — сам файл, иначе — копия во
  /// временном каталоге.
  static Future<String> _named(MediaFile file) async {
    final name = safeName(file.name);
    if (name.isEmpty || name == p.basename(file.path)) return file.path;
    final root = Directory(p.join((await getTemporaryDirectory()).path, 'media_export'));
    await _cleanExports(root);
    final dir = Directory(p.join(root.path, DateTime.now().microsecondsSinceEpoch.toString()));
    await dir.create(recursive: true);
    return (await File(file.path).copy(p.join(dir.path, name))).path;
  }

  /// Имя файла без каталогов и запрещённых символов, безопасное на любой
  /// файловой системе — правила Windows действуют всегда, чтобы имя не
  /// менялось между платформами: точки и пробелы в конце файловая система
  /// Windows молча отбрасывает (имя из одних точек вообще недопустимо), а
  /// имена устройств (`CON`, `NUL`, `COM1`, `LPT1`…, в любом расширении)
  /// открывают устройство вместо файла. Такие имена получаем приставку `_`.
  static String safeName(String name) {
    final base = p.basename(name.trim()).replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_');
    final safe = base.replaceAll(RegExp(r'[. ]+$'), '');
    // Имя до первой точки: «NUL.txt» для Windows — то же устройство, что NUL.
    final stem = safe.split('.').first.replaceAll(RegExp(r'[. ]+$'), '');
    if (_windowsDeviceName.hasMatch(stem)) return '_$safe';
    return safe;
  }

  static final RegExp _windowsDeviceName = RegExp(r'^(CON|PRN|AUX|NUL|COM[1-9¹²³]|LPT[1-9¹²³]|CONIN\$|CONOUT\$)$', caseSensitive: false);

  static Future<void> _cleanExports(Directory root) async {
    if (!await root.exists()) return;
    final now = DateTime.now();
    await for (final entry in root.list()) {
      try {
        if (now.difference((await entry.stat()).modified) > _exportTtl) await entry.delete(recursive: true);
      } on FileSystemException {
        // Занят / уже удалён — в следующий раз.
      }
    }
  }
}

/// Есть ли в буфере обмена вложения (фото, видео или файл) — для «Вставить»
/// в меню поля ввода (меню строится синхронно, поэтому знаем заранее).
/// Обновляется, когда поле получает фокус ([refresh]), при возврате в
/// приложение и по сигналу Android о смене буфера.
class ClipboardMedia extends ValueNotifier<bool> {
  ClipboardMedia._() : super(false) {
    MediaFiles._channel.setMethodCallHandler((call) async {
      if (call.method == 'clipboardChanged') await refresh();
      if (call.method == 'keyboardPaste') await MediaFiles.keyboardPaste(call.arguments);
      if (call.method == 'pasteboardTypes') {
        // Состав буфера при вставке в поле чата — перехват и текстовый путь
        // (строка целиком с натива): разбор «вставка из …» по
        // экспортируемому журналу (план 36).
        MediaFiles._logger.info(call.arguments);
      }
    });
    _lifecycle = AppLifecycleListener(onResume: refresh);
  }

  static final ClipboardMedia instance = ClipboardMedia._();

  // ignore: unused_field
  late final AppLifecycleListener _lifecycle;

  Future<void> refresh() async {
    value = await MediaFiles.clipboardHasAttachments();
    MediaFiles._logger.debug('media files: clipboard has attachments=$value');
  }
}
