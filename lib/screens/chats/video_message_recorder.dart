import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../chats/video_message_player.dart';
import '../../chats/video_prepare.dart';
import '../../chats/voice_player.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../models.dart' as models;
import 'voice_recorder.dart' show VoiceRecorder;

/// Настройки захвата видео-сообщения (план 32): камера и звук. Плагин камеры
/// задаёт их при создании контроллера, поэтому меняются только между клипами:
/// смена посреди записи режет её на клипы (см. [VideoMessageRecorder.flipCamera]).
class VideoCaptureSettings {
  final bool front;
  final bool mute;

  const VideoCaptureSettings({required this.front, required this.mute});
}

/// Захват видео-сообщения камерой: запись клипов и живое превью.
abstract class VideoCapture {
  /// Соотношение сторон живого превью (ширина / высота); `null` — камера
  /// не открыта.
  double? get aspectRatio;

  /// Живое превью с соотношением [aspectRatio].
  Widget preview();

  /// Открыть камеру с [settings] и писать клип в [path]; кидает — камера не
  /// открылась или запись не началась (к этому моменту камера освобождена).
  Future<void> start(String path, VideoCaptureSettings settings);

  /// Закончить клип: путь к файлу; `null` — запись оборвалась (свернули
  /// приложение, звонок, камера занята другой программой).
  Future<String?> stop();

  /// Закрыть камеру; недописанный клип отбрасывается. Не бросает.
  Future<void> release();
}

/// Захват плагином `camera` (тот же, что экран камеры и плитка камеры в
/// тулбаре вложений): `ResolutionPreset.medium` — 640×480 на iOS, 720×480 на
/// Android. Источник пишется крупнее и щедрее результата (480×480, ~1,1
/// Мбит/с): повторное сжатие не заметно.
class CameraVideoCapture implements VideoCapture {
  List<CameraDescription>? _cameras;
  CameraController? _controller;

  /// Номер владельца камеры: каждый `start` и `release` начинает новый.
  /// Запуск, не успевший до освобождения (тайм-аут старта, отмена), видит
  /// устаревший номер и закрывает только свой контроллер — не трогая камеру
  /// следующей записи.
  int _generation = 0;

  @override
  double? get aspectRatio {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return null;
    final ar = controller.value.aspectRatio;
    if (ar <= 0) return 1;
    // Как его считает сам `CameraPreview` (camera_preview.dart): соотношение
    // сырого превью разворачивается по ориентации записи/превью.
    return _landscape ? ar : 1 / ar;
  }

  /// Ориентация, по которой `CameraPreview` строит соотношение: запись
  /// > пауза превью > зафиксированная > текущая (та же цепочка в плагине).
  DeviceOrientation get _orientation {
    final value = _controller!.value;
    return value.isRecordingVideo
        ? value.recordingOrientation!
        : (value.previewPauseOrientation ?? value.lockedCaptureOrientation ?? value.deviceOrientation);
  }

  bool get _landscape => _orientation == DeviceOrientation.landscapeLeft || _orientation == DeviceOrientation.landscapeRight;

  @override
  Widget preview() {
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    // `CameraPreview` — AspectRatio: при жёстких ограничениях растянулся бы,
    // поэтому внутри коробки точно его коэффициента, но свободной. Коробка —
    // не квадрат: у `BoxFit.cover` в форме сообщения внутренний размер — вся
    // коробка, и вырезается центральный квадрат кадра, как транскодером
    // (квадратная коробка 1000×1000 оставляла камере центральную колонку
    // 750×1000 — форма резала не кадр, 0.0.722).
    final ratio = aspectRatio;
    if (ratio == null || ratio <= 0) return const SizedBox.shrink();
    return SizedBox(width: ratio >= 1 ? 1000 * ratio : 1000, height: ratio >= 1 ? 1000 : 1000 / ratio, child: CameraPreview(controller));
  }

  @override
  Future<void> start(String path, VideoCaptureSettings settings) async {
    // Новый запуск отменяет предыдущий — номер берётся до первого await.
    final generation = ++_generation;
    await _close();
    final cameras = _cameras ??= await availableCameras();
    final lens = settings.front ? CameraLensDirection.front : CameraLensDirection.back;
    var index = cameras.indexWhere((c) => c.lensDirection == lens);
    if (index < 0) index = cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.external);
    if (index < 0) throw StateError('No ${settings.front ? 'front' : 'back'} camera');
    final controller = CameraController(
      cameras[index],
      ResolutionPreset.medium,
      enableAudio: !settings.mute,
      fps: 30,
      videoBitrate: 6000000,
    );
    _controller = controller;
    try {
      await controller.initialize();
      // Пока открывались — освободили или начали заново: этот запуск устарел.
      if (generation != _generation) throw StateError('camera start superseded');
      // Без этого первая запись на iOS стартует с задержкой (Android — ничего).
      if (!settings.mute) await controller.prepareForVideoRecording();
      await controller.startVideoRecording();
      if (generation != _generation) throw StateError('camera start superseded');
    } catch (_) {
      // Камера могла уже принадлежать следующему запуску — её не трогаем.
      if (identical(_controller, controller)) _controller = null;
      await _disposeQuietly(controller);
      rethrow;
    }
  }

  @override
  Future<String?> stop() async {
    final controller = _controller;
    if (controller == null || !controller.value.isRecordingVideo) return null;
    try {
      return (await controller.stopVideoRecording()).path;
    } catch (e, s) {
      // Сессия оборвалась без нас: файла нет.
      getIt.get<Logger>().handle(e, s, 'CameraVideoCapture.stop');
      return null;
    }
  }

  @override
  Future<void> release() async {
    _generation++;
    await _close();
  }

  /// Закрыть текущий контроллер, не меняя номер владельца.
  Future<void> _close() async {
    final controller = _controller;
    _controller = null;
    if (controller == null) return;
    if (controller.value.isRecordingVideo) {
      try {
        File((await controller.stopVideoRecording()).path).delete().ignore();
      } catch (e, s) {
        getIt.get<Logger>().handle(e, s, 'CameraVideoCapture.release.stop');
      }
    }
    await _disposeQuietly(controller);
  }

  static Future<void> _disposeQuietly(CameraController controller) async {
    try {
      await controller.dispose();
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'CameraVideoCapture.dispose');
    }
  }
}

/// Состояние записи видео-сообщения: [starting] — права и запуск камеры,
/// [recording] — палец на кнопке, [locked] — блокировка (пишется без пальца),
/// [preparing] — запись остановлена, файл приводится к квадрату,
/// [preview] — готовое видео ждёт отправки.
enum VideoRecordState { idle, starting, recording, locked, preparing, preview }

/// Записанное и не отправленное видео-сообщение: файл и форма.
class VideoMessagePreview {
  final PreparedVideo video;
  final models.VideoMessageShape shape;

  const VideoMessagePreview({required this.video, required this.shape});
}

/// Запись видео-сообщения (план 32). Жесты и тайминги — как у голосового
/// (`VoiceRecorder`): удержание пишет, отпускание отправляет (после подготовки
/// файла), влево — отмена, вверх — блокировка; короче [minDuration] —
/// отбрасывается с подсказкой, на [maxDuration] останавливается сама.
///
/// Пишет камерой с микрофоном ([VideoCapture]). Смена камеры или звука во
/// время записи не прерывает её: плагин не переключается на лету, запись
/// режется на клипы, а [prepareVideoMessage] их склеивает; таймер идёт по
/// записанному — на переключение не растёт.
///
/// Все операции идут по очереди: жест, переключение камеры и автостоп не
/// обгоняют друг друга. То, что должно сработать сразу (отмена закрывает
/// экран, не дожидаясь натива), меняет состояние синхронно, до первого await.
class VideoMessageRecorder extends ChangeNotifier with WidgetsBindingObserver {
  /// Готовое видео уходит в очередь отправки. Бросила — заготовка остаётся.
  final Future<void> Function(VideoMessagePreview preview) onSend;

  /// Нет права (микрофона или камеры); [permanently] — система больше не
  /// спросит, нужно вести в настройки.
  final Future<void> Function({required bool permanently, required bool camera}) onDenied;

  /// Форма нового видео-сообщения на этом устройстве и куда запомнить выбор.
  final models.VideoMessageShape Function() initialShape;
  final Future<void> Function(models.VideoMessageShape shape) saveShape;

  /// Можно ли начать запись; `null` — всегда можно (объясняет сам).
  final bool Function()? canStart;

  /// Можно ли отправить — как кнопке отправки текста (slow mode, флуд-лимит:
  /// кубит молча не поставит сообщение в очередь, и запись потерялась бы);
  /// `null` — всегда можно.
  final bool Function()? canSend;

  /// Видео-сообщение не записалось (камера не открылась, запись не остановилась
  /// или оборвалась, файл не подготовился) — пользователю нужно объяснить.
  final VoidCallback? onRecordFailed;

  /// Готовое видео не встало в очередь отправки ([onSend] бросила): заготовка
  /// остаётся, пользователь должен знать, что оно не ушло.
  final VoidCallback? onSendFailed;

  /// Отражать запись с фронтальной камеры: на Android плагин пишет её не
  /// зеркальной, а превью и снимок — зеркальные.
  final bool mirrorFrontCamera;

  final VideoCapture capture;

  VideoMessageRecorder({
    required this.onSend,
    required this.onDenied,
    required this.initialShape,
    required this.saveShape,
    this.canStart,
    this.canSend,
    this.onRecordFailed,
    this.onSendFailed,
    VideoCapture? capture,
    bool? mirrorFrontCamera,
  }) : capture = capture ?? CameraVideoCapture(),
       mirrorFrontCamera = mirrorFrontCamera ?? Platform.isAndroid {
    WidgetsBinding.instance.addObserver(this);
    front = _lastFront;
    mute = _lastMute;
    shape = initialShape();
  }

  /// Последние выбранные камера и звук — в памяти процесса: следующая запись
  /// в любом чате начинается с них.
  static bool _lastFront = true;
  static bool _lastMute = false;

  /// Отмена: вбок влево; блокировка: вверх (зоны голосового, без «Текста»).
  static bool cancelZone(Offset drag) => VoiceRecorder.cancelZone(drag, canDictate: false);
  static bool lockZone(Offset drag) => VoiceRecorder.lockZone(drag, canDictate: false);

  /// Короче — не отправляем, подсказываем «Удерживайте» (порог голосового).
  /// Не const: тесты укорачивают.
  @visibleForTesting
  static Duration minDuration = const Duration(milliseconds: 700);

  /// Дольше — запись останавливается сама (как в Telegram).
  @visibleForTesting
  static Duration maxDuration = const Duration(seconds: 60);

  /// Нативный вызов камеры не должен висеть вечно: открытие и старт записи
  /// занимают секунду-другую; не вернулся — сбой, камера освобождается.
  @visibleForTesting
  static Duration startTimeout = const Duration(seconds: 8);

  /// Остановка записи дописывает файл — дольше старта, но не вечно.
  @visibleForTesting
  static Duration stopTimeout = const Duration(seconds: 5);

  /// Тестам: права не спрашивать (плагина прав в тестах нет).
  @visibleForTesting
  static bool debugPermissionsGranted = false;

  /// Тестам: путь клипа без `path_provider`.
  @visibleForTesting
  static Future<String> Function()? debugNewPath;

  VideoRecordState state = VideoRecordState.idle;

  /// Запись вот-вот начнётся или идёт: экран записи открыт.
  bool get active => state == VideoRecordState.starting || state == VideoRecordState.recording || state == VideoRecordState.locked;
  bool get recording => state == VideoRecordState.recording || state == VideoRecordState.locked;
  bool get preparing => state == VideoRecordState.preparing;

  /// Экран записи видео открыт: камера пишет или файл готовится (заготовка —
  /// [preview] — отдельно).
  bool get onScreen => active || preparing;

  /// Занят: экран открыт или заготовка отправляется — новую запись не начнёт.
  bool get busy => onScreen || _sending != null;

  /// Записано (без пауз на переключение камеры): таймер экрана записи.
  Duration get elapsed => _before + (_clock.isRunning ? _clock.elapsed : Duration.zero);

  /// Смещение пальца от точки нажатия (влево/вверх).
  Offset drag = Offset.zero;

  /// Короткая запись — подсказка «Удерживайте, чтобы записать видео».
  bool holdHint = false;

  /// Фронтальная камера и звук; меняются кнопками экрана записи.
  bool front = true;
  bool mute = false;

  /// Форма видео-сообщения: с ней начинается запись, в сообщении — выбранная
  /// к моменту остановки.
  late models.VideoMessageShape shape;

  /// Доля подготовки файла 0..1 ([VideoRecordState.preparing]).
  double progress = 0;

  /// Живое превью камеры; `null` — камера не открыта.
  Widget? get cameraPreview => capture.aspectRatio == null ? null : capture.preview();

  VideoMessagePreview? _preview;

  /// Записанное и не отправленное видео-сообщение ([VideoRecordState.preview]).
  VideoMessagePreview? get preview => _preview;

  final _clock = Stopwatch();
  Duration _before = Duration.zero;
  Timer? _tick;
  Timer? _hintTimer;

  /// Клипы записи по порядку и недописанный; переключение камеры или звука
  /// закрывает текущий и заводит следующий.
  final _clips = <String>[];
  String? _clip;

  /// Писал ли хоть один клип задней камерой и хоть один со звуком — отражение
  /// и «без звука» у склейки общие для всех клипов.
  bool _backUsed = false;
  bool _soundUsed = false;

  bool _pressing = false;
  bool _releasedWhileStarting = false;
  bool _cancelledWhileStarting = false;

  /// Свернули приложение, пока открывалась камера: записи не начинать —
  /// палец уже не на кнопке.
  bool _interruptedWhileStarting = false;

  /// Остановка записи уже идёт (отпускание, автостоп, прерывание): повторное
  /// отпускание и «Отмена» до её конца — мимо.
  bool _finishing = false;

  /// «Отмена» во время подготовки файла: приготовленное стирается.
  bool _cancelling = false;

  /// Заготовка в полёте — `onSend` идёт: файл принадлежит сообщению.
  VideoMessagePreview? _sending;

  ChatVideoJob? _job;

  Future<void> _queue = Future<void>.value();
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Операции по очереди: [op] стартует после всех предыдущих.
  Future<T> _enqueue<T>(Future<T> Function() op) {
    final result = _queue.then((_) => op());
    _queue = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  /// Запись идёт: таймер экрана тикает, на [maxDuration] останавливается сама.
  void _startTick() {
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (recording && !_finishing && elapsed >= maxDuration) {
        _finishing = true;
        // Палец ещё на кнопке — уйдёт само; на «замке» — ждёт отправки.
        unawaited(_enqueue(() => _finish(send: state == VideoRecordState.recording)));
      }
      _notify();
    });
  }

  static Future<String> _newPath() async {
    final override = debugNewPath;
    if (override != null) return override();
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'chat_media'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return p.join(dir.path, 'video_${DateTime.now().microsecondsSinceEpoch}.mp4');
  }

  static void _deleteQuietly(String path) {
    File(path).delete().ignore();
  }

  static void _deletePrepared(PreparedVideo video) {
    _deleteQuietly(video.path);
    if (video.thumbPath.isNotEmpty) _deleteQuietly(video.thumbPath);
  }

  /// Права: сначала микрофон (как у голосового), затем камера. Отказ —
  /// [onDenied] (`camera` — какого именно права нет), запись не начинается.
  Future<bool> _allowed() async {
    if (debugPermissionsGranted) return true;
    final microphone = await Permission.microphone.status;
    if (!microphone.isGranted) {
      final result = await Permission.microphone.request();
      if (!result.isGranted) {
        await onDenied(permanently: result.isPermanentlyDenied, camera: false);
        return false;
      }
    }
    final camera = await Permission.camera.status;
    if (!camera.isGranted) {
      final result = await Permission.camera.request();
      if (!result.isGranted) {
        await onDenied(permanently: result.isPermanentlyDenied, camera: true);
        return false;
      }
    }
    return true;
  }

  /// Палец лёг на кнопку в видеорежиме. Отпущенный до конца запуска — короткий
  /// тап: запись (если началась) сразу заканчивается.
  Future<void> press() async {
    // Синхронно, до первого await: проверка права асинхронная, и вторым
    // пальцем по кнопке стартовали бы две записи.
    if (_pressing || active || preparing || _sending != null) return;
    _pressing = true;
    try {
      await _enqueue(_press);
    } finally {
      _pressing = false;
    }
  }

  Future<void> _press() async {
    if (active || preparing || _sending != null) return;
    if (canStart?.call() == false) return;
    // Новая запись заменяет заготовку: неотправленный файл больше не нужен.
    await discardPreview();
    if (_disposed) return;
    _releasedWhileStarting = false;
    _cancelledWhileStarting = false;
    _interruptedWhileStarting = false;
    _finishing = false;
    _cancelling = false;
    drag = Offset.zero;
    holdHint = false;
    state = VideoRecordState.starting;
    _notify();
    try {
      if (!await _allowed() || _disposed) {
        _reset();
        return;
      }
      // Звук только у одного: играющее видео-сообщение в ленте замолкает.
      await VoicePlayer.instance.stop();
      await VideoMessagePlayer.instance.stop();
      HapticFeedback.mediumImpact();
      await _startClip();
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VideoMessageRecorder.start');
      await _releaseCamera();
      await _discardClips();
      _reset();
      if (!_disposed) onRecordFailed?.call();
      return;
    }
    // Чат закрыли, пока запускалась.
    if (_disposed) {
      await _releaseCamera();
      await _discardClips();
      return;
    }
    // Уже внутри очереди (см. [_enqueue]): закончить запись напрямую, а не
    // через `release()`/`cancel()` — те ставят остановку в очередь за этим
    // запуском и ждут её.
    if (_cancelledWhileStarting || _interruptedWhileStarting) {
      // Отмена или свёрнутое приложение, пока открывалась камера: записанного
      // нет — всё выбросить, запись не начинается.
      _reset();
      await _discardRecording();
      return;
    }
    _before = Duration.zero;
    _clock
      ..reset()
      ..start();
    _startTick();
    state = VideoRecordState.recording;
    _notify();
    if (_releasedWhileStarting) await _finish(send: true);
  }

  /// Открыть камеру с текущими камерой и звуком, начать клип.
  Future<void> _startClip() async {
    final settings = VideoCaptureSettings(front: front, mute: mute);
    final path = await _newPath();
    _clip = path;
    _backUsed = _backUsed || !settings.front;
    _soundUsed = _soundUsed || !settings.mute;
    try {
      // Запуск, не успевший в тайм-аут, продолжается нативно: его поздняя
      // ошибка никому не адресована (устаревший захват закрывает свою камеру
      // сам) — не считать её необработанной.
      final starting = capture.start(path, settings);
      starting.ignore();
      await starting.timeout(startTimeout);
    } on TimeoutException {
      getIt.get<Logger>().warning('VideoMessageRecorder.start did not return within $startTimeout');
      await _releaseCamera();
      _clip = null;
      _deleteQuietly(path);
      throw TimeoutException('camera start', startTimeout);
    } catch (_) {
      _clip = null;
      _deleteQuietly(path);
      rethrow;
    }
    _notify();
  }

  /// Закончить текущий клип и закрыть камеру: путь к файлу или `null` — клип
  /// не удался. Записанное до него остаётся.
  Future<String?> _closeClip() async {
    final clip = _clip;
    _clip = null;
    String? path;
    if (clip != null) {
      try {
        path = await capture.stop().timeout(stopTimeout);
      } on TimeoutException {
        getIt.get<Logger>().warning('VideoMessageRecorder.stop did not return within $stopTimeout');
      } catch (e, s) {
        getIt.get<Logger>().handle(e, s, 'VideoMessageRecorder.stop');
      }
      if (path == null || path.isEmpty) {
        _deleteQuietly(clip);
        path = null;
      } else {
        _clips.add(path);
      }
    }
    await _releaseCamera();
    return path;
  }

  Future<void> _releaseCamera() async {
    try {
      await capture.release();
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VideoMessageRecorder.release');
    }
    _notify();
  }

  Future<void> _discardClips() async {
    final clips = [..._clips, ?_clip];
    _clips.clear();
    _clip = null;
    for (final clip in clips) {
      _deleteQuietly(clip);
    }
  }

  /// Палец двигается: вбок влево — отмена, вверх — блокировка.
  void move(Offset delta) {
    if (state != VideoRecordState.recording || _finishing) return;
    drag = Offset(math.min(0, drag.dx + delta.dx), math.min(0, drag.dy + delta.dy));
    if (cancelZone(drag)) {
      HapticFeedback.lightImpact();
      unawaited(cancel());
      return;
    }
    if (lockZone(drag)) {
      HapticFeedback.mediumImpact();
      state = VideoRecordState.locked;
      drag = Offset.zero;
    }
    _notify();
  }

  /// Палец отпущен: запись (не на «замке») закончить и отправить; на «замке»
  /// пишет дальше.
  Future<void> release() async {
    if (state == VideoRecordState.starting) {
      _releasedWhileStarting = true;
      return;
    }
    if (state != VideoRecordState.recording || _finishing) return;
    // Синхронно, до первого await: повторное отпускание и «Отмена» вслед не
    // запускают вторую остановку.
    _finishing = true;
    await _enqueue(() => _finish(send: true));
  }

  /// Тап по кругу со стрелкой на «замке»: закончить и отправить.
  Future<void> send() async {
    if (state != VideoRecordState.locked || _finishing) return;
    _finishing = true;
    await _enqueue(() => _finish(send: true));
  }

  /// Отмена: записи — стереть и закрыть экран сразу; подготовки — прервать;
  /// заготовки — удалить.
  Future<void> cancel() async {
    if (state == VideoRecordState.starting) {
      _cancelledWhileStarting = true;
      return;
    }
    if (preparing) {
      _cancelling = true;
      unawaited(_job?.cancel());
      return;
    }
    if (state == VideoRecordState.preview) return discardPreview();
    if (!recording || _finishing) return;
    // Синхронно, до первого await: экран закрывается, а отпускание,
    // последовавшее за свайпом влево, не превращает отменённое в отправку.
    _reset();
    await _enqueue(_discardRecording);
  }

  /// Стереть запись и закрыть камеру — когда состояние уже сброшено
  /// ([_reset]) или слушателей нет (чат закрыли).
  Future<void> _discardRecording() async {
    await _releaseCamera();
    await _discardClips();
  }

  /// Закончить запись: остановить клип и разобрать записанное.
  Future<void> _finish({required bool send}) async {
    if (!recording) return;
    final duration = elapsed;
    _clock.stop();
    _tick?.cancel();
    _notify();
    // Последний клип не остановился — запись неполная: отправлять самому
    // нельзя, записанное остаётся заготовкой.
    final last = await _closeClip();
    await _complete(send: send && last != null, duration: duration);
  }

  /// Клипы остановлены ([duration] — сколько записано): слишком короткая или
  /// пустая запись — сброс, иначе — подготовка файла и отправка ([send]) или
  /// заготовка.
  Future<void> _complete({required bool send, required Duration duration}) async {
    if (duration < minDuration) {
      await _discardClips();
      _reset();
      _showHint();
      return;
    }
    if (_clips.isEmpty) {
      // Запись оборвалась, не оставив файла.
      _reset();
      if (!_disposed) onRecordFailed?.call();
      return;
    }
    state = VideoRecordState.preparing;
    progress = 0;
    _notify();
    final job = _job = ChatVideoJob();
    PreparedVideo? prepared;
    var cancelled = false;
    try {
      prepared = await prepareVideoMessage(
        _clips,
        // Отражение у склейки одно на все клипы: запись со сменой камеры
        // уходит неотражённой, как в Telegram.
        mirror: !_backUsed && mirrorFrontCamera,
        // Хотя бы один клип со звуком — звук оставляем (остальное — тишина).
        mute: !_soundUsed,
        job: job,
        onProgress: (value) {
          progress = value;
          _notify();
        },
      );
    } on ChatVideoCancelled {
      // «Отмена» во время подготовки.
      cancelled = true;
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VideoMessageRecorder.prepare');
    } finally {
      _job = null;
    }
    await _discardClips();
    cancelled = cancelled || _cancelling;
    if (_disposed || cancelled) {
      // Чат закрыли, пока готовили, или отменили: файл не нужен.
      if (prepared != null) _deletePrepared(prepared);
      if (!_disposed) _reset();
      return;
    }
    if (prepared == null) {
      _reset();
      onRecordFailed?.call();
      return;
    }
    final message = VideoMessagePreview(video: prepared, shape: shape);
    if (!send || canSend?.call() == false) {
      _keepPreview(message);
      return;
    }
    await _send(message);
  }

  /// Заготовка не отправлена: остаётся, можно отправить или удалить.
  void _keepPreview(VideoMessagePreview message) {
    _preview = message;
    _reset(state: VideoRecordState.preview);
    HapticFeedback.lightImpact();
  }

  /// Отправить заготовку. Снимается, только когда сообщение встало в очередь:
  /// не вышло — остаётся, можно повторить или удалить.
  Future<void> _send(VideoMessagePreview message) async {
    _sending = message;
    try {
      await onSend(message);
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VideoMessageRecorder.send');
      // Чат уже закрыт — заготовку показывать некому.
      if (_disposed) {
        _deletePrepared(message.video);
      } else {
        _keepPreview(message);
        onSendFailed?.call();
      }
      return;
    } finally {
      if (identical(_sending, message)) _sending = null;
    }
    if (identical(_preview, message)) _preview = null;
    _reset();
    // Сообщение держит свою копию файла (outbox) — заготовку стереть, иначе
    // готовые файлы копятся во временном каталоге.
    _deletePrepared(message.video);
  }

  /// Отправить заготовку кнопкой «Отправить».
  Future<void> sendPreview() async {
    final preview = _preview;
    // Нажатие на кнопку уже идёт: заготовку вот-вот сменит новая запись.
    if (preview == null || _sending != null || _pressing || canSend?.call() == false) return;
    HapticFeedback.lightImpact();
    await _enqueue(() => _send(preview));
  }

  /// Убрать заготовку и стереть файл.
  Future<void> discardPreview() async {
    final preview = _preview;
    if (preview == null || _sending != null) return;
    _preview = null;
    _reset();
    _deletePrepared(preview.video);
  }

  /// Сменить камеру: во время записи — новым клипом, иначе — со следующей.
  Future<void> flipCamera() async {
    front = !front;
    _lastFront = front;
    _notify();
    if (recording && !_finishing) await _enqueue(_cut);
  }

  /// Выключить / включить звук: во время записи — новым клипом, иначе — со
  /// следующей.
  Future<void> toggleMute() async {
    mute = !mute;
    _lastMute = mute;
    _notify();
    if (recording && !_finishing) await _enqueue(_cut);
  }

  /// Смена камеры или звука посреди записи: текущий клип закончить, следующий
  /// писать с новыми настройками. Таймер стоит, пока переключается камера.
  /// Следующий клип не начался — записанное остаётся заготовкой.
  Future<void> _cut() async {
    if (!recording) return;
    final recorded = elapsed;
    _clock
      ..stop()
      ..reset();
    _before = recorded;
    final clip = await _closeClip();
    if (clip == null) {
      // Клип перед переключением не остановился: запись неполная — новым
      // клипом не продолжаем, записанное остаётся заготовкой.
      getIt.get<Logger>().warning('VideoMessageRecorder.cut: the clip before the switch is lost');
      await _complete(send: false, duration: recorded);
      return;
    }
    try {
      await _startClip();
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VideoMessageRecorder.cut');
      await _complete(send: false, duration: recorded);
      return;
    }
    // Пока переключались — отменили или отпустили: их операции уже в очереди.
    if (recording) _clock.start();
    _notify();
  }

  /// Прерывание записи (свернули приложение, звонок, камера занята другой
  /// программой): записанное не короче [minDuration] остаётся заготовкой.
  void _interrupted() {
    // Камера ещё открывается: записанного нет — когда откроется, всё
    // выбросить (палец уже не на кнопке, запись в фоне не переживёт).
    if (state == VideoRecordState.starting) _interruptedWhileStarting = true;
    if (!recording || _finishing) return;
    _finishing = true;
    unawaited(_enqueue(() => _finish(send: false)));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Сессия камеры обрывается на фоне — запись не переживёт. Только уход с
    // экрана: `inactive` бывает и при системном диалоге права, и при шторке.
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) _interrupted();
  }

  /// Форма меняется сразу и в превью; запоминается на устройстве.
  void setShape(models.VideoMessageShape value) {
    if (value == shape) return;
    shape = value;
    unawaited(saveShape(value));
    _notify();
  }

  void _reset({VideoRecordState state = VideoRecordState.idle}) {
    _tick?.cancel();
    _clock
      ..stop()
      ..reset();
    _before = Duration.zero;
    _finishing = false;
    _cancelling = false;
    _backUsed = false;
    _soundUsed = false;
    progress = 0;
    drag = Offset.zero;
    this.state = state;
    _notify();
  }

  void _showHint() {
    holdHint = true;
    _notify();
    _hintTimer?.cancel();
    _hintTimer = Timer(const Duration(milliseconds: 1600), () {
      holdHint = false;
      _notify();
    });
  }

  /// Тестам: забытые камера и звук — как в свежем процессе.
  @visibleForTesting
  static void debugReset() {
    _lastFront = true;
    _lastMute = false;
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    final wasActive = active;
    // Синхронно, пока нотификации живы: сброс не откладывается за dispose().
    _reset();
    _disposed = true;
    final preview = _preview;
    if (wasActive) {
      // Идущую запись отменить; недописанный клип сотрётся вместе с ней.
      unawaited(_enqueue(_discardRecording));
    } else if (preview != null && !identical(preview, _sending)) {
      // Заготовку, которую никто не отправляет, — стереть. Готовящийся файл
      // сотрёт закончившаяся операция (увидит `_disposed`).
      _deletePrepared(preview.video);
    }
    super.dispose();
  }
}
