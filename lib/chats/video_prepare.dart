import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../di.dart';
import '../image_compress.dart';
import '../logger.dart';
import '../platform.dart';
import 'media_prepare.dart';

/// Видео, подготовленное к отправке в чат: сжатый MP4 (или исходник, если он
/// и так небольшой), размеры, длительность, кадр-превью и ThumbHash.
///
/// Сжимаем на клиенте по той же причине, что и фото (см. [prepareChatPhoto]):
/// сервер видит только шифротекст. Кодирует нативная часть — iOS
/// `VideoCompressor.swift` (AVAssetReader/Writer), Android `VideoCompressor.kt`
/// (Media3 Transformer), аппаратным кодеком.
class PreparedVideo {
  final String path;
  final int width;
  final int height;

  /// Секунды (округлённо вверх).
  final int duration;
  final int size;
  final String thumbPath;
  final String thumbhash;

  /// Видео ушло без сжатия — пользователь узнаёт об этом явно
  /// (`prepareAttachmentDrafts`); `null` — как обычно. С правками из
  /// редактора такое видео не уходит совсем ([ChatVideoUnpreparable]).
  final ChatVideoNotice? notice;

  /// Кодек исходника (`hevc`, `h264`, …) — для сообщения о декодере.
  final String codec;

  const PreparedVideo({
    required this.path,
    required this.width,
    required this.height,
    required this.duration,
    required this.size,
    required this.thumbPath,
    required this.thumbhash,
    this.notice,
    this.codec = '',
  });
}

/// Почему видео ушло без сжатия.
enum ChatVideoNotice {
  /// На устройстве нет декодера для кодека видео ([PreparedVideo.codec]):
  /// HEVC на Windows без «Расширений видео HEVC». Превью нет, сжать нельзя —
  /// файл уходит как есть.
  decoder,

  /// Сжатие не удалось (кодировщик, нечитаемый файл).
  compress,
}

/// Видео с правками из редактора (обрезка, «без звука», кадрирование) не
/// удалось подготовить: отправить исходник — молча выбросить правки. Бросает
/// `_prepareMedia` (chat_common.dart) вместо отправки; [paths] — исходники,
/// которые не обработались.
class ChatVideoUnpreparable implements Exception {
  final List<String> paths;

  const ChatVideoUnpreparable(this.paths);
}

/// Качество отправляемого видео (переключатель «HD» в превью перед
/// отправкой). Кодек — HEVC: по качеству как H.264 с битрейтом в ~1,5 раза
/// выше, т. е. файл на ~35% меньше. HEVC кодируют и играют аппаратно все
/// поддерживаемые устройства (iPhone с A10, Android последних лет). Нет
/// аппаратного HEVC-кодировщика или он упал — откат на H.264 [h264Bitrate].
/// Звук — AAC 128 кбит/с, частота кадров — не выше [ChatVideoCompression.maxFps].
enum ChatVideoQuality {
  /// 720p, ~13 МБ/мин — как «стандартное» качество Telegram.
  standard(shortSide: 720, bitrate: 1600000, h264Bitrate: 2500000, keepBitrate: 2200000),

  /// 1080p, ~24 МБ/мин.
  hd(shortSide: 1080, bitrate: 3000000, h264Bitrate: 4500000, keepBitrate: 4000000),

  /// Видео-сообщение (план 32): квадрат 480×480, ~8 МБ/мин. Запись камеры
  /// всегда пережимается в центральный квадрат ([prepareVideoMessage]), так
  /// что порог «отправить как есть» не используется.
  videoMessage(shortSide: 480, bitrate: 1100000, h264Bitrate: 1600000, keepBitrate: 0);

  /// Короткая сторона кадра (больше — уменьшаем).
  final int shortSide;
  final int bitrate;
  final int h264Bitrate;

  /// Не больше [shortSide], битрейт не выше этого и ≤ 30 к/с — отправляем как есть.
  final int keepBitrate;

  const ChatVideoQuality({required this.shortSide, required this.bitrate, required this.h264Bitrate, required this.keepBitrate});
}

abstract final class ChatVideoCompression {
  /// Выше — прореживаем кадры (как Telegram и WhatsApp): 60 к/с на том же
  /// битрейте выглядят заметно хуже.
  static const maxFps = 30;
  static const thumbSide = 320;
}

/// Правки видео из редактора перед отправкой: обрезка, без звука, обложка,
/// кадрирование, поворот и отражение.
class ChatVideoEdit {
  /// Обрезка, мс от начала исходника; [endMs] 0 — до конца.
  final int startMs;
  final int endMs;
  final bool mute;

  /// Кадр-обложка (мс от начала исходника); `null` — первый кадр отрезка.
  final int? coverMs;

  /// Кадрирование — доли 0..1 кадра исходника в том виде, как он
  /// показывается (с учётом поворота из метаданных), до [rotation];
  /// `null` — весь кадр.
  final Rect? crop;

  /// Поворот по часовой стрелке после кадрирования: 0 / 90 / 180 / 270.
  final int rotation;

  /// Зеркально по горизонтали — готового кадра (после кадрирования и
  /// поворота). Видео-сообщение с фронтальной камеры на Android: запись
  /// выходит не зеркальной, а превью и снимок — зеркальные.
  final bool mirror;

  const ChatVideoEdit({
    this.startMs = 0,
    this.endMs = 0,
    this.mute = false,
    this.coverMs,
    this.crop,
    this.rotation = 0,
    this.mirror = false,
  });

  bool get trimmed => startMs > 0 || endMs > 0;

  /// Меняется кадр: кадрирование, поворот или отражение.
  bool get changesFrame => crop != null || rotation != 0 || mirror;

  /// Есть, что перекодировать (обложка — только кадр-превью, видео не трогает).
  bool get changesVideo => trimmed || mute || changesFrame;

  int get thumbAtMs => coverMs ?? startMs;

  /// Размеры кадра после кадрирования и поворота для исходника [width]×[height].
  ({double width, double height}) frameSize(num width, num height) {
    final crop = this.crop ?? const Rect.fromLTWH(0, 0, 1, 1);
    final w = width * crop.width;
    final h = height * crop.height;
    return rotation % 180 == 0 ? (width: w, height: h) : (width: h, height: w);
  }
}

/// Отмена сжатия (кнопка «Отмена» в окне прогресса).
class ChatVideoCancelled implements Exception {
  const ChatVideoCancelled();
}

/// Одно сжатие: [cancel] прерывает его, [prepareChatVideo] бросает
/// [ChatVideoCancelled].
class ChatVideoJob {
  final String id = '${DateTime.now().microsecondsSinceEpoch}';
  bool _cancelled = false;

  bool get cancelled => _cancelled;

  Future<void> cancel() async {
    _cancelled = true;
    await _channel.invokeMethod<void>('cancel', {'id': id});
  }
}

const _channel = MethodChannel('net.iperon.messenger/video');

/// Прогресс сжатий по id задачи — нативная часть вызывает `progress`.
final _progress = <String, void Function(double)>{};
bool _handlerSet = false;

void _ensureHandler() {
  if (_handlerSet) return;
  _handlerSet = true;
  _channel.setMethodCallHandler((call) async {
    if (call.method != 'progress') return;
    final args = Map<String, Object?>.from(call.arguments as Map);
    final id = args['id'] as String?;
    final value = (args['progress'] as num?)?.toDouble();
    if (id != null && value != null) _progress[id]?.call(value.clamp(0.0, 1.0));
  });
}

/// [thumbError] — почему кадр-превью не записан: `decoder` (на устройстве нет
/// декодера для кодека), `read`, `write`; `null` — записан.
typedef _VideoInfo = ({int width, int height, int durationMs, int bitrate, double fps, String thumb, String codec, String? thumbError});

Future<_VideoInfo?> _info(String path, {String? thumb, int thumbAtMs = 0, int thumbSide = ChatVideoCompression.thumbSide}) async {
  final raw = await _channel.invokeMapMethod<String, Object?>('info', {
    'path': path,
    'thumb': ?thumb,
    'thumbSide': thumbSide,
    'thumbAtMs': thumbAtMs,
  });
  if (raw == null) return null;
  return (
    width: (raw['width'] as num?)?.toInt() ?? 0,
    height: (raw['height'] as num?)?.toInt() ?? 0,
    durationMs: (raw['durationMs'] as num?)?.toInt() ?? 0,
    bitrate: (raw['bitrate'] as num?)?.toInt() ?? 0,
    // 0 — неизвестно.
    fps: (raw['fps'] as num?)?.toDouble() ?? 0,
    thumb: raw['thumb'] as String? ?? '',
    codec: raw['codec'] as String? ?? '',
    thumbError: raw['thumbError'] as String?,
  );
}

Future<Directory> _editorDir() async {
  final dir = Directory(p.join((await getTemporaryDirectory()).path, 'video_edit'));
  await dir.create(recursive: true);
  return dir;
}

int _editorSeq = 0;

/// Превью видео до отправки (миниатюра в листе подписи и редактор): кадр в
/// момент [atMs], длительность и размеры. `null` — не прочиталось.
Future<({String thumb, int durationMs, int width, int height})?> chatVideoPreview(String path, {int atMs = 0}) async {
  try {
    final thumb = p.join((await _editorDir()).path, 'preview_${DateTime.now().microsecondsSinceEpoch}_${_editorSeq++}.jpg');
    final info = await _info(path, thumb: thumb, thumbAtMs: atMs);
    if (info == null) return null;
    return (thumb: info.thumb, durationMs: info.durationMs, width: info.width, height: info.height);
  } catch (e, s) {
    getIt.get<Logger>().handle(e, s, 'chatVideoPreview: $path');
    return null;
  }
}

/// Кадры для ленты редактора: [count] штук равномерно по длине, не больше
/// [side] пикселей по стороне; не получившийся кадр — пустая строка.
Future<List<String>> chatVideoFrames(String path, {int count = 10, int side = 160}) async {
  try {
    final prefix = p.join((await _editorDir()).path, 'frame_${DateTime.now().microsecondsSinceEpoch}_${_editorSeq++}');
    final frames = await _channel.invokeListMethod<String>('frames', {'path': path, 'count': count, 'side': side, 'prefix': prefix});
    return frames ?? const [];
  } catch (e, s) {
    getIt.get<Logger>().handle(e, s, 'chatVideoFrames: $path');
    return const [];
  }
}

/// Кадрирует, поворачивает и отражает кадр-превью [path] (кадр исходника,
/// как он показывается) по [edit] и перезаписывает его JPEG не больше
/// [ChatVideoCompression.thumbSide] по стороне. `false` — не вышло.
Future<bool> _reframeThumb(String path, ChatVideoEdit edit) async {
  ui.Codec? codec;
  ui.Image? image;
  ui.Image? out;
  try {
    codec = await ui.instantiateImageCodec(await File(path).readAsBytes());
    image = (await codec.getNextFrame()).image;
    final crop = edit.crop ?? const Rect.fromLTWH(0, 0, 1, 1);
    final src = Rect.fromLTWH(crop.left * image.width, crop.top * image.height, crop.width * image.width, crop.height * image.height);
    final scale = math.min(1.0, ChatVideoCompression.thumbSide / math.max(src.width, src.height));
    final width = math.max(1, (src.width * scale).round());
    final height = math.max(1, (src.height * scale).round());
    final quarter = edit.rotation % 180 != 0;
    final outWidth = quarter ? height : width;
    final outHeight = quarter ? width : height;

    final recorder = ui.PictureRecorder();
    // Поворот вокруг центра; в координатах Flutter (y вниз) положительный
    // угол — по часовой. Отражение применяется к повёрнутому кадру, как в
    // нативной части.
    ui.Canvas(recorder)
      ..translate(outWidth / 2, outHeight / 2)
      ..scale(edit.mirror ? -1.0 : 1.0, 1.0)
      ..rotate(edit.rotation * math.pi / 180)
      ..drawImageRect(
        image,
        src,
        Rect.fromCenter(center: Offset.zero, width: width.toDouble(), height: height.toDouble()),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
    out = await recorder.endRecording().toImage(outWidth, outHeight);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    if (png == null) return false;
    final jpeg = await compressJpeg(
      png.buffer.asUint8List(),
      minWidth: outWidth,
      minHeight: outHeight,
      quality: 75,
      autoCorrectionAngle: false,
    );
    await File(path).writeAsBytes(jpeg, flush: true);
    return true;
  } catch (e, s) {
    getIt.get<Logger>().handle(e, s, '_reframeThumb: $path');
    return false;
  } finally {
    out?.dispose();
    image?.dispose();
    codec?.dispose();
  }
}

/// Кадрирование для нативной части: [left, top, width, height] долями.
List<double> _cropOf(ChatVideoEdit edit) {
  final crop = edit.crop ?? const Rect.fromLTWH(0, 0, 1, 1);
  return [crop.left, crop.top, crop.width, crop.height];
}

int _capBitrate(int target, int source) => source > 0 && source < target ? source : target;

/// Нужно ли сжимать: кадр больше [ChatVideoQuality.shortSide], битрейт выше
/// [ChatVideoQuality.keepBitrate] или больше 30 к/с.
bool _needsCompression(_VideoInfo info, ChatVideoQuality quality) {
  final short = info.width < info.height ? info.width : info.height;
  return short > quality.shortSide ||
      info.bitrate > quality.keepBitrate ||
      info.bitrate == 0 ||
      info.fps > ChatVideoCompression.maxFps + 0.5;
}

/// Готовит видео [source] к отправке в качестве [quality] с правками [edit]
/// из редактора; [onProgress] — доля 0..1 сжатия.
/// `null` — не удалось прочитать видео (тогда отправляем исходник как есть);
/// [ChatVideoCancelled] — пользователь отменил. Видео, которое ушло без
/// сжатия (нет декодера для кодека, сбой сжатия), возвращается исходником со
/// своими размерами и [PreparedVideo.notice] — не молча: без сжатия
/// пользователь должен узнать об этом, а с правками такое видео не
/// отправляется ([ChatVideoUnpreparable]).
///
/// [join] — ещё клипы той же записи после [source] (запись видео-сообщения со
/// сменой камеры): нативная часть склеивает их перед правками; размер и
/// обложка — по первому.
Future<PreparedVideo?> prepareChatVideo(
  String source, {
  ChatVideoQuality quality = ChatVideoQuality.standard,
  ChatVideoEdit? edit,
  ChatVideoJob? job,
  void Function(double)? onProgress,
  List<String> join = const [],
}) async {
  _ensureHandler();
  job ??= ChatVideoJob();
  try {
    final dir = await chatMediaOutputDir();
    final thumbPath = p.join(dir.path, '${job.id}_thumb.jpg');
    // Кадрирование / поворот: обложку берём из исходника (крупнее — после
    // кадрирования останется часть) и кадрируем здесь же, а не из результата
    // сжатия — не зависим от того, каким вышел первый кадр.
    final reframed = edit != null && edit.changesFrame;
    final crop = edit?.crop ?? const Rect.fromLTWH(0, 0, 1, 1);
    final original = await _info(
      source,
      thumb: thumbPath,
      thumbAtMs: edit?.thumbAtMs ?? 0,
      thumbSide: reframed
          ? (ChatVideoCompression.thumbSide / math.min(crop.width, crop.height)).ceil().clamp(ChatVideoCompression.thumbSide, 1280)
          : ChatVideoCompression.thumbSide,
    );
    if (original == null) return null;

    // Обрезка и «без звука» — только перекодированием, даже небольшого видео.
    // Склейка клипов — тоже: результат не исходник.
    final edited = (edit?.changesVideo ?? false) || join.isNotEmpty;
    var thumb = original.thumb;
    if (reframed && thumb.isNotEmpty && !await _reframeThumb(thumb, edit)) thumb = '';
    var path = source;
    var info = original;
    // Почему видео уходит без сжатия: декодера для кодека нет (превью не
    // вышло — и сжать нечем) или сжатие сорвалось.
    ChatVideoNotice? notice = original.thumbError == 'decoder' ? ChatVideoNotice.decoder : null;
    if (edited || _needsCompression(original, quality)) {
      final out = p.join(dir.path, '${job.id}.mp4');
      // Короткая сторона — уже кадрированного кадра.
      final frame =
          edit?.frameSize(original.width, original.height) ?? (width: original.width.toDouble(), height: original.height.toDouble());
      final short = (frame.width < frame.height ? frame.width : frame.height).round();
      if (onProgress != null) _progress[job.id] = onProgress;
      Future<void> compress({required bool hevc}) => _channel.invokeMethod<String>('compress', {
        'id': job!.id,
        'path': source,
        // Клипы после первого — той же записи, другого размера не бывает.
        if (join.isNotEmpty) 'join': join,
        'out': out,
        // Меньше нужного не растягиваем — только снижаем битрейт.
        'shortSide': short > quality.shortSide ? quality.shortSide : 0,
        // Небольшое видео пережимаем из-за правок или частоты кадров —
        // битрейт не выше исходного, файл не должен вырасти.
        'bitrate': _capBitrate(hevc ? quality.bitrate : quality.h264Bitrate, original.bitrate),
        'codec': hevc ? 'hevc' : 'h264',
        'maxFps': ChatVideoCompression.maxFps,
        if (edit != null && edited) ...{'startMs': edit.startMs, 'endMs': edit.endMs, 'mute': edit.mute},
        if (edit != null && edit.changesFrame) ...{'crop': _cropOf(edit), 'rotation': edit.rotation, 'mirror': edit.mirror},
      });
      var compressed = false;
      try {
        // Где HEVC не кодируют (Windows), сразу H.264 — отката дальше нет.
        if (!AppPlatform.hasHevcVideoEncoder) {
          await compress(hevc: false);
        } else {
          try {
            await compress(hevc: true);
          } on PlatformException catch (e) {
            if (e.code == 'cancelled' || job.cancelled) rethrow;
            getIt.get<Logger>().warning('prepareChatVideo: HEVC недоступен (${e.code}: ${e.message}), сжимаем в H.264');
            onProgress?.call(0);
            await compress(hevc: false);
          }
        }
        compressed = true;
      } on PlatformException catch (e) {
        if (e.code == 'cancelled' || job.cancelled) throw const ChatVideoCancelled();
        // Сбой сжатия — не «не читается»: исходник уходит со своими размерами
        // и превью, а пользователь узнаёт, что без сжатия (нет декодера —
        // причина точнее, не затираем).
        getIt.get<Logger>().handle(e, StackTrace.current, 'prepareChatVideo: сжатие не удалось ($source)');
        notice ??= ChatVideoNotice.compress;
      } on MissingPluginException catch (e) {
        // Нативной части сжатия на этой платформе нет.
        if (job.cancelled) throw const ChatVideoCancelled();
        getIt.get<Logger>().handle(e, StackTrace.current, 'prepareChatVideo: сжатие недоступно ($source)');
        notice ??= ChatVideoNotice.compress;
      } finally {
        _progress.remove(job.id);
      }
      if (job.cancelled) throw const ChatVideoCancelled();
      // Сжатое вышло больше исходника — отправляем исходник (если правок нет).
      if (compressed && (edited || await File(out).length() < await File(source).length())) {
        path = out;
        info = await _info(out) ?? original;
      } else {
        File(out).delete().ignore();
      }
    }
    onProgress?.call(1);

    final thumbExists = thumb.isNotEmpty && await File(thumb).exists();
    return PreparedVideo(
      path: path,
      width: info.width,
      height: info.height,
      duration: (info.durationMs / 1000).ceil(),
      size: await File(path).length(),
      thumbPath: thumbExists ? thumb : '',
      thumbhash: thumbExists ? await chatThumbhash(await File(thumb).readAsBytes()) : '',
      notice: notice,
      codec: original.codec,
    );
  } on ChatVideoCancelled {
    rethrow;
  } catch (e, s) {
    getIt.get<Logger>().handle(e, s, 'prepareChatVideo: $source');
    return null;
  }
}

/// Центральный квадрат кадра [width]×[height] (как он показывается) долями
/// показываемого кадра — кадрирование видео-сообщения для нативной части.
/// Квадратный кадр не кадрируется; непрочитанные размеры (0) — весь кадр.
Rect videoMessageCrop(num width, num height) {
  if (width <= 0 || height <= 0) return const Rect.fromLTWH(0, 0, 1, 1);
  final ratio = math.min(width, height) / math.max(width, height);
  return width < height ? Rect.fromLTWH(0, (1 - ratio) / 2, 1, ratio) : Rect.fromLTWH((1 - ratio) / 2, 0, ratio, 1);
}

/// Готовит видео-сообщение (план 32) из записи камеры — клипов [clips] по
/// порядку (несколько — запись со сменой камеры или звука: плагин камеры не
/// переключается на лету, запись режется, а нативная часть клипы склеивает):
/// центральный квадрат 480×480 (`ChatVideoQuality.videoMessage`), 30 к/с,
/// обложка и ThumbHash — как у обычного видео ([prepareChatVideo]). Всегда
/// перекодируется: запись камеры 4:3 (iOS 640×480, Android 720×480), а экран
/// записи показывает тот же центральный квадрат (`BoxFit.cover`) — в чате
/// видно то, что было в превью.
///
/// [mirror] — зеркально по горизонтали всё сообщение (фронтальная камера на
/// Android, где запись не зеркальна; на iOS плагин пишет уже зеркально) —
/// только когда запись целиком с фронталки: у склейки один эффект на все
/// клипы, запись со сменой камеры уходит неотражённой, как в Telegram.
/// [mute] — без звука. `null` — не удалось прочитать запись (пустой [clips] —
/// тоже); [ChatVideoCancelled] — пользователь отменил.
Future<PreparedVideo?> prepareVideoMessage(
  List<String> clips, {
  bool mirror = false,
  bool mute = false,
  ChatVideoJob? job,
  void Function(double)? onProgress,
}) async {
  if (clips.isEmpty) return null;
  _ensureHandler();
  try {
    // Размеры записи — для долей кадрирования; `prepareChatVideo` читает
    // их ещё раз вместе с обложкой.
    final recording = await _info(clips.first);
    if (recording == null) return null;
    final prepared = await prepareChatVideo(
      clips.first,
      join: clips.skip(1).toList(),
      quality: ChatVideoQuality.videoMessage,
      edit: ChatVideoEdit(crop: videoMessageCrop(recording.width, recording.height), mute: mute, mirror: mirror),
      job: job,
      onProgress: onProgress,
    );
    // Запись всегда пережимается (квадрат, возможно склейка): то, что ушло без
    // сжатия ([PreparedVideo.notice]), видео-сообщением не становится.
    return prepared == null || prepared.notice != null ? null : prepared;
  } on ChatVideoCancelled {
    rethrow;
  } catch (e, s) {
    getIt.get<Logger>().handle(e, s, 'prepareVideoMessage: ${clips.first}');
    return null;
  }
}
