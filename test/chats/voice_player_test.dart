import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_player.dart';
import 'package:messenger/models.dart' as models;

/// Фейк движка: вызовы пишутся в порядке поступления, выбранные скорости
/// «отвергает» (как часть Android-устройств на 2,5× и 3×).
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

// VoicePlayer: скорость (docs/plans/08-voice-playback-speed.md) — перебор,
// применение к движку до play и на ходу, демо-таймер, откат при отказе.
void main() {
  late Directory dir;
  late File file;
  late FakePlayer fake;
  late VoicePlayer player;
  final persisted = <double>[];
  final errors = <String>[];

  VoicePlayer rebuild({Set<double> reject = const {}}) {
    fake = FakePlayer(reject: reject);
    return VoicePlayer(createPlayer: () => fake, persistRate: (rate) async => persisted.add(rate), reportError: (e, s, c) => errors.add(c));
  }

  models.Message message({String path = '', int duration = 60, String id = 'm1'}) => models.Message(
    id: id,
    chatID: 'c1',
    kind: models.MessageKind.voice,
    date: DateTime(2026, 11, 29, 12),
    duration: duration,
    localPath: path,
  );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('voice_player_test');
    file = File('${dir.path}/voice.m4a');
    await file.writeAsBytes(List<int>.filled(16, 1));
    persisted.clear();
    errors.clear();
    player = rebuild();
    player.seedRate(1.0);
  });

  tearDown(() async {
    await player.stop();
    await dir.delete(recursive: true);
  });

  test('тап по бейджу: перебор по кругу 1 → 1,25 → … → 3 → 1', () async {
    const expected = [1.25, 1.5, 1.75, 2.0, 2.5, 3.0, 1.0];
    for (final value in expected) {
      await player.setRate(player.nextRate());
      expect(player.rate, value);
    }
    expect(persisted, expected);
    // Ничего не играет — движок не трогаем.
    expect(fake.calls, isEmpty);
  });

  test('скорость применяется к движку до play', () async {
    await player.setRate(2.0);
    expect(persisted, [2.0]);
    expect(fake.calls, isEmpty);
    await player.toggle(message(path: file.path));
    expect(fake.calls, ['rate:2.0', 'play']);
  });

  test('смена скорости во время воспроизведения — сразу к движку', () async {
    await player.toggle(message(path: file.path));
    fake.calls.clear();
    await player.setRate(3.0);
    expect(fake.calls, ['rate:3.0']);
    expect(player.rate, 3.0);
    expect(persisted.last, 3.0);
  });

  test('движок отвергает скорость — шаг на ближайшую младшую до принятой', () async {
    player = rebuild(reject: {3.0, 2.5});
    player.seedRate(3.0);
    await player.toggle(message(path: file.path));
    // 3× и 2,5× платформа отвергла, приняла 2×.
    expect(fake.calls, ['rate:3.0', 'rate:2.5', 'rate:2.0', 'play']);
    expect(player.rate, 2.0);
    expect(persisted, [2.0]);
    expect(errors, hasLength(2));
    // Следующее голосовое стартует сразу на принятой скорости.
    fake.calls.clear();
    await player.toggle(message(path: file.path, id: 'm2'));
    expect(fake.calls, ['stop', 'rate:2.0', 'play']);
    expect(persisted, [2.0]);
  });

  testWidgets('демо без файла: прогресс идёт со скоростью', (tester) async {
    final demo = VoicePlayer(createPlayer: () => fake, persistRate: (_) async {}, reportError: (e, s, c) {});
    demo.seedRate(1.0);
    unawaited(demo.toggle(message(duration: 60)));
    await tester.pump(); // прогнать микрозадачи toggle
    expect(demo.playing, isTrue);
    await tester.pump(const Duration(seconds: 5));
    expect(demo.position, const Duration(seconds: 5));
    await demo.setRate(2.0);
    await tester.pump(const Duration(seconds: 5));
    // 5 с на 1× плюс 5 с на 2×.
    expect(demo.position, const Duration(seconds: 15));
    expect(demo.rate, 2.0);
    await demo.stop();
  });

  test('перемотка и остановка работают как раньше; скорость переживает stop', () async {
    player.seedRate(2.0);
    await player.toggle(message(path: file.path, duration: 60));
    await player.seek('m1', 0.5);
    expect(player.position, const Duration(seconds: 30));
    await player.stop();
    expect(player.currentID, isNull);
    expect(player.rate, 2.0);
    // seedRate не пишет в хранилище; старт и стоп тоже.
    expect(persisted, isEmpty);
  });

  test('seedRate прижимает неизвестное значение к ближайшему', () {
    player.seedRate(2.37);
    expect(player.rate, 2.5);
    player.seedRate(9);
    expect(player.rate, 3.0);
    player.seedRate(0.1);
    expect(player.rate, 1.0);
  });
}
