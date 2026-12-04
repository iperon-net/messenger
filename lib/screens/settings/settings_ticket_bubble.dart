import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:messenger/di.dart';
import 'package:messenger/extensions.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:messenger/tickets/ticket_error.dart';

import 'settings_tickets_common.dart';

/// Оформление пузыря переписки обращения — задаёт вариант экрана (Cupertino /
/// Material). Размеры и порядок — как у пузыря чата (`MessageBubble`).
class TicketBubbleStyle {
  const TicketBubbleStyle({
    required this.background,
    required this.textColor,
    required this.fileColor,
    required this.onFileColor,
    required this.placeholder,
    required this.metaColor,
    required this.progress,
    required this.textStyle,
    required this.timeStyle,
    required this.text,
  });

  /// Заливка пузыря и текст в нём.
  final Color background;
  final Color textColor;

  /// Кружок значка файла и значок в нём — как цвет ссылки в пузыре чата.
  final Color fileColor;
  final Color onFileColor;

  /// Фотография, пока качается или не показалась миниатюрой.
  final Color placeholder;

  /// Размер и тип файла поверх заглушки.
  final Color metaColor;

  /// Индикатор варианта экрана: фотография качается, файл открывается.
  final Widget progress;

  final TextStyle textStyle;

  /// Время в пузыре — как мета сообщения чата (12, приглушённым цветом).
  final TextStyle timeStyle;

  /// Текст сообщения: `Text.rich` (Cupertino) или `SelectableText` (Material).
  final Widget Function(TextSpan text, TextStyle style) text;
}

/// Скачанная фотография и её пропорции (ширина / высота); null — декодером не
/// открывается, показывается строкой файла.
typedef TicketPhoto = ({File file, double? aspect});

/// Фотографии переписки для миниатюр: одна загрузка на файл, пока открыт экран;
/// не скачалось — без записи, новый экран попробует снова.
class TicketImageCache {
  TicketImageCache({required this.load});

  final Future<File> Function(Ticket_Attachment attachment) load;
  final _photos = <String, Future<TicketPhoto>>{};

  Future<TicketPhoto> photo(Ticket_Attachment attachment) {
    final key = attachment.cdnID.join(',');
    return _photos[key] ??= _load(attachment, key);
  }

  Future<TicketPhoto> _load(Ticket_Attachment attachment, String key) async {
    try {
      final file = await load(attachment);

      return (file: file, aspect: await _aspect(file));
    } catch (_) {
      _photos.remove(key);
      rethrow;
    }
  }
}

/// Ширина декодирования миниатюры — как у медиа в чатах (`cacheWidth`).
const int _decodeWidth = 780;

/// Пропорции фотографии по кадру, декодированному тем же путём, что и
/// миниатюра: EXIF-поворот учтён одинаково. null — декодером не открывается.
Future<double?> _aspect(File file) async {
  ui.Codec? codec;
  ui.Image? frame;
  try {
    codec = await ui.instantiateImageCodec(await file.readAsBytes(), targetWidth: _decodeWidth);
    frame = (await codec.getNextFrame()).image;

    return frame.height == 0 ? null : frame.width / frame.height;
  } catch (_) {
    return null;
  } finally {
    frame?.dispose();
    codec?.dispose();
  }
}

/// Пузырь переписки обращения — описание и комментарии (пользователя и
/// поддержки) одним стандартом, как сообщение чата: фотографии — миниатюрами
/// над текстом (одна — по пропорциям, несколько — сеткой альбома), прочие
/// файлы — строкой со значком типа и размером, текст — подпись под ними, время
/// — в пузыре справа внизу (у сообщения без текста — строкой под вложениями).
/// Имен у файлов нет: у загруженных это хеши (приёмка 2026-12-04).
class TicketBubble extends StatelessWidget {
  const TicketBubble({
    super.key,
    required this.style,
    required this.photos,
    this.attachments = const [],
    this.text = '',
    this.time = '',
    required this.onOpen,
    required this.opening,
  });

  /// Ширина фотографии и сетки альбома, зазор между плитками — как в чатах.
  static const double _width = 260;
  static const double _gap = 2;

  /// Предельная ширина пузыря с текстом.
  static const double _maxWidth = 520;

  final TicketBubbleStyle style;
  final TicketImageCache photos;
  final List<Ticket_Attachment> attachments;
  final String text;

  /// Время сообщения («14:27»); пусто — не показывать.
  final String time;

  /// Тап по вложению: скачать (если ещё нет) и открыть.
  final ValueChanged<Ticket_Attachment> onOpen;

  /// Вложение сейчас открывается — индикатор поверх миниатюры, вместо размера.
  final bool Function(Ticket_Attachment) opening;

  @override
  Widget build(BuildContext context) {
    final images = attachments.where(isTicketImage).toList();
    final files = attachments.where((attachment) => !isTicketImage(attachment)).toList();
    // С фотографией пузырь — с отступом 4 по краям (миниатюра почти до краёв),
    // файлы и подпись — с внутренними 7; без фотографии — как текстовое
    // сообщение чата.
    final visual = images.isNotEmpty;
    final inset = visual ? 7.0 : 0.0;
    // Время — в пузыре справа внизу, как у сообщения чата.
    final time = this.time;
    final hasTime = time.isNotEmpty;
    final label = Text(time, style: style.timeStyle);

    // Блоки содержимого друг под другом, между ними 6 (фотографии — без
    // боковых отступов, до краёв пузыря).
    final blocks = <Widget>[];
    var first = true;
    void add(Widget child, {double insetX = 0, double top = 6}) {
      blocks.add(Padding(padding: EdgeInsets.fromLTRB(insetX, first ? 0 : top, insetX, 0), child: child));
      first = false;
    }

    if (images.isNotEmpty) add(_PhotoGrid(images: images, photos: photos, style: style, onOpen: onOpen, opening: opening));
    for (final file in files) {
      add(
        _FileRow(attachment: file, style: style, onOpen: onOpen, opening: opening),
        insetX: inset,
      );
    }
    // Сообщение без текста: время — строкой справа под вложениями. Строка
    // задаёт высоту (невидимая), само время наложено к правому краю пузыря.
    final timeRow = text.isEmpty && hasTime && blocks.isNotEmpty;
    if (text.isNotEmpty) {
      add(
        Stack(
          children: [
            // Под текстом невидимый хвост — текст не наезжает на время.
            style.text(
              TextSpan(
                text: text,
                children: [
                  if (hasTime)
                    TextSpan(
                      text: '  $time',
                      style: style.timeStyle.copyWith(color: const Color(0x00000000)),
                    ),
                ],
              ),
              style.textStyle,
            ),
            // Время уже прочтётся хвостом текста — наложение без семантики.
            if (hasTime)
              Positioned(
                right: 0,
                bottom: 0,
                child: IgnorePointer(child: ExcludeSemantics(child: label)),
              ),
          ],
        ),
        insetX: inset,
      );
    } else if (timeRow) {
      add(Visibility(visible: false, maintainSize: true, maintainAnimation: true, maintainState: true, child: label), top: 4);
    }

    return DecoratedBox(
      decoration: BoxDecoration(color: style.background, borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: visual ? const EdgeInsets.fromLTRB(4, 4, 4, 7) : const EdgeInsets.fromLTRB(11, 7, 11, 7),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: Stack(
            children: [
              Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: blocks),
              if (timeRow)
                Positioned(
                  right: inset,
                  bottom: 0,
                  child: IgnorePointer(child: label),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Строка переписки: когда отправлена и что сопровождало ([notice] — смена
/// статуса обращения, null — ничего).
typedef TicketMessage = ({DateTime at, String? notice, Widget Function(BuildContext context) build});

/// Переписка построчно — как лента чата: перед первым сообщением и на границе
/// дней — плашка даты, после сообщения со сменой статуса — плашка с её текстом.
/// Сами плашки строит [pill] (вид — как в чатах).
List<Widget> ticketConversation(BuildContext context, List<TicketMessage> messages, {required Widget Function(String text) pill}) {
  final items = <Widget>[];
  DateTime? day;
  for (final message in messages) {
    final local = message.at.toLocal();
    final date = DateTime(local.year, local.month, local.day);
    if (date != day) items.add(pill(local.chatDayFormat(context.t)));
    items.add(message.build(context));
    if (message.notice case final notice?) items.add(pill(notice));
    day = date;
  }

  return items;
}

/// Лента переписки — как лента чата: снизу вверх, свежий комментарий — у
/// смещения 0. Длинная открывается в конце без программной прокрутки и не
/// сдвигается ни подгрузкой миниатюр, ни клавиатурой и ростом поля ввода;
/// короткая — сверху, как карточка: свободное место остаётся под перепиской.
/// Высота области ленты должна быть ограничена (`Expanded`).
///
/// Не `ListView(shrinkWrap: true)`: такой вьюпорт ленивый и меряет высоту
/// содержимого по оценке, при прокрутке она меняется скачками на сотни
/// пикселей — от неё зависит индикатор прокрутки, и он дёргался (приёмка
/// 2026-12-05). Здесь высота точная: строки собираются все сразу (пузыри и так
/// строились все — передавались списком, а не строителем), каждая — в своём
/// слое, чтобы прокрутка не перерисовывала переписку.
class TicketFeed extends StatelessWidget {
  const TicketFeed({super.key, required this.controller, required this.padding, required this.header, required this.conversation});

  final ScrollController controller;

  /// Поля переписки — внутри прокрутки.
  final EdgeInsetsGeometry padding;

  /// Шапка обращения — над перепиской.
  final Widget header;

  /// Переписка сверху вниз, от описания к свежему комментарию, с плашками
  /// дат и смены статуса — как её собирает [ticketConversation].
  final List<Widget> conversation;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      controller: controller,
      reverse: true,
      padding: padding,
      child: ConstrainedBox(
        // Не ниже самой ленты: короткая переписка стоит сверху, а не прилипает
        // к вводу, как сообщение чата.
        constraints: BoxConstraints(minHeight: constraints.maxHeight - padding.vertical),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final row in [header, ...conversation]) RepaintBoundary(child: row),
          ],
        ),
      ),
    ),
  );
}

/// Сколько плиток в каждом ряду — как альбом в чатах (до 5 вложений).
List<int> _albumRows(int count) => switch (count) {
  2 => const [2],
  3 => const [1, 2],
  4 => const [1, 3],
  _ => const [2, 3],
};

double _rowHeight(int count) => switch (count) {
  1 => 170,
  2 => 130,
  _ => 90,
};

/// Фотографии сообщения: одна — по пропорциям, несколько — сеткой альбома
/// (как в Telegram: у первого ряда плитки крупнее), углы скруглены снаружи.
class _PhotoGrid extends StatelessWidget {
  const _PhotoGrid({required this.images, required this.photos, required this.style, required this.onOpen, required this.opening});

  final List<Ticket_Attachment> images;
  final TicketImageCache photos;
  final TicketBubbleStyle style;
  final ValueChanged<Ticket_Attachment> onOpen;
  final bool Function(Ticket_Attachment) opening;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Уже, чем в чате (узкая панель на планшете и десктопе), — пропорционально.
        final width = math.min(TicketBubble._width, constraints.maxWidth);
        final scale = width / TicketBubble._width;
        final Widget content;
        if (images.length == 1) {
          content = _PhotoTile(attachment: images.single, photos: photos, style: style, onOpen: onOpen, opening: opening);
        } else {
          final rows = <Widget>[];
          var start = 0;
          for (final count in _albumRows(images.length)) {
            final height = _rowHeight(count) * scale;
            rows.add(
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < count; i++) ...[
                    if (i > 0) const SizedBox(width: TicketBubble._gap),
                    SizedBox(
                      width: (width - TicketBubble._gap * (count - 1)) / count,
                      child: _PhotoTile(
                        attachment: images[start + i],
                        photos: photos,
                        style: style,
                        onOpen: onOpen,
                        opening: opening,
                        height: height,
                      ),
                    ),
                  ],
                ],
              ),
            );
            start += count;
          }
          content = Column(mainAxisSize: MainAxisSize.min, spacing: TicketBubble._gap, children: rows);
        }

        return ClipRRect(borderRadius: BorderRadius.circular(14), child: content);
      },
    );
  }
}

/// Фотография: пока качается — заглушка с индикатором, не скачалась или не
/// декодируется — значок типа и размер (строкой было бы уже, чем плитка);
/// тап — скачать и открыть.
class _PhotoTile extends StatefulWidget {
  const _PhotoTile({
    required this.attachment,
    required this.photos,
    required this.style,
    required this.onOpen,
    required this.opening,
    this.height,
  });

  final Ticket_Attachment attachment;
  final TicketImageCache photos;
  final TicketBubbleStyle style;
  final ValueChanged<Ticket_Attachment> onOpen;
  final bool Function(Ticket_Attachment) opening;

  /// Высота плитки в сетке; null — одиночная фотография, высота по пропорциям.
  final double? height;

  /// Одиночная: высота по пропорциям в этих пределах (миниатюра — центром,
  /// `BoxFit.cover`), пропорции неизвестны — квадрат.
  static const double _minHeight = 140;
  static const double _maxHeight = 340;

  @override
  State<_PhotoTile> createState() => _PhotoTileState();
}

class _PhotoTileState extends State<_PhotoTile> {
  TicketPhoto? _photo;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final photo = await widget.photos.photo(widget.attachment);
      if (mounted) setState(() => _photo = photo);
    } catch (error, stackTrace) {
      // Не в кэше и без сети — ожидаемо, мимо журнала; иначе — в журнал.
      if (error is! TicketFileOfflineException) {
        getIt.get<Logger>().handle(error, stackTrace, 'tickets: photo preview failed');
      }
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final opening = widget.opening(widget.attachment);
    // Показалась миниатюрой — фото; не скачалась или не декодируется — заглушка
    // со значком; иначе качается.
    final photo = _photo;
    final aspect = photo?.aspect;
    final ready = !_failed && aspect != null;
    final Widget body = ready
        ? Image.file(
            photo!.file,
            fit: BoxFit.cover,
            cacheWidth: _decodeWidth,
            gaplessPlayback: true,
            errorBuilder: (_, error, stackTrace) {
              getIt.get<Logger>().handle(error, stackTrace, 'tickets: photo preview failed');

              return _stub(context);
            },
          )
        : ColoredBox(
            color: style.placeholder,
            child: Center(
              // Скачалось, но пропорций нет — декодером не открывается.
              child: _failed || photo != null ? _stub(context) : style.progress,
            ),
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(TicketBubble._width, constraints.maxWidth);
        final height =
            widget.height ??
            ((aspect == null ? TicketBubble._width : (width / aspect).clamp(_PhotoTile._minHeight, _PhotoTile._maxHeight)) *
                (width / TicketBubble._width));

        return Semantics(
          button: true,
          label: _label(context),
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onOpen(widget.attachment),
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  body,
                  // Открывается: файл качается — индикатор поверх.
                  if (opening)
                    ColoredBox(
                      color: const Color(0x66000000),
                      child: Center(child: style.progress),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Значок типа и размер — вместо не показавшейся фотографии.
  Widget _stub(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        FaIcon(ticketFileIcon(widget.attachment.contentType, widget.attachment.fileName), size: 24, color: widget.style.metaColor),
        Text(
          _label(context),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: widget.style.textStyle.copyWith(fontSize: 13, color: widget.style.metaColor),
        ),
      ],
    ),
  );

  String _label(BuildContext context) {
    final label = ticketFileLabel(context, widget.attachment);

    return label.isEmpty ? context.t.screenChat.file : label;
  }
}

/// Файл — строкой, как в чатах: значок типа в кружке цвета ссылки, размер и
/// расширение; тап — скачать и открыть.
class _FileRow extends StatelessWidget {
  const _FileRow({required this.attachment, required this.style, required this.onOpen, required this.opening});

  final Ticket_Attachment attachment;
  final TicketBubbleStyle style;
  final ValueChanged<Ticket_Attachment> onOpen;
  final bool Function(Ticket_Attachment) opening;

  @override
  Widget build(BuildContext context) {
    final label = ticketFileLabel(context, attachment);

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onOpen(attachment),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: style.fileColor, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: FaIcon(ticketFileIcon(attachment.contentType, attachment.fileName), size: 18, color: style.onFileColor),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: opening(attachment)
                    ? style.progress
                    : Text(
                        label.isEmpty ? context.t.screenChat.file : label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style.textStyle.copyWith(fontSize: 15, fontWeight: FontWeight.w600, color: style.textColor),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
