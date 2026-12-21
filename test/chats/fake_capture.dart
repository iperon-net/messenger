import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/chats/voice_stream_capture.dart';
import 'package:messenger/screens/chats/voice_recorder.dart';

import 'fake_speech_api.dart';

/// Фейковый захват записи с текстом: вызовы записывает, порции звука отдаёт
/// когда скажут.
class FakeCapture implements TranscribingCapture {
  final calls = <String>[];
  String? path;
  void Function(Uint8List chunk)? onChunk;
  void Function()? onLost;

  /// Поток звука оборвался сам (не по останову владельца).
  void lose() => onLost?.call();

  /// Бросает `start` (натив не стартовал).
  Object? startError;

  /// Если задан — start / stop / abandon ждут его (зависший натив).
  Completer<void>? startGate;
  Completer<void>? stopGate;
  Completer<void>? abandonGate;

  /// Что возвращает `stop`; `null` — файл не спасён.
  String? stopPath = '/tmp/voice-test.m4a';

  @override
  Future<void> start(String path, ValueChanged<Uint8List> onChunk, {void Function()? onLost}) async {
    calls.add('start');
    if (startGate != null) await startGate!.future;
    if (startError != null) throw startError!;
    this.path = path;
    this.onChunk = onChunk;
    this.onLost = onLost;
  }

  @override
  Future<String?> stop() async {
    calls.add('stop');
    if (stopGate != null) await stopGate!.future;
    return stopPath;
  }

  /// Что возвращает `cancel`: `false` — плагин не поддался (микрофон, возможно, держит).
  bool cancelResult = true;

  @override
  Future<bool> cancel() async {
    calls.add('cancel');
    return cancelResult;
  }

  @override
  Future<void> abandon() async {
    calls.add('abandon');
    if (abandonGate != null) await abandonGate!.future;
  }

  /// Порция звука записи.
  void chunk(int bytes) => onChunk!(Uint8List(bytes));
}

typedef TranscribingRig = (VoiceRecorder recorder, FakeCapture capture, FakeSpeechApi api, VoiceDictation dictation);

/// Рекордер с готовым распознавателем, которому отдаём звук записи (план 29).
/// [fed] — `false`: звук распознавателю не отдаётся (Android), запись
/// классическая. [prepared] — `false`: распознаватель ещё не готов, как при
/// открытии чата (готовит `VoiceRecorder.prepareDictation`).
Future<TranscribingRig> transcribingRig({
  void Function(DictationFailure failure)? onDictationFailed,
  void Function()? onRecordFailed,
  Future<void> Function(String path, int seconds, List<int> waveform)? onSend,
  bool fed = true,
  bool Function()? canSend,
  void Function()? onSendFailed,
  Future<void> Function(bool permanentlyDenied)? onDenied,
  VoidCallback? onPreviewSent,
  bool prepared = true,
  bool Function()? dictationEnabled,
}) async {
  final api = FakeSpeechApi();
  final dictation = VoiceDictation(
    api: api,
    android: false,
    fed: fed,
    startTimeout: const Duration(milliseconds: 40),
    restartDelay: const Duration(milliseconds: 5),
    restartBackoff: const Duration(milliseconds: 20),
    finalDelay: const Duration(milliseconds: 5),
    finalWait: const Duration(milliseconds: 40),
  );
  if (prepared) await dictation.prepare(languageCode: 'ru');
  final capture = FakeCapture();
  final recorder = VoiceRecorder(
    onSend: onSend ?? (_, _, _) async {},
    onDenied: onDenied ?? (_) async {},
    dictation: dictation,
    dictationEnabled: dictationEnabled,
    dictationLanguage: 'ru',
    capture: capture,
    onDictationFailed: onDictationFailed,
    onRecordFailed: onRecordFailed,
    canSend: canSend,
    onSendFailed: onSendFailed,
    onPreviewSent: onPreviewSent,
  );
  return (recorder, capture, api, dictation);
}

/// Нативная обвязка рекордера для теста: микрофон разрешён, путь файла
/// предсказуем, запись без минимума длительности, плагин записи отвечает как
/// пишущий (конструктор `AudioRecorder` открывает его канал, громкость
/// приходит опросом). Вызвать из `setUpAll`.
void fakeVoiceRecorderNative() {
  VoiceRecorder.debugMicrophoneGranted = true;
  VoiceRecorder.debugNewPath = () async => '/tmp/iperon-voice-test.m4a';
  VoiceRecorder.minDuration = Duration.zero;
  VoiceRecorder.nativeTimeout = const Duration(milliseconds: 200);
  const record = MethodChannel('com.llfbandit.record/messages');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(record, (call) async {
    return switch (call.method) {
      'isRecording' => true,
      'getAmplitude' => {'current': -20.0, 'max': -10.0},
      _ => null,
    };
  });
}
