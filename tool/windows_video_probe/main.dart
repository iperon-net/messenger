// Видеопроба для Windows-ноутбука (docs/plans/39-windows-client.md, шаг 9).
//
// Приложение-зонд диагностической сборки `.github/workflows/windows-sample.yaml`
// (запуск с probe=true: этот файл становится lib/main.dart, плагины — те же,
// что у клиента). Проигрывает файлы из командной строки через стек клиента —
// video_player → video_player_media_kit → libmpv — и пишет в stdout по строке
// JSON на файл, последней строкой — итог; код выхода 0, если все сыграли.
//
// Проверка не глазами: клиент на ноутбуке не залогинен, экран бывает закрыт.
// Инициализация (размер, длительность), ход позиции на скоростях 1.0 и 2.0,
// конец файла, зацикливание, громкость и кадры в слое — два снимка
// RenderRepaintBoundary во время движения картинки должны различаться.
//
//   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\go.ps1 -Build sample-probe-<run> -ExeArgs "C:\iperon\in\probe-h264.mp4 C:\iperon\in\probe-hevc.mp4"
import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player_media_kit/video_player_media_kit.dart';

const _timeout = Duration(seconds: 30);
final _boundary = GlobalKey();

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (args.isEmpty) {
    stdout.writeln('usage: sample <video> [<video> ...]');
    await stdout.flush();
    exit(2);
  }

  try {
    // Точка отказа бэкенда: libmpv-2.dll не загрузился — дальше пробовать нечего.
    VideoPlayerMediaKit.ensureInitialized(windows: true);
  } catch (error) {
    _emit({'backend': 'failed', 'error': '$error'});
    await stdout.flush();
    exit(1);
  }
  _emit({'backend': 'ready'});

  // Видео в дереве виджетов: кадры идут в слой текстуры, как в клиенте.
  runApp(
    Center(
      child: RepaintBoundary(key: _boundary, child: _ProbeView()),
    ),
  );
  await WidgetsBinding.instance.endOfFrame;

  var failed = 0;
  for (final path in args) {
    final result = await _probe(path);
    _emit(result);
    if (result['ok'] != true) failed++;
  }
  _emit({'probe': 'done', 'files': args.length, 'failed': failed});
  await stdout.flush();
  await Future<void>.delayed(const Duration(milliseconds: 300));
  exit(failed == 0 ? 0 : 1);
}

class _ProbeView extends StatefulWidget {
  @override
  State<_ProbeView> createState() => _ProbeViewState();
}

class _ProbeViewState extends State<_ProbeView> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    _holder = this;
  }

  @override
  void dispose() {
    _holder = null;
    super.dispose();
  }

  /// Показывает видео контроллера (null — убрать) в дереве виджетов.
  // ignore: use_setters_to_change_properties
  void show(VideoPlayerController? controller) => setState(() => _controller = controller);

  @override
  Widget build(BuildContext context) => _controller == null ? const SizedBox.shrink() : VideoPlayer(_controller!);
}

_ProbeViewState? _holder;

void _emit(Map<String, Object?> data) => stdout.writeln(jsonEncode(data));

/// Отношение хода позиции к ходу часов за [seconds]: 1.0 — обычная скорость,
/// 2.0 — ускоренная, около 0 — позиция стоит (кадры не идут).
Future<double> _rate(VideoPlayerController controller, int seconds) async {
  final from = controller.value.position;
  final clock = Stopwatch()..start();
  await Future<void>.delayed(Duration(seconds: seconds));
  return (controller.value.position - from).inMicroseconds / clock.elapsedMicroseconds;
}

/// Сумма яркости по сетке 8×8 из снимка слоя (pixelRatio 0.05 — дёшево).
Future<int> _brightness() async {
  final boundary = _boundary.currentContext?.findRenderObject() as RenderRepaintBoundary?;
  if (boundary == null) return -1;
  final image = await boundary.toImage(pixelRatio: 0.05);
  try {
    final bytes = await image.toByteData();
    if (bytes == null) return -1;
    final data = bytes.buffer.asUint8List();
    var sum = 0;
    for (var y = 0; y < 8; y++) {
      for (var x = 0; x < 8; x++) {
        final column = (image.width - 1) * x ~/ 7;
        final row = (image.height - 1) * y ~/ 7;
        final i = (row * image.width + column) * 4;
        sum += data[i] + data[i + 1] + data[i + 2];
      }
    }
    return sum;
  } finally {
    image.dispose();
  }
}

/// Кадры в слое: движущаяся картинка за 400 мс меняет снимок.
Future<String> _frames() async {
  final first = await _brightness();
  await Future<void>.delayed(const Duration(milliseconds: 400));
  final second = await _brightness();
  if (first < 0 || second < 0) return 'no boundary';
  if (first + second == 0) return 'black';
  return first == second ? 'same' : 'changed';
}

Future<Map<String, Object?>> _probe(String path) async {
  final result = <String, Object?>{'file': path.split(RegExp(r'[\\/]')).last, 'ok': false};
  final clock = Stopwatch()..start();
  final controller = VideoPlayerController.file(
    File(path),
    // Как в video_message_player и media_viewer: звук видео не глушит остальное.
    videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
  );
  _holder?.show(controller);
  try {
    await controller.initialize().timeout(_timeout);
    result['initMs'] = clock.elapsedMilliseconds;
    final size = controller.value.size;
    result['size'] = '${size.width.toInt()}x${size.height.toInt()}';
    final duration = controller.value.duration;
    result['durationMs'] = duration.inMilliseconds;
    if (duration < const Duration(seconds: 6)) throw StateError('clip is too short for the probe');

    // Обычная скорость: с начала, кадры в слое — пока картинка движется.
    await controller.play();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    result['frames'] = await _frames();
    result['rate1'] = await _rate(controller, 2);

    // Ускоренная: снова с начала, чтобы ролик не кончился на замере.
    await controller.seekTo(Duration.zero);
    await controller.setPlaybackSpeed(2.0);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    result['rate2'] = await _rate(controller, 2);
    await controller.setPlaybackSpeed(1.0);

    await controller.setVolume(0);
    await controller.setVolume(1);
    result['volume'] = controller.value.volume;

    // Конец файла: без зацикливания воспроизведение останавливается на конце.
    await controller.seekTo(duration - const Duration(seconds: 2));
    await controller.play();
    final ended = Stopwatch()..start();
    while (controller.value.isPlaying && ended.elapsed < const Duration(seconds: 8)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    result['completed'] = !controller.value.isPlaying && duration - controller.value.position < const Duration(seconds: 1);

    // Зацикливание: с конца файл начинается снова.
    await controller.setLooping(true);
    await controller.seekTo(duration - const Duration(milliseconds: 700));
    final nearEnd = controller.value.position > const Duration(seconds: 1);
    await controller.play();
    final looped = Stopwatch()..start();
    while (controller.value.position > const Duration(seconds: 1) && looped.elapsed < const Duration(seconds: 6)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    result['looped'] = nearEnd && controller.value.position <= const Duration(seconds: 1);

    result['ok'] =
        result['frames'] == 'changed' &&
        (result['rate1']! as double) > 0.7 &&
        (result['rate2']! as double) > 1.5 &&
        result['completed'] == true &&
        result['looped'] == true;
  } catch (error) {
    result['error'] = controller.value.errorDescription ?? '$error';
  } finally {
    _holder?.show(null);
    await controller.dispose();
  }
  return result;
}
