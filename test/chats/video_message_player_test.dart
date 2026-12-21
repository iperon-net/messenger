import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/video_message_player.dart';
import 'package:messenger/chats/voice_player.dart';
import 'package:messenger/models.dart' as models;

import '../support/fake_audio_player.dart';

// План 32 (видео-сообщения), шаг 9: плеер — беззвучное авто-проигрывание
// ближайшего к центру списка, по одному за раз, звук по нажатию, взаимная
// остановка с `VoicePlayer`, остановка при уходе с экрана, записи и
// сворачивании; тап раньше автозагрузки ждёт файл.

/// Прогнать микрозадачи запуска (инициализация, параметры движка).
Future<void> settle() => Future<void>.delayed(Duration.zero);

models.Message message(String id, {String path = ''}) => models.Message(
  id: id,
  chatID: 'c1',
  kind: models.MessageKind.videoMessage,
  date: DateTime(2026, 12, 21, 12),
  duration: 4,
  localPath: path,
);

/// Фейк движка: пишет состояние; [gate] держит инициализацию, [fail] —
/// файл не открывается.
class FakeEngine implements VideoEngine {
  static final all = <FakeEngine>[];

  /// Следующий движок не откроет файл.
  static bool failNext = false;

  /// Следующий движок откроется, когда тест отпустит ([gate]).
  static Completer<void>? gateNext;

  FakeEngine(this.path) {
    fail = failNext;
    failNext = false;
    gate = gateNext;
    gateNext = null;
    all.add(this);
  }

  final String path;
  Completer<void>? gate;
  late final bool fail;
  bool initialized = false;
  bool playing = false;
  Duration position = Duration.zero;
  bool disposed = false;
  double volume = -1;

  @override
  VoidCallback? onEnded;

  @override
  Future<void> initialize() async {
    if (gate case final gate?) await gate.future;
    if (fail) throw StateError('broken file');
    initialized = true;
  }

  @override
  Future<void> play() async => playing = true;

  @override
  Future<void> pause() async => playing = false;

  @override
  Future<void> seek(Duration value) async => position = value;

  /// Файл доиграл до конца.
  void end() => onEnded?.call();

  @override
  Future<void> setVolume(double value) async => volume = value;

  @override
  Future<void> dispose() async {
    disposed = true;
    playing = false;
  }

  @override
  Widget get view => SizedBox(key: ValueKey('frames:$path'));
}

/// Движки, которые ещё не освобождены.
List<FakeEngine> liveEngines() => [
  for (final e in FakeEngine.all)
    if (!e.disposed) e,
];

/// Пузырь на экране: [distance] до центра списка (`null` — за экраном),
/// [file] — файл уже в кэше.
class Anchor implements VideoMessageAnchor {
  Anchor(this.message, {this.distance, this.file = true});

  @override
  final models.Message message;
  double? distance;
  bool file;

  @override
  String? get localPath => file ? '/cache/${message.id}.mp4' : null;

  @override
  double? viewportDistance() => distance;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late File file;
  late VideoMessagePlayer player;
  late VoicePlayer voice;
  late FakePlayer audio;
  final errors = <String>[];
  final oldVideo = VideoMessagePlayer.instance;
  final oldVoice = VoicePlayer.instance;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('video_message_player_test');
    file = File('${dir.path}/video.mp4');
    await file.writeAsBytes(List<int>.filled(16, 1));
    FakeEngine.all.clear();
    FakeEngine.failNext = false;
    FakeEngine.gateNext = null;
    errors.clear();
    audio = FakePlayer();
    voice = VoicePlayer(createPlayer: () => audio, reportError: (e, s, c) {});
    player = VideoMessagePlayer(createEngine: FakeEngine.new, reportError: (e, s, c) => errors.add(c));
    VideoMessagePlayer.instance = player;
    VoicePlayer.instance = voice;
  });

  tearDown(() async {
    await player.stop();
    await voice.stop();
    player.dispose();
    VideoMessagePlayer.instance = oldVideo;
    VoicePlayer.instance = oldVoice;
    await dir.delete(recursive: true);
  });

  models.Message voiceMessage() => models.Message(
    id: 'v1',
    chatID: 'c1',
    kind: models.MessageKind.voice,
    date: DateTime(2026, 12, 21, 12),
    duration: 5,
    localPath: file.path,
  );

  test('без звука играет ближайший к центру из скачанных; без файла и за экраном — нет', () async {
    final a = Anchor(message('a'), distance: 300);
    final b = Anchor(message('b'), distance: 20);
    final c = Anchor(message('c'));
    final d = Anchor(message('d'), distance: 5, file: false);
    for (final anchor in [a, b, c, d]) {
      player.register(anchor);
    }
    player.select();
    await settle();

    expect(player.currentID, 'b');
    final engine = FakeEngine.all.single;
    expect(engine.path, '/cache/b.mp4');
    expect(engine.initialized, isTrue);
    expect(engine.playing, isTrue);
    expect(engine.volume, 0);
    expect(player.sound, isFalse);
    expect(player.paused, isFalse);
    expect(player.viewOf('b'), isA<SizedBox>());
    expect(player.viewOf('a'), isNull);
  });

  test('доиграло до конца — пауза на последнем кадре; тап беззвучного — звук и сначала', () async {
    final a = Anchor(message('a'), distance: 10);
    player.register(a);
    player.select();
    await settle();
    final engine = FakeEngine.all.single;
    expect(player.paused, isFalse);

    engine.end();
    expect(player.paused, isTrue);
    expect(player.sound, isFalse);

    await player.toggle(a.message);
    expect(player.sound, isTrue);
    expect(player.paused, isFalse);
    expect(engine.position, Duration.zero);
    expect(engine.playing, isTrue);
    expect(engine.volume, 1);
  });

  test('доигравшее со звуком: тап — повтор с начала, ещё тап — пауза', () async {
    final a = Anchor(message('a'), distance: 10);
    player.register(a);
    player.select();
    await settle();
    final engine = FakeEngine.all.single;
    await player.toggle(a.message); // звук
    expect(player.sound, isTrue);

    engine.end();
    expect(player.paused, isTrue);
    await player.toggle(a.message);
    expect(engine.position, Duration.zero);
    expect(player.paused, isFalse);
    await player.toggle(a.message);
    expect(player.paused, isTrue);
  });

  test('конец устаревшего движка и после остановки — мимо', () async {
    final a = Anchor(message('a'), distance: 10);
    final b = Anchor(message('b'), distance: 5);
    player
      ..register(a)
      ..register(b);
    player.select();
    await settle();
    final engine = FakeEngine.all.first;
    await player.stop();
    engine.end();
    expect(player.currentID, isNull);
    expect(player.paused, isFalse);
  });

  test('по одному за раз: ближайшее сменилось — прежний движок освобождён', () async {
    final a = Anchor(message('a'), distance: 300);
    final b = Anchor(message('b'), distance: 20);
    player
      ..register(a)
      ..register(b);
    player.select();
    await settle();
    final first = FakeEngine.all.single;

    a.distance = 10;
    player.select();
    await settle();

    expect(player.currentID, 'a');
    expect(first.disposed, isTrue);
    expect(liveEngines().single.path, '/cache/a.mp4');
    expect(liveEngines().single.volume, 0);
  });

  test('выбранное нажатием играет, пока на экране, и беззвучная смена его не трогает', () async {
    final a = Anchor(message('a'), distance: 300);
    final b = Anchor(message('b'), distance: 20);
    player
      ..register(a)
      ..register(b);
    player.select();
    await settle();
    expect(await player.toggle(message('b')), isTrue);
    final chosen = FakeEngine.all.single;
    expect(chosen.volume, 1);

    // Другое стало ближе к центру — выбранное продолжает.
    a.distance = 1;
    player.select();
    await settle();
    expect(player.currentID, 'b');
    expect(FakeEngine.all, hasLength(1));
    expect(chosen.disposed, isFalse);

    // Выбранное уехало — беззвучно играет оставшееся.
    b.distance = null;
    player.select();
    await settle();
    expect(player.currentID, 'a');
    expect(chosen.disposed, isTrue);
    expect(liveEngines().single.volume, 0);
  });

  test('нажатие: звук → пауза → продолжить', () async {
    player.register(Anchor(message('a'), distance: 10));
    player.select();
    await settle();
    final engine = FakeEngine.all.single;

    expect(await player.toggle(message('a')), isTrue);
    expect(player.sound, isTrue);
    expect(engine.volume, 1);
    expect(engine.playing, isTrue);

    await player.toggle(message('a'));
    expect(player.paused, isTrue);
    expect(engine.playing, isFalse);

    await player.toggle(message('a'));
    expect(player.paused, isFalse);
    expect(engine.playing, isTrue);
    expect(player.sound, isTrue);
    expect(player.viewOf('a'), isNotNull);
  });

  test('нажатие по не играющему включает со звуком и останавливает голосовое', () async {
    await voice.toggle(voiceMessage());
    expect(voice.currentID, 'v1');
    player.register(Anchor(message('a'), distance: 400));

    expect(await player.toggle(message('a')), isTrue);
    expect(player.currentID, 'a');
    expect(player.sound, isTrue);
    expect(FakeEngine.all.single.volume, 1);
    expect(voice.currentID, isNull);
  });

  test('голосовое останавливает видео-сообщение; беззвучное голосовое не глушит', () async {
    player.register(Anchor(message('a'), distance: 10));
    player.select();
    await settle();

    await voice.toggle(voiceMessage());
    expect(player.currentID, isNull);
    expect(FakeEngine.all.single.disposed, isTrue);

    // Прокрутка/перестройка — снова беззвучно; голосовое играет.
    player.select();
    await settle();
    expect(player.currentID, 'a');
    expect(voice.currentID, 'v1');

    // Звук видео-сообщения — голосовое останавливается.
    await player.toggle(message('a'));
    expect(voice.currentID, isNull);
    expect(player.sound, isTrue);
  });

  test('ушёл с экрана — остановка', () async {
    final a = Anchor(message('a'), distance: 10);
    player.register(a);
    player.select();
    await settle();
    expect(player.currentID, 'a');

    a.distance = null;
    player.select();
    await settle();
    expect(player.currentID, isNull);
    expect(FakeEngine.all.single.disposed, isTrue);
    expect(player.viewOf('a'), isNull);
  });

  test('закрыли чат (пузыри ушли из дерева) — остановка', () async {
    final a = Anchor(message('a'), distance: 10);
    final b = Anchor(message('b'), distance: 200);
    player
      ..register(a)
      ..register(b);
    player.select();
    await settle();

    player
      ..unregister(a)
      ..unregister(b);
    player.select();
    await settle();
    expect(player.currentID, isNull);
    expect(liveEngines(), isEmpty);
  });

  testWidgets('свернули приложение — остановка, вернулись — играет снова', (tester) async {
    // До конца теста якорь снимается: таймер пересчёта не должен остаться.
    final a = Anchor(message('a'), distance: 10);
    player.register(a);
    addTearDown(() => player.unregister(a));
    // Регистрация пересчитывает видимость после кадра.
    await tester.pump();
    expect(player.currentID, 'a');
    final engine = FakeEngine.all.single;

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(player.currentID, isNull);
    expect(engine.disposed, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(player.currentID, 'a');
    expect(liveEngines().single.playing, isTrue);
    expect(liveEngines().single.volume, 0);
  });

  testWidgets('пока пишется голосовое или видео-сообщение — ничего не играет', (tester) async {
    final a = Anchor(message('a'), distance: 10);
    player.register(a);
    addTearDown(() => player.unregister(a));
    player.suspended = true;
    await tester.pump();
    expect(player.currentID, isNull);
    expect(FakeEngine.all, isEmpty);

    player.suspended = false;
    await tester.pump();
    expect(player.currentID, 'a');
    final engine = FakeEngine.all.single;

    player.suspended = true;
    await tester.pump();
    expect(player.currentID, isNull);
    expect(engine.disposed, isTrue);
  });

  test('тап раньше автозагрузки: ждёт файл и включает со звуком; повторный тап не начинает заново', () async {
    final gate = Completer<String?>();
    player.loadFile = (_) => gate.future;
    player.register(Anchor(message('a'), distance: 5, file: false));

    final run = player.toggle(message('a'));
    await settle();
    expect(player.currentID, 'a');
    expect(player.loading, isTrue);
    expect(player.viewOf('a'), isNull);

    expect(await player.toggle(message('a')), isTrue);
    gate.complete(file.path);
    expect(await run, isTrue);

    expect(player.loading, isFalse);
    expect(FakeEngine.all.single.volume, 1);
    expect(player.sound, isTrue);
  });

  test('пока качали, остановили — не включается', () async {
    final gate = Completer<String?>();
    player.loadFile = (_) => gate.future;
    player.register(Anchor(message('a'), distance: 5, file: false));

    final run = player.toggle(message('a'));
    await settle();
    await player.stop();
    gate.complete(file.path);

    expect(await run, isTrue);
    expect(player.currentID, isNull);
    expect(FakeEngine.all, isEmpty);
  });

  test('не скачалось (нет сети) — false, ничего не играет', () async {
    player.loadFile = (_) async => '';
    player.register(Anchor(message('a'), distance: 5, file: false));

    expect(await player.toggle(message('a')), isFalse);
    expect(player.currentID, isNull);
    expect(FakeEngine.all, isEmpty);
  });

  test('демо: файла нет и не будет — нажатие ничего не делает', () async {
    final anchor = Anchor(message('a'), distance: 5, file: false);
    player.register(anchor);
    player.loadFile = (_) async => null;
    expect(await player.toggle(message('a')), isTrue);
    player.loadFile = null;
    expect(await player.toggle(message('a')), isTrue);
    expect(player.currentID, isNull);
    expect(FakeEngine.all, isEmpty);
  });

  test('битый файл: ошибка и остановка, автозапуск его не берёт, нажатие пробует снова', () async {
    player
      ..register(Anchor(message('a'), distance: 10))
      ..register(Anchor(message('b'), distance: 20));
    FakeEngine.failNext = true;

    player.select();
    await settle();
    expect(player.currentID, isNull);
    expect(errors, ['VideoMessagePlayer.initialize']);
    expect(liveEngines(), isEmpty);

    // Ближайшее битое — играет целое.
    player.select();
    await settle();
    expect(player.currentID, 'b');
    expect(FakeEngine.all, hasLength(2));

    expect(await player.toggle(message('a')), isTrue);
    expect(player.currentID, 'a');
    expect(player.sound, isTrue);
  });

  test('пока файл открывался, остановили (закрыли чат) — устаревший движок не заиграет', () async {
    final gate = Completer<void>();
    FakeEngine.gateNext = gate;
    player.register(Anchor(message('a'), distance: 10));
    player.select();
    await settle();
    final engine = FakeEngine.all.single;
    expect(engine.initialized, isFalse);
    expect(player.currentID, 'a');

    await player.stop();
    gate.complete();
    await settle();
    expect(engine.playing, isFalse);
    expect(engine.disposed, isTrue);
    expect(liveEngines(), isEmpty);
    expect(player.currentID, isNull);
  });

  test('пока открывалось, нажали другое — первое освобождается, не заиграв', () async {
    final gate = Completer<void>();
    FakeEngine.gateNext = gate;
    player
      ..register(Anchor(message('a'), distance: 10))
      ..register(Anchor(message('b'), distance: 20));
    player.select();
    await settle();
    final first = FakeEngine.all.single;

    expect(await player.toggle(message('b')), isTrue);
    // Первое ещё открывается (держит затвор) — молчит, но не освобождено.
    final second = FakeEngine.all.last;
    expect(second.playing, isTrue);
    expect(first.disposed, isFalse);

    gate.complete();
    await settle();
    expect(first.playing, isFalse);
    expect(first.disposed, isTrue);
    expect(liveEngines().single, same(second));
    expect(player.currentID, 'b');
  });

  test('нажатие, пока файл открывается: звук включается на открывшемся движке', () async {
    final gate = Completer<void>();
    FakeEngine.gateNext = gate;
    await voice.toggle(voiceMessage());
    player.register(Anchor(message('a'), distance: 10));
    player.select();
    await settle();
    expect(player.ready, isFalse);
    expect(voice.currentID, 'v1');

    expect(await player.toggle(message('a')), isTrue);
    expect(player.sound, isTrue);
    expect(voice.currentID, isNull, reason: 'голосовое останавливается сразу, не ждёт файла');

    gate.complete();
    await settle();
    final engine = liveEngines().single;
    expect(engine.playing, isTrue);
    expect(engine.volume, 1);
  });

  test('нажатие, пока файл открывается: пауза — открывшийся движок не играет', () async {
    final gate = Completer<void>();
    FakeEngine.gateNext = gate;
    player.register(Anchor(message('a'), distance: 10));

    final run = player.toggle(message('a'));
    await settle();
    expect(player.ready, isFalse);
    expect(await player.toggle(message('a')), isTrue);
    expect(player.paused, isTrue);

    gate.complete();
    expect(await run, isTrue);
    expect(liveEngines().single.playing, isFalse);
    expect(player.viewOf('a'), isNotNull);
  });

  test('тап по ещё не скачанному: прежнее видео замолкает сразу, не ждёт загрузки', () async {
    final audioFile = Completer<String?>();
    player
      ..register(Anchor(message('a'), distance: 10))
      ..register(Anchor(message('b'), distance: 5, file: false));
    await player.toggle(message('a'));
    final first = liveEngines().single;
    expect(first.playing, isTrue);

    player.loadFile = (_) => audioFile.future;
    final run = player.toggle(message('b'));
    await settle();
    expect(player.currentID, 'b');
    expect(player.loading, isTrue);
    expect(first.disposed, isTrue);
    expect(first.playing, isFalse);

    audioFile.complete(file.path);
    expect(await run, isTrue);
    final second = liveEngines().single;
    expect(second.playing, isTrue);
    expect(second.volume, 1);
  });
}
