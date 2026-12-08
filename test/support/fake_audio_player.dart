import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show PlatformException;

/// Фейк движка воспроизведения: вызовы пишутся в порядке поступления,
/// выбранные скорости «отвергает» (как часть Android-устройств на 2,5× и 3×).
class FakePlayer implements AudioPlayer {
  FakePlayer({this.reject = const {}});

  final Set<double> reject;

  /// Вызовы по порядку: 'rate:2.0', 'play', 'pause', 'seek'…
  final List<String> calls = [];

  PlayerState _state = PlayerState.stopped;

  @override
  Future<void> play(Source source, {double? volume, double? balance, AudioContext? ctx, Duration? position, PlayerMode? mode}) async {
    calls.add('play');
  }

  @override
  Future<void> setPlaybackRate(double playbackRate) async {
    calls.add('rate:$playbackRate');
    if (reject.contains(playbackRate)) {
      throw PlatformException(code: 'AndroidAudioError', message: 'playback speed $playbackRate is not supported');
    }
  }

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> seek(Duration position) async => calls.add('seek');

  @override
  PlayerState get state => _state;

  @override
  set state(PlayerState value) => _state = value;

  @override
  Stream<Duration> get onPositionChanged => const Stream.empty();

  @override
  Stream<Duration> get onDurationChanged => const Stream.empty();

  @override
  Stream<void> get onPlayerComplete => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
