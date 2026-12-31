import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart' show ImageProvider, MemoryImage;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:thumbhash/thumbhash.dart' as th;

import '../di.dart';
import '../image_compress.dart';
import '../logger.dart';

/// Фото, подготовленное к отправке в чат: сжатый JPEG, миниатюра и thumbhash.
///
/// Сжимаем на клиенте, потому что сервер видит только шифротекст (файл
/// шифруется своим ключом до загрузки, см. `CDNManager`) — ни пережать, ни
/// сделать превью он не может.
class PreparedPhoto {
  /// Сжатый JPEG: длинная сторона ≤ [ChatPhotoCompression.standard] / `hd`,
  /// без EXIF (там GPS), уже повёрнут по EXIF-ориентации.
  final String path;
  final int width;
  final int height;

  /// Размер [path] в байтах.
  final int size;

  /// Миниатюра (длинная сторона ≤ 320, JPEG) — отдельный маленький файл на CDN.
  final String thumbPath;

  /// ThumbHash (~25 байт, base64): размытое превью прямо в сообщении — видно
  /// мгновенно, до загрузки миниатюры.
  final String thumbhash;

  const PreparedPhoto({
    required this.path,
    required this.width,
    required this.height,
    required this.size,
    required this.thumbPath,
    required this.thumbhash,
  });
}

/// Параметры сжатия фото — как в Telegram: обычное 1280, «HD» 2560 по
/// длинной стороне, JPEG ~82.
abstract final class ChatPhotoCompression {
  static const standard = 1280;
  static const hd = 2560;
  static const quality = 82;
  static const thumbSide = 320;
  static const thumbQuality = 70;
}

/// Анимированные и прочие форматы, которые не пережимаем в JPEG (GIF потеряет
/// анимацию) — уходят как есть.
const _keepAsIs = {'.gif'};

/// Сжимает фото [source] для отправки. `null` — формат не пережимается или
/// сжать не удалось (тогда отправляем оригинал).
Future<PreparedPhoto?> prepareChatPhoto(String source, {bool hd = false}) async {
  if (_keepAsIs.contains(p.extension(source).toLowerCase())) return null;
  try {
    final dir = await _outputDir();
    final id = '${DateTime.now().microsecondsSinceEpoch}_${source.hashCode.abs()}';
    final longSide = hd ? ChatPhotoCompression.hd : ChatPhotoCompression.standard;

    // Время видно и в release: на Windows сжатие — pure Dart в изоляте, по
    // логу с ноутбука видно, сколько оно там занимает.
    final watch = Stopwatch()..start();
    final original = await _dimensions(await File(source).readAsBytes());
    final photoPath = p.join(dir.path, '$id.jpg');
    final photo = await compressJpegFile(
      source,
      photoPath,
      // Сжатие уменьшает, пока одна из сторон не упрётся в свой минимум
      // (никогда не увеличивает). Минимум одинаковый по обеим сторонам =
      // короткая сторона результата, тогда длинная выходит ровно [longSide] —
      // и не важно, повёрнуто ли фото по EXIF.
      minWidth: _shortSideFor(original, longSide),
      minHeight: _shortSideFor(original, longSide),
      quality: ChatPhotoCompression.quality,
    );
    if (photo == null) return null;
    final bytes = await File(photo).readAsBytes();
    final size = await _dimensions(bytes);
    if (size == null) return null;

    final thumbPath = p.join(dir.path, '${id}_thumb.jpg');
    final thumb = await compressJpegFile(
      photo,
      thumbPath,
      minWidth: _shortSideFor(size, ChatPhotoCompression.thumbSide),
      minHeight: _shortSideFor(size, ChatPhotoCompression.thumbSide),
      quality: ChatPhotoCompression.thumbQuality,
      // Уже повёрнуто и без EXIF — второй поворот не нужен.
      autoCorrectionAngle: false,
    );

    final thumbhash = await _thumbhash(bytes);
    getIt.get<Logger>().info(
      'photo: ${original?.width ?? '?'}×${original?.height ?? '?'} → ${size.width}×${size.height}, ${bytes.length} B, ${watch.elapsedMilliseconds} ms',
    );
    return PreparedPhoto(
      path: photo,
      width: size.width,
      height: size.height,
      size: bytes.length,
      thumbPath: thumb ?? '',
      thumbhash: thumbhash,
    );
  } catch (e, s) {
    getIt.get<Logger>().handle(e, s, 'prepareChatPhoto: $source');
    return null;
  }
}

/// Короткая сторона результата, при которой длинная — не больше [longSide].
/// Размер не прочитался — ограничиваем короткую сторону, не уменьшая лишнего.
int _shortSideFor(({int width, int height})? size, int longSide) {
  if (size == null) return longSide;
  final long = math.max(size.width, size.height);
  final short = math.min(size.width, size.height);
  if (long <= longSide) return short;
  return math.max(1, (short * longSide / long).round());
}

/// Размеры картинки по заголовку, без полного декодирования.
Future<({int width, int height})?> _dimensions(Uint8List bytes) async {
  try {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final size = (width: descriptor.width, height: descriptor.height);
    descriptor.dispose();
    buffer.dispose();
    return size;
  } catch (_) {
    return null;
  }
}

/// ThumbHash картинки (base64) — и для кадра-превью видео.
Future<String> chatThumbhash(Uint8List image) => _thumbhash(image);

/// ThumbHash аватара (своего, группы) — размытое превью у тех, кто ещё не
/// скачал картинку. Не вышло (не картинка) — пусто: превью необязательно,
/// аватар ставится и без него.
Future<String> avatarThumbhash(Uint8List image) async {
  try {
    return await _thumbhash(image);
  } catch (error, stackTrace) {
    getIt.get<Logger>().handle(error, stackTrace);
    return '';
  }
}

/// Сжатые фото и видео ждут загрузки здесь (см. [_outputDir]).
Future<Directory> chatMediaOutputDir() => _outputDir();

/// ThumbHash по картинке, уменьшенной до 100×100 (ограничение формата).
Future<String> _thumbhash(Uint8List jpeg) async {
  final size = await _dimensions(jpeg);
  if (size == null) return '';
  final scale = 100 / math.max(size.width, size.height);
  final codec = await ui.instantiateImageCodec(
    jpeg,
    targetWidth: math.max(1, (size.width * scale).round()),
    targetHeight: math.max(1, (size.height * scale).round()),
  );
  final frame = await codec.getNextFrame();
  final image = frame.image;
  try {
    final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (rgba == null) return '';
    return base64Encode(th.rgbaToThumbHash(image.width, image.height, rgba.buffer.asUint8List()));
  } finally {
    image.dispose();
    codec.dispose();
  }
}

/// Картинка-превью из ThumbHash (BMP в памяти) — для `Image.memory`.
Uint8List? thumbhashToBmp(String thumbhash) {
  if (thumbhash.isEmpty) return null;
  try {
    return th.rgbaToBmp(th.thumbHashToRGBA(base64Decode(thumbhash)));
  } catch (_) {
    return null;
  }
}

// Декодированные превью ThumbHash (`ui.Image`) — живут дольше `ImageCache`:
// его Flutter чистит при нехватке памяти (уход в фон), а превью обязано быть
// в первом же кадре — `Image` с MemoryImage до декода ничего не рисует, и слот
// аватара пустел (план 07-avatar-persistent-storage).
final _thumbhashDecoded = <String, ui.Image>{};
final _thumbhashDecoding = <String, Future<ui.Image?>>{};
const _thumbhashDecodedLimit = 500;
final _thumbhashReady = StreamController<String>.broadcast(sync: true);

/// Декодированные с момента подписки превью: ThumbHash, который стал готов.
Stream<String> get thumbhashReady => _thumbhashReady.stream;

/// Декодированное превью [thumbhash] — рисуется синхронно (`RawImage`).
/// `null` — ещё не готово: декод запущен, о готовности — [thumbhashReady].
ui.Image? thumbhashDecoded(String thumbhash) {
  if (thumbhash.isEmpty) return null;
  final ready = _thumbhashDecoded.remove(thumbhash);
  if (ready != null) return _thumbhashDecoded[thumbhash] = ready;
  _thumbhashDecoding.putIfAbsent(thumbhash, () => _decodeThumbhash(thumbhash));
  return null;
}

Future<ui.Image?> _decodeThumbhash(String thumbhash) async {
  final bmp = thumbhashToBmp(thumbhash);
  if (bmp == null) return null;
  try {
    final codec = await ui.instantiateImageCodec(bmp);
    try {
      final frame = await codec.getNextFrame();
      // Вытесненное не освобождаем: его может держать смонтированный RawImage.
      if (_thumbhashDecoded.length >= _thumbhashDecodedLimit) _thumbhashDecoded.remove(_thumbhashDecoded.keys.first);
      _thumbhashDecoded[thumbhash] = frame.image;
      _thumbhashReady.add(thumbhash);
      return frame.image;
    } finally {
      codec.dispose();
    }
  } catch (error, stackTrace) {
    getIt.get<Logger>().handle(error, stackTrace);
    return null;
  }
}

// Превью по строке ThumbHash (LRU): одна и та же [MemoryImage] на каждый
// build, иначе новые байты — новая картинка, повторный декод и мигание.
final _thumbhashImages = <String, MemoryImage?>{};
const _thumbhashImagesLimit = 500;

/// Размытое превью из ThumbHash для `Image(image: …)` (фото, видео,
/// аватарки до загрузки); `null` — пусто или не ThumbHash.
ImageProvider? thumbhashImage(String thumbhash) {
  if (thumbhash.isEmpty) return null;
  if (_thumbhashImages.containsKey(thumbhash)) {
    final cached = _thumbhashImages.remove(thumbhash);
    return _thumbhashImages[thumbhash] = cached;
  }
  if (_thumbhashImages.length >= _thumbhashImagesLimit) _thumbhashImages.remove(_thumbhashImages.keys.first);
  final bmp = thumbhashToBmp(thumbhash);
  return _thumbhashImages[thumbhash] = bmp == null ? null : MemoryImage(bmp);
}

/// Сжатые файлы ждут загрузки здесь (temp: система может почистить, но к
/// этому моменту файл уже на CDN и в кэше скачанных).
Future<Directory> _outputDir() async {
  final dir = Directory(p.join((await getTemporaryDirectory()).path, 'chat_media'));
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir;
}
