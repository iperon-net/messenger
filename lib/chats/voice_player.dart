import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;

import '../di.dart';
import '../logger.dart';
import '../models.dart' as models;
import '../repositories.dart';

/// Фабрика движка воспроизведения (в тестах — фейк вместо [AudioPlayer]).
typedef AudioPlayerFactory = AudioPlayer Function();

/// Сохранение скорости (в приложении — `settingsDevice`); в тестах подменяют.
typedef RatePersister = Future<void> Function(double rate);

/// Отчёт об ошибке (в приложении — `Logger.handle`); в тестах подменяют.
typedef ErrorReporter = void Function(Object error, StackTrace stackTrace, String context);

/// Проигрывание голосовых: одно на всё приложение (новое останавливает
/// предыдущее), пузыри слушают [VoicePlayer.instance] и рисуют прогресс.
///
/// В демо у голосовых из истории нет файла — тогда проигрывание имитируется
/// таймером (прогресс идёт, звука нет).
///
/// Скорость прослушивания — настройка устройства
/// (docs/plans/08-voice-playback-speed.md): тап по бейджу в пузыре идёт по
/// [voicePlaybackRates] по кругу, [setRate] применяет её к движку на ходу и
/// сохраняет, [seedRate] восстанавливает при старте приложения.
class VoicePlayer extends ChangeNotifier {
  /// [createPlayer] — фабрика движка; [persistRate] — сохранение скорости;
  /// [reportError] — отчёт об ошибке. По умолчанию — производственные.
  VoicePlayer({AudioPlayerFactory? createPlayer, RatePersister? persistRate, ErrorReporter? reportError})
    : _createPlayer = createPlayer ?? AudioPlayer.new,
      _persistRate = persistRate ?? _defaultPersistRate,
      _reportError = reportError ?? _defaultReportError;

  /// Единственный на приложение плеер; в тестах подменяют экземпляром
  /// с инъекциями.
  static VoicePlayer instance = VoicePlayer();

  /// Скорости прослушивания голосовых, по возрастанию.
  static const voicePlaybackRates = models.SettingsDeviceModel.voicePlaybackRates;

  static Future<void> _defaultPersistRate(double rate) => getIt.get<DeviceRepositories>().settingsDevice.setVoicePlaybackRate(rate);

  static void _defaultReportError(Object error, StackTrace stackTrace, String context) =>
      getIt.get<Logger>().handle(error, stackTrace, context);

  final AudioPlayerFactory _createPlayer;
  final RatePersister _persistRate;
  final ErrorReporter _reportError;

  AudioPlayer? _player;
  Timer? _fake;

  /// Сообщение, которое играет или стоит на паузе; `null` — ничего.
  String? currentID;
  bool playing = false;
  Duration position = Duration.zero;
  Duration total = Duration.zero;

  /// Текущая скорость прослушивания; всегда из [voicePlaybackRates].
  double rate = 1.0;

  /// Следующая скорость по кругу (тап по бейджу): 1 → 1,25 → … → 3 → 1.
  double nextRate() {
    for (final value in voicePlaybackRates) {
      if (value > rate) return value;
    }
    return voicePlaybackRates.first;
  }

  /// Восстановление сохранённой скорости при старте приложения: без записи в
  /// хранилище и без уведомлений (подписчиков ещё нет).
  void seedRate(double value) {
    rate = models.SettingsDeviceModel.nearestVoicePlaybackRate(value);
  }

  /// Смена скорости (тап по бейджу / пункт меню): к движку на ходу,
  /// подписчикам — перерисовать бейджи, в хранилище — для следующего запуска.
  Future<void> setRate(double value) async {
    final clamped = models.SettingsDeviceModel.nearestVoicePlaybackRate(value);
    if (clamped == rate) return;
    rate = clamped;
    notifyListeners();
    if (_fake == null) await _applyRateToEngine();
    await _persist();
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

  /// Тап по кнопке в пузыре: играть / пауза / продолжить.
  Future<void> toggle(models.Message message) async {
    if (message.id == currentID) {
      return playing ? pause() : resume();
    }
    await stop();
    currentID = message.id;
    total = Duration(seconds: message.duration);
    position = Duration.zero;
    playing = true;
    notifyListeners();
    _started.add(message);
    if (message.localPath.isEmpty || !File(message.localPath).existsSync()) {
      _startFake();
      return;
    }
    final player = _player ??= _create();
    // Скорость — до старта: платформы на паузе только запоминают её, поэтому
    // воспроизведение начинается сразу с нужной, без рывка на 1×.
    await _applyRateToEngine();
    await player.play(DeviceFileSource(message.localPath));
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
    if (id != currentID) return;
    position = total * fraction.clamp(0.0, 1.0);
    notifyListeners();
    if (_fake == null) await _player?.seek(position);
  }

  Future<void> stop() async {
    _fake?.cancel();
    _fake = null;
    final wasActive = currentID != null;
    currentID = null;
    playing = false;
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
  /// списка и повтор до 1×; принятая становится [rate]: бейдж и хранилище
  /// показывают её, а не заказанную. Откат сохраняет сама.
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
          await _persist();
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

  Future<void> _persist() async {
    try {
      await _persistRate(rate);
    } catch (e, s) {
      _reportError(e, s, 'VoicePlayer.persistRate');
    }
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
