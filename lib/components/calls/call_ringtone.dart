import 'dart:io' show File;

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../desktop.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../media_devices.dart';
import '../../repositories.dart';

/// Рингтон входящего звонка на десктопе (docs/plans/44-desktop-incoming-call-card.md).
///
/// Играет нативно — [Desktop.playSound] по кругу, останавливает [Desktop.stopSound] —
/// через динамик, выбранный в «Звонках»: audioplayers умеет только системный вывод.
/// Один владелец на процесс — хост карточки входящего ([IncomingCallCard]) держит
/// его, пока статус `incoming`. Экран `/call` на десктопе рингтон не заводит: нативный
/// плеер один, и его `dispose` (быстрый новый звонок в кадр, когда прошлый `/call`
/// ещё закрывается) гасил бы чужой рингтон.
///
/// Ошибки проигрывания звонок не роняют, но логируются: рингтон косметика, а вот
/// «звонок пришёл, а звонка не слышно» без лога не разобрать.
class CallRingtone {
  /// Путь ассета рингтона файлом для нативного плеера (пишем разово; путь
  /// переиспользуется, пока файл на месте — см. [_extractFile]).
  static String? _file;

  /// Запуск дошёл до нативного плеера — значит, останавливать нужно и его.
  bool _playing = false;

  /// Токен попытки запуска: инкрементируется в старт/стоп, чтобы стоп, прилетевший
  /// в окно await'ов старта (настройки, устройства, извлечение файла), отменял его —
  /// иначе зацикленный рингтон играл бы поверх разговора.
  int _seq = 0;

  Future<void> start() async {
    if (_playing) return;
    final seq = ++_seq;
    // Динамик — выбранный в «Звонках»; не удалось узнать (настройки, список
    // устройств) — системный вывод: рингтон всё равно должен зазвучать.
    var device = '';
    try {
      final settings = await getIt.get<DeviceRepositories>().settingsDevice.getAll();
      device = MediaDevices.speaker(await MediaDevices.speakers(), settings)?.id ?? '';
    } catch (error, stackTrace) {
      getIt.get<Logger>().handle(error, stackTrace, 'ringtone: speaker');
    }
    try {
      // Файл извлекаем ДО проверки токена: первая загрузка ассета — сотни мс,
      // отмена в этом окне должна успеть.
      final file = await _extractFile();
      if (seq != _seq) return;
      _playing = true;
      await Desktop.playSound(file, device: device);
    } catch (error, stackTrace) {
      // Рингтон косметика — звонок из-за него падать не должен, но и пропасть
      // бесследно не может: иначе «звонок пришёл, а звонка не слышно» не разобрать.
      getIt.get<Logger>().handle(error, stackTrace, 'ringtone: start');
    }
  }

  Future<void> stop() async {
    _seq++;
    if (!_playing) return;
    _playing = false;
    await Desktop.stopSound();
  }

  /// Идущая запись ассета файлом: быстрые подряд звонки ждут её, а не пишут
  /// один и тот же файл параллельно.
  static Future<String>? _extracting;

  /// Путь готов, пока файл на месте (система могла почистить временную
  /// директорию) — иначе извлекаем заново.
  static Future<String> _extractFile() {
    final cached = _file;
    if (cached != null && File(cached).existsSync()) return Future.value(cached);
    return _extracting ??= _extract().whenComplete(() => _extracting = null);
  }

  static Future<String> _extract() async {
    final data = await rootBundle.load('assets/audio/ringtone.wav');
    final file = File(p.join((await getTemporaryDirectory()).path, 'ringtone.wav'));
    await file.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    return _file = file.path;
  }
}
