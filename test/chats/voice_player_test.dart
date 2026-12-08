import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_player.dart';
import 'package:messenger/models.dart' as models;

import '../support/fake_audio_player.dart';

// VoicePlayer: скорость (docs/plans/08-voice-playback-speed.md) — стартовая
// из настройки и временная на ходу (тап по бейджу не сохраняется); тап по ещё
// не скачанному голосовому ждёт файл, а не ведёт прогресс без звука.
void main() {
  late Directory dir;
  late File file;
  late FakePlayer fake;
  late VoicePlayer player;
  final errors = <String>[];

  VoicePlayer rebuild({Set<double> reject = const {}}) {
    fake = FakePlayer(reject: reject);
    return VoicePlayer(createPlayer: () => fake, reportError: (e, s, c) => errors.add(c));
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
    errors.clear();
    player = rebuild();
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
    // Ничего не играет — движок не трогаем.
    expect(fake.calls, isEmpty);
  });

  test('новое голосовое стартует со стартовой скорости из настройки', () async {
    player.startRate = 2.0;
    await player.toggle(message(path: file.path));
    expect(fake.calls, ['rate:2.0', 'play']);
  });

  test('смена скорости во время воспроизведения — сразу к движку', () async {
    await player.toggle(message(path: file.path));
    fake.calls.clear();
    await player.setRate(3.0);
    expect(fake.calls, ['rate:3.0']);
    expect(player.rate, 3.0);
  });

  test('следующее голосовое — снова со стартовой, бейджевая скорость не сохраняется', () async {
    await player.toggle(message(path: file.path, id: 'm1'));
    await player.setRate(3.0);
    fake.calls.clear();
    await player.toggle(message(path: file.path, id: 'm2'));
    expect(fake.calls, ['stop', 'rate:1.0', 'play']);
    expect(player.rate, 1.0);
  });

  test('движок отвергает скорость — шаг на ближайшую младшую до принятой', () async {
    player = rebuild(reject: {3.0, 2.5});
    player.startRate = 3.0;
    await player.toggle(message(path: file.path));
    // 3× и 2,5× платформа отвергла, приняла 2×.
    expect(fake.calls, ['rate:3.0', 'rate:2.5', 'rate:2.0', 'play']);
    expect(player.rate, 2.0);
    expect(errors, hasLength(2));
    // Следующее голосовое — снова со стартовой 3× (и снова откат до 2×).
    fake.calls.clear();
    await player.toggle(message(path: file.path, id: 'm2'));
    expect(fake.calls, ['stop', 'rate:3.0', 'rate:2.5', 'rate:2.0', 'play']);
    expect(player.rate, 2.0);
  });

  testWidgets('демо без файла: прогресс идёт со скоростью', (tester) async {
    final demo = VoicePlayer(createPlayer: () => fake, reportError: (e, s, c) {});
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

  testWidgets('загрузчик вернул null (демо) — имитация, как без загрузчика', (tester) async {
    player.loadFile = (_) async => null;
    unawaited(player.toggle(message()));
    await tester.pump();
    await tester.pump(); // ответ загрузчика — ещё микрозадача
    expect(player.loading, isFalse);
    expect(player.playing, isTrue);
    await tester.pump(const Duration(seconds: 5));
    expect(player.position, const Duration(seconds: 5));
    expect(fake.calls, isEmpty);
    await player.stop();
  });

  test('перемотка и остановка работают как раньше; скорость живёт до следующего голосового', () async {
    player.startRate = 2.0;
    await player.toggle(message(path: file.path, duration: 60));
    await player.seek('m1', 0.5);
    expect(player.position, const Duration(seconds: 30));
    await player.stop();
    expect(player.currentID, isNull);
    expect(player.rate, 2.0);
  });

  test('startRate прижимает неизвестное значение к ближайшему', () {
    player.startRate = 2.37;
    expect(player.startRate, 2.5);
    player.startRate = 9;
    expect(player.startRate, 3.0);
    player.startRate = 0.1;
    expect(player.startRate, 1.0);
  });

  group('тап по ещё не скачанному голосовому', () {
    testWidgets('ждёт файл и включает, как только готов', (tester) async {
      final ready = Completer<String?>();
      player.loadFile = (_) => ready.future;
      final started = <String>[];
      player.started.listen((m) => started.add(m.id));
      var done = false;
      final pending = player.toggle(message()).then((ok) => done = ok);
      await tester.pump();
      // Ждёт: не играет, прогресс не идёт, движок не трогает.
      expect(player.loading, isTrue);
      expect(player.playing, isFalse);
      expect(player.currentID, 'm1');
      expect(started, isEmpty);
      await tester.pump(const Duration(seconds: 5));
      expect(player.position, Duration.zero);
      expect(fake.calls, isEmpty);
      ready.complete(file.path);
      await tester.pump();
      await pending;
      expect(done, isTrue);
      expect(player.loading, isFalse);
      expect(player.playing, isTrue);
      expect(fake.calls, ['rate:1.0', 'play']);
      expect(started, ['m1']);
    });

    test('пока ждёт — стартовая скорость из настройки', () async {
      final ready = Completer<String?>();
      player.loadFile = (_) => ready.future;
      player.startRate = 1.5;
      final pending = player.toggle(message());
      await Future<void>.delayed(Duration.zero);
      ready.complete(file.path);
      await pending;
      expect(fake.calls, ['rate:1.5', 'play']);
    });

    test('файл не скачался — ничего не играет, тап сообщает об ошибке', () async {
      player.loadFile = (_) async => '';
      expect(await player.toggle(message()), isFalse);
      expect(player.currentID, isNull);
      expect(player.playing, isFalse);
      expect(player.loading, isFalse);
      expect(fake.calls, isEmpty);
    });

    test('загрузчик упал — как неудача, ошибка ушла в отчёт', () async {
      player.loadFile = (_) async => throw StateError('cdn');
      expect(await player.toggle(message()), isFalse);
      expect(player.currentID, isNull);
      expect(fake.calls, isEmpty);
      expect(errors, ['VoicePlayer.loadFile']);
    });

    test('пока качали, ушли из чата — не начинается', () async {
      final ready = Completer<String?>();
      player.loadFile = (_) => ready.future;
      final pending = player.toggle(message());
      await Future<void>.delayed(Duration.zero);
      await player.stop();
      ready.complete(file.path);
      expect(await pending, isTrue);
      expect(player.currentID, isNull);
      expect(player.playing, isFalse);
      expect(fake.calls, isEmpty);
    });

    test('пока качали, включили другое голосовое — скачавшееся не начинается', () async {
      final ready = Completer<String?>();
      player.loadFile = (m) => m.id == 'm1' ? ready.future : Future.value(file.path);
      final pending = player.toggle(message(id: 'm1'));
      await Future<void>.delayed(Duration.zero);
      expect(await player.toggle(message(id: 'm2')), isTrue);
      ready.complete(file.path);
      expect(await pending, isTrue);
      expect(player.currentID, 'm2');
      expect(fake.calls, ['rate:1.0', 'play']);
    });

    test('пока качали, остановили и тапнули то же заново — играет только свежий запрос', () async {
      final first = Completer<String?>();
      final second = Completer<String?>();
      var calls = 0;
      player.loadFile = (_) => (++calls == 1 ? first : second).future;
      final pending1 = player.toggle(message());
      await Future<void>.delayed(Duration.zero);
      await player.stop();
      final pending2 = player.toggle(message());
      await Future<void>.delayed(Duration.zero);
      first.complete(file.path);
      expect(await pending1, isTrue);
      // Первый запрос устарел: ждём всё ещё второй.
      expect(player.loading, isTrue);
      expect(player.playing, isFalse);
      second.complete(file.path);
      expect(await pending2, isTrue);
      expect(player.loading, isFalse);
      expect(player.playing, isTrue);
      expect(fake.calls, ['rate:1.0', 'play']);
    });

    test('повторный тап во время загрузки ничего не меняет', () async {
      final ready = Completer<String?>();
      var calls = 0;
      player.loadFile = (_) {
        calls++;
        return ready.future;
      };
      final pending = player.toggle(message());
      await Future<void>.delayed(Duration.zero);
      expect(await player.toggle(message()), isTrue);
      expect(calls, 1);
      expect(player.loading, isTrue);
      expect(player.playing, isFalse);
      ready.complete(file.path);
      expect(await pending, isTrue);
      expect(fake.calls, ['rate:1.0', 'play']);
    });

    test('перемотка по волне во время загрузки не сдвигает прогресс', () async {
      final ready = Completer<String?>();
      player.loadFile = (_) => ready.future;
      final pending = player.toggle(message());
      await Future<void>.delayed(Duration.zero);
      await player.seek('m1', 0.5);
      expect(player.position, Duration.zero);
      await player.stop();
      ready.complete('');
      expect(await pending, isTrue);
    });
  });
}
