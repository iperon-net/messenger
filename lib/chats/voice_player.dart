import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;

import '../di.dart';
import '../logger.dart';
import '../models.dart' as models;
import 'video_message_player.dart';

/// Фабрика движка воспроизведения (в тестах — фейк вместо [AudioPlayer]).
typedef AudioPlayerFactory = AudioPlayer Function();

/// Отчёт об ошибке (в приложении — `Logger.handle`); в тестах подменяют.
typedef ErrorReporter = void Function(Object error, StackTrace stackTrace, String context);

/// Файл голосового, которого ещё нет в кэше: скачивание вне очереди
/// автозагрузки (тап по пузырю раньше, чем дошла очередь). Путь к файлу; пусто
/// — не получилось (нет сети, файла больше нет); `null` — файла нет и не будет
/// (демо): воспроизведение имитируется.
typedef VoiceFileLoader = Future<String?> Function(models.Message message);

/// Проигрывание голосовых: одно на всё приложение (новое останавливает
/// предыдущее), пузыри слушают [VoicePlayer.instance] и рисуют прогресс.
///
/// В демо у голосовых из истории нет файла — тогда проигрывание имитируется
/// таймером (прогресс идёт, звука нет). В настоящих чатах файл должен успеть
/// скачаться: пока его нет, тап ждёт ([loadFile]) и включает готовое.
///
/// Скорость (docs/plans/08-voice-playback-speed.md): каждое голосовое
/// стартует со [startRate] — настройки устройства «Данные и память → Скорость
/// голосовых»; тап по бейджу ([setRate]) ускоряет только текущее
/// воспроизведение и настройку не меняет.
class VoicePlayer extends ChangeNotifier {
  /// [createPlayer] — фабрика движка; [reportError] — отчёт об ошибке.
  /// По умолчанию — производственные.
  VoicePlayer({AudioPlayerFactory? createPlayer, ErrorReporter? reportError})
    : _createPlayer = createPlayer ?? AudioPlayer.new,
      _reportError = reportError ?? _defaultReportError;

  /// Единственный на приложение плеер; в тестах подменяют экземпляром
  /// с инъекциями.
  static VoicePlayer instance = VoicePlayer();

  /// Скорости прослушивания голосовых, по возрастанию.
  static const voicePlaybackRates = models.SettingsDeviceModel.voicePlaybackRates;

  static void _defaultReportError(Object error, StackTrace stackTrace, String context) =>
      getIt.get<Logger>().handle(error, stackTrace, context);

  final AudioPlayerFactory _createPlayer;
  final ErrorReporter _reportError;

  AudioPlayer? _player;
  Timer? _fake;

  /// Номер запроса на воспроизведение: каждый тап и [stop] начинают новый —
  /// ждавший файл ([_playWhenLoaded]) видит устаревший и молча выходит.
  int _ticket = 0;

  /// Файл голосового вне очереди автозагрузки (см. [VoiceFileLoader]); `null`
  /// — файла нет и не будет (демо). Ставит cubit открытого чата.
  VoiceFileLoader? loadFile;

  /// Сообщение, которое играет или стоит на паузе; `null` — ничего.
  String? currentID;
  bool playing = false;

  /// Файл текущего голосового ещё качается (тап по нему раньше автозагрузки):
  /// включим, как только готов.
  bool loading = false;
  Duration position = Duration.zero;
  Duration total = Duration.zero;

  double _startRate = 1.0;

  /// Стартовая скорость новых голосовых — настройка устройства; меняют
  /// извне (`CommonCubit.initialization` и экран настроек). Всегда из
  /// [voicePlaybackRates].
  double get startRate => _startRate;
  set startRate(double value) => _startRate = models.SettingsDeviceModel.nearestVoicePlaybackRate(value);

  /// Скорость текущего воспроизведения; всегда из [voicePlaybackRates].
  /// На новом голосовом сбрасывается в [startRate].
  double rate = 1.0;

  /// Следующая скорость по кругу (тап по бейджу): 1 → 1,25 → … → 3 → 1.
  double nextRate() {
    for (final value in voicePlaybackRates) {
      if (value > rate) return value;
    }
    return voicePlaybackRates.first;
  }

  /// Смена скорости текущего воспроизведения (тап по бейджу / пункт меню):
  /// к движку на ходу, подписчикам — перерисовать бейдж. Стартовую настройку
  /// не трогает — она меняется только на экране настроек.
  Future<void> setRate(double value) async {
    final clamped = models.SettingsDeviceModel.nearestVoicePlaybackRate(value);
    if (clamped == rate) return;
    rate = clamped;
    notifyListeners();
    if (_fake == null) await _applyRateToEngine();
  }

  /// Доля проигранного у сообщения [id] (0, если оно не текущее).
  double progressOf(String id) {
    if (id != currentID || total <= Duration.zero) return 0;
    return (position.inMicroseconds / total.inMicroseconds).clamp(0.0, 1.0);
  }

  bool isPlaying(String id) => playing && id == currentID;

  final _started = StreamController<models.Message>.broadcast();

  /// Начало проигрывания голосового (не продолжение после паузы) — окно чата
  /// отмечает входящее прослушанным.
  Stream<models.Message> get started => _started.stream;

  /// Тап по кнопке в пузыре: играть / пауза / продолжить. `false` — включить
  /// не удалось (файл не скачался): ничего не играет.
  Future<bool> toggle(models.Message message) async {
    if (message.id == currentID) {
      // Ждём файл: повторный тап не начинает заново.
      if (loading) return true;
      if (playing) {
        await pause();
      } else {
        await resume();
      }
      return true;
    }
    await stop();
    // Звук только у одного: видео-сообщение в пузыре замолкает (план 32).
    await VideoMessagePlayer.instance.stop();
    currentID = message.id;
    total = Duration(seconds: message.duration);
    position = Duration.zero;
    // Новое голосовое — со стартовой скорости из настройки.
    rate = startRate;
    final path = message.localPath;
    if (path.isNotEmpty && File(path).existsSync()) {
      await _start(message, path);
    } else if (loadFile case final load?) {
      return _playWhenLoaded(message, load, _ticket);
    } else {
      _imitate(message);
    }
    return true;
  }

  /// Демо: файла нет — имитация (прогресс ведёт таймер).
  void _imitate(models.Message message) {
    playing = true;
    notifyListeners();
    _started.add(message);
    _startFake();
  }

  /// Начать воспроизведение готового файла [path].
  Future<void> _start(models.Message message, String path) async {
    playing = true;
    notifyListeners();
    _started.add(message);
    final player = _player ??= _create();
    // Скорость — до старта: платформы на паузе только запоминают её, поэтому
    // воспроизведение начинается сразу с нужной, без рывка на 1×.
    await _applyRateToEngine();
    await player.play(DeviceFileSource(path));
  }

  /// Файла ещё нет (тап по голосовому раньше автозагрузки): качаем вне
  /// очереди ([load]) и начинаем, как только готов. Пока качали, включили
  /// другое, то же заново или остановили ([stop]) — номер запроса
  /// ([ticket]) устарел, не начинаем: тап обработан.
  Future<bool> _playWhenLoaded(models.Message message, VoiceFileLoader load, int ticket) async {
    loading = true;
    notifyListeners();
    String? path;
    try {
      path = await load(message);
    } catch (e, s) {
      _reportError(e, s, 'VoicePlayer.loadFile');
      path = '';
    }
    if (ticket != _ticket) return true;
    loading = false;
    if (path == null) {
      // Файла нет и не будет (демо).
      _imitate(message);
      return true;
    }
    if (path.isEmpty || !File(path).existsSync()) {
      await stop();
      return false;
    }
    await _start(message, path);
    return true;
  }

  Future<void> pause() async {
    playing = false;
    _fake?.cancel();
    notifyListeners();
    await _player?.pause();
  }

  Future<void> resume() async {
    if (currentID == null) return;
    playing = true;
    notifyListeners();
    if (_player?.state == PlayerState.paused) {
      await _player!.resume();
    } else {
      _startFake();
    }
  }

  /// Тап/протяжка по волне текущего голосового — перемотка на долю [fraction].
  Future<void> seek(String id, double fraction) async {
    if (id != currentID || loading) return;
    position = total * fraction.clamp(0.0, 1.0);
    notifyListeners();
    if (_fake == null) await _player?.seek(position);
  }

  Future<void> stop() async {
    _ticket++;
    _fake?.cancel();
    _fake = null;
    final wasActive = currentID != null;
    currentID = null;
    playing = false;
    loading = false;
    position = Duration.zero;
    if (wasActive) notifyListeners();
    await _player?.stop();
  }

  AudioPlayer _create() {
    final player = _createPlayer();
    player.onPositionChanged.listen((value) {
      position = value;
      notifyListeners();
    });
    player.onDurationChanged.listen((value) {
      if (value > Duration.zero) total = value;
    });
    player.onPlayerComplete.listen((_) => stop());
    return player;
  }

  /// Применяет [rate] к движку. Платформа может скорость отвергнуть (часть
  /// Android-устройств на 2,5× и 3×) — тогда шаг на ближайшую младшую из
  /// списка и повтор до 1×; принятая становится [rate]: бейдж показывает её,
  /// а не заказанную.
  Future<void> _applyRateToEngine() async {
    final player = _player;
    if (player == null) return;
    final requested = rate;
    var target = requested;
    while (true) {
      try {
        await player.setPlaybackRate(target);
        if (target != requested) {
          rate = target;
          notifyListeners();
        }
        return;
      } on PlatformException catch (e, s) {
        _reportError(e, s, 'VoicePlayer.setPlaybackRate($target)');
        final lower = _nearestLower(target);
        if (lower == target) rethrow; // отвергнута и 1× — дело не в скорости
        target = lower;
      }
    }
  }

  /// Ближайшая младшая скорость из списка; ниже 1× нет — возвращаем как есть.
  double _nearestLower(double value) {
    double? lower;
    for (final rate in voicePlaybackRates) {
      if (rate < value && (lower == null || rate > lower)) lower = rate;
    }
    return lower ?? value;
  }

  void _startFake() {
    _fake?.cancel();
    const tick = Duration(milliseconds: 50);
    _fake = Timer.periodic(tick, (_) {
      // Демо/файл отсутствует: звук не играет, но прогресс идёт с выбранной
      // скоростью — как у настоящего плеера.
      position += tick * rate;
      if (position >= total) {
        stop();
      } else {
        notifyListeners();
      }
    });
  }
}
