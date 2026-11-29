import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_boring_avatars/flutter_boring_avatars.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../chats/media_prepare.dart' show thumbhashDecoded, thumbhashReady;
import '../../models.dart' as models;
import 'avatar_images.dart';

/// Аватар строки списка чатов: фото чата ([models.Chat.avatarPath]) или
/// генеративный плейсхолдер по id чата (реальные аватарки чатов появятся вместе
/// с серверной частью); «Избранное» —
/// закладка на цвете темы, сообщество — скруглённый квадрат (отличает его от
/// групп и каналов, как форумы в Telegram).
class ChatAvatar extends StatelessWidget {
  final models.Chat chat;
  final double size;

  /// Цвет фона «Избранного» (primary темы — свой у Cupertino и Material).
  final Color accentColor;

  /// Закладка «Избранного» поверх [accentColor] (тёмная на светлом акценте
  /// тёмной темы).
  final Color accentForeground;

  /// Цвет фона под аватаром: задан — у собеседника «в сети» рисуем зелёную
  /// точку справа внизу с обводкой этим цветом (строки списка чатов).
  final Color? onlineRingColor;

  /// Задан — при автоудалении в чате ([models.Chat.ttlPeriod]) значок таймера
  /// справа внизу на этом цвете (аватар в шапке чата, как в Telegram).
  final Color? ttlBadgeColor;

  const ChatAvatar({
    super.key,
    required this.chat,
    required this.accentColor,
    this.accentForeground = const Color(0xFFFFFFFF),
    this.size = 56,
    this.onlineRingColor,
    this.ttlBadgeColor,
  });

  /// Зелёный «в сети» (systemGreen iOS).
  static const onlineColor = Color(0xFF34C759);

  /// Фото аватара из файла — тот же ключ, что у [_avatar] для размера [size]
  /// (равенство по пути и размеру). `null` — пути нет или это ассет демо-данных.
  static ImageProvider? fileImage(String path, {required double size}) {
    if (path.isEmpty || path.startsWith('assets/')) return null;
    return AvatarFileImage(path, size, retain: true);
  }

  @override
  Widget build(BuildContext context) {
    final badge = ttlBadgeColor;
    if (badge != null && chat.ttlPeriod > 0) {
      final dot = size * 0.46;
      return SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            _avatar(),
            Positioned(
              right: -dot * 0.15,
              bottom: -dot * 0.15,
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(color: badge, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: FaIcon(FontAwesomeIcons.stopwatch, size: dot * 0.58, color: const Color(0xFFFFFFFF)),
              ),
            ),
          ],
        ),
      );
    }
    final ring = onlineRingColor;
    final avatar = _avatar();
    if (ring == null || !chat.online || chat.isSelf || chat.type != models.ChatType.private) return avatar;

    final dot = size * 0.28;
    final border = (size * 0.05).clamp(1.5, 3.0);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: dot,
              height: dot,
              decoration: BoxDecoration(
                color: onlineColor,
                shape: BoxShape.circle,
                border: Border.all(color: ring, width: border),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar() {
    if (chat.isSystem) return SystemAccountAvatar(size: size, background: accentColor, foreground: accentForeground);
    // «Ответы» (4.6) — стрелка ответа на цвете темы, как в Telegram.
    if (chat.isReplies) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: FaIcon(FontAwesomeIcons.reply, size: size * 0.42, color: accentForeground),
      );
    }
    if (chat.isSelf) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: FaIcon(FontAwesomeIcons.solidBookmark, size: size * 0.4, color: accentForeground),
      );
    }

    final shape = chat.type == models.ChatType.community
        ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(size * 0.28))
        : const CircleBorder();

    // Слои снизу вверх: заглушка → размытое превью (ThumbHash) → фото. Оба
    // верхних — картинки, а `Image` до первого кадра ничего не рисует: без
    // подложки слот пустел, пока они декодируются, — выглядело как
    // пропавший аватар (план 07). Превью берётся уже декодированным
    // (`thumbhashDecoded`) и рисуется синхронно в первом кадре; заглушка
    // видна только те кадры, пока не готово ни превью, ни фото.
    if (chat.avatarPath.isNotEmpty || chat.avatarThumbhash.isNotEmpty) {
      return SizedBox(
        width: size,
        height: size,
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: shape),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _placeholder(shape),
              if (chat.avatarThumbhash.isNotEmpty) _ThumbhashPreview(chat.avatarThumbhash),
              // Демо-данные — ассет; файла нет (кэш почистили, качается) —
              // ошибка глотается и видна подложка.
              if (chat.avatarPath.startsWith('assets/'))
                chatImage(
                  chat.avatarPath,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                )
              // Готовый декод переживает чистку `ImageCache` (AvatarImages).
              else if (chat.avatarPath.isNotEmpty)
                Image(
                  image: AvatarFileImage(chat.avatarPath, size),
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      );
    }
    return _placeholder(shape);
  }

  Widget _placeholder(ShapeBorder shape) {
    // Прозрачная подложка ловит тапы (шапка чата): hitTest заглушки смотрит на
    // размер с последней отрисовки, и после перестройки шапки без перерисовки
    // (новый painter) тап проходил мимо — профиль не открывался.
    return SizedBox(
      width: size,
      height: size,
      child: ColoredBox(
        color: const Color(0x00000000),
        child: BoringAvatar(
          // Комментарии к посту — аватар канала. Личный — по userID
          // собеседника, как UserAvatar в «Контактах» и «Звонках»: заглушка у
          // человека везде одна.
          name: chat.isThread ? chat.threadOf : (chat.peerUserID.isNotEmpty ? chat.peerUserID : chat.id),
          type: chat.type == models.ChatType.private ? BoringAvatarType.beam : BoringAvatarType.marble,
          shape: shape,
        ),
      ),
    );
  }
}

/// Размытое превью ThumbHash для подложки аватара: рисуется `RawImage`-ом из
/// декодированного кэша (`thumbhashDecoded`) — синхронно, в первом кадре
/// виджета; пока превью не декодировано, ничего не рисует (под ним заглушка).
class _ThumbhashPreview extends StatefulWidget {
  final String thumbhash;

  const _ThumbhashPreview(this.thumbhash);

  @override
  State<_ThumbhashPreview> createState() => _ThumbhashPreviewState();
}

class _ThumbhashPreviewState extends State<_ThumbhashPreview> {
  ui.Image? _image;
  StreamSubscription<String>? _ready;

  @override
  void initState() {
    super.initState();
    // Чтение до подписки: декод синхронным не бывает, пропуск не грозит.
    _image = thumbhashDecoded(widget.thumbhash);
    _ready = thumbhashReady.listen((thumbhash) {
      if (thumbhash != widget.thumbhash || !mounted) return;
      final image = thumbhashDecoded(thumbhash);
      if (image != null) setState(() => _image = image);
    });
  }

  @override
  void dispose() {
    _ready?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _image == null ? const SizedBox.shrink() : RawImage(image: _image, fit: BoxFit.cover);
}

/// Аватар системного аккаунта «Iperon»: значок приложения на цвете темы (как
/// закладка «Избранного»).
class SystemAccountAvatar extends StatelessWidget {
  final double size;
  final Color background;
  final Color foreground;

  const SystemAccountAvatar({super.key, required this.size, required this.background, this.foreground = const Color(0xFFFFFFFF)});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: background, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: SvgPicture.asset(
      'assets/images/system_account.svg',
      width: size * 0.5,
      height: size * 0.5,
      colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
    ),
  );
}

/// Картинка чата (аватар, обложка) по пути: файл с устройства или ассет
/// демо-данных (`assets/…`). Файла нет (кэш почистили) — [errorBuilder], по
/// умолчанию пустое место того же размера.
Image chatImage(
  String path, {
  double? width,
  double? height,
  BoxFit? fit,
  int? cacheWidth,
  ImageFrameBuilder? frameBuilder,
  ImageErrorWidgetBuilder? errorBuilder,
}) {
  final onError = errorBuilder ?? (context, error, stackTrace) => SizedBox(width: width, height: height);
  return path.startsWith('assets/')
      ? Image.asset(
          path,
          width: width,
          height: height,
          fit: fit,
          cacheWidth: cacheWidth,
          frameBuilder: frameBuilder,
          errorBuilder: onError,
          // При перестройке/вытеснении из ImageCache не мигать превью.
          gaplessPlayback: true,
        )
      : Image.file(
          File(path),
          width: width,
          height: height,
          fit: fit,
          cacheWidth: cacheWidth,
          frameBuilder: frameBuilder,
          errorBuilder: onError,
          // При перестройке/вытеснении из ImageCache не мигать превью.
          gaplessPlayback: true,
        );
}
