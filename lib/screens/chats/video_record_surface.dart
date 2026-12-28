import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../chats/video_message_shape.dart';
import '../../i18n/translations.g.dart';
import '../../models.dart' as models;
import '../../themes.dart';
import 'video_message_recorder.dart';
import 'voice_recorder.dart';

/// Полноэкранный экран записи видео-сообщения (план 32) — первый слой оверлея
/// кнопки записи: чат размыт и затемнён до строки поля ввода ([VideoRecordSurface.panelTop];
/// на самой строке остаётся чёткая [VideoRecordingPanel] и кнопка под пальцем),
/// по центру — живое превью в выбранной форме ([VideoMessageRecorder.shape]),
/// под ним — форма, смена камеры и звук. Кружок у пальца и плашка «замка»
/// рисует кнопка поверх. Пока файл готовится ([VideoRecordState.preparing]),
/// вместо превью — прогресс.
class VideoRecordSurface extends StatelessWidget {
  final VideoMessageRecorder recorder;
  final VoiceRecorderStyle style;

  /// Меню форм: `CupertinoMenuAnchor` (iOS) или `PopupMenuButton`.
  final bool cupertino;

  /// Верх строки поля ввода (глобальная координата) или `null`, пока она не
  /// разметилась (тогда размыт весь экран).
  final double? Function() panelTop;

  const VideoRecordSurface({super.key, required this.recorder, required this.style, required this.cupertino, required this.panelTop});

  static const _button = 52.0;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final bottom = panelTop() ?? screen.height - safe.bottom;
    return Stack(
      children: [
        // Чат под записью: размытие и затемнение — только до строки поля ввода.
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: bottom,
          child: ClipRect(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: const ColoredBox(color: Color(0x59000000)),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: safe.top,
          height: math.max(0, bottom - safe.top),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
            child: Column(
              children: [
                Expanded(child: Center(child: _shapedPreview(context))),
                _buttons(context),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Превью в форме сообщения: живой кадр камеры вписан «как cover» — тот же
  /// центральный квадрат, что вырежет транскодер (снятое совпадает с видимым).
  Widget _shapedPreview(BuildContext context) {
    final live = recorder.cameraPreview;
    final preparing = recorder.preparing;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Не больше 85 % ширины экрана (0.0.722: 62 %, 0.0.723: 75 % — оба
        // раза мелко); под пальцем и кнопками всё равно остаётся место.
        final side = math.min(constraints.biggest.shortestSide, MediaQuery.sizeOf(context).width * 0.85);
        return SizedBox.square(
          dimension: side,
          child: VideoMessageShapeClip(
            shape: recorder.shape,
            child: ColoredBox(
              // Кадра ещё нет (камера открывается) или уже нет (готовится файл).
              color: style.surface.withValues(alpha: 0.18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (live != null) FittedBox(fit: BoxFit.cover, child: live),
                  if (live == null || preparing)
                    ColoredBox(
                      color: const Color(0x66000000),
                      // Прогресс — по центру формы (0.0.723: Column без
                      // Center прилипал к верху).
                      child: Center(
                        child: preparing
                            // Готовится файл: прогресс и «Обработка видео…».
                            ? _progress(context)
                            : cupertino
                            ? const c.CupertinoActivityIndicator(color: Color(0xFFFFFFFF))
                            : const m.CircularProgressIndicator(color: Color(0xFFFFFFFF)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _progress(BuildContext context) {
    final value = recorder.progress.clamp(0.0, 1.0);
    final percent = (value * 100).round();
    return Semantics(
      value: '$percent%',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Кольцо с долей: одна и та же картинка на обеих платформах.
          SizedBox.square(dimension: 44, child: CustomPaint(painter: _ProgressRing(value, style.primary))),
          const SizedBox(height: 12),
          Text(
            context.t.screenChat.videoPreparing,
            style: TextStyle(fontSize: AppFontSizes.body, color: style.onPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            '$percent %',
            style: TextStyle(
              fontSize: AppFontSizes.body,
              color: style.onPrimary.withValues(alpha: 0.7),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buttons(BuildContext context) {
    final t = context.t.screenChat;
    // Камера и звук — только пока пишется: при готовом файле менять нечего.
    final live = recorder.recording;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _shapeButton(context),
        const SizedBox(width: 20),
        RecordActionButton(
          cupertino: cupertino,
          size: _button,
          label: t.videoFlipCamera,
          background: style.surface,
          color: live ? style.text : style.secondary,
          onTap: live ? recorder.flipCamera : null,
          icon: FontAwesomeIcons.cameraRotate,
        ),
        const SizedBox(width: 20),
        RecordActionButton(
          cupertino: cupertino,
          size: _button,
          label: recorder.mute ? t.videoUnmute : t.videoMute,
          background: style.surface,
          // Выключенный звук — как «Опасность» на кнопке отправки голосового.
          color: recorder.mute ? style.danger : style.text,
          onTap: live ? recorder.toggleMute : null,
          icon: recorder.mute ? FontAwesomeIcons.microphoneSlash : FontAwesomeIcons.microphone,
        ),
      ],
    );
  }

  /// Кнопка формы показывает текущую (образцом) и открывает меню всех форм.
  Widget _shapeButton(BuildContext context) {
    final t = context.t.screenChat;
    final shapes = models.VideoMessageShape.values;
    Widget sample(models.VideoMessageShape shape, double size, Color color) =>
        CustomPaint(size: Size.square(size), painter: _ShapePainter(shape, color));

    // Кнопка — образец текущей формы; сама подсказка («Форма видео») у меню.
    final Widget sampleButton = RecordActionMark(size: _button, background: style.surface, child: sample(recorder.shape, 26, style.text));
    if (cupertino) {
      return c.CupertinoMenuAnchor(
        consumeOutsideTaps: true,
        menuChildren: [
          for (final shape in shapes)
            c.CupertinoMenuItem(
              trailing: shape == recorder.shape ? FaIcon(FontAwesomeIcons.solidCircleCheck, size: 18, color: style.primary) : null,
              onPressed: () => recorder.setShape(shape),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  sample(shape, 22, style.primary),
                  const SizedBox(width: 10),
                  // Имя сжимается под ширину пункта: длинное «Ёлочка, но это
                  // не точно» влезает в одну строку без многоточия даже в
                  // узком меню и с крупным системным шрифтом (0.0.725:
                  // многоточие отрезало конец).
                  Flexible(
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(videoMessageShapeName(context.t, shape), maxLines: 1)),
                  ),
                ],
              ),
            ),
        ],
        builder: (context, controller, _) => Semantics(
          button: true,
          label: t.videoShape,
          child: c.CupertinoButton(padding: EdgeInsets.zero, minimumSize: Size.zero, onPressed: controller.open, child: sampleButton),
        ),
      );
    }
    return m.PopupMenuButton<models.VideoMessageShape>(
      useRootNavigator: true,
      tooltip: t.videoShape,
      initialValue: recorder.shape,
      onSelected: recorder.setShape,
      itemBuilder: (_) => [
        for (final shape in shapes)
          m.PopupMenuItem(
            value: shape,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                sample(shape, 22, style.primary),
                const SizedBox(width: 10),
                // Как в Cupertino-меню: имя сжимается под ширину пункта,
                // не переполняя его и без многоточия.
                Flexible(
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(videoMessageShapeName(context.t, shape), maxLines: 1)),
                ),
                if (shape == recorder.shape) ...[const SizedBox(width: 14), Icon(m.Icons.check, size: 20, color: style.primary)],
              ],
            ),
          ),
      ],
      child: sampleButton,
    );
  }
}

/// Образец формы: заполненный путь маски.
class _ShapePainter extends CustomPainter {
  final models.VideoMessageShape shape;
  final Color color;

  const _ShapePainter(this.shape, this.color);

  @override
  void paint(ui.Canvas canvas, ui.Size size) => canvas.drawPath(shape.path(size.width), Paint()..color = color);

  @override
  bool shouldRepaint(_ShapePainter oldDelegate) => oldDelegate.shape != shape || oldDelegate.color != color;
}

/// Кольцо прогресса (доля [value] 0..1).
class _ProgressRing extends CustomPainter {
  final double value;
  final Color color;

  const _ProgressRing(this.value, this.color);

  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    final rect = ui.Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - 3);
    final track = Paint()
      ..color = color.withValues(alpha: 0.25)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    final done = Paint()
      ..color = color
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = ui.StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, done);
  }

  @override
  bool shouldRepaint(_ProgressRing oldDelegate) => oldDelegate.value != value || oldDelegate.color != color;
}

/// Вместо поля ввода, пока пишется видео-сообщение или готовится его файл:
/// время и «‹ Влево — отмена» (уезжает за пальцем); на «замке» и во время
/// обработки — «Отмена».
class VideoRecordingPanel extends StatelessWidget {
  final VideoMessageRecorder recorder;
  final VoiceRecorderStyle style;

  const VideoRecordingPanel({super.key, required this.recorder, required this.style});

  @override
  Widget build(BuildContext context) => recordingPanel(
    context,
    style: style,
    elapsed: recorder.elapsed,
    drag: recorder.drag,
    locked: recorder.state == VideoRecordState.locked || recorder.preparing,
    onCancel: recorder.cancel,
  );
}

/// Записанное и не отправленное видео-сообщение (план 32): обложка в форме
/// сообщения, длительность, удалить, отправить.
class VideoMessagePreviewRow extends StatelessWidget {
  final VideoMessageRecorder recorder;
  final VoiceRecorderStyle style;

  /// Cupertino-вариант экрана: кнопки без всплывающих подсказок.
  final bool cupertino;

  const VideoMessagePreviewRow({super.key, required this.recorder, required this.style, required this.cupertino});

  static const _thumb = 40.0;

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenChat;
    final preview = recorder.preview;
    if (preview == null) return const SizedBox.shrink();
    final seconds = preview.video.duration;
    // Как кнопке отправки текста (slow mode, флуд-лимит).
    final canSend = recorder.canSend?.call() ?? true;
    return Row(
      children: [
        RecordActionButton(
          cupertino: cupertino,
          label: t.videoPreviewDelete,
          color: style.danger,
          onTap: () {
            HapticFeedback.lightImpact();
            recorder.discardPreview();
          },
          icon: FontAwesomeIcons.trashCan,
        ),
        const SizedBox(width: 10),
        SizedBox.square(
          dimension: _thumb,
          child: VideoMessageShapeClip(
            shape: preview.shape,
            child: Image.file(
              File(preview.video.thumbPath),
              fit: BoxFit.cover,
              // Обложки нет (не получился кадр) — тёмная заглушка.
              errorBuilder: (_, _, _) => const ColoredBox(color: Color(0x33000000)),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
          style: TextStyle(fontSize: 14, color: style.secondary, fontFeatures: const [FontFeature.tabularFigures()]),
        ),
        const Spacer(),
        RecordActionButton(
          cupertino: cupertino,
          label: t.videoPreviewSend,
          color: canSend ? style.onPrimary : style.secondary,
          background: canSend ? style.primary : style.surface,
          onTap: canSend ? () => recorder.sendPreview() : null,
          icon: FontAwesomeIcons.arrowUp,
        ),
      ],
    );
  }
}
