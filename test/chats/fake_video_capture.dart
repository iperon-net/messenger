import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:messenger/screens/chats/video_message_recorder.dart';

/// Камера на фейке: клип начинается сразу и файл создаёт в `stop`, если тест
/// не держит старт ([startGate]) и не ломает его ([failStart]).
class FakeVideoCapture implements VideoCapture {
  FakeVideoCapture({this.previewChild});

  bool opened = false;
  bool failStart = false;

  /// `stop` без файла: сессия оборвалась (свернули приложение, звонок).
  bool loseOnStop = false;
  double ratio = 0.75;

  /// Что показывать живым превью (соотношение [ratio]).
  final Widget? previewChild;

  /// Держит запуск камеры, пока тест не отпустит.
  Completer<void>? startGate;

  /// Пути и настройки клипов по порядку.
  final clips = <String>[];
  final settings = <VideoCaptureSettings>[];
  int releases = 0;

  @override
  double? get aspectRatio => opened ? ratio : null;

  @override
  Widget preview() => previewChild ?? const SizedBox.shrink();

  @override
  Future<void> start(String path, VideoCaptureSettings settings) async {
    final gate = startGate;
    if (gate != null) await gate.future;
    if (failStart) throw StateError('camera is busy');
    opened = true;
    clips.add(path);
    this.settings.add(settings);
  }

  @override
  Future<String?> stop() async {
    if (!opened) return null;
    opened = false;
    if (loseOnStop) return null;
    await File(clips.last).writeAsBytes(List.filled(8, 1));
    return clips.last;
  }

  @override
  Future<void> release() async {
    opened = false;
    releases++;
  }
}
