import 'dart:async';
import 'dart:typed_data';

import 'package:messenger/chats/voice_dictation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Фейковый [SpeechApi] для тестов диктовки: управляемые результаты,
/// ошибки и сбои. Повторяет поведение плагина: готовность и ошибки слушания
/// приходят колбэками, а не возвращаются из [start].
class FakeSpeechApi implements SpeechApi {
  bool initializeResult = true;
  Object? initializeError;
  int initializeCalls = 0;

  /// Если задан — initialize ждёт его завершения (гонки с dispose).
  Completer<bool>? initializeGate;
  List<LocaleName> localesResult = [LocaleName('ru-RU', 'Russian'), LocaleName('en-US', 'English'), LocaleName('en-GB', 'English (UK)')];
  int localesCalls = 0;
  Object? localesError;

  /// Если задан — locales ждёт его завершения (плагин не отвечает).
  Completer<void>? localesGate;

  /// Событие старта: `null` — плагин принимает запрос; иначе бросает его
  /// (iOS: onDeviceError — нет on-device для языка).
  Object? startError;

  /// Если задан — start ждёт его завершения (медленный старт, гонки).
  Completer<void>? startGate;

  /// Подтвердить старт колбэком «listening», как настоящий плагин.
  bool confirmStart = true;

  /// Вызывается после регистрации запроса (проверка порядка «плагин → …»).
  void Function(String localeId)? onStart;

  final List<String> startedLocaleIds = [];
  int cancelCalls = 0;

  /// Если задан — cancel ждёт его завершения (зависший или медленный натив).
  Completer<void>? cancelGate;

  /// Как настоящий плагин: отмена ограничена по времени.
  Duration cancelTimeout = const Duration(seconds: 2);
  Future<void>? _cancelling;
  void Function(SpeechRecognitionResult)? onResult;
  void Function(SpeechRecognitionError)? onError;
  void Function(String)? onStatus;

  @override
  Future<bool> initialize() async {
    initializeCalls++;
    if (initializeError != null) throw initializeError!;
    if (initializeGate != null) await initializeGate!.future;
    return initializeResult;
  }

  @override
  void attach({
    void Function(SpeechRecognitionError error)? onError,
    void Function(String status)? onStatus,
    void Function(SpeechRecognitionResult result)? onResult,
  }) {
    this.onError = onError;
    this.onStatus = onStatus;
    this.onResult = onResult;
  }

  @override
  Future<List<LocaleName>> locales() async {
    localesCalls++;
    if (localesError != null) throw localesError!;
    if (localesGate != null) await localesGate!.future;
    return localesResult;
  }

  /// Ответ [SpeechApi.hasPermission]: разрешения уже даны; иначе (или при
  /// [permissionError]) подготовка заранее молчит и ничего не спрашивает.
  bool permission = true;
  Object? permissionError;
  int permissionCalls = 0;

  @override
  Future<bool> get hasPermission async {
    permissionCalls++;
    if (permissionError != null) throw permissionError!;
    return permission;
  }

  @override
  Future<void> start({required String localeId, required void Function(SpeechRecognitionResult result) onResult}) async {
    await _cancelling; // как настоящий плагин: старт не обгоняет идущую отмену
    if (startError != null) throw startError!;
    if (startGate != null) await startGate!.future;
    startedLocaleIds.add(localeId);
    this.onResult = onResult;
    onStart?.call(localeId);
    if (confirmStart) listening();
  }

  /// Флаг `restarting` последней отмены: движок обещает новый запрос.
  bool? cancelForRestart;

  @override
  Future<void> cancel({bool restarting = false}) {
    cancelForRestart = restarting;
    final cancel = _cancelling = _cancelNow().timeout(cancelTimeout);
    return cancel.whenComplete(() {
      if (identical(_cancelling, cancel)) _cancelling = null;
    });
  }

  /// Конец звука ([SpeechApi.endAudio]): сколько раз объявлен.
  int endCalls = 0;

  @override
  Future<void> endAudio() async => endCalls++;

  Future<void> _cancelNow() async {
    cancelCalls++;
    if (cancelGate != null) await cancelGate!.future;
  }

  /// Звук записи, отданный распознавателю ([SpeechApi.feed]): сколько байтов
  /// PCM16 дошло.
  int fedBytes = 0;

  /// Бросает `feed` (канал моста сорвался) — после [feedGate], если задан.
  Object? feedError;

  /// Если задан — feed ждёт его завершения (порция ещё летит к мосту).
  Completer<void>? feedGate;

  @override
  Future<void> feed(Uint8List pcm) async {
    if (feedGate != null) await feedGate!.future;
    if (feedError != null) throw feedError!;
    fedBytes += pcm.length;
  }

  /// Плагин подтвердил старт.
  void listening() => onStatus?.call(SpeechToText.listeningStatus);

  /// Запрос к распознавателю закончился. Плагин отдаёт «done» и вместо
  /// нативного `doneNoResult` (Dart-слой подменяет), поэтому так выглядит и
  /// конец фразы с результатом, и срыв: вслед за ним придёт [fail].
  void ended() => onStatus?.call(SpeechToText.doneStatus);

  /// Статус «не слушает»: Android шлёт его после ошибки и результата, iOS —
  /// по завершении чтения звука и при отмене.
  void wentSilent() => onStatus?.call(SpeechToText.notListeningStatus);

  /// Результат распознавания, как его отдаёт плагин: частичный или финальный
  /// ([finalResult]) для текущего запроса.
  void deliver(String text, {bool finalResult = false}) => onResult?.call(result(text, finalResult: finalResult));

  /// То же для вручную сохранённого `onResult` — поздний результат прошлого
  /// запроса.
  SpeechRecognitionResult result(String text, {bool finalResult = false}) =>
      SpeechRecognitionResult([SpeechRecognitionWords(text, null, 0.9)], (finalResult ? ResultType.finalResult : ResultType.partial).value);

  /// Ошибка распознавания, как её отдаёт плагин: [permanent] почти всегда
  /// true, включая тишину.
  void fail({String message = 'error_recognizer', bool permanent = true}) => onError?.call(SpeechRecognitionError(message, permanent));
}
