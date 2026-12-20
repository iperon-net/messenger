import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../chats/voice_dictation.dart';
import '../../chats/voice_player.dart';
import '../../desktop.dart';
import '../../di.dart';
import '../../i18n/translations.g.dart';
import '../../logger.dart';
import '../../media_devices.dart';
import '../../themes.dart';
import '../../platform.dart';
import '../../repositories.dart';
import '../../models.dart' as models;

/// Запись голосового (как в Telegram): удерживаешь микрофон — пишется,
/// отпустил — отправилось; влево — отмена, вверх — «замок» (пишется без
/// пальца, потом «Отмена» или отправка тапом по кругу); по диагонали
/// вверх-влево на цель «Текст» — диктовка (план 28: голосовое отбрасывается,
/// надиктованный текст попадает в поле ввода).
enum VoiceRecordState { idle, recording, locked }

class VoiceRecorder extends ChangeNotifier {
  /// Готовая запись: файл (AAC в `.m4a`), секунды, волна 0..31.
  final Future<void> Function(String path, int seconds, List<int> waveform) onSend;

  /// Нет разрешения на микрофон; [permanently] — система больше не спросит,
  /// нужно вести в настройки.
  final Future<void> Function(bool permanently) onDenied;

  /// Можно ли начать запись (например, новичку голосовые нельзя — объясняет
  /// сам и возвращает `false`); `null` — всегда можно.
  final bool Function()? canStart;

  /// Диктовка при записи (план 28); `null` — фича выключена/недоступна, цели
  /// «Текст» нет и жесты как раньше. Текст из диктовки — в [onDictation].
  final VoiceDictation? dictation;

  /// Надиктованный текст: вставить в поле ввода у курсора.
  final void Function(String text)? onDictation;

  /// Диктовка сорвалась — пользователю нужно объяснить почему (текст уже
  /// набран: слушание прекратилось, отпускание вставит сказанное; не набран:
  /// всё отменено).
  final void Function(DictationFailure failure)? onDictationFailed;

  /// Голосовое не записалось: натив не стартовал или запись не остановилась,
  /// сообщения не будет — молчать об этом нельзя.
  final void Function()? onRecordFailed;

  /// Язык приложения для распознавания (BCP-47 без региона, `ru`/`en`).
  final String dictationLanguage;

  VoiceRecorder({
    required this.onSend,
    required this.onDenied,
    this.canStart,
    this.dictation,
    this.onDictation,
    this.onDictationFailed,
    this.onRecordFailed,
    this.dictationLanguage = 'en',
  }) {
    dictation?.addListener(notifyListeners);
    dictation?.onFailure = _dictationFailed;
  }

  static const cancelDistance = 110.0;
  static const lockDistance = 70.0;

  /// Зоны расходятся веером от точки нажатия: вбок влево — отмена,
  /// вертикально вверх — замок, диагональ вверх-влево между ними — диктовка.
  /// Жест короткий: до цели «Текст» меньше 100 px по прямой.
  static const dictationDistance = 70.0;
  static const dictationSideDistance = 40.0;

  /// Замок — только близко к вертикали, отмена — только вбок; иначе
  /// диагональ к «Тексту» срабатывала бы как соседний жест. Коридор замка
  /// примыкает к зоне диктовки: на высоте замка жест — всегда либо замок, либо
  /// диктовка, без мёртвой полосы между ними.
  static const lockCorridor = dictationSideDistance;
  static const cancelFloor = 60.0;

  /// Отмена: вбок влево; при доступной диктовке — только с малым подъёмом.
  static bool cancelZone(Offset drag, {required bool canDictate}) => drag.dx <= -cancelDistance && (!canDictate || drag.dy > -cancelFloor);

  /// Замок: вверх; при доступной диктовке — только близко к вертикали.
  static bool lockZone(Offset drag, {required bool canDictate}) => drag.dy <= -lockDistance && (!canDictate || drag.dx > -lockCorridor);

  /// Диктовка: диагональ вверх-влево.
  static bool dictationZone(Offset drag) => drag.dx <= -dictationSideDistance && drag.dy <= -dictationDistance;

  /// Короче — не отправляем, подсказываем «Удерживайте».
  static const minDuration = Duration(milliseconds: 700);

  /// Пауза между остановкой записи голосового и стартом распознавания:
  /// плагину речи нужно отдышаться после чужого звука (его README).
  /// Не const: тесты укорачивают.
  @visibleForTesting
  static Duration dictationSwitchDelay = const Duration(milliseconds: 150);

  /// Плагин записи. Не final: рекордер, который не поддался ни cancel, ни
  /// stop, освобождается сразу и заменяется новым.
  AudioRecorder _recorder = AudioRecorder();
  final _clock = Stopwatch();
  final _levels = <double>[];
  Timer? _tick;
  Timer? _hintTimer;
  StreamSubscription<Amplitude>? _amplitude;
  bool _starting = false;
  bool _releasedWhileStarting = false;

  /// Плагин записи держит микрофон. В диктовке — нет: микрофон у одного
  /// потребителя, плагины записи и распознавания не работают одновременно.
  bool _voiceRunning = false;

  /// Идущая остановка нативной записи. Новая запись ждёт её: запасной `stop`
  /// старого стирания иначе мог бы остановить уже новую запись.
  Future<void>? _discarding;

  /// Нативный вызов плагина записи не должен висеть вечно: не вернулся —
  /// считается сбоем (см. `_haltNative`). Не const: тесты укорачивают.
  @visibleForTesting
  static Duration nativeTimeout = const Duration(seconds: 3);

  VoiceRecordState state = VoiceRecordState.idle;
  Duration get elapsed => _clock.elapsed;

  /// Текущая громкость 0..1 — пульсирует круг под пальцем.
  double level = 0;

  /// Смещение пальца от точки нажатия (влево/вверх; вправо и вниз — не дальше точки нажатия).
  Offset drag = Offset.zero;

  /// Короткий тап — подсказка «Удерживайте, чтобы записать».
  bool holdHint = false;

  /// Палец дошёл до цели «Текст», идёт диктовка; режим липкий до отпускания. Запись
  /// голосового к этому моменту стёрта: отпускание где угодно — текст (пустой
  /// текст — отмена), вернуться к голосовому в этом жесте нельзя.
  bool _dictating = false;
  bool get dictating => _dictating;

  /// Номер входа в зону «Текст»: переключение на распознаватель идёт с
  /// ожиданиями, поздние шаги прошлого жеста — мимо.
  int _dictationAttempt = 0;

  /// Отложенные колбэки (завершение `start` диктовки) после dispose мимо.
  bool _disposed = false;

  bool get active => state != VoiceRecordState.idle;

  /// Тестам: эмуляция успешного `press()` — нативный плагин записи не трогаем.
  @visibleForTesting
  void debugMarkVoiceRunning() => _voiceRunning = true;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Есть доступ к микрофону; нет — спрашиваем (запись не начинаем: палец всё
  /// равно отпустят ради системного диалога) или [onDenied]. На macOS нет
  /// `permission_handler` — там через канал desktop.
  Future<bool> _microphoneAllowed() async {
    if (AppPlatform.isDesktop) {
      switch (await Desktop.mediaAccess(MediaKind.microphone)) {
        case MediaAccess.granted:
          return true;
        case MediaAccess.notDetermined:
          if (!await Desktop.requestMediaAccess(MediaKind.microphone)) await onDenied(true);
          return false;
        case MediaAccess.denied:
          await onDenied(true);
          return false;
      }
    }
    final status = await Permission.microphone.status;
    if (status.isGranted) return true;
    if (status.isPermanentlyDenied) {
      await onDenied(true);
    } else {
      final result = await Permission.microphone.request();
      if (!result.isGranted) await onDenied(result.isPermanentlyDenied);
    }
    return false;
  }

  /// Палец лёг на микрофон.
  Future<void> press() async {
    if (active || _starting) return;
    if (canStart?.call() == false) return;
    if (!await _microphoneAllowed()) return;
    // Чат закрыли, пока спрашивали разрешение.
    if (_disposed) return;
    _starting = true;
    _releasedWhileStarting = false;
    await VoicePlayer.instance.stop();
    HapticFeedback.mediumImpact();
    // Готовим диктовку заранее: на первом нажатии iOS спросит разрешение на
    // распознавание речи, дальше цель «Текст» уже видна (не ждём — запись не
    // должна ждать системный диалог).
    unawaited(dictation?.prepare(languageCode: dictationLanguage) ?? Future.value());
    await _discarding;
    if (_disposed) return;
    try {
      // Десктоп: микрофон из «Настройки → Общие» (если подключён).
      final device = AppPlatform.isDesktop
          ? await MediaDevices.recordingMicrophone(_recorder, await getIt.get<DeviceRepositories>().settingsDevice.getAll())
          : null;
      await _recorder
          .start(
            RecordConfig(
              // AAC-LC моно 32 кбит/с: ~240 КБ в минуту, играется везде.
              encoder: AudioEncoder.aacLc,
              bitRate: 32000,
              sampleRate: 44100,
              numChannels: 1,
              noiseSuppress: true,
              device: device,
              iosConfig: const IosRecordConfig(
                categoryOptions: [IosAudioCategoryOption.defaultToSpeaker, IosAudioCategoryOption.allowBluetooth],
              ),
            ),
            path: await _newPath(),
          )
          .timeout(nativeTimeout);
    } on TimeoutException {
      // Натив не вернулся: семафор рекордера занят, и поздний запуск мог бы
      // остаться без хозяина — рекордер заменяем.
      _starting = false;
      _logNativeTimeout('start');
      await _replaceRecorder(hung: true);
      onRecordFailed?.call();
      return;
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.start');
      _starting = false;
      onRecordFailed?.call();
      return;
    }
    if (_disposed) {
      // Чат закрыли, пока натив запускался: запись могла начаться уже после
      // dispose — микрофон освобождаем, таймеры и подписки не создаём.
      _starting = false;
      unawaited(_discardNative('late start'));
      return;
    }
    _starting = false;
    _voiceRunning = true;
    _levels.clear();
    level = 0;
    drag = Offset.zero;
    holdHint = false;
    state = VoiceRecordState.recording;
    _clock
      ..reset()
      ..start();
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) => _notify());
    _amplitude = _recorder.onAmplitudeChanged(const Duration(milliseconds: 50)).listen((a) {
      // dBFS: −45 и тише — тишина, 0 — максимум.
      level = ((a.current + 45) / 45).clamp(0.0, 1.0);
      _levels.add(level);
    });
    _notify();
    // Отпустили, пока запись запускалась, — это короткий тап.
    if (_releasedWhileStarting) await release();
  }

  /// Палец двигается: вбок влево — к отмене, вверх — к замку, по диагонали
  /// вверх-влево — к «Тексту» (диктовка).
  void move(Offset delta) {
    if (state != VoiceRecordState.recording) return;
    drag = Offset(math.min(0, drag.dx + delta.dx), math.min(0, drag.dy + delta.dy));
    // В диктовке жест уже сделан: палец болтается, пока говорим.
    if (_dictating) {
      _notify();
      return;
    }
    final canDictate = dictation?.ready ?? false;
    if (cancelZone(drag, canDictate: canDictate)) {
      HapticFeedback.lightImpact();
      cancel();
      return;
    }
    if (lockZone(drag, canDictate: canDictate)) {
      HapticFeedback.mediumImpact();
      state = VoiceRecordState.locked;
      drag = Offset.zero;
      _notify();
      return;
    }
    if (canDictate && dictationZone(drag)) {
      HapticFeedback.mediumImpact();
      _dictating = true;
      unawaited(_beginDictation(++_dictationAttempt));
    }
    _notify();
  }

  /// Палец дошёл до цели «Текст». Микрофон у одного потребителя: запись голосового
  /// прекращается и стирается, дальше слушает только распознаватель — плагины
  /// не умеют писать и распознавать одновременно (на iOS это два AVAudioEngine
  /// на одном входе). Таймер панели тикает дальше, как в Telegram.
  Future<void> _beginDictation(int attempt) async {
    if (!await _discardVoice()) {
      // Голосовое не стёрлось — микрофон может быть занят записью;
      // распознаватель не стартуем.
      if (_disposed || !_dictating || attempt != _dictationAttempt) return;
      _reset();
      onDictationFailed?.call(DictationFailure.notStarted);
      return;
    }
    await Future<void>.delayed(dictationSwitchDelay);
    if (_disposed || !_dictating || attempt != _dictationAttempt) return;
    // Сбой объяснит движок через onFailure; без объяснения он отказывает
    // молча (готовность пропала за время переключения) — говорим сами.
    final started = await dictation?.start() ?? false;
    if (started || _disposed || !_dictating || attempt != _dictationAttempt) return;
    _dictating = false;
    _reset();
    onDictationFailed?.call(DictationFailure.notStarted);
  }

  /// Остановить и стереть запись голосового; таймер не трогаем. `false` —
  /// стереть не вышло: запись, возможно, ещё пишется, микрофон не отдавать.
  Future<bool> _discardVoice() {
    if (!_voiceRunning) return Future<bool>.value(true);
    _voiceRunning = false;
    _amplitude?.cancel();
    _amplitude = null;
    _levels.clear();
    level = 0;
    return _discarding = _discardVoiceNow().whenComplete(() => _discarding = null);
  }

  Future<bool> _discardVoiceNow() async => (await _haltNative(delete: true)).direct;

  /// Остановить нативную запись, перепробовав оба способа: [delete] — стереть
  /// (`cancel`), иначе сохранить и вернуть путь (`stop`). Не вышло — другим
  /// способом: запись не спасти, но микрофон свободен; не вышло и это —
  /// рекордер завис, освобождаем его и заводим новый. `direct` — сработал
  /// первый способ.
  Future<({bool direct, String? path})> _haltNative({required bool delete}) async {
    try {
      if (delete) {
        await _recorder.cancel().timeout(nativeTimeout);
        return (direct: true, path: null);
      }
      return (direct: true, path: await _recorder.stop().timeout(nativeTimeout));
    } on TimeoutException {
      // Вызов завис: семафор плагина занят, второй до платформы не дойдёт —
      // сразу новый рекордер, не заставляя палец ждать ещё два таймаута.
      _logNativeTimeout(delete ? 'cancel' : 'stop');
      await _replaceRecorder(hung: true);
      return (direct: false, path: null);
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, delete ? 'VoiceRecorder.cancel' : 'VoiceRecorder.stop');
    }
    try {
      if (delete) {
        final path = await _recorder.stop().timeout(nativeTimeout);
        if (path != null) _deleteQuietly(path);
      } else {
        await _recorder.cancel().timeout(nativeTimeout);
      }
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.fallback');
      await _replaceRecorder();
    }
    return (direct: false, path: null);
  }

  /// Рекордер не поддался ни cancel, ни stop и держит микрофон — дольше,
  /// чем открыта панель. После зависшего вызова ([hung]) его семафор занят, и
  /// каждая следующая запись ждала бы вечно: заводим новый экземпляр (чат
  /// уже закрыт — новый некому освободить), зависший освобождаем в фоне —
  /// не вышло, только лог: достучаться до него больше нельзя.
  Future<void> _replaceRecorder({bool hung = false}) async {
    final stuck = _recorder;
    if (!_disposed) _recorder = AudioRecorder();
    final disposing = stuck.dispose().timeout(nativeTimeout).catchError((Object e, StackTrace s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.replaceRecorder');
    });
    if (!hung) await disposing;
  }

  void _logNativeTimeout(String call) {
    getIt.get<Logger>().warning('VoiceRecorder.$call did not return within $nativeTimeout');
  }

  /// Освободить микрофон нативного рекордера (запись началась без хозяина).
  Future<void> _discardNative(String what) async {
    try {
      await _recorder.cancel().timeout(nativeTimeout);
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.$what');
    }
  }

  /// Палец отпущен: диктовка — текст (голосовое уже стёрто); запись —
  /// отправить; «замок» — продолжаем писать.
  Future<void> release() async {
    if (_starting) {
      _releasedWhileStarting = true;
      return;
    }
    if (_dictating) {
      await _finishDictation();
      return;
    }
    if (state == VoiceRecordState.recording) {
      // Голосовое стёрто, а диктовка не началась (отпущен в момент
      // переключения) — отправлять нечего.
      if (_voiceRunning) {
        await send();
      } else {
        _reset();
      }
    }
  }

  /// Палец отпущен в диктовке: текст пуст — это просто отмена (решение плана
  /// 28), непустой — в [onDictation].
  Future<void> _finishDictation() async {
    final text = await _stopDictation();
    await _discardVoice(); // отпущен раньше, чем запись успели стереть
    _reset();
    if (text.isNotEmpty) onDictation?.call(text);
  }

  /// Диктовка сорвалась (движок уже погасил распознавание). Голосовое стёрто
  /// в начале диктовки — продолжать нечем. Что-то успело распознаться —
  /// текст остаётся в пилюле до отпускания, но слушание прекратилось:
  /// молчать нельзя, пользователь говорил бы впустую. Ничего не успело —
  /// отменяем.
  void _dictationFailed(DictationFailure failure) {
    if (_disposed || !_dictating) return;
    onDictationFailed?.call(failure);
    if (dictation?.text.trim().isNotEmpty ?? false) {
      _notify();
      return;
    }
    _dictating = false;
    unawaited(dictation?.finish() ?? Future<void>.value());
    _reset();
  }

  /// Погасить диктовку, вернув накопленный текст ('' — диктовки не было).
  Future<String> _stopDictation() async {
    final d = dictation;
    if (d == null || !_dictating) return '';
    _dictating = false;
    try {
      return await d.finish();
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.dictation.finish');
      return '';
    }
  }

  Future<void> send() async {
    if (!active || !_voiceRunning) return;
    final duration = _clock.elapsed;
    final waveform = _waveform();
    final path = await _stop();
    if (path == null) {
      // Запись не остановилась — голосовое не спасти.
      onRecordFailed?.call();
      return;
    }
    if (duration < minDuration) {
      _deleteQuietly(path);
      _showHint();
      return;
    }
    HapticFeedback.lightImpact();
    await onSend(path, math.max(1, (duration.inMilliseconds / 1000).round()), waveform);
  }

  Future<void> cancel() async {
    if (!active) return;
    await _stopDictation();
    final voice = _voiceRunning;
    _voiceRunning = false;
    _reset();
    if (!voice) return;
    final halting = _haltNative(delete: true);
    _discarding = halting.whenComplete(() => _discarding = null);
    await halting;
  }

  Future<String?> _stop() async {
    _voiceRunning = false;
    _reset();
    final halting = _haltNative(delete: false);
    _discarding = halting.whenComplete(() => _discarding = null);
    return (await halting).path;
  }

  void _reset() {
    _tick?.cancel();
    _amplitude?.cancel();
    _amplitude = null;
    _clock.stop();
    state = VoiceRecordState.idle;
    drag = Offset.zero;
    level = 0;
    _dictating = false;
    _notify();
  }

  void _showHint() {
    holdHint = true;
    _notify();
    _hintTimer?.cancel();
    _hintTimer = Timer(const Duration(milliseconds: 1600), () {
      holdHint = false;
      _notify();
    });
  }

  /// Громкость по времени → [models.Message.voiceWaveformBars] столбиков
  /// (максимум в каждом отрезке), 0..31.
  List<int> _waveform() {
    const bars = models.Message.voiceWaveformBars;
    if (_levels.isEmpty) return const [];
    return [
      for (var i = 0; i < bars; i++)
        () {
          final from = i * _levels.length ~/ bars;
          final to = math.max(from + 1, (i + 1) * _levels.length ~/ bars);
          final peak = _levels.sublist(from, math.min(to, _levels.length)).fold<double>(0, math.max);
          return (peak * 31).round();
        }(),
    ];
  }

  static Future<String> _newPath() async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'chat_media'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return p.join(dir.path, 'voice_${DateTime.now().microsecondsSinceEpoch}.m4a');
  }

  static void _deleteQuietly(String path) {
    File(path).delete().ignore();
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    dictation?.removeListener(notifyListeners);
    dictation?.onFailure = null;
    final voice = _voiceRunning;
    // Синхронно, пока нотификации живы: сброс не откладывается за dispose().
    _dictating = false;
    _reset();
    _disposed = true;
    // Гасим диктовку (микрофон распознавания не должен остаться активным
    // после закрытия чата) и нативную запись; ошибки не проглатываем.
    unawaited(dictation?.finish() ?? Future<void>.value());
    if (voice) {
      unawaited(
        _recorder.cancel().catchError((Object e, StackTrace s) {
          getIt.get<Logger>().handle(e, s, 'VoiceRecorder.dispose.cancel');
        }),
      );
    }
    // Ошибки плагина здесь никому не показать — чат закрыт; логируем, а не
    // роняем зону.
    unawaited(
      _recorder.dispose().catchError((Object e, StackTrace s) {
        getIt.get<Logger>().handle(e, s, 'VoiceRecorder.dispose.recorder');
      }),
    );
    super.dispose();
  }
}

/// Цвета записи — свои у Cupertino и Material.
class VoiceRecorderStyle {
  final Color primary;
  final Color onPrimary;
  final Color text;
  final Color secondary;
  final Color danger;

  /// Подложка плашки «замка» и подсказки.
  final Color surface;

  const VoiceRecorderStyle({
    required this.primary,
    required this.onPrimary,
    required this.text,
    required this.secondary,
    required this.danger,
    required this.surface,
  });
}

/// Кнопка-микрофон справа в поле ввода (когда текста нет); размер — от
/// родителя (слот [ComposeActionSlot]). Пока пишется —
/// над ней большой круг за пальцем (пульсирует от громкости) и плашка
/// «замка» сверху; по диагонали вверх-влево — цель «Текст» и пилюля диктовки
/// с живым текстом; в режиме «замка» тап по кругу — отправить.
class VoiceRecordButton extends StatefulWidget {
  final VoiceRecorder recorder;
  final VoiceRecorderStyle style;

  const VoiceRecordButton({super.key, required this.recorder, required this.style});

  @override
  State<VoiceRecordButton> createState() => _VoiceRecordButtonState();
}

class _VoiceRecordButtonState extends State<VoiceRecordButton> {
  final _link = LayerLink();
  final _buttonKey = GlobalKey();
  final _portal = OverlayPortalController();

  static const _circle = 78.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _portal.show();
    });
  }

  @override
  Widget build(BuildContext context) {
    final recorder = widget.recorder;
    final style = widget.style;
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) => ListenableBuilder(listenable: recorder, builder: (context, _) => _overlay(context)),
      child: CompositedTransformTarget(
        link: _link,
        // Eager-распознаватель сразу выигрывает арену: пока палец на кнопке,
        // движение не уходит в свайп «назад» страницы или скролл ленты.
        child: RawGestureDetector(
          gestures: {
            EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(EagerGestureRecognizer.new, (_) {}),
          },
          child: Listener(
            key: _buttonKey,
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) => recorder.press(),
            onPointerMove: (event) => recorder.move(event.delta),
            onPointerUp: (_) => recorder.release(),
            onPointerCancel: (_) => recorder.cancel(),
            // Заполняет слот кнопки в поле ввода (размер задаёт он) — вся
            // площадь слота нажимается.
            child: Center(child: FaIcon(FontAwesomeIcons.microphone, size: 22, color: style.secondary)),
          ),
        ),
      ),
    );
  }

  Widget _overlay(BuildContext context) {
    final recorder = widget.recorder;
    final style = widget.style;
    if (!recorder.active) {
      if (!recorder.holdHint) return const SizedBox.shrink();
      // Подсказка над кнопкой, правым краем к её правому краю (кнопка у
      // правого края экрана) — позиция по реальному месту кнопки на экране и
      // не дальше 8 px от краёв экрана.
      final button = _buttonKey.currentContext?.findRenderObject();
      if (button is! RenderBox || !button.hasSize) return const SizedBox.shrink();
      final rect = button.localToGlobal(Offset.zero) & button.size;
      final screen = MediaQuery.sizeOf(context);
      return Stack(
        children: [
          Positioned(
            right: (screen.width - rect.right).clamp(8.0, screen.width),
            bottom: screen.height - rect.top + 8,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: screen.width - 16),
              child: _Bubble(
                color: style.surface,
                child: Text(context.t.screenChat.voiceHoldHint, style: TextStyle(fontSize: 14, color: style.text)),
              ),
            ),
          ),
        ],
      );
    }
    final locked = recorder.state == VoiceRecordState.locked;
    final dictation = recorder.dictation;
    final canDictate = !locked && !recorder.dictating && (dictation?.ready ?? false);
    final dictating = recorder.dictating;
    final pulse = _circle * (1 + 0.45 * recorder.level);
    // В диктовке круг не выше места, где над ним ещё целиком помещается
    // пилюля: иначе на предельном подъёме она упиралась бы в край экрана, а
    // круг закрывал бы её текст.
    final finger = dictating ? Offset(recorder.drag.dx, math.max(recorder.drag.dy, _dictationFloor())) : recorder.drag;
    return Stack(
      children: [
        // Плашка «замка»: тянешь вверх — подъезжает к кругу. В диктовке
        // прячем — вверх-влево занято целью «Текст».
        if (!locked && !dictating)
          _follow(
            offset: Offset(0, -110 + recorder.drag.dy * 0.5),
            child: _Bubble(
              color: style.surface,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FaIcon(FontAwesomeIcons.lockOpen, size: 15, color: style.secondary),
                  const SizedBox(height: 6),
                  FaIcon(FontAwesomeIcons.chevronUp, size: 11, color: style.secondary),
                ],
              ),
            ),
          ),
        // Цель «Текст»: подписана словами — значок «→A» без подсказки никто
        // не понимал. Тянешь по диагонали вверх-влево — подъезжает под палец,
        // в момент срабатывания зоны оказывается под кругом.
        if (canDictate)
          _follow(
            offset: _targetOffset(recorder.drag),
            child: Semantics(
              button: true,
              label: context.t.screenChat.voiceDictateTarget,
              child: _Bubble(
                color: style.surface,
                // При крупном системном шрифте плашка не разрастается до
                // соседней цели-замка: подпись уменьшается до места.
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _targetMaxWidth),
                  child: _FitLine(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FaIcon(FontAwesomeIcons.solidKeyboard, size: 15, color: style.secondary),
                        const SizedBox(width: 8),
                        Text(
                          context.t.screenChat.voiceDictateTargetLabel,
                          style: TextStyle(fontSize: AppFontSizes.listTitle, fontWeight: FontWeight.w600, color: style.text),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        // Пилюля диктовки (как в Telegram): живой текст и кружок «→A»;
        // голосовое к этому моменту стёрто.
        if (dictating)
          _followRight(
            offset: Offset(-8, _pillBottom(finger.dy)),
            child: _Bubble(
              color: style.surface,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Text(
                          dictation!.text.isNotEmpty ? dictation.text : context.t.screenChat.voiceDictateSpeak,
                          maxLines: 3,
                          overflow: TextOverflow.fade,
                          style: TextStyle(
                            fontSize: AppFontSizes.listTitle,
                            color: dictation.text.isNotEmpty ? style.text : style.secondary,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: style.primary, shape: BoxShape.circle),
                      child: Semantics(
                        label: context.t.screenChat.voiceDictateTarget,
                        child: _dictationMark(color: style.onPrimary, size: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        _follow(
          offset: finger,
          child: IgnorePointer(
            // Пока палец на экране, жесты идут в Listener кнопки.
            ignoring: !locked,
            child: GestureDetector(
              onTap: recorder.send,
              child: SizedBox(
                width: _circle * 1.5,
                height: _circle * 1.5,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 90),
                      width: pulse,
                      height: pulse,
                      decoration: BoxDecoration(color: style.primary.withValues(alpha: 0.25), shape: BoxShape.circle),
                    ),
                    Container(
                      width: _circle,
                      height: _circle,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: style.primary, shape: BoxShape.circle),
                      child: FaIcon(locked ? FontAwesomeIcons.arrowUp : FontAwesomeIcons.microphone, size: 28, color: style.onPrimary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Низ пилюли над кругом под пальцем (на месте при глубоком жесте пилюля
  /// оказывалась под кругом, текст не читался). 17 — половина высоты слота
  /// кнопки (44×34; на Material слот квадратнее, там зазор чуть больше).
  double _pillBottom(double fingerDy) => math.min(-96.0, fingerDy - _circle / 2 + 17 - 8);

  /// Самый высокий палец в диктовке: выше пилюля над кругом не поместилась бы
  /// до края экрана целиком (безопасная зона, три строки, запас 8). Пока
  /// положение кнопки неизвестно — не ограничиваем.
  double _dictationFloor() {
    final button = _buttonKey.currentContext?.findRenderObject();
    if (button is! RenderBox || !button.hasSize) return double.negativeInfinity;
    final media = MediaQuery.of(context);
    final room = button.localToGlobal(Offset.zero).dy - media.padding.top - _pillMaxHeight(media.textScaler) - 8;
    return _circle / 2 + 8 - 17 - room;
  }

  /// Пилюля диктовки в три строки (лимит текста) с набивкой; строка —
  /// полторы высоты шрифта (с запасом к метрикам системного шрифта) и растёт
  /// с системным масштабом текста.
  static double _pillMaxHeight(TextScaler textScaler) => 3 * textScaler.scale(AppFontSizes.listTitle) * 1.5 + 18;

  /// Место цели «Текст», пока палец не тянет к ней.
  static const _targetRest = Offset(-84, -110);

  /// Плашка цели не разрастается до соседнего замка при крупном системном
  /// шрифте: до замка 84, из них половина его плашки и зазор — вся плашка не
  /// шире 112, минус её набивка (24).
  static const _targetMaxWidth = 112 - 24.0;

  /// Положение цели «Текст»: стоит на месте, пока палец идёт мимо (вбок —
  /// отмена, вверх — замок), и подъезжает под палец по мере приближения к
  /// зоне диктовки: в момент срабатывания центр цели совпадает с кругом.
  static Offset _targetOffset(Offset drag) {
    final progress = math.min(-drag.dx / VoiceRecorder.dictationSideDistance, -drag.dy / VoiceRecorder.dictationDistance).clamp(0.0, 1.0);
    return Offset.lerp(_targetRest, drag, progress)!;
  }

  /// Ребёнок центром над кнопкой со смещением [offset].
  Widget _follow({required Offset offset, required Widget child}) {
    return Align(
      alignment: Alignment.topLeft,
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        targetAnchor: Alignment.center,
        followerAnchor: Alignment.center,
        offset: offset,
        child: child,
      ),
    );
  }

  /// Ребёнок правым нижним углом у правого верхнего угла кнопки: пилюля
  /// диктовки растёт влево, не вылезая за правый край экрана.
  Widget _followRight({required Offset offset, required Widget child}) {
    return Align(
      alignment: Alignment.topLeft,
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        targetAnchor: Alignment.topRight,
        followerAnchor: Alignment.bottomRight,
        offset: offset,
        child: child,
      ),
    );
  }
}

/// Знак «→A» — метка диктовки в кружке пилюли (на цели его заменила
/// подпись «Текст»).
Widget _dictationMark({required Color color, required double size}) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      FaIcon(FontAwesomeIcons.arrowRightLong, size: size * 0.6, color: color),
      const SizedBox(width: 3),
      Text(
        'A',
        style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: color),
      ),
    ],
  );
}

class _Bubble extends StatelessWidget {
  final Color color;
  final Widget child;

  const _Bubble({required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: child,
    );
  }
}

/// Вместо поля ввода, пока пишется: мигающая точка и время, «‹ Влево —
/// отмена» (уезжает за пальцем), на «замке» — «Отмена», в диктовке —
/// «Отпустите — текст».
class VoiceRecordingPanel extends StatelessWidget {
  final VoiceRecorder recorder;
  final VoiceRecorderStyle style;

  const VoiceRecordingPanel({super.key, required this.recorder, required this.style});

  String _time(BuildContext context) {
    final ms = recorder.elapsed.inMilliseconds;
    final separator = Localizations.localeOf(context).languageCode == 'ru' ? ',' : '.';
    final seconds = (ms ~/ 1000 % 60).toString().padLeft(2, '0');
    return '${ms ~/ 60000}:$seconds$separator${ms % 1000 ~/ 100}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenChat;
    final locked = recorder.state == VoiceRecordState.locked;
    final fade = (1 + recorder.drag.dx / VoiceRecorder.cancelDistance).clamp(0.15, 1.0);
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          const SizedBox(width: 12),
          _BlinkingDot(color: style.danger),
          const SizedBox(width: 8),
          Text(
            _time(context),
            style: TextStyle(fontSize: 16, color: style.text, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          // На узком экране при крупном шрифте подсказка ужимается до места —
          // без зазора она прилипала бы к таймеру.
          const SizedBox(width: 8),
          Expanded(
            child: Center(
              child: locked
                  ? GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: recorder.cancel,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Text(
                          context.t.common.cancel,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: style.primary),
                        ),
                      ),
                    )
                  : recorder.dictating
                  ? _FitLine(
                      Text(
                        t.voiceDictateRelease,
                        style: TextStyle(fontSize: AppFontSizes.body, fontWeight: FontWeight.w600, color: style.primary),
                      ),
                    )
                  : Opacity(
                      opacity: fade,
                      child: Transform.translate(
                        offset: Offset(recorder.drag.dx * 0.6, 0),
                        child: _FitLine(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FaIcon(FontAwesomeIcons.chevronLeft, size: 12, color: style.secondary),
                              const SizedBox(width: 6),
                              Text(t.voiceSlideToCancel, style: TextStyle(fontSize: 15, color: style.secondary)),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Строка-подсказка панели: не переносится — на узком экране или при крупном
/// системном шрифте уменьшается до места, а не режется высотой панели.
class _FitLine extends StatelessWidget {
  final Widget child;

  const _FitLine(this.child);

  @override
  Widget build(BuildContext context) => FittedBox(fit: BoxFit.scaleDown, child: child);
}

class _BlinkingDot extends StatefulWidget {
  final Color color;

  const _BlinkingDot({required this.color});

  @override
  State<_BlinkingDot> createState() => _BlinkingDotState();
}

class _BlinkingDotState extends State<_BlinkingDot> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.2).animate(_controller),
      child: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}

/// Слот кнопки справа от поля ввода фиксированного размера: микрофон и
/// «Отправить» меняются в нём с анимацией, не сдвигая поле ввода.
class ComposeActionSlot extends StatelessWidget {
  final Size size;

  /// Ключ ребёнка — чтобы смена микрофон ↔ отправка анимировалась.
  final Widget child;

  const ComposeActionSlot({super.key, required this.size, required this.child});

  @override
  Widget build(BuildContext context) {
    return SizedBox.fromSize(
      size: size,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: Tween<double>(begin: 0.6, end: 1).animate(animation), child: child),
        ),
        // Оба ребёнка — во весь слот, по центру.
        layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
        child: child,
      ),
    );
  }
}
