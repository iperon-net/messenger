import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_capture_bridge.dart';
import 'package:messenger/chats/voice_stream_capture.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:record/record.dart';

/// Плагин записи как на устройстве: поток порций в наших руках.
class _Recorder implements AudioRecorder {
  final calls = <String>[];

  /// Поток порций текущей записи (новый захват — новый поток).
  StreamController<Uint8List> chunks = StreamController<Uint8List>();

  /// Если задан — startStream / stop ждут его (зависший натив).
  Completer<void>? startGate;
  Completer<void>? stopGate;

  /// Если задан — cancel ждёт его (натив завис; владелец тем временем может
  /// заменить рекордер).
  Completer<void>? cancelGate;

  /// Бросает `cancel` (натив отказал) — тогда владелец пробует запасной `stop`.
  Object? cancelError;

  /// Бросает `stop` (плагин не поддался ни тому, ни другому).
  Object? stopError;

  @override
  Future<Stream<Uint8List>> startStream(RecordConfig config) async {
    calls.add('startStream');
    if (startGate != null) await startGate!.future;
    return chunks.stream;
  }

  @override
  Future<String?> stop() async {
    calls.add('stop');
    // Поток той записи, которую останавливаем: поздний stop не касается новой.
    final stream = chunks;
    if (stopGate != null) await stopGate!.future;
    if (stopError != null) throw stopError!;
    // Плагин закрывает поток после последней порции.
    if (!stream.isClosed) unawaited(stream.close());
    return '/tmp/iperon-capture-test.m4a';
  }

  @override
  Future<void> cancel() async {
    calls.add('cancel');
    if (cancelGate != null) await cancelGate!.future;
    if (cancelError != null) throw cancelError!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Нативный мост как на устройстве: вызовы записывает. Номера захватов
/// process-wide уникальны (счётчик общий) — в записи каждый заменяем своим
/// порядком в этом тесте.
class _Bridge implements VoiceCaptureBridge {
  final calls = <String>[];
  final _ids = <int>[];

  String _tag(int captureId) {
    var index = _ids.indexOf(captureId);
    if (index < 0) {
      _ids.add(captureId);
      index = _ids.length - 1;
    }
    return '${index + 1}';
  }

  /// Если задан — openFile ждёт его.
  Completer<void>? openGate;

  /// Бросает `closeFile` (в файл не дописалось).
  Object? closeError;

  /// Файл, открытый последним `openFile`: его путь мост и возвращает.
  String openedPath = '';

  /// На устройстве это знает натив; в тестах мост всегда умеет.
  @override
  Future<bool> supported() async => true;

  @override
  Future<void> openFile(String path, {required int captureId, required int sampleRate, required int bitRate}) async {
    calls.add('openFile');
    _tag(captureId); // номер запоминаем здесь — closeFile может и не прийти
    openedPath = path;
    if (openGate != null) await openGate!.future;
  }

  /// С номером захвата: чужой файл мост не закрывает — возвращает `null`
  /// ([ownFile]); своего — путь.
  bool ownFile = true;

  @override
  Future<String?> closeFile(int captureId) async {
    calls.add('closeFile ${_tag(captureId)}');
    if (closeError != null) throw closeError!;
    return ownFile ? openedPath : null;
  }

  @override
  Future<void> startRecognition(String localeId) async => calls.add('start');

  @override
  Future<void> feed(Uint8List pcm) async => calls.add('feed');

  @override
  Future<void> endRecognition() async => calls.add('end');

  @override
  Future<void> cancelRecognition({bool restarting = false}) async => calls.add('cancel');

  @override
  Stream<SpeechBridgeEvent> get events => const Stream.empty();
}

/// Один кадр событийного цикла: поток доставил порцию.
Future<void> _delivered() => Future<void>.delayed(Duration.zero);

void main() {
  setUpAll(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  late _Recorder recorder;
  late _Bridge bridge;
  late RecordStreamCapture capture;
  late List<int> fed;
  late Directory dir;
  late String path;

  setUp(() async {
    recorder = _Recorder();
    bridge = _Bridge();
    capture = RecordStreamCapture(recorder: () => recorder, bridge: bridge, abandonTimeout: const Duration(milliseconds: 200));
    fed = [];
    dir = await Directory.systemTemp.createTemp('voice_capture_test');
    path = '${dir.path}/voice.m4a';
  });

  tearDown(() async {
    // Поток без подписчика не закрывается ожиданием — просто отпускаем.
    if (!recorder.chunks.isClosed) unawaited(recorder.chunks.close());
    RecordStreamCapture.debugResetOwner();
    await dir.delete(recursive: true);
  });

  group('запись потоком', () {
    test('файл открыт первым, порции идут подписчику; stop ждёт конца потока и закрывает файл', () async {
      await capture.start(path, (chunk) => fed.add(chunk.length));
      expect(bridge.calls, ['openFile']);
      expect(recorder.calls, ['startStream']);

      recorder.chunks.add(Uint8List(4));
      await _delivered();
      expect(fed, [4]);

      // Плагин не закрыл поток — файл не закрываем: последняя порция ещё летит.
      recorder.stopGate = Completer<void>();
      String? result;
      var stopped = false;
      final stopping = capture.stop().then((value) {
        result = value;
        stopped = true;
      });
      await _delivered();
      expect(stopped, isFalse);
      expect(bridge.calls, ['openFile']);

      recorder.stopGate!.complete();
      await stopping;
      expect(result, path);
      expect(bridge.calls, ['openFile', 'closeFile 1']);
      expect(recorder.calls, ['startStream', 'stop']);
    });

    test('файл не дописан (closeFile бросил) — null, микрофон освобождён, файл стёрт', () async {
      File(path).writeAsStringSync('partial');
      bridge.closeError = PlatformException(code: 'file_write_failed', message: 'No space left on device');
      await capture.start(path, (_) {});

      expect(await capture.stop(), isNull);
      expect(recorder.calls, ['startStream', 'stop', 'cancel']);
      expect(bridge.calls, ['openFile', 'closeFile 1', 'closeFile 1']); // второе — из освобождения
      await Future<void>.delayed(const Duration(milliseconds: 50)); // стирание файла не ждём
      expect(File(path).existsSync(), isFalse);
    });

    test('файл в мосте уже не наш (закрыт раньше, заменён) — stop: null, запись не спасена', () async {
      await capture.start(path, (_) {});
      bridge.ownFile = false; // чужой захват успел открыть свой файл

      expect(await capture.stop(), isNull);
      expect(recorder.calls, ['startStream', 'stop', 'cancel']); // микрофон всё равно освобождён
    });

    test('cancel: подписка снята, рекордер отменён, файл закрыт и стёрт', () async {
      File(path).writeAsStringSync('partial');
      var lost = 0;
      await capture.start(path, (chunk) => fed.add(chunk.length), onLost: () => lost++);

      await capture.cancel();
      expect(bridge.calls, ['openFile', 'closeFile 1']);
      expect(recorder.calls, ['startStream', 'cancel']);
      await Future<void>.delayed(const Duration(milliseconds: 50)); // стирание файла не ждём
      expect(File(path).existsSync(), isFalse);

      // Подписки нет: порции и обрыв потока — мимо владельца.
      recorder.chunks.add(Uint8List(8));
      await recorder.chunks.close();
      await _delivered();
      expect(fed, isEmpty);
      expect(lost, 0);
    });
  });

  test('отмена не прошла — запасной останов; не вышло и он — микрофон, возможно, держат', () async {
    await capture.start(path, (_) {});
    recorder.cancelError = StateError('cancel rejected');
    expect(await capture.cancel(), isTrue);
    expect(recorder.calls, ['startStream', 'cancel', 'stop']);

    recorder.chunks = StreamController<Uint8List>();
    await capture.start(path, (_) {});
    recorder.stopError = StateError('stop rejected');
    expect(await capture.cancel(), isFalse);
    expect(recorder.calls, ['startStream', 'cancel', 'stop', 'startStream', 'cancel', 'stop']);
  });

  test('отмена зависла, и владелец заменил рекордер — запасной останов идёт писавшему, не новому', () async {
    var current = recorder;
    final replaced = _Recorder();
    addTearDown(() => unawaited(replaced.chunks.close()));
    final hung = RecordStreamCapture(recorder: () => current, bridge: bridge, abandonTimeout: const Duration(milliseconds: 40));
    await hung.start(path, (_) {});
    recorder.cancelGate = Completer<void>();

    final cancelling = hung.cancel(); // натив с отменой не отвечает
    await Future<void>.delayed(const Duration(milliseconds: 10));
    current = replaced; // владелец не дождался и заменил рекордер — новый уже может писать

    expect(await cancelling, isTrue);
    expect(recorder.calls, ['startStream', 'cancel', 'stop']); // запасной останов — писавшему
    expect(replaced.calls, isEmpty);
  });

  group('обрыв потока', () {
    test('поток кончился сам — владелец узнаёт', () async {
      var lost = 0;
      await capture.start(path, (_) {}, onLost: () => lost++);

      await recorder.chunks.close(); // прерывание: плагин закрыл поток сам
      await _delivered();
      expect(lost, 1);
    });

    test('ошибка потока — то же, что обрыв', () async {
      var lost = 0;
      await capture.start(path, (_) {}, onLost: () => lost++);

      recorder.chunks.addError(StateError('device gone'));
      await _delivered();
      expect(lost, 1);
    });

    test('конец потока по нашему останову — не потеря', () async {
      var lost = 0;
      await capture.start(path, (_) {}, onLost: () => lost++);

      await capture.stop();
      expect(lost, 0);
    });

    test('ошибка потока уже после нашего останова — не спасти: null сразу, микрофон освобождён', () async {
      recorder.stopGate = Completer<void>();
      var lost = 0;
      await capture.start(path, (_) {}, onLost: () => lost++);
      String? result;
      final stopping = capture.stop().then((value) => result = value);
      await _delivered();

      recorder.chunks.addError(StateError('device gone')); // натив сорвался, отвечая на наш stop
      recorder.stopGate!.complete();
      await stopping; // конца потока после ошибки не будет — ждать его нельзя
      expect(result, isNull);
      expect(recorder.calls, ['startStream', 'stop', 'cancel']);
      expect(bridge.calls, ['openFile', 'closeFile 1']); // файл закрыт и стёрт освобождением
      expect(lost, 0); // владелец и так останавливает
    });
  });

  test('номера захватов уникальны на процесс: у второго владельца не совпадают с первым', () async {
    final otherRecorder = _Recorder();
    addTearDown(() => unawaited(otherRecorder.chunks.close()));
    final other = RecordStreamCapture(recorder: () => otherRecorder, bridge: bridge);
    await capture.start('${dir.path}/first.m4a', (_) {});
    await capture.abandon();
    await other.start('${dir.path}/second.m4a', (_) {});
    // Один файл в мосте на приложение: поздний closeFile одного чата не должен
    // закрыть файл другого.
    expect(bridge.calls, ['openFile', 'closeFile 1', 'openFile']);
    expect(bridge._ids, hasLength(2));
    await other.abandon();
  });

  test('в другом чате уже пишут: второй захват не открывает свой файл поверх — идущая запись живёт', () async {
    final otherRecorder = _Recorder();
    addTearDown(() => unawaited(otherRecorder.chunks.close()));
    final other = RecordStreamCapture(recorder: () => otherRecorder, bridge: bridge);
    await capture.start(path, (chunk) => fed.add(chunk.length));

    await expectLater(other.start('${dir.path}/second.m4a', (_) {}), throwsStateError);
    expect(bridge.calls, ['openFile']); // файл второго не открывали — первый при нём
    expect(otherRecorder.calls, isEmpty);

    // Пишущаяся запись как шла, так и идёт — и останавливается своим файлом.
    recorder.chunks.add(Uint8List(8));
    await _delivered();
    expect(fed, [8]);
    expect(await capture.stop(), path);
    expect(bridge.calls, ['openFile', 'closeFile 1']);

    // Пишущих не осталось — второй чат пишет.
    await other.start('${dir.path}/second.m4a', (_) {});
    expect(bridge.calls, ['openFile', 'closeFile 1', 'openFile']);
    await other.abandon();
  });

  group('натив не отвечает', () {
    test('abandon записанного захвата: файл закрыт, подписка снята, плагин не трогаем', () async {
      await capture.start(path, (chunk) => fed.add(chunk.length));

      await capture.abandon();
      expect(bridge.calls, ['openFile', 'closeFile 1']);
      expect(recorder.calls, ['startStream']);

      recorder.chunks.add(Uint8List(8));
      await _delivered();
      expect(fed, isEmpty);
    });

    test('поздний stop брошенного захвата: файл, поток и подписка нового — не тронуты', () async {
      recorder.stopGate = Completer<void>();
      await capture.start(path, (_) {});
      final stopping = capture.stop(); // висит на stop плагина
      await _delivered();

      await capture.abandon(); // владелец не дождался
      recorder.chunks = StreamController<Uint8List>();
      await capture.start(path, (chunk) => fed.add(chunk.length));
      recorder.chunks.add(Uint8List(6));
      await _delivered();
      expect(fed, [6]);

      recorder.stopGate!.complete(); // натив опомнился — по записи, которую бросили
      expect(await stopping, isNull);
      recorder.chunks.add(Uint8List(2));
      await _delivered();
      expect(fed, [6, 2]); // подписка нового жива

      expect(await capture.stop(), path); // и его файл мост ещё не закрыт
      expect(bridge.calls, ['openFile', 'closeFile 1', 'openFile', 'closeFile 2']);
      expect(recorder.calls, ['startStream', 'stop', 'startStream', 'stop']);
    });

    test('closeFile в abandon бросил — не виснем', () async {
      await capture.start(path, (_) {});
      bridge.closeError = TimeoutException('hung');

      await capture.abandon();
      expect(bridge.calls, ['openFile', 'closeFile 1']);
    });

    test('старт завис: abandon до ответа натива — позднюю запись гасит сам захват', () async {
      recorder.startGate = Completer<void>();
      final starting = capture.start(path, (chunk) => fed.add(chunk.length));
      await _delivered(); // файл открыт, startStream висит

      await capture.abandon();
      expect(bridge.calls, ['openFile', 'closeFile 1']);

      recorder.startGate!.complete(); // натив опомнился — запись уже никто не ждёт
      await starting;
      expect(recorder.calls, ['startStream', 'cancel']);
      recorder.chunks.add(Uint8List(8));
      await _delivered();
      expect(fed, isEmpty); // поток никому не подписан
    });

    test('бросили, пока открывался файл: мост не трогаем, натив записи не стартует', () async {
      bridge.openGate = Completer<void>();
      final starting = capture.start(path, (chunk) => fed.add(chunk.length));

      await capture.abandon(); // файла у захвата ещё нет
      bridge.openGate!.complete();
      await starting;

      // Закрывает свой (чужой мост не тронет) и стирает; натив записи не стартовал.
      expect(bridge.calls, ['openFile', 'closeFile 1']);
      expect(recorder.calls, isEmpty);
    });
  });
}
