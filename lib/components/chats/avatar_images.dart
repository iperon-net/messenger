import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Фото аватара из файла (декод под размер [size], как `ResizeImage` над
/// `FileImage`) — декод живёт дольше `ImageCache`.
///
/// Flutter чистит кэш картинок при нехватке памяти — на iOS это обычное дело,
/// когда приложение уходит в фон, — и строки списка, созданные после, снова
/// ждали бы декодирования: слот аватара пустел, пока картинка не придёт
/// (план 07-avatar-persistent-storage). Готовый декод удерживается в
/// [AvatarImages] и отдаётся повторно — синхронно, в первом кадре строки.
class AvatarFileImage extends ImageProvider<AvatarFileImage> {
  const AvatarFileImage(this.path, this.size, {this.retain = false});

  final String path;

  /// Размер слота аватара (логический): под него фото и декодируется.
  final double size;

  /// Удерживать готовый декод в [AvatarImages] (прогрев `AvatarImages.warm`):
  /// переживает чистку `ImageCache`. Строки просят без флага — пользуются уже
  /// удержанным декодом, но своих не добавляют: иначе аватары других размеров
  /// (шапка чата) вытесняли бы прогретые строки списка.
  final bool retain;

  int get _cacheWidth => (size * 3).round();

  @override
  Future<AvatarFileImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(AvatarFileImage key, ImageDecoderCallback decode) {
    final decoded = AvatarImages.instance._decodedOf(this);
    if (decoded != null) return decoded;
    final completer = MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1.0, debugLabel: path);
    return retain ? AvatarImages.instance._remember(this, completer) : completer;
  }

  Future<ui.Codec> _load(ImageDecoderCallback decode) async =>
      decode(await ui.ImmutableBuffer.fromFilePath(path), getTargetSize: _targetSize);

  /// Под размер слота, без увеличения: меньшее фото декодируется как есть
  /// (как `ResizeImage`).
  ui.TargetImageSize _targetSize(int width, int height) =>
      width > _cacheWidth ? ui.TargetImageSize(width: _cacheWidth) : const ui.TargetImageSize();

  @override
  bool operator ==(Object other) => other is AvatarFileImage && other.path == path && other.size == size;

  @override
  int get hashCode => Object.hash(path, size);

  @override
  String toString() => '$runtimeType($path, $size)';
}

/// Готовые декоды фото аватаров ([AvatarFileImage]) с удерживающими хэндлами:
/// переживают чистку `ImageCache` и не требуют повторного декодирования.
/// Ограничен по числу ([limit]): новые вытесняют старые (~86 КБ на декод).
/// Общий на приложение: ключ — полный путь файла; при закрытии аккаунта —
/// [clear] (`AvatarPreviews.dispose`).
class AvatarImages {
  AvatarImages._();

  static final AvatarImages instance = AvatarImages._();

  /// Верхние строки списка под два размера (`AvatarPreviews`).
  static const limit = 60;

  final _decoded = <AvatarFileImage, ({ImageStreamCompleter completer, ImageStreamCompleterHandle handle})>{};

  /// Уже декодированный (и удерживаемый) файл — или `null`.
  ImageStreamCompleter? _decodedOf(AvatarFileImage image) {
    final ready = _decoded.remove(image);
    if (ready == null) return null;
    return (_decoded[image] = ready).completer;
  }

  ImageStreamCompleter _remember(AvatarFileImage image, ImageStreamCompleter completer) {
    // Хэндл держит декод и без слушателей; не декодировалось — отпускаем.
    final handle = completer.keepAlive();
    _decoded[image] = (completer: completer, handle: handle);
    if (_decoded.length > limit) _decoded.remove(_decoded.keys.first)?.handle.dispose();
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (_, _) => completer.removeListener(listener),
      onError: (Object _, StackTrace? _) {
        completer.removeListener(listener);
        if (identical(_decoded[image]?.completer, completer)) {
          _decoded.remove(image);
          handle.dispose();
        }
      },
    );
    completer.addListener(listener);
    return completer;
  }

  /// Декодировать фото аватара заранее: строка, построенная после, получит его
  /// в первом же кадре.
  void warm(String path, {required double size}) {
    final image = AvatarFileImage(path, size, retain: true);
    // Слушатель — до конца декода: без слушателей кэш не удержит, а
    // не завершившийся декод нам не нужен.
    final stream = image.resolve(const ImageConfiguration());
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (_, _) => stream.removeListener(listener),
      onError: (Object _, StackTrace? _) => stream.removeListener(listener),
    );
    stream.addListener(listener);
  }

  /// Закрытие аккаунта: освободить удерживаемые декоды.
  void clear() {
    for (final entry in _decoded.values) {
      entry.handle.dispose();
    }
    _decoded.clear();
  }
}
