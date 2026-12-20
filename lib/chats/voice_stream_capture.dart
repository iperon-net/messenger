import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import '../di.dart';
import '../logger.dart';
import 'voice_capture_bridge.dart';

/// Захват записи с текстом (план 29): один микрофон на файл голосового и
/// распознаватель. Плагин записи отдаёт звук порциями (`onChunk` у [start]) —
/// рекордер возвращает их распознавателю (`VoiceDictation.feed`), а нативный
/// мост по той же порции дописывает файл (`VoiceCaptureBridge.feed`).
abstract interface class TranscribingCapture {
  /// Начать запись в [path]. Бросает, если захват не начался. [onLost] —
  /// поток звука оборвался сам (прерывание, уход устройства, сбой плагина),
  /// а не по нашему [stop]: запись мертва, решает владелец.
  Future<void> start(String path, ValueChanged<Uint8List> onChunk, {void Function()? onLost});

  /// Закончить запись и вернуть путь дописанного файла (поток иссяк —
  /// последняя порция уже в файле); `null` — не вышло, микрофон освобождён.
  Future<String?> stop();

  /// Бросить запись и стереть файл. Не бросает; `false` — плагин не поддался
  /// ни отмене, ни запасному останову и мог удерживать микрофон: рекордер
  /// заменит владелец.
  Future<bool> cancel();

  /// Натив не отвечает: забыть захват, не трогая плагин (его заменит владелец).
  /// Файл, который успели открыть, закрывает; поздний ответ натива на старт
  /// брошенного захвата приберёт сам [start]. Ограничена по времени, не бросает.
  Future<void> abandon();
}

/// Захват плагином записи (`record.startStream`: AAC обычного голосового
/// пишется из потока PCM) — как обычное голосовое, только звук идёт порциями.
class RecordStreamCapture implements TranscribingCapture {
  RecordStreamCapture({
    required this.recorder,
    VoiceCaptureBridge? bridge,
    this.sampleRate = 44100,
    this.bitRate = 32000,
    this.noiseSuppress = false,
    this.abandonTimeout = const Duration(seconds: 3),
  }) : _bridge = bridge ?? const MethodChannelVoiceCaptureBridge();

  /// Тот же экземпляр рекордера, что у владельца: зависший заменяют —
  /// захват идёт к новому.
  final AudioRecorder Function() recorder;
  final VoiceCaptureBridge _bridge;
  final int sampleRate;
  final int bitRate;

  /// Шумоподавление плагина записи — как у обычного голосового на Android
  /// (классическая запись там пишется с ним). На iOS запись с текстом
  /// проверена без него и не меняется.
  final bool noiseSuppress;

  /// Сколько ждать закрытия файла и отмены в [abandon]: натив завис — не виснем.
  final Duration abandonTimeout;

  StreamSubscription<Uint8List>? _stream;
  Completer<void>? _drained;
  String? _path;
  void Function()? _onLost;

  /// Пишущий сейчас захват на процесс: файл в мосте один на приложение, и
  /// второй чат не открывает свой поверх пишущегося (идущая запись лишилась
  /// бы файла) — второй получает отказ, пишущаяся живёт.
  static RecordStreamCapture? _recordingNow;

  /// Счётчик захватов на весь процесс: файл в мосте один на приложение, и
  /// номера захватов разных чатов не должны совпадать — иначе поздний
  /// `closeFile` одного чата закрыл бы файл другого.
  static int _sequence = 0;

  /// Номер захвата: поздние ответы натива брошенного захвата (таймаут)
  /// прибирают своё и не трогают новый.
  int _generation = 0;

  /// Остановили сами ([stop]): конец потока — норма, а не потеря.
  bool _stopping = false;

  /// Поток оборвался ошибкой (сбой плагина, уход устройства) — в файле дыра,
  /// даже если случилось уже после нашего останова.
  bool _failed = false;

  /// Звук — сырой PCM16: файл голосового (AAC-LC, моно, 32 кбит/с) пишет
  /// нативный мост из тех же порций. Сессия — как у обычного голосового.
  RecordConfig get _config => RecordConfig(
    encoder: AudioEncoder.pcm16bits,
    sampleRate: sampleRate,
    numChannels: 1,
    noiseSuppress: noiseSuppress,
    iosConfig: const IosRecordConfig(categoryOptions: [IosAudioCategoryOption.defaultToSpeaker, IosAudioCategoryOption.allowBluetooth]),
  );

  /// Тестам: захватов не осталось (один владелец на процесс).
  @visibleForTesting
  static void debugResetOwner() => _recordingNow = null;

  @override
  Future<void> start(String path, ValueChanged<Uint8List> onChunk, {void Function()? onLost}) async {
    final recording = _recordingNow;
    if (recording != null && !identical(recording, this)) {
      throw StateError('another voice capture is recording');
    }
    _recordingNow = this;
    final generation = _generation = ++_sequence;
    // Тот экземпляр, что стартует: владелец может заменить рекордер, пока
    // натив отвечает, — позднюю запись гасит тот, кто её начал.
    final native = recorder();
    _stopping = false;
    _failed = false;
    _onLost = onLost;
    // Файл — первым: первая же порция должна попасть в него.
    await _bridge.openFile(path, captureId: generation, sampleRate: sampleRate, bitRate: bitRate);
    if (generation != _generation) {
      // Захват бросили, пока открывали файл: закрыть свой (чужой мост не
      // тронет — новый захват мог уже открыть свой) и стереть.
      try {
        await _bridge.closeFile(generation);
      } catch (e, s) {
        getIt.get<Logger>().handle(e, s, 'VoiceRecorder.lateCloseFile');
      }
      File(path).delete().ignore();
      return;
    }
    _path = path;
    final stream = await native.startStream(_config);
    if (generation != _generation) {
      await _cleanLateStart(native, path);
      return;
    }
    final drained = _drained = Completer<void>();
    _stream = stream.listen(
      onChunk,
      // Поток оборвался (прерывание, уход устройства): запись мертва.
      onError: (Object e, StackTrace s) {
        getIt.get<Logger>().handle(e, s, 'VoiceRecorder.stream');
        _failed = true;
        // После ошибки поток событием конца не закрывается: ожидание снимаем
        // сами — иначе останов ждал бы его до таймаута владельца.
        if (!drained.isCompleted) drained.complete();
        _lose(generation);
      },
      onDone: () {
        if (!drained.isCompleted) drained.complete();
        _lose(generation);
      },
    );
  }

  @override
  Future<String?> stop() async {
    // Всё своё — по номеру: пока натив отвечал, захват могли бросить (таймаут
    // владельца) и завести новый — его поток, файл и подписку не трогаем.
    final generation = _generation;
    final path = _path;
    final drained = _drained;
    // Пишущий экземпляр: пока идёт останов, владелец мог заменить рекордер.
    final native = recorder();
    _stopping = true;
    try {
      await native.stop();
      if (generation != _generation) return null;
      // Плагин закрывает поток после последней порции: файл дописан, когда
      // поток иссяк.
      await drained?.future;
      if (generation != _generation) return null;
      // Поток сорвался ошибкой уже после нашего останова — в файле дыра.
      if (_failed) throw StateError('audio stream failed');
      // Ошибка записи (не хватило места, сбой кодировщика) — здесь; файл в
      // мосте уже не наш (закрыт раньше или заменён) — тоже не спасён.
      final closed = await _bridge.closeFile(generation);
      if (closed == null) throw StateError('voice file is gone before it was closed');
      return path;
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.stopStream');
      if (generation == _generation) await _release(native, generation, path);
      return null;
    } finally {
      if (generation == _generation) await _forget();
    }
  }

  @override
  Future<bool> cancel() async {
    final generation = _generation;
    final path = _path;
    final native = recorder();
    await _forget();
    return _release(native, generation, path);
  }

  @override
  Future<void> abandon() async {
    final abandoned = _generation;
    // Прошлый номер сжигаем: поздние ответы натива брошенного захвата — мимо,
    // а позже этот номер никто не получит.
    _generation = ++_sequence;
    final path = _path;
    await _forget();
    // Старт не дошёл до файла — приберёт сам (по номеру).
    if (path == null) return;
    // Файл закрыть и стереть; плагин не трогаем — он завис, его заменит владелец.
    try {
      await _bridge.closeFile(abandoned).timeout(abandonTimeout);
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.abandon.closeFile');
    }
    File(path).delete().ignore();
  }

  /// Микрофон и файл — освободить всё, что осталось; файл стереть. `false` —
  /// плагин отверг и отмену, и запасной останов: микрофон он мог не отпустить.
  /// [native] — писавший экземпляр рекордера: пока отмену ждали, владелец мог
  /// заменить рекордер (новый, возможно, уже пишет) — его не трогаем.
  Future<bool> _release(AudioRecorder native, int generation, String? path) async {
    var released = true;
    try {
      await native.cancel().timeout(abandonTimeout);
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.cancelStream');
      try {
        await native.stop().timeout(abandonTimeout);
      } catch (e, s) {
        getIt.get<Logger>().handle(e, s, 'VoiceRecorder.stopAfterCancel');
        released = false;
      }
    }
    try {
      await _bridge.closeFile(generation);
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.closeFile');
    }
    if (path != null) File(path).delete().ignore();
    return released;
  }

  /// Забыть захват: подписку и ожидание конца потока — снять.
  Future<void> _forget() async {
    final stream = _stream;
    final drained = _drained;
    _stream = null;
    _drained = null;
    _path = null;
    _onLost = null;
    _stopping = false;
    _failed = false;
    if (identical(_recordingNow, this)) _recordingNow = null;
    await stream?.cancel();
    if (drained != null && !drained.isCompleted) drained.complete();
  }

  /// Поток кончился сам, не по нашему [stop]: запись мертва.
  void _lose(int generation) {
    if (_stopping || generation != _generation) return;
    _onLost?.call();
  }

  /// Натив ответил на старт уже после того, как захват бросили (таймаут):
  /// позднюю запись погасить, файл стереть — зависшим плагин мог и не быть.
  Future<void> _cleanLateStart(AudioRecorder native, String path) async {
    // Поток не слушаем: канал событий плагина стартует только с подпиской.
    // (Звук этого захвата в мост больше не идёт: подписки нет.)
    try {
      await native.cancel().timeout(abandonTimeout);
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.lateCancel');
    }
    File(path).delete().ignore();
  }
}
