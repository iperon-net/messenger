// Видеопроба для Windows-ноутбука (docs/plans/39-windows-client.md, шаг 9).
//
// Приложение-зонд диагностической сборки `.github/workflows/windows-sample.yaml`
// (запуск с probe=true: этот файл становится lib/main.dart, плагины — те же,
// что у клиента, включая вендоренную копию media_kit_video). Проигрывает файлы
// из командной строки через стек клиента — video_player → video_player_media_kit
// → libmpv — и пишет в stdout по строке JSON на файл, последней строкой — итог;
// код выхода 0, если все сыграли.
//
// Проверка не глазами: клиент на ноутбуке не залогинен, экран бывает закрыт.
// Инициализация (размер, длительность), ход позиции на скоростях 1.0 и 2.0,
// конец файла, зацикливание, громкость и кадры в слое — два снимка
// RenderRepaintBoundary во время движения картинки должны различаться.
//
//   sample [параметры] <видео> [<видео> ...]
//     --pixels=0     не снимать слой (только воспроизведение)
//     --direct       без video_player: media_kit напрямую, с явными --hwdec/--vo
//     --hwdec=VALUE  mpv hwdec для --direct (по умолчанию auto — как в pub-пакете
//                    media_kit_video; в вендоренной копии дефолт no)
//     --vo=VALUE     mpv vo для --direct (по умолчанию libmpv)
//     --play=SECONDS сколько играть в --direct (по умолчанию 6)
//
//   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\go.ps1 -Build sample-probe-<run> -ExeArgs "C:\iperon\in\probe-h264.mp4 C:\iperon\in\probe-hevc.mp4"
//   ... -ExeArgs "--direct --hwdec=auto C:\iperon\in\probe-hevc.mp4"
import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player_media_kit/video_player_media_kit.dart';

const _timeout = Duration(seconds: 30);
const _clipTimeout = Duration(seconds: 45);
final _boundary = GlobalKey();

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  var pixels = true;
  var direct = false;
  var hwdec = 'auto';
  var vo = 'libmpv';
  var play = 6;
  final files = <String>[];
  for (final arg in args) {
    if (arg.startsWith('--pixels=')) {
      pixels = arg != '--pixels=0';
    } else if (arg == '--direct') {
      direct = true;
    } else if (arg.startsWith('--hwdec=')) {
      hwdec = arg.substring(8);
    } else if (arg.startsWith('--vo=')) {
      vo = arg.substring(5);
    } else if (arg.startsWith('--play=')) {
      play = int.tryParse(arg.substring(7)) ?? play;
    } else if (!arg.startsWith('--')) {
      files.add(arg);
    }
  }
  if (files.isEmpty) {
    stdout.writeln('usage: sample [--pixels=0] [--direct [--hwdec=auto] [--vo=libmpv] [--play=6]]] <video> [...]');
    await stdout.flush();
    exit(2);
  }

  try {
    // Точка отказа бэкенда: libmpv-2.dll не загрузился — дальше пробовать нечего.
    MediaKit.ensureInitialized();
    if (!direct) VideoPlayerMediaKit.ensureInitialized(windows: true);
  } catch (error) {
    _emit({'backend': 'failed', 'error': '$error'});
    await stdout.flush();
    exit(1);
  }
  _emit({'backend': 'ready', 'mode': direct ? 'direct' : 'video_player', 'pixels': pixels});

  // Видео в дереве виджетов: кадры идут в слой текстуры, как в клиенте.
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(key: _boundary, child: _ProbeView()),
      ),
    ),
  );
  await WidgetsBinding.instance.endOfFrame;

  var failed = 0;
  for (final path in files) {
    final Map<String, Object?> result;
    if (direct) {
      // Как и с video_player: зависший ролик — «timeout», дальше следующий.
      result = await _direct(
        path,
        hwdec: hwdec,
        vo: vo,
        seconds: play,
        pixels: pixels,
      ).timeout(_clipTimeout, onTimeout: () => _result(path, 'timeout'));
    } else {
      // Один ролик не должен утянуть остальные: зависший — «timeout» и дальше.
      result = await _probe(path, pixels: pixels).timeout(_clipTimeout, onTimeout: () => _result(path, 'timeout'));
    }
    _emit(result);
    if (result['ok'] != true) failed++;
  }
  _emit({'probe': 'done', 'files': files.length, 'failed': failed});
  await stdout.flush();
  await Future<void>.delayed(const Duration(milliseconds: 300));
  exit(failed == 0 ? 0 : 1);
}

/// Видео в дереве: контроллер video_player или (режим --direct) media_kit.
class _ProbeView extends StatefulWidget {
  @override
  State<_ProbeView> createState() => _ProbeViewState();
}

class _ProbeViewState extends State<_ProbeView> {
  VideoPlayerController? _video;
  VideoController? _media;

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

  /// Показывает видео контроллера (без аргументов — убрать) в дереве виджетов.
  // ignore: use_setters_to_change_properties
  void show({VideoPlayerController? video, VideoController? media}) => setState(() {
    _video = video;
    _media = media;
  });

  @override
  Widget build(BuildContext context) {
    final video = _video, media = _media;
    if (video != null) return VideoPlayer(video);
    if (media != null) return Video(controller: media);
    return const SizedBox.shrink();
  }
}

_ProbeViewState? _holder;

void _emit(Map<String, Object?> data) => stdout.writeln(jsonEncode(data));

Map<String, Object?> _result(String path, String? error) => {'file': path.split(RegExp(r'[\\/]')).last, 'ok': false, 'error': ?error};

/// Отношение хода позиции к ходу часов за [seconds]: 1.0 — обычная скорость,
/// 2.0 — ускоренная, около 0 — позиция стоит (кадры не идут).
Future<double> _rate(Duration Function() position, int seconds) async {
  final from = position();
  final clock = Stopwatch()..start();
  await Future<void>.delayed(Duration(seconds: seconds));
  return (position() - from).inMicroseconds / clock.elapsedMicroseconds;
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
Future<String> _pixels(bool enabled) async {
  if (!enabled) return 'skipped';
  try {
    final first = await _brightness().timeout(_timeout);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final second = await _brightness().timeout(_timeout);
    if (first < 0 || second < 0) return 'no boundary';
    if (first + second == 0) return 'black';
    return first == second ? 'same' : 'changed ($first/$second)';
  } catch (error) {
    var line = '$error'.split('\n').first;
    if (line.length > 80) line = line.substring(0, 80);
    return 'failed: $line';
  }
}

// Номер текущей пробы: «timeout» в main не останавливает прошлую — её finally
// не должен снимать видео следующей, когда она до него доберётся.
int _probeSerial = 0;

Future<Map<String, Object?>> _probe(String path, {required bool pixels}) async {
  final mine = ++_probeSerial;
  final result = _result(path, null);
  final clock = Stopwatch()..start();
  final controller = VideoPlayerController.file(
    File(path),
    // Как в video_message_player и media_viewer: звук видео не глушит остальное.
    videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
  );
  _holder?.show(video: controller);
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
    result['frames'] = await _pixels(pixels);
    result['rate1'] = await _rate(() => controller.value.position, 2);

    // Ускоренная: снова с начала, чтобы ролик не кончился на замере.
    await controller.seekTo(Duration.zero);
    await controller.setPlaybackSpeed(2.0);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    result['rate2'] = await _rate(() => controller.value.position, 2);
    await controller.setPlaybackSpeed(1.0);

    await controller.setVolume(0);
    result['volume'] = controller.value.volume;
    await controller.setVolume(1);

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
        (!pixels || (result['frames'] as String).startsWith('changed')) &&
        (result['rate1']! as double) > 0.7 &&
        (result['rate2']! as double) > 1.5 &&
        result['completed'] == true &&
        result['looped'] == true &&
        // Громкость отключилась (0) и вернулась (1).
        result['volume'] == 0 &&
        controller.value.volume == 1;
  } catch (error) {
    result['error'] = controller.value.errorDescription ?? '$error';
  } finally {
    if (mine == _probeSerial) _holder?.show();
    await controller.dispose();
  }
  return result;
}

/// media_kit напрямую с явными hwdec/vo — сравнить декодеры на одном файле.
Future<Map<String, Object?>> _direct(
  String path, {
  required String hwdec,
  required String vo,
  required int seconds,
  required bool pixels,
}) async {
  final mine = ++_probeSerial;
  final result = _result(path, null);
  result['hwdec'] = hwdec;
  result['vo'] = vo;
  final clock = Stopwatch()..start();
  // Подробный лог mpv: строки аудиовыхода (ao/wasapi, «AO: …») — единственное
  // свидетельство звука без ушей: пиковый метр Windows на этом ноутбуке слеп.
  final audioLog = <String>[];
  final player = Player(configuration: const PlayerConfiguration(logLevel: MPVLogLevel.v));
  final log = player.stream.log.listen((line) {
    if (audioLog.length < 14 && (line.prefix.startsWith('ao') || line.text.contains('AO:'))) {
      audioLog.add('${line.prefix}: ${line.text}'.trim());
    }
  });
  try {
    final controller = VideoController(
      player,
      configuration: VideoControllerConfiguration(vo: vo, hwdec: hwdec),
    );
    _holder?.show(media: controller);
    // Подписка — до open: параметры могут прийти раньше, чем open вернётся,
    // и тогда первая же проба ждала бы впустую до таймаута.
    final videoParams = player.stream.videoParams.firstWhere((p) => p.w != null && p.h != null);
    await player.open(Media(path), play: true);
    final now = player.state.videoParams;
    final params = now.w != null && now.h != null ? now : await videoParams.timeout(_timeout);
    result['initMs'] = clock.elapsedMilliseconds;
    result['size'] = '${params.w}x${params.h}';
    result['frames'] = await _pixels(pixels);
    result['rate'] = await _rate(() => player.state.position, seconds);
    result['durationMs'] = player.state.duration.inMilliseconds;
    result['ok'] = (!pixels || (result['frames'] as String).startsWith('changed')) && (result['rate']! as double) > 0.5;
  } catch (error) {
    result['error'] = '$error';
  } finally {
    await log.cancel();
    result['mpv'] = audioLog;
    if (mine == _probeSerial) _holder?.show();
    await player.dispose();
  }
  return result;
}
