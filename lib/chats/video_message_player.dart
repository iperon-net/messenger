import 'dart:async';
import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import '../di.dart';
import '../logger.dart';
import '../models.dart' as models;
import 'voice_player.dart';

/// Фабрика движка воспроизведения (в приложении — [VideoPlayerEngine], в
/// тестах — фейк).
typedef VideoEngineFactory = VideoEngine Function(String path);

/// Отчёт об ошибке (в приложении — `Logger.handle`); в тестах подменяют.
typedef VideoErrorReporter = void Function(Object error, StackTrace stackTrace, String context);

/// Файл видео-сообщения, которого ещё нет в кэше: скачивание вне очереди
/// автозагрузки (тап по пузырю раньше, чем дошла очередь). Как у голосового
/// (`VoicePlayer.loadFile`): путь; пусто — не получилось; `null` — файла нет и
/// не будет (демо).
typedef VideoFileLoader = Future<String?> Function(models.Message message);

/// Движок воспроизведения одного файла — всё, что плееру нужно от
/// `VideoPlayerController`. Играет один раз: цикла нет, конец сообщает
/// [onEnded].
abstract class VideoEngine {
  /// Вызывается один раз, когда файл доиграл до конца.
  VoidCallback? onEnded;

  Future<void> initialize();
  Future<void> play();
  Future<void> pause();

  /// Позиция воспроизведения; [resume] доигравшего начинается с неё.
  Future<void> seek(Duration position);
  Future<void> setVolume(double volume);
  Future<void> dispose();

  /// Кадры видео (текстура); строить только после [initialize]. Виджет с
  /// собственным внутренним размером: в пузыре он вписывается `BoxFit.cover`
  /// и без размера не рисуется вовсе (`VideoPlayer` — `AspectRatio`, в
  /// `FittedBox` без ограничений он размерится в 0×0 — 0.0.722 давала только
  /// звук).
  Widget get view;
}

/// `video_player`: файл; звук вперемешку с чужой музыкой (короткий ролик не
/// глушит её). Без воспроизведения в фоне — свёрнутое приложение плеер
/// останавливает сам.
class VideoPlayerEngine implements VideoEngine {
  final VideoPlayerController _controller;

  @override
  VoidCallback? onEnded;

  /// Конец уже доложен [onEnded]: уведомления контроллера после конца
  /// продолжают приходить (позиция стоит на длительности).
  bool _reportedEnd = false;

  VideoPlayerEngine(String path)
    : _controller = VideoPlayerController.file(File(path), videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true)) {
    _controller.addListener(_listenEnd);
  }

  void _listenEnd() {
    if (_reportedEnd || onEnded == null) return;
    final value = _controller.value;
    if (!value.isInitialized || value.isPlaying || value.isBuffering || value.duration <= Duration.zero) return;
    if (value.position < value.duration) return;
    _reportedEnd = true;
    onEnded!();
  }

  @override
  Future<void> initialize() => _controller.initialize();

  @override
  Future<void> play() {
    // Повтор доигравшего — конец считаем заново.
    _reportedEnd = false;
    return _controller.play();
  }

  @override
  Future<void> pause() => _controller.pause();

  @override
  Future<void> seek(Duration position) {
    _reportedEnd = false;
    return _controller.seekTo(position);
  }

  @override
  Future<void> setVolume(double volume) => _controller.setVolume(volume);

  @override
  Future<void> dispose() {
    _controller.removeListener(_listenEnd);
    return _controller.dispose();
  }

  @override
  Widget get view =>
      // Файл квадратный (транскодер, 480×480): коробка с размером, внутри
      // которой `VideoPlayer`-AspectRatio не останется без размера.
      SizedBox.square(dimension: 480, child: VideoPlayer(_controller));
}

/// Пузырь видео-сообщения, построенный в ленте. Плеер выбирает из якорей
/// ближайший к центру списка и спрашивает у них видимость.
abstract class VideoMessageAnchor {
  models.Message get message;

  /// Файл видео в кэше; `null` — ещё не скачан.
  String? get localPath;

  /// Расстояние от центра пузыря до центра списка; `null` — пузырь не на
  /// экране: за краем списка или чат перекрыт другим экраном.
  double? viewportDistance();
}

/// Проигрывание видео-сообщений в пузырях (план 32): один плеер на всё
/// приложение, пузыри слушают [VideoMessagePlayer.instance].
///
/// Когда чат на экране и прокрутка стоит, без звука и по кругу играет одно
/// видео-сообщение — ближайшее к центру списка из скачанных. Нажатие — звук,
/// повторное — пауза, следующее — продолжить; выбранное нажатием играет, пока
/// на экране, и не уступает беззвучной смене. Звук только у одного: голосовое
/// и видео-сообщение останавливают друг друга. Ушли с экрана, закрыли чат,
/// свернули приложение, начали запись — остановка.
///
/// Видимость считается по `RenderBox` зарегистрированных пузырей ([register])
/// относительно списка: после прокрутки и перестройки списка ([update]) и раз
/// в секунду ([select]) — экран мог вернуться поверх чата или список меняет
/// высоту без перестройки.
///
/// В демо файла нет — пузырь показывает обложку, нажатие ничего не делает.
class VideoMessagePlayer extends ChangeNotifier with WidgetsBindingObserver {
  /// [createEngine] — фабрика движка; [reportError] — отчёт об ошибке. По
  /// умолчанию — производственные.
  VideoMessagePlayer({VideoEngineFactory? createEngine, VideoErrorReporter? reportError, this.loadFile})
    : _createEngine = createEngine ?? VideoPlayerEngine.new,
      _reportError = reportError ?? _defaultReportError;

  /// Единственный на приложение плеер; в тестах подменяют экземпляром
  /// с инъекциями.
  static VideoMessagePlayer instance = VideoMessagePlayer();

  /// Как часто пересчитывается видимость без внешнего повода.
  static const reselectInterval = Duration(seconds: 1);

  static void _defaultReportError(Object error, StackTrace stackTrace, String context) =>
      getIt.get<Logger>().handle(error, stackTrace, context);

  final VideoEngineFactory _createEngine;
  final VideoErrorReporter _reportError;

  /// Файл вне очереди автозагрузки (см. [VideoFileLoader]); ставит cubit
  /// открытого чата.
  VideoFileLoader? loadFile;

  final _anchors = <VideoMessageAnchor>[];
  VideoEngine? _engine;
  Timer? _reselect;
  bool _scheduled = false;

  /// `dispose` уже был: отложенный пересчёт ничего не делает.
  bool _disposed = false;

  /// Номер запроса: каждый запуск и [stop] начинают новый — ждавший файл
  /// ([_playWhenLoaded]) или инициализацию движка видит устаревший и молча
  /// выходит.
  int _ticket = 0;

  /// Сообщение, которое играет или стоит на паузе; `null` — ничего.
  String? currentID;

  /// Движок текущего готов: пузырь показывает кадры (до этого — обложку).
  bool _ready = false;
  bool _sound = false;
  bool _paused = false;

  /// Файл текущего ещё качается (тап раньше автозагрузки).
  bool _loading = false;

  /// Текущее доиграло до конца (цикла нет): стоит на последнем кадре, тап —
  /// повтор (беззвучное — сначала и со звуком).
  bool _ended = false;

  /// Выбранное нажатием: играет, пока на экране, беззвучная смена его не
  /// трогает.
  String? _pinned;

  /// Автозапуск выключен (пишется голосовое или видео-сообщение).
  bool _suspended = false;

  /// Приложение свёрнуто.
  bool _backgrounded = false;

  /// Файл не открылся (битый): автозапуск его больше не берёт, нажатие —
  /// пробует снова.
  final _broken = <String>{};

  bool get ready => _ready;

  /// Звук текущего включён.
  bool get sound => _sound;

  /// Текущее на паузе.
  bool get paused => _paused;

  /// Текущий ещё качается.
  bool get loading => _loading;

  bool isCurrent(String id) => id == currentID;

  /// Кадры текущего ([id]) или `null`, пока их нет (пузырь показывает
  /// обложку).
  Widget? viewOf(String id) => _ready && id == currentID ? _engine?.view : null;

  /// Пока `true`, ничего не запускается, играющее останавливается. Ставит чат
  /// на время записи голосового или видео-сообщения; сброс — сразу пересчитать,
  /// что играть.
  set suspended(bool value) {
    if (value == _suspended) return;
    _suspended = value;
    if (value) {
      unawaited(stop());
    } else {
      update();
    }
  }

  /// Пузырь построен в ленте.
  void register(VideoMessageAnchor anchor) {
    _anchors.add(anchor);
    // Жизнь приложения и видимость без повода отслеживаются, только пока на
    // экране есть видео-сообщения (и только из кода виджетов — нужен готовый
    // `WidgetsBinding`).
    if (_anchors.length == 1) {
      WidgetsBinding.instance.addObserver(this);
      _reselect = Timer.periodic(reselectInterval, (_) => select());
    }
    update();
  }

  /// Пузырь ушёл из дерева.
  void unregister(VideoMessageAnchor anchor) {
    if (_anchors.remove(anchor) && _anchors.isEmpty) {
      WidgetsBinding.instance.removeObserver(this);
      _reselect?.cancel();
      _reselect = null;
    }
    update();
  }

  /// Видимость могла измениться: прокрутка закончилась, список перестроился.
  /// Пересчёт — после кадра, когда геометрия уже новая. Между кадрами
  /// (прокрутка встала, запись кончилась) кадр для этого запрашивается —
  /// иначе пересчёт ждал бы первого попавшегося кадра.
  void update() {
    if (_scheduled || _disposed) return;
    _scheduled = true;
    final binding = SchedulerBinding.instance;
    binding.addPostFrameCallback((_) {
      _scheduled = false;
      // Плеер освободили, пока ждали кадра.
      if (!_disposed) select();
    });
    // Внутри кадра (пузырь строится или уходит из дерева) — после него и так.
    if (binding.schedulerPhase == SchedulerPhase.idle) binding.scheduleFrame();
  }

  /// Что играть сейчас (см. класс).
  void select() {
    if (_suspended || _backgrounded) {
      if (currentID != null) unawaited(stop());
      return;
    }
    // Выбранное нажатием играет, пока видно. То же сообщение может быть в
    // двух списках (закреплённые поверх чата) — виден хотя бы один.
    VideoMessageAnchor? pick;
    if (_pinned case final pinned?) {
      for (final anchor in _anchors) {
        if (anchor.message.id == pinned && anchor.viewportDistance() != null) pick = anchor;
      }
      if (pick == null) _pinned = null;
    }
    if (pick == null) {
      var distance = double.infinity;
      for (final anchor in _anchors) {
        if (_broken.contains(anchor.message.id)) continue;
        // Сначала видимость (геометрия), файл (обращение к диску) — только у видимых.
        final d = anchor.viewportDistance();
        if (d == null || d >= distance) continue;
        if (anchor.localPath == null) continue;
        distance = d;
        pick = anchor;
      }
    }
    if (pick == null) {
      if (currentID != null) unawaited(stop());
      return;
    }
    final id = pick.message.id;
    if (id == currentID) return;
    unawaited(_start(id, pick.localPath!, sound: false));
  }

  /// Нажатие по пузырю: беззвучное — со звуком, со звуком — пауза, пауза —
  /// продолжить, не играет — начать со звуком. `false` — включить не удалось
  /// (файл не скачался или битый): ничего не играет.
  Future<bool> toggle(models.Message message) async {
    final id = message.id;
    if (id == currentID) {
      if (_loading) return true;
      if (_sound) {
        // Со звуком: играет — пауза, стоит — продолжить (доигравшее — сначала).
        if (_paused) {
          await resume();
        } else {
          await pause();
        }
      } else {
        // Беззвучное (авто-проигрывание, возможно доигравшее): включить звук,
        // доигравшее — повторить с начала.
        await _enableSound();
        if (_paused) await resume();
      }
      return true;
    }
    _broken.remove(id);
    String? path;
    for (final anchor in _anchors) {
      if (anchor.message.id == id) path ??= anchor.localPath;
    }
    if (path != null) return _start(id, path, sound: true);
    if (loadFile case final load?) return _playWhenLoaded(message, load, ++_ticket);
    return true; // файла нет и не будет (демо)
  }

  /// Открыть [path] сообщения [id]. Нажатие ([sound]) выбирает сообщение.
  /// Пока файл открывается, запрос могут обогнать ([stop], другое сообщение):
  /// устаревший движок освобождается, ни разу не заиграв.
  Future<bool> _start(String id, String path, {required bool sound}) async {
    final ticket = ++_ticket;
    _pinned = sound ? id : null;
    _current(id, sound: sound);
    final previous = _engine;
    _engine = null;
    if (sound) await VoicePlayer.instance.stop();
    await previous?.dispose();
    if (ticket != _ticket) return false;
    final engine = _createEngine(path);
    engine.onEnded = () => _onEnded(id, ticket);
    try {
      await engine.initialize();
      if (ticket != _ticket) {
        await engine.dispose();
        return false;
      }
      // Стартует молча: звук включается ниже, когда нажатия уже видят движок.
      await engine.setVolume(0);
    } catch (e, s) {
      engine.dispose().ignore();
      _reportError(e, s, 'VideoMessagePlayer.initialize');
      if (ticket == _ticket) {
        _broken.add(id);
        await stop();
      }
      return false;
    }
    if (ticket != _ticket) {
      await engine.dispose();
      return false;
    }
    _engine = engine;
    _ready = true;
    notifyListeners();
    try {
      await engine.play();
      // Состояние могло измениться, пока открывалось (нажатие — звук или пауза):
      // движок подгоняется под него.
      if (ticket == _ticket) {
        await engine.setVolume(_sound ? 1 : 0);
        if (_paused) await engine.pause();
      }
    } catch (e, s) {
      if (ticket != _ticket) return false; // остановили параллельно — ошибки не его
      _reportError(e, s, 'VideoMessagePlayer.play');
      await stop();
      return false;
    }
    return ticket == _ticket;
  }

  void _current(String id, {required bool sound, bool loading = false}) {
    currentID = id;
    _ready = false;
    _paused = false;
    _ended = false;
    _sound = sound;
    _loading = loading;
    notifyListeners();
  }

  /// Текущее доиграло: стоит на последнем кадре в паузе, у беззвучного тап
  /// включает звук и повторяет.
  void _onEnded(String id, int ticket) {
    if (_disposed || ticket != _ticket || id != currentID || _loading) return;
    _paused = true;
    _ended = true;
    notifyListeners();
  }

  /// Файла ещё нет (тап раньше автозагрузки): качаем вне очереди ([load]) и
  /// начинаем, как только готов. Прежнее замолкает сразу, не ждёт загрузки.
  /// Пока качали, включили другое или остановили ([stop]) — номер запроса
  /// ([ticket]) устарел, не начинаем.
  Future<bool> _playWhenLoaded(models.Message message, VideoFileLoader load, int ticket) async {
    final id = message.id;
    _pinned = id;
    _current(id, sound: true, loading: true);
    final previous = _engine;
    _engine = null;
    // Звук только у одного.
    await VoicePlayer.instance.stop();
    await previous?.dispose();
    if (ticket != _ticket) return true;
    String? path;
    try {
      path = await load(message);
    } catch (e, s) {
      _reportError(e, s, 'VideoMessagePlayer.loadFile');
      path = '';
    }
    if (ticket != _ticket) return true;
    _loading = false;
    if (path == null) {
      // Файла нет и не будет (демо).
      await stop();
      return true;
    }
    if (path.isEmpty || !File(path).existsSync()) {
      await stop();
      return false;
    }
    return _start(id, path, sound: true);
  }

  Future<void> _enableSound() async {
    _sound = true;
    _pinned = currentID;
    notifyListeners();
    // Звук только у одного.
    await VoicePlayer.instance.stop();
    await _engine?.setVolume(1);
  }

  Future<void> pause() {
    _paused = true;
    notifyListeners();
    return _engine?.pause() ?? Future.value();
  }

  Future<void> resume() async {
    _paused = false;
    if (_ended) {
      // Доигравшее — повтор с начала.
      _ended = false;
      await _engine?.seek(Duration.zero);
    }
    notifyListeners();
    return _engine?.play() ?? Future.value();
  }

  Future<void> stop() async {
    final wasActive = currentID != null;
    _ticket++;
    _pinned = null;
    currentID = null;
    _ready = false;
    _sound = false;
    _paused = false;
    _ended = false;
    _loading = false;
    final engine = _engine;
    _engine = null;
    if (wasActive) notifyListeners();
    await engine?.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      if (_backgrounded) return;
      _backgrounded = true;
      unawaited(stop());
    } else if (state == AppLifecycleState.resumed) {
      _backgrounded = false;
      update();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _reselect?.cancel();
    if (_anchors.isNotEmpty) WidgetsBinding.instance.removeObserver(this);
    unawaited(_engine?.dispose() ?? Future<void>.value());
    super.dispose();
  }
}
