import 'package:flutter/services.dart';

/// Нативный мост записи с текстом (план 29; `ios/Runner/VoiceSpeech.swift` и
/// `android/.../VoiceSpeech.kt`): микрофон держит плагин записи и отдаёт звук
/// порциями — порции возвращаются сюда и уходят в файл голосового и
/// распознавателю (Apple — буферами, Android — через трубу вместо микрофона).
/// Второй захват микрофона не нужен.
abstract interface class VoiceCaptureBridge {
  /// Умеет ли натив кормить распознаватель звуком записи — можно ли писать
  /// голосовое и распознавать с одного микрофона. На iOS — всегда; на Android —
  /// не везде (Android 12 и старше, нет ни Speech Services by Google, ни
  /// on-device-распознавателя, распознаватель не читал трубу: мост запоминает
  /// это на процесс). `false` — диктовка живёт по плану 28 (распознаватель
  /// слушает микрофон сам).
  Future<bool> supported();

  /// Завести файл голосового (AAC в `.m4a`) для следующего звука.
  /// [captureId] — номер захвата владельца: закрывается файл только своего
  /// захвата (см. [closeFile]).
  Future<void> openFile(String path, {required int captureId, required int sampleRate, required int bitRate});

  /// Дописать и закрыть файл захвата [captureId] и вернуть его путь. `null` —
  /// файла этого захвата в мосте уже нет (закрыт раньше или заменён другим):
  /// запись не спасена. Бросает `PlatformException` (`file_write_failed`), если
  /// в файл не дописалось (не хватило места, сбой кодировщика).
  Future<String?> closeFile(int captureId);

  /// Начать распознавание на устройстве. Бросает `PlatformException`
  /// (`on_device_not_supported`, `no_recognizer`, на Android ещё
  /// `audio_source_unsupported` — распознаватель не читает звук записи) —
  /// только когда устройство не умеет. На Android язык [localeId] может
  /// замениться языком устройства: модели языка приложения на устройстве нет
  /// (Speech Services by Google без скачанной модели отвечает «язык
  /// недоступен» — распознавание остаётся на устройстве).
  Future<void> startRecognition(String localeId);

  /// Порция звука записи (PCM16 моно) — в файл и в распознаватель.
  Future<void> feed(Uint8List pcm);

  /// Звука больше не будет: распознаватель доводит сказанное до финального
  /// результата (событие `result` с `isFinal`).
  Future<void> endRecognition();

  /// Закончить распознавание без финального результата. [restarting] — сейчас
  /// начнётся новый запрос (конец фразы): звук до его старта копится для него;
  /// иначе накопленное выбрасывается и больше не копится.
  Future<void> cancelRecognition({bool restarting = false});

  /// События распознавателя.
  Stream<SpeechBridgeEvent> get events;
}

/// Событие распознавателя моста — те же, что плагин `speech_to_text` шлёт
/// из натива: по ним движок диктовки (`VoiceDictation`) перезапускает запросы
/// и объясняет сбои. Плюс диагностика моста — только в журнал.
sealed class SpeechBridgeEvent {
  const SpeechBridgeEvent();
}

/// Статус: `listening` или `done` (конец запроса).
class SpeechBridgeStatus extends SpeechBridgeEvent {
  const SpeechBridgeStatus(this.value);

  final String value;
}

/// Ошибка распознавания; код — из словаря плагина.
class SpeechBridgeError extends SpeechBridgeEvent {
  const SpeechBridgeError(this.message);

  final String message;
}

/// Результат: черновик фразы (`isFinal == false`) или её финал.
class SpeechBridgeResult extends SpeechBridgeEvent {
  const SpeechBridgeResult({required this.alternates, required this.isFinal});

  final List<SpeechBridgeWords> alternates;
  final bool isFinal;
}

class SpeechBridgeWords {
  const SpeechBridgeWords(this.words, this.confidence);

  final String words;
  final double confidence;
}

/// Диагностика моста (Android): что распознаватель делает со звуком записи —
/// устройство и сервис, старт сессии, первое доказанное чтение трубы, сводка
/// сессии. Строка для журнала приложения (без неё «слушаю, а текста нет» в
/// журнале выглядит как тишина: чтение трубы видно только в logcat). На
/// распознавание не влияет.
class SpeechBridgeDiagnostic extends SpeechBridgeEvent {
  const SpeechBridgeDiagnostic(this.text);

  final String text;
}

/// Каналы `net.iperon.messenger/voice_speech` и `…/events`.
class MethodChannelVoiceCaptureBridge implements VoiceCaptureBridge {
  const MethodChannelVoiceCaptureBridge();

  static const channel = MethodChannel('net.iperon.messenger/voice_speech');
  static const _events = EventChannel('net.iperon.messenger/voice_speech/events');

  @override
  Future<bool> supported() async => await channel.invokeMethod<bool>('supported') ?? false;

  @override
  Future<void> openFile(String path, {required int captureId, required int sampleRate, required int bitRate}) async {
    await channel.invokeMethod('openFile', {'path': path, 'captureId': captureId, 'sampleRate': sampleRate, 'bitRate': bitRate});
  }

  @override
  Future<String?> closeFile(int captureId) => channel.invokeMethod<String>('closeFile', {'captureId': captureId});

  @override
  Future<void> startRecognition(String localeId) => channel.invokeMethod('start', {'localeId': localeId});

  @override
  Future<void> feed(Uint8List pcm) => channel.invokeMethod('feed', {'pcm': pcm});

  @override
  Future<void> endRecognition() => channel.invokeMethod('end');

  @override
  Future<void> cancelRecognition({bool restarting = false}) => channel.invokeMethod('cancel', {'restarting': restarting});

  @override
  Stream<SpeechBridgeEvent> get events => _events.receiveBroadcastStream().map(SpeechBridgeEventCodec.parse);
}

/// Разбор события натива. Незнакомое — ошибка для движка, а не исключение
/// в зоне потока.
class SpeechBridgeEventCodec {
  const SpeechBridgeEventCodec._();

  static SpeechBridgeEvent parse(Object? event) {
    final map = event as Map<Object?, Object?>;
    switch (map['event']) {
      case 'status':
        return SpeechBridgeStatus(map['value']! as String);
      case 'error':
        return SpeechBridgeError(map['message']! as String);
      case 'result':
        return SpeechBridgeResult(
          isFinal: map['final'] == true,
          alternates: [
            for (final alternate in map['alternates'] as List<Object?>? ?? const [])
              SpeechBridgeWords(
                (alternate as Map<Object?, Object?>)['words']! as String,
                (alternate['confidence'] as num?)?.toDouble() ?? 0,
              ),
          ],
        );
      case 'diagnostic':
        return SpeechBridgeDiagnostic(map['text']! as String);
      default:
        return const SpeechBridgeError('error_unknown (bridge event)');
    }
  }
}
