import 'dart:async';

import 'package:messenger/chats/voice_dictation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Фейковый [SpeechApi] для тестов диктовки: управляемые результаты,
/// ошибки и сбои.
class FakeSpeechApi implements SpeechApi {
  bool initializeResult = true;
  Object? initializeError;
  int initializeCalls = 0;

  /// Если задан — initialize ждёт его завершения (гонки с dispose).
  Completer<bool>? initializeGate;
  List<LocaleName> localesResult = [LocaleName('ru-RU', 'Russian'), LocaleName('en-US', 'English'), LocaleName('en-GB', 'English (UK)')];
  Object? localesError;
  bool startResult = true; // false — сбой старта (ListenFailedException из плагина)
  Object? startError;

  /// Если задан — start ждёт его завершения (устаревший start с сбоем).
  Completer<void>? startGate;

  final List<String> startedLocaleIds = [];
  bool cancelled = false;
  void Function(SpeechRecognitionResult)? onResult;
  void Function(SpeechRecognitionError)? onError;

  @override
  Future<bool> initialize({void Function(SpeechRecognitionError error)? onError, void Function(String status)? onStatus}) async {
    if (initializeError != null) throw initializeError!;
    this.onError = onError;
    initializeCalls++;
    if (initializeGate != null) await initializeGate!.future;
    return initializeResult;
  }

  @override
  Future<List<LocaleName>> locales() async {
    if (localesError != null) throw localesError!;
    return localesResult;
  }

  @override
  Future<void> start({required String localeId, required void Function(SpeechRecognitionResult result) onResult}) async {
    if (startGate != null) await startGate!.future;
    if (startError != null) throw startError!;
    if (!startResult) throw Exception('listen failed');
    startedLocaleIds.add(localeId);
    this.onResult = onResult;
  }

  @override
  Future<void> cancel() async {
    cancelled = true;
  }

  /// Частичный результат распознавания, как его отдаёт плагин.
  void deliver(String text) => onResult?.call(SpeechRecognitionResult([SpeechRecognitionWords(text, null, 0.9)], ResultType.partial.value));

  /// Ошибка распознавания, как её отдаёт плагин; [permanent] — постоянная
  /// (фича выключается) или временная (тишина, «не расслышал»).
  void fail({bool permanent = true}) => onError?.call(SpeechRecognitionError('error_recognizer', permanent));
}
