import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter/widgets.dart';

/// Живое превью камеры — как [CameraPreview] плагина, но `buildPreview()`
/// вызывается один раз, пока контроллер жив.
///
/// [CameraPreview] на каждой перестройке вызывает `CameraController.buildPreview()`,
/// а тот бросает `CameraException(Disposed CameraController)`, как только
/// контроллер закрыт: `dispose()` помечает его закрытым синхронно, нативное
/// закрытие камеры занимает ещё сотни миллисекунд, и всё это время старое
/// превью остаётся в дереве. Остановка записи видео-сообщения уведомляла
/// слушателей контроллера (конец записи) и закрывала его в одной микро-задаче —
/// следующий кадр перестраивал помеченное превью и падал (Crashlytics,
/// 0.0.722–0.0.729: почти каждая остановка записи на iOS, реже на Android).
///
/// Дерево то же (пропорции, поворот на Android), читаются только `value` и
/// построенный заранее виджет превью — после `dispose()` ничего не бросает;
/// кадр закрытой камеры просто перестаёт рисоваться, а владелец убирает
/// превью со следующей перестройкой.
class SafeCameraPreview extends StatefulWidget {
  const SafeCameraPreview(this.controller, {super.key});

  final CameraController controller;

  /// Ориентация, по которой плагин разворачивает кадр: запись > пауза превью >
  /// зафиксированная > текущая.
  static DeviceOrientation orientationOf(CameraValue value) {
    return value.isRecordingVideo
        ? value.recordingOrientation!
        : (value.previewPauseOrientation ?? value.lockedCaptureOrientation ?? value.deviceOrientation);
  }

  @override
  State<SafeCameraPreview> createState() => _SafeCameraPreviewState();
}

class _SafeCameraPreviewState extends State<SafeCameraPreview> {
  static const _turns = <DeviceOrientation, int>{
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeRight: 1,
    DeviceOrientation.portraitDown: 2,
    DeviceOrientation.landscapeLeft: 3,
  };

  /// Превью плагина, построенное, пока контроллер был жив.
  Widget? _built;

  @override
  void didUpdateWidget(SafeCameraPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) _built = null;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<CameraValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        if (!value.isInitialized) return const SizedBox.shrink();
        final orientation = SafeCameraPreview.orientationOf(value);
        final landscape = orientation == DeviceOrientation.landscapeLeft || orientation == DeviceOrientation.landscapeRight;
        return AspectRatio(
          aspectRatio: landscape ? value.aspectRatio : (1 / value.aspectRatio),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (kIsWeb || defaultTargetPlatform != TargetPlatform.android)
                _live()
              else
                RotatedBox(quarterTurns: _turns[orientation]!, child: _live()),
            ],
          ),
        );
      },
    );
  }

  /// Первый вызов — при живом контроллере (камера открыта); заново строится,
  /// только если владелец подменил контроллер.
  Widget _live() {
    final built = _built;
    if (built != null) return built;
    try {
      return _built = widget.controller.buildPreview();
    } on CameraException {
      // Превью ещё не привязано (Android): покажется со следующей перестройки.
      return const SizedBox.shrink();
    }
  }
}
