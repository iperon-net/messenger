import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' as c show CupertinoButton;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m show IconButton;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../chats/video_message_player.dart';
import '../../chats/voice_dictation.dart';
import '../../chats/voice_player.dart';
import '../../chats/voice_stream_capture.dart';
import '../../desktop.dart';
import '../../di.dart';
import '../../i18n/translations.g.dart';
import '../../logger.dart';
import '../../media_devices.dart';
import '../../themes.dart';
import '../../platform.dart';
import '../../repositories.dart';
import '../../models.dart' as models;
import 'video_message_recorder.dart';
import 'video_record_surface.dart';

/// Запись голосового (как в Telegram): удерживаешь микрофон — пишется,
/// отпустил — отправилось; влево — отмена, вверх — «замок» (пишется без
/// пальца, потом «Отмена» или отправка тапом по кругу); по диагонали
/// вверх-влево на цель «Текст» — диктовка (план 28: голосовое отбрасывается,
/// надиктованный текст попадает в поле ввода).
///
/// Где распознавателю отдаём звук самой записи (iOS, план 29), диктовка идёт
/// сразу с записью, цели «Текст» нет, а отпущенный палец не отправляет
/// голосовое, а оставляет его превью: отправить голосовое, текст или оба.
enum VoiceRecordState { idle, recording, locked, preview }

/// Записанное и не отправленное голосовое (состояние [VoiceRecordState.preview]).
class VoicePreview {
  final String path;
  final int seconds;
  final List<int> waveform;

  /// Идентификатор для общего плейера: превью играет как обычное голосовое.
  final String id = 'voice-preview-${DateTime.now().microsecondsSinceEpoch}';

  VoicePreview({required this.path, required this.seconds, required this.waveform});

  models.Message get message =>
      models.Message(id: id, chatID: '', date: DateTime.now(), localPath: path, duration: seconds, waveform: waveform);
}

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

  /// Включена ли диктовка в настройках (план 31: «Данные и память → Голосовые
  /// сообщения»); `null` — включена. Читается на каждом нажатии, так что
  /// переключатель действует сразу и в открытом чате; идущую запись не рвёт.
  /// Выключена — нет ни записи с текстом, ни жеста «Текст», движок не готовится.
  final bool Function()? dictationEnabled;

  /// Надиктованный текст: вставить в поле ввода у курсора.
  final void Function(String text)? onDictation;

  /// Диктовка сорвалась — пользователю нужно объяснить почему (текст уже
  /// набран: слушание прекратилось, отпускание вставит сказанное; не набран:
  /// всё отменено).
  final void Function(DictationFailure failure)? onDictationFailed;

  /// Голосовое не записалось: натив не стартовал или запись не остановилась,
  /// сообщения не будет — молчать об этом нельзя.
  final void Function()? onRecordFailed;

  /// Записанное голосовое не встало в очередь отправки ([onSend] бросил):
  /// превью остаётся, пользователь должен знать, что оно не ушло.
  final void Function()? onSendFailed;

  /// Язык приложения для распознавания (BCP-47 без региона, `ru`/`en`).
  final String dictationLanguage;

  /// Захват записи с текстом (план 29): нужен, только когда распознавателю
  /// отдаём звук самой записи (`dictation.fed`). `null` — плагин записи.
  final TranscribingCapture? capture;

  /// Можно ли отправить превью голосовым — как кнопке отправки (slow mode,
  /// флуд-лимит: кубит молча не поставит сообщение в очередь, и запись
  /// потерялась бы); `null` — всегда можно.
  final bool Function()? canSend;

  /// Превью голосового отправлено, сообщение в очереди. Второй вариант записи
  /// — текст в поле — больше не нужен: экран его убирает.
  final VoidCallback? onPreviewSent;

  /// Видео-сообщения (план 32): короткий тап по микрофону переключает его в
  /// видеорежим ([videoMode]), удержание в нём пишет видео сюда, а не голосовое.
  /// `null` — видео-сообщений нет (десктоп, секретный чат).
  final VideoMessageRecorder? video;

  /// Доступны ли видео-сообщения сейчас (серверный флаг); `null` — доступны,
  /// раз рекордер есть.
  final bool Function()? videoAvailable;

  VoiceRecorder({
    required this.onSend,
    required this.onDenied,
    this.canStart,
    this.dictation,
    this.dictationEnabled,
    this.onDictation,
    this.onDictationFailed,
    this.onRecordFailed,
    this.onSendFailed,
    this.dictationLanguage = 'en',
    this.capture,
    this.canSend,
    this.onPreviewSent,
    this.video,
    this.videoAvailable,
  }) {
    dictation?.addListener(notifyListeners);
    dictation?.onFailure = _dictationFailed;
    video?.addListener(notifyListeners);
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

  /// Короче — не отправляем, подсказываем «Удерживайте». Не const: тесты
  /// укорачивают.
  @visibleForTesting
  static Duration minDuration = const Duration(milliseconds: 700);

  /// Тестам: разрешение на микрофон не спрашивать (плагина прав в тестах нет).
  @visibleForTesting
  static bool debugMicrophoneGranted = false;

  /// Тестам: путь файла записи без `path_provider`.
  @visibleForTesting
  static Future<String> Function()? debugNewPath;

  /// Пауза между остановкой записи голосового и стартом распознавания:
  /// плагину речи нужно отдышаться после чужого звука (его README).
  /// Не const: тесты укорачивают.
  @visibleForTesting
  static Duration dictationSwitchDelay = const Duration(milliseconds: 150);

  /// Короткий тап по микрофону (план 32): палец отпущен раньше — переключает
  /// микрофон ↔ камера, не спрашивая прав; дольше — запись (голосовое или, в
  /// видеорежиме, видео). Окно ждёт каждое нажатие, где есть видео-сообщения.
  /// Не const: тесты укорачивают.
  @visibleForTesting
  static Duration tapWindow = const Duration(milliseconds: 150);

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

  /// Номер нажатия. Проверка «микрофон отозвали» после сбоя старта идёт уже
  /// без блокировки нажатия — её ответ относится к тому нажатию, при котором
  /// её спросили, а не к новому (которое могло уже записывать).
  int _pressSeq = 0;

  /// Жест отменила система (звонок, шторка), пока натив запускал запись:
  /// начавшуюся запись сразу выбросить — палец на кнопке уже нет.
  bool _cancelledWhileStarting = false;

  /// Плагин записи держит микрофон. В диктовке — нет: микрофон у одного
  /// потребителя, плагины записи и распознавания не работают одновременно.
  bool _voiceRunning = false;

  /// Идущее освобождение микрофона (остановка, отмена). Новая запись ждёт его:
  /// запасной `stop` старого стирания иначе мог бы остановить уже новую запись.
  /// Следующее освобождение встаёт за ним (`_releasing`), а снимает с ожидания
  /// только своё (`_trackReleasing`).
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

  /// Запись с текстом (план 29): микрофон у плагина записи, его же звук
  /// идёт распознавателю; цели «Текст» нет, отпущенный палец оставляет
  /// превью. Выбирается на нажатии — пока распознаватель готов, живёт до
  /// конца превью.
  bool _transcribing = false;
  bool get transcribing => _transcribing;

  /// Диктовка включена в настройках (план 31); без переключателя — включена.
  bool get _dictationOn => dictationEnabled?.call() ?? true;

  /// Жест «Текст» (план 28) — только когда распознаватель слушает микрофон сам
  /// (Android). Где звук отдаёт запись (iOS, план 29), после классической
  /// первой записи цели нет: вход в неё стирал бы голосовое, а текста нет —
  /// распознаватель ждёт порций, которых не будет.
  bool get _canDictate => !_transcribing && _dictationOn && (dictation?.ready ?? false) && !(dictation?.fed ?? false);

  /// Завершение записи с текстом уже идёт (остановили захват, ждём текст):
  /// повторный тап по кругу, отпускание и «Отмена» до его конца — мимо:
  /// второй stop поверх первого портит файл и превью.
  bool _finishing = false;

  /// Выбран видеорежим кнопки (план 32): тап переключает, удержание пишет видео.
  bool _videoMode = false;

  /// Видео-сообщения доступны: есть рекордер и серверный флаг включён.
  bool get _videoOn => video != null && (videoAvailable?.call() ?? true);

  /// Видеорежим кнопки: значок камеры, удержание пишет видео-сообщение. Без
  /// доступных видео-сообщений (флаг выключили, пока режим был выбран) — `false`.
  bool get videoMode => _videoMode && _videoOn;

  /// Превью в полёте — `onSend` идёт: файл принадлежит сообщению, стереть
  /// его или начать новую запись поверх нельзя.
  VoicePreview? _sending;

  /// Порции звука текущей записи в полёте к мосту (см. [_Feeds]).
  _Feeds? _feeds;

  /// Текст законченной записи: движок после `finish` свой очищает, а превью
  /// живёт — текст забирает экран чата, когда показывает превью.
  String? _finalTranscript;

  /// Текст записи с текстом: живой, пока идёт запись, — финальный в превью.
  String get transcript => _finalTranscript ?? dictation?.text ?? '';

  /// Записанное и не отправленное голосовое ([VoiceRecordState.preview]).
  VoicePreview? _preview;
  VoicePreview? get preview => _preview;

  late final TranscribingCapture _streamCapture =
      capture ?? RecordStreamCapture(recorder: () => _recorder, noiseSuppress: Platform.isAndroid);

  /// Отложенные колбэки (завершение `start` диктовки) после dispose мимо.
  bool _disposed = false;

  bool get active => state == VoiceRecordState.recording || state == VoiceRecordState.locked;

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
    if (debugMicrophoneGranted) return true;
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

  /// Десктоп: система больше не даёт микрофон — доступ отозвали в настройках
  /// уже после проверки перед записью ([_microphoneAllowed]), и старт записи
  /// сорвался. Тестам с готовым разрешением ([debugMicrophoneGranted]) и не на
  /// десктопе — false.
  Future<bool> _microphoneRevoked() async {
    if (debugMicrophoneGranted || !AppPlatform.isDesktop) return false;
    return await Desktop.mediaAccess(MediaKind.microphone) == MediaAccess.denied;
  }

  /// Готовит диктовку заранее — при открытии чата: разрешения уже даны, и
  /// первое нажатие сразу с текстом, а не классической записью (готовность
  /// всё равно узнаём на нажатии). Без системного запроса: разрешений нет —
  /// молча ничего не делает, их спросит нажатие. Диктовка выключена в
  /// настройках (план 31) — тоже ничего не делает.
  void prepareDictation() {
    if (!_dictationOn) return;
    unawaited(dictation?.prepareIfPermitted(languageCode: dictationLanguage) ?? Future<void>.value());
  }

  /// Палец лёг на микрофон.
  Future<void> press() async {
    if (active || _starting || _sending != null || (this.video?.busy ?? false)) return;
    if (canStart?.call() == false) return;
    // Синхронно, до первого await: проверка разрешения асинхронная, и вторым
    // пальцем по микрофону стартовали бы две записи.
    _starting = true;
    _pressSeq++;
    _releasedWhileStarting = false;
    _cancelledWhileStarting = false;
    final video = this.video;
    if (video != null && _videoOn) {
      // Видео-сообщения (план 32): ждём окно тапа. Отпущен раньше — тап:
      // переключить микрофон ↔ камера без записи и без вопроса о правах.
      await Future<void>.delayed(tapWindow);
      if (_disposed || _cancelledWhileStarting) {
        _starting = false;
        return;
      }
      if (_releasedWhileStarting) {
        _starting = false;
        _switchVideoMode();
        return;
      }
      if (_videoMode) {
        await video.press();
        // Отпущен или отменён в промежутке, пока камера ещё не открылась:
        // закончит запись видео.
        if (_cancelledWhileStarting) {
          await video.cancel();
        } else if (_releasedWhileStarting) {
          await video.release();
        }
        _starting = false;
        return;
      }
    }
    var allowed = false;
    var failed = false;
    try {
      allowed = await _microphoneAllowed();
    } catch (e, s) {
      // Сбой самого запроса (канал права недоступен): молчать нельзя — палец
      // лёг, а записи нет и объяснения нет.
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.microphone');
      failed = true;
    }
    // Чат закрыли, пока спрашивали разрешение.
    if (!allowed || _disposed) {
      _starting = false;
      if (failed && !_disposed) onRecordFailed?.call();
      return;
    }
    // Подготовка не может оставить блокировку нажатия: исключение здесь (плеер,
    // тактильный отклик) — и микрофон чата молчал бы до его закрытия.
    try {
      await VoicePlayer.instance.stop();
      // Видео-сообщение в ленте (без звука или со звуком) замолкает.
      await VideoMessagePlayer.instance.stop();
      HapticFeedback.mediumImpact();
      // Диктовку готовим при открытии чата ([prepareDictation]); здесь —
      // страховка, если тогда разрешений ещё не было (на iOS первый вызов
      // спросит разрешение на распознавание речи) или подготовка не успела: не
      // ждём — запись не должна ждать системный диалог. Выключена в настройках
      // (план 31) — не готовим: право на распознавание спрашивает переключатель.
      if (_dictationOn) unawaited(dictation?.prepare(languageCode: dictationLanguage) ?? Future.value());
      // Новая запись заменяет превью: неотправленный файл больше не нужен.
      await discardPreview();
      await _discarding;
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.prepare');
      _starting = false;
      if (_disposed) return;
      onRecordFailed?.call();
      return;
    }
    // Чат закрыли, пока готовились.
    if (_disposed) {
      _starting = false;
      return;
    }
    // Где распознавателю отдаём звук самой записи — диктуем сразу, без
    // цели «Текст» (план 29); готовность узнаём на нажатии — пока распознаватель
    // не готов (только что дали разрешение, готовится), запись классическая.
    // Выключена в настройках (план 31) — всегда классическая.
    final transcribing = _transcribing = _dictationOn && (dictation?.ready ?? false) && (dictation?.fed ?? false);
    _finalTranscript = null;
    _feeds = transcribing ? _Feeds() : null;
    try {
      if (transcribing) {
        await _streamCapture.start(await _newPath(), _feed, onLost: _captureLost).timeout(nativeTimeout);
      } else {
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
      }
    } on TimeoutException {
      // Натив не вернулся: семафор рекордера занят, и поздний запуск мог бы
      // остаться без хозяина — рекордер заменяем. Блокировка нажатия держится
      // до конца уборки: повторное нажатие не должно стартовать на рекордере,
      // который вот-вот заменят.
      _transcribing = false;
      try {
        if (transcribing) await _streamCapture.abandon();
        _logNativeTimeout(transcribing ? 'startStream' : 'start');
        await _replaceRecorder(hung: true);
      } finally {
        _starting = false;
      }
      onRecordFailed?.call();
      return;
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.start');
      _transcribing = false;
      // Файл мог завестись до сбоя старта — закрыть и стереть.
      try {
        if (transcribing) await _discardCapture();
      } finally {
        _starting = false;
      }
      // Десктоп: доступ могли отозвать уже после проверки — Windows отключает
      // микрофон и работающему приложению («Параметры → Конфиденциальность»),
      // плагин записи тогда падает на старте. Это отказ в микрофоне — явный
      // диалог с настройками, а не «не записалось» без причины.
      final seq = _pressSeq;
      final revoked = !_disposed && await _microphoneRevoked();
      // Пока спрашивали, нажали снова или закрыли чат: ответ не про текущую
      // запись — диалог поверх новой записи или «не записалось» по закрытому
      // чату не нужны.
      if (_disposed || _pressSeq != seq) return;
      if (revoked) {
        try {
          await onDenied(true);
          return;
        } catch (e, s) {
          // Диалог не показался (чат закрыли) — всё равно не молчим.
          getIt.get<Logger>().handle(e, s, 'VoiceRecorder.onDenied');
        }
      }
      onRecordFailed?.call();
      return;
    }
    if (_disposed) {
      // Чат закрыли, пока натив запускался: запись могла начаться уже после
      // dispose — микрофон освобождаем, таймеры и подписки не создаём.
      _starting = false;
      _transcribing = false;
      if (transcribing) {
        unawaited(_discardCapture());
      } else {
        unawaited(_discardNative('late start'));
      }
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
    // Распознаватель стартует вслед за захватом; сбой объяснит движок
    // через onFailure — запись голосового продолжается без текста.
    if (_transcribing) unawaited(_beginTranscription());
    _notify();
    if (_cancelledWhileStarting) {
      // Жест отменила система, пока запись запускалась, — записи не будет.
      await cancel();
    } else if (_releasedWhileStarting) {
      // Отпустили, пока запись запускалась, — это короткий тап.
      await release();
    }
  }

  /// Порция звука записи — распознавателю (тот же вызов дописывает файл
  /// голосового в нативе). Не дошла — в голосовом дыра: такое не отправляют,
  /// кончаем как потерю захвата.
  void _feed(Uint8List chunk) {
    final d = dictation;
    final feeds = _feeds;
    if (d == null || feeds == null) return;
    feeds.inFlight++;
    unawaited(
      d
          .feed(chunk)
          .catchError((Object e, StackTrace s) {
            getIt.get<Logger>().handle(e, s, 'VoiceRecorder.feed');
            feeds.failed = true;
            // Порция прошлой записи (отпустили, нажали снова) — текущую не трогает.
            if (identical(feeds, _feeds)) _captureLost();
          })
          .whenComplete(() {
            if (--feeds.inFlight == 0) feeds.idle?.complete();
          }),
    );
  }

  /// Последняя порция в файле или сорвалась: поток уже закрыт, ждём только
  /// те, что ещё летят к мосту. `true` — в голосовом дыра: порция сорвалась
  /// или не долетела за отведённое время (натив мог зависнуть).
  Future<bool> _feedsSettled() async {
    final feeds = _feeds;
    if (feeds == null) return false;
    if (feeds.inFlight > 0) {
      final idle = feeds.idle = Completer<void>();
      try {
        await idle.future.timeout(nativeTimeout);
      } on TimeoutException {
        _logNativeTimeout('feeds');
        return true;
      }
    }
    return feeds.failed;
  }

  Future<void> _beginTranscription() async {
    if (_disposed || !_transcribing || !active) return;
    await dictation?.start();
  }

  /// Палец двигается: вбок влево — к отмене, вверх — к замку, по диагонали
  /// вверх-влево — к «Тексту» (диктовка).
  void move(Offset delta) {
    final video = this.video;
    if (video != null && video.active) return video.move(delta);
    if (state != VoiceRecordState.recording) return;
    drag = Offset(math.min(0, drag.dx + delta.dx), math.min(0, drag.dy + delta.dy));
    // В диктовке жест уже сделан: палец болтается, пока говорим.
    if (_dictating) {
      _notify();
      return;
    }
    final canDictate = _canDictate;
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
    return _releasing(_discardVoiceNow);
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
    // Запись видео: жесты — те же, ведёт её видеорекордер (пока камера
    // запускается, — через флаг, как у голосового).
    final video = this.video;
    if (video != null && video.onScreen) return video.release();
    if (_starting) {
      _releasedWhileStarting = true;
      return;
    }
    if (_finishing) return;
    if (_dictating) {
      await _finishDictation();
      return;
    }
    if (state == VoiceRecordState.recording) {
      // Голосовое стёрто, а диктовка не началась (отпущен в момент
      // переключения) — отправлять нечего.
      if (!_voiceRunning) {
        _reset();
      } else if (_transcribing) {
        await _finishCapture();
      } else {
        await send();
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
    if (_disposed) return;
    // Запись с текстом: сбой распознавания не трогает голосовое — оно пишется
    // дальше без текста, пользователю объясняем.
    if (_transcribing) {
      onDictationFailed?.call(failure);
      return;
    }
    if (!_dictating) return;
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
  Future<String> _stopDictation({bool awaitFinal = true}) async {
    final d = dictation;
    if (d == null || (!_dictating && !_transcribing)) return '';
    _dictating = false;
    try {
      return await d.finish(awaitFinal: awaitFinal);
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.dictation.finish');
      return '';
    }
  }

  /// Палец отпущен (тап по кругу на «замке») при записи с текстом: голосовое
  /// остаётся превью — прослушать, удалить или отправить, текст забирает экран
  /// чата через [transcript]. Слишком короткая — подсказка, как у обычной;
  /// не остановилась — «не записалось».
  Future<void> _finishCapture() async {
    // Синхронно, до первых await: повторный тап по кругу или «Отмена» во
    // время остановки не запускают вторую (второй stop поверх первой портит
    // файл), а закрытый чат не отменяет захват, который и так останавливается.
    _finishing = true;
    _voiceRunning = false;
    final duration = _clock.elapsed;
    final waveform = _waveform();
    final path = await _stopCapture();
    // Порция не дошла до моста — в голосовом дыра: такое не показывают.
    final holed = await _feedsSettled();
    final text = await _stopDictation();
    if (_disposed) {
      // Чат закрыли, пока останавливали: превью показывать некому.
      if (path != null) _deleteQuietly(path);
      return;
    }
    if (path == null || holed) {
      // Запись не остановилась или с дырой — голосовое не спасти.
      if (path != null) _deleteQuietly(path);
      _reset();
      onRecordFailed?.call();
      return;
    }
    if (duration < minDuration) {
      _deleteQuietly(path);
      _reset();
      _showHint();
      return;
    }
    _preview = VoicePreview(path: path, seconds: math.max(1, (duration.inMilliseconds / 1000).round()), waveform: waveform);
    _finalTranscript = text;
    _reset(state: VoiceRecordState.preview);
    HapticFeedback.lightImpact();
  }

  /// Остановить захват с текстом; `null` — не вышло (натив завис, файл не
  /// дописан), микрофон и рекордер уже освобождены.
  Future<String?> _stopCapture() async {
    try {
      return await _streamCapture.stop().timeout(nativeTimeout);
    } on TimeoutException {
      _logNativeTimeout('stopStream');
      await _streamCapture.abandon();
      await _replaceRecorder(hung: true);
      return null;
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.stopStream');
      await _streamCapture.abandon();
      await _discardCapture();
      return null;
    }
  }

  /// Бросить захват с текстом: микрофон освободить, файл стереть. Не бросает.
  Future<void> _discardCapture() async {
    try {
      // Плагин не поддался ни отмене, ни останову и мог удерживать микрофон —
      // заводим новый рекордер, как в классической записи.
      if (!await _streamCapture.cancel().timeout(nativeTimeout)) await _replaceRecorder();
    } on TimeoutException {
      _logNativeTimeout('cancelStream');
      await _streamCapture.abandon();
      await _replaceRecorder(hung: true);
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.cancelStream');
      await _streamCapture.abandon();
    }
  }

  /// Поток звука оборвался сам — прерывание, уход устройства, сбой плагина
  /// (не по нашему останову): запись мертва, таймер дальше врёт. Кончаем как
  /// сбой останова — «не записалось».
  void _captureLost() {
    if (_disposed || !_transcribing || _finishing) return;
    unawaited(_loseCapture());
  }

  Future<void> _loseCapture() async {
    _finishing = true;
    final stopping = _stopDictation(awaitFinal: false);
    final previous = _discarding;
    _voiceRunning = false;
    _reset();
    // Освобождение — как у отмены: новая запись ждёт всю последовательность.
    final halting = _after(stopping, () async {
      await previous;
      await _discardCapture();
    });
    _trackReleasing(halting);
    await halting;
    if (!_disposed) onRecordFailed?.call();
  }

  /// Отправить записанное превью голосовым. Текст в поле ввода не трогает.
  /// Превью снимается, только когда сообщение встало в очередь: не вышло —
  /// остаётся, можно повторить или удалить.
  Future<void> sendPreview() async {
    final preview = _preview;
    // Нажатие на микрофон уже идёт: превью вот-вот сменит новая запись —
    // отправка сейчас закончилась бы уже поверх неё.
    if (preview == null || _sending != null || _starting || canSend?.call() == false) return;
    _sending = preview;
    HapticFeedback.lightImpact();
    try {
      await onSend(preview.path, preview.seconds, preview.waveform);
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.sendPreview');
      // Чат уже закрыт — превью показывать некому, файл никто не прибрал бы.
      if (_disposed) _deleteQuietly(preview.path);
      onSendFailed?.call();
      return;
    } finally {
      if (identical(_sending, preview)) _sending = null;
    }
    // Сообщение в очереди: текст этой записи из поля убирается, пока помнится,
    // что именно она туда написала (превью ещё живёт), — затем превью снимается.
    onPreviewSent?.call();
    // Файл теперь принадлежит сообщению.
    _clearPreview();
  }

  /// Убрать превью и стереть файл. Текст в поле ввода не трогает.
  Future<void> discardPreview() async {
    final preview = _preview;
    if (preview == null || _sending != null) return;
    _clearPreview();
    _deleteQuietly(preview.path);
  }

  void _clearPreview() {
    final preview = _preview;
    if (preview == null) return;
    if (VoicePlayer.instance.currentID == preview.id) unawaited(VoicePlayer.instance.stop());
    _preview = null;
    _finalTranscript = null;
    _reset();
  }

  Future<void> send() async {
    final video = this.video;
    if (video != null && video.active) return video.send();
    if (!active || !_voiceRunning || _finishing) return;
    // Запись с текстом: круг на «замке» заканчивает запись превью, а не
    // отправляет — отправить голосовое можно и текстом, и голосовым.
    if (_transcribing) return _finishCapture();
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
    final seconds = math.max(1, (duration.inMilliseconds / 1000).round());
    // Отправить сейчас нельзя (slow mode, флуд-лимит): запись не пропадает —
    // остаётся превью, отправить можно, когда откроется. Чат закрыли, пока
    // останавливали, — превью показывать некому.
    if (canSend?.call() == false) {
      if (_disposed) {
        _deleteQuietly(path);
      } else {
        _keepPreview(path, seconds, waveform);
      }
      return;
    }
    HapticFeedback.lightImpact();
    try {
      await onSend(path, seconds, waveform);
    } catch (e, s) {
      // Молчать нельзя: пользователь отпустил палец и считает, что ушло. Как и
      // с превью записи с текстом — запись остаётся, можно повторить или удалить.
      getIt.get<Logger>().handle(e, s, 'VoiceRecorder.send');
      if (_disposed) {
        _deleteQuietly(path);
      } else {
        _keepPreview(path, seconds, waveform);
      }
      onSendFailed?.call();
    }
  }

  /// Законченная классическая запись остаётся превью
  /// ([VoiceRecordState.preview]): отправить её сейчас нельзя или не вышло —
  /// можно повторить или удалить.
  void _keepPreview(String path, int seconds, List<int> waveform) {
    _preview = VoicePreview(path: path, seconds: seconds, waveform: waveform);
    _reset(state: VoiceRecordState.preview);
    HapticFeedback.lightImpact();
  }

  Future<void> cancel() async {
    final video = this.video;
    if (video != null && video.onScreen) return video.cancel();
    if (_finishing) return;
    // Старт ещё идёт (натив отвечает), а жест уже отменён: запись, которая
    // всё-таки начнётся, сразу выбросить — иначе она осталась бы без пальца.
    if (_starting) {
      _cancelledWhileStarting = true;
      return;
    }
    if (!active) return;
    final transcribing = _transcribing;
    // Синхронно, до первых await: отпускание, последовавшее за свайпом влево,
    // не превратит отменённую запись в превью. Финал распознавателя не ждём.
    final stopping = _stopDictation(awaitFinal: false);
    final previous = _discarding;
    final voice = _voiceRunning;
    _voiceRunning = false;
    _reset();
    // Новая запись ждёт всю отмену — и гашение распознавателя, и освобождение
    // микрофона: иначе она стартовала бы на захвате, который ещё отменяют.
    final halting = _after(stopping, () async {
      if (!voice) return;
      // Стирание голосового перед диктовкой могло ещё идти: рекордер один,
      // вторая команда не должна обгонять первую.
      await previous;
      if (transcribing) {
        await _discardCapture();
      } else {
        await _haltNative(delete: true);
      }
    });
    _trackReleasing(halting);
    await halting;
  }

  /// После [first] (не бросает) — [then].
  Future<void> _after(Future<void> first, Future<void> Function() then) async {
    await first;
    await then();
  }

  /// Освобождение микрофона — [release] (не бросает): после идущего (рекордер
  /// один, команды не должны обгонять друг друга). Пока оно не кончилось,
  /// новая запись ждёт.
  Future<T> _releasing<T>(Future<T> Function() release) {
    final result = _afterReleases(release);
    _trackReleasing(result.then((_) {}));
    return result;
  }

  Future<T> _afterReleases<T>(Future<T> Function() then) async {
    await _discarding;
    return then();
  }

  /// Запомнить идущее освобождение ([releasing] не бросает). Поле снимает
  /// только своё: кончившееся освобождение не отменяет ожидание того, что
  /// встало за ним (отмена вслед за стиранием голосового перед диктовкой).
  void _trackReleasing(Future<void> releasing) {
    late final Future<void> tracked;
    tracked = releasing.whenComplete(() {
      if (identical(_discarding, tracked)) _discarding = null;
    });
    _discarding = tracked;
  }

  Future<String?> _stop() async {
    _voiceRunning = false;
    _reset();
    final halting = _releasing(() => _haltNative(delete: false));
    return (await halting).path;
  }

  /// Состояние после сброса — `idle`, а для записи с текстом — [VoiceRecordState.preview]:
  /// превью живёт до отправки, удаления или новой записи.
  void _reset({VoiceRecordState state = VoiceRecordState.idle}) {
    _tick?.cancel();
    _amplitude?.cancel();
    _amplitude = null;
    _clock.stop();
    _finishing = false;
    _transcribing = state == VoiceRecordState.preview && _transcribing;
    this.state = state;
    drag = Offset.zero;
    level = 0;
    _dictating = false;
    _notify();
  }

  void _switchVideoMode() {
    _videoMode = !_videoMode;
    HapticFeedback.selectionClick();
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
    final override = debugNewPath;
    if (override != null) return override();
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
    video?.removeListener(notifyListeners);
    final voice = _voiceRunning;
    final transcribing = _transcribing;
    final preview = _preview;
    // Синхронно, пока нотификации живы: сброс не откладывается за dispose().
    _dictating = false;
    _reset();
    _disposed = true;
    // Гасим диктовку (микрофон распознавания не должен остаться активным
    // после закрытия чата) и нативную запись; ошибки не проглатываем.
    unawaited(dictation?.finish() ?? Future<void>.value());
    if (voice) {
      // Идущую запись отменить (файл сотрётся вместе с ней): с текстом — захват,
      // классическую — нативный рекордер.
      unawaited(
        transcribing
            ? _streamCapture.cancel().then(
                (_) {},
                onError: (Object e, StackTrace s) => getIt.get<Logger>().handle(e, s, 'VoiceRecorder.dispose.cancelStream'),
              )
            : _recorder.cancel().catchError((Object e, StackTrace s) {
                getIt.get<Logger>().handle(e, s, 'VoiceRecorder.dispose.cancel');
              }),
      );
    } else if (preview != null) {
      // Превью (с текстом или оставшееся под slow mode) — стереть. Играет —
      // остановить: плеер общий, живёт дольше чата. В полёте (отправляется):
      // файл теперь сообщение — не трогаем.
      if (VoicePlayer.instance.currentID == preview.id) unawaited(VoicePlayer.instance.stop());
      if (!identical(preview, _sending)) _deleteQuietly(preview.path);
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

/// Порции звука одной записи в полёте к мосту: тот же вызов пишет порцию и в
/// файл голосового — пока последняя не долетит (или не сорвётся), превью не
/// строят. Своя на каждую запись: сбой порции прошлой записи — не её дело.
class _Feeds {
  int inFlight = 0;
  bool failed = false;
  Completer<void>? idle;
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
/// родителя (слот [ComposeActionSlot]). Пока пишется голосовое —
/// над ней большой круг за пальцем (пульсирует от громкости) и плашка
/// «замка» сверху; по диагонали вверх-влево — цель «Текст» и пилюля диктовки
/// с живым текстом; в режиме «замка» тап по кругу — отправить. Тап по кнопке
/// переключает микрофон ↔ камеру (план 32); в видеорежиме удержание пишет
/// видео-сообщение на полноэкранной поверхности ([VideoRecordSurface]).
class VoiceRecordButton extends StatefulWidget {
  final VoiceRecorder recorder;
  final VoiceRecorderStyle style;

  /// Экран записи видео (план 32): меню форм — `CupertinoMenuAnchor`, иначе
  /// `PopupMenuButton` (macOS — Material).
  final bool cupertino;

  /// Верх строки поля ввода (глобальная координата) или `null`, пока она не
  /// разметилась: под записью видео чат размыт до неё — на самой строке
  /// остаётся чёткой панель записи и кнопка под пальцем.
  final double? Function()? panelTop;

  VoiceRecordButton({super.key, required this.recorder, required this.style, bool? cupertino, this.panelTop})
    : cupertino = cupertino ?? Platform.isIOS;

  @override
  State<VoiceRecordButton> createState() => _VoiceRecordButtonState();
}

class _VoiceRecordButtonState extends State<VoiceRecordButton> {
  final _link = LayerLink();
  final _buttonKey = GlobalKey();
  final _portal = OverlayPortalController();

  static const _circle = 78.0;

  /// Палец, начавший нажатие: только он ведёт запись — второй палец на кнопке
  /// не двигает жест, не отправляет и не отменяет запись первого.
  int? _finger;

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
            onPointerDown: (event) {
              // Запись ведёт только палец, что её начал.
              if (_finger != null) return;
              _finger = event.pointer;
              recorder.press();
            },
            onPointerMove: (event) {
              if (event.pointer != _finger) return;
              recorder.move(event.delta);
            },
            onPointerUp: (event) {
              if (event.pointer != _finger) return;
              _finger = null;
              recorder.release();
            },
            onPointerCancel: (event) {
              if (event.pointer != _finger) return;
              _finger = null;
              recorder.cancel();
            },
            // Заполняет слот кнопки в поле ввода (размер задаёт он) — вся
            // площадь слота нажимается.
            child: Center(
              // Микрофон ↔ камера: тап переключает (план 32). Перерисовывается
              // по рекордеру: значок верен и без перестройки родителя.
              child: ListenableBuilder(
                listenable: recorder,
                builder: (context, _) => AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  transitionBuilder: _slotTransition,
                  child: FaIcon(
                    recorder.videoMode ? FontAwesomeIcons.video : FontAwesomeIcons.microphone,
                    key: ValueKey(recorder.videoMode),
                    size: 22,
                    color: style.secondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _overlay(BuildContext context) {
    final recorder = widget.recorder;
    final style = widget.style;
    final video = recorder.video;
    if (video != null && video.onScreen) return _videoOverlay(context, video);
    if (!recorder.active) {
      // Слишком короткая запись — подсказка «Удерживайте» (видео-сообщения —
      // своя, план 32).
      final videoHint = video?.holdHint ?? false;
      if (!recorder.holdHint && !videoHint) return const SizedBox.shrink();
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
                child: Text(
                  videoHint ? context.t.screenChat.videoHoldHint : context.t.screenChat.voiceHoldHint,
                  style: TextStyle(fontSize: 14, color: style.text),
                ),
              ),
            ),
          ),
        ],
      );
    }
    final locked = recorder.state == VoiceRecordState.locked;
    final dictation = recorder.dictation;
    // Жест «Текст» — только где распознаватель слушает сам (см. VoiceRecorder._canDictate).
    final canDictate = !locked && !recorder.dictating && recorder._canDictate;
    final dictating = recorder.dictating;
    // В диктовке круг не выше места, где над ним ещё целиком помещается
    // пилюля: иначе на предельном подъёме она упиралась бы в край экрана, а
    // круг закрывал бы её текст.
    final finger = dictating ? Offset(recorder.drag.dx, math.max(recorder.drag.dy, _dictationFloor())) : recorder.drag;
    return Stack(
      children: [
        // Плашка «замка»: тянешь вверх — подъезжает к кругу. В диктовке
        // прячем — вверх-влево занято целью «Текст».
        if (!locked && !dictating) _lockBubble(recorder.drag),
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
          child: _fingerCircle(
            level: recorder.level,
            // На «замке» тап по кругу — отправить; иначе жесты идут в Listener кнопки.
            tappable: locked,
            onTap: recorder.send,
            icon: locked ? FontAwesomeIcons.arrowUp : FontAwesomeIcons.microphone,
          ),
        ),
      ],
    );
  }

  /// Экран записи видео-сообщения (план 32): полноэкранная поверхность под
  /// теми же кружком у пальца и плашкой «замка» — жесты видеорекордера те же.
  Widget _videoOverlay(BuildContext context, VideoMessageRecorder video) {
    final locked = video.state == VideoRecordState.locked;
    return Stack(
      children: [
        VideoRecordSurface(recorder: video, style: widget.style, cupertino: widget.cupertino, panelTop: () => widget.panelTop?.call()),
        if (!locked) _lockBubble(video.drag),
        _follow(
          offset: video.drag,
          child: _fingerCircle(
            level: 0,
            // На «замке» тап по кругу — закончить и отправить.
            tappable: locked,
            onTap: video.send,
            icon: locked ? FontAwesomeIcons.arrowUp : FontAwesomeIcons.video,
          ),
        ),
      ],
    );
  }

  /// Плашка «замка»: тянешь вверх — подъезжает к кругу.
  Widget _lockBubble(Offset drag) => _follow(
    offset: Offset(0, -110 + drag.dy * 0.5),
    child: _Bubble(
      color: widget.style.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FaIcon(FontAwesomeIcons.lockOpen, size: 15, color: widget.style.secondary),
          const SizedBox(height: 6),
          FaIcon(FontAwesomeIcons.chevronUp, size: 11, color: widget.style.secondary),
        ],
      ),
    ),
  );

  /// Круг под пальцем (пульсирует от громкости [level]); [tappable] — принимает
  /// тап ([onTap]), иначе жесты идут в Listener кнопки.
  Widget _fingerCircle({required double level, required bool tappable, required VoidCallback onTap, required FaIconData icon}) {
    final style = widget.style;
    final pulse = _circle * (1 + 0.45 * level);
    return IgnorePointer(
      ignoring: !tappable,
      child: GestureDetector(
        onTap: onTap,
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
                child: FaIcon(icon, size: 28, color: style.onPrimary),
              ),
            ],
          ),
        ),
      ),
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

  @override
  Widget build(BuildContext context) {
    // В диктовке — «Отпустите — текст» вместо подсказки отмены.
    final dictating = _FitLine(
      Text(
        context.t.screenChat.voiceDictateRelease,
        style: TextStyle(fontSize: AppFontSizes.body, fontWeight: FontWeight.w600, color: style.primary),
      ),
    );
    return recordingPanel(
      context,
      style: style,
      elapsed: recorder.elapsed,
      drag: recorder.drag,
      locked: recorder.state == VoiceRecordState.locked,
      onCancel: recorder.cancel,
      hint: recorder.dictating ? dictating : null,
    );
  }
}

/// Строка панели записи (голосового и видео-сообщения): мигающая точка и
/// [elapsed], «‹ Влево — отмена» (уезжает за пальцем на [drag]); [locked] —
/// «Отмена» ([onCancel]); [hint] — вместо подсказки отмены (диктовка).
Widget recordingPanel(
  BuildContext context, {
  required VoiceRecorderStyle style,
  required Duration elapsed,
  required Offset drag,
  required bool locked,
  required VoidCallback onCancel,
  Widget? hint,
}) {
  final fade = (1 + drag.dx / VoiceRecorder.cancelDistance).clamp(0.15, 1.0);
  return SizedBox(
    height: 36,
    child: Row(
      children: [
        const SizedBox(width: 12),
        _BlinkingDot(color: style.danger),
        const SizedBox(width: 8),
        Text(
          _recordingTime(context, elapsed),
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
                    onTap: onCancel,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Text(
                        context.t.common.cancel,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: style.primary),
                      ),
                    ),
                  )
                : hint ??
                      Opacity(
                        opacity: fade,
                        child: Transform.translate(
                          offset: Offset(drag.dx * 0.6, 0),
                          child: _FitLine(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FaIcon(FontAwesomeIcons.chevronLeft, size: 12, color: style.secondary),
                                const SizedBox(width: 6),
                                Text(context.t.screenChat.voiceSlideToCancel, style: TextStyle(fontSize: 15, color: style.secondary)),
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

/// Время записи «м:сс,д» (разделитель — по языку).
String _recordingTime(BuildContext context, Duration elapsed) {
  final ms = elapsed.inMilliseconds;
  final separator = Localizations.localeOf(context).languageCode == 'ru' ? ',' : '.';
  final seconds = (ms ~/ 1000 % 60).toString().padLeft(2, '0');
  return '${ms ~/ 60000}:$seconds$separator${ms % 1000 ~/ 100}';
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
        transitionBuilder: _slotTransition,
        // Оба ребёнка — во весь слот, по центру.
        layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
        child: child,
      ),
    );
  }
}

/// Смена значка в слоте кнопки поля ввода (микрофон ↔ отправка, микрофон ↔
/// камера): растворение с лёгким увеличением.
Widget _slotTransition(Widget child, Animation<double> animation) => FadeTransition(
  opacity: animation,
  child: ScaleTransition(scale: Tween<double>(begin: 0.6, end: 1).animate(animation), child: child),
);

/// Поле ввода при записи с текстом (план 29). Пока идёт запись, живой текст
/// показывается в копии поля ([live], только чтение): частичные обрывки не
/// дёргают «печатает…» и черновик. В само поле текст попадает один раз — когда
/// запись закончилась превью; отмена возвращает поле к тому, что было до
/// нажатия. Каждый вызов [sync] — по уведомлению рекордера.
class RecordingText {
  RecordingText(this.input);

  final TextEditingController input;

  /// Копия поля на время записи.
  final live = TextEditingController();

  /// Поле на момент нажатия: запись отменилась — вернём его как было, вместе
  /// с курсором; голосовое отправлено — поле снова как было.
  TextEditingValue? _base;
  bool _applied = false;

  /// Что запись оставила в поле (надиктованное в конец тому, что было).
  String? _inserted;

  /// Надиктованное этой записью — без того, что было в поле до неё.
  String _dictated = '';

  /// Уходит ли превью голосового вместе с отправкой из поля. Голосовое и
  /// текст — два варианта одной записи: текст отправлен новым сообщением —
  /// превью уходит всегда, какой бы текст ни отправили (решение пользователя
  /// 2026-12-21 после 0.0.720; до этого — только с надиктованным этой записью,
  /// и голосовое, записанное без своего текста, пережидало чужие сообщения).
  /// Правка сообщения и пересылка без текста — не отправка текста: там превью
  /// уходит только вместе с надиктованным этой записью, иначе голосовое
  /// терялось бы из-за чужого действия.
  bool goesWithSend({required bool editing, required bool hasText}) => (hasText && !editing) || dictated;

  /// Отправляемый текст — надиктованный этой записью (возможно, среди другого):
  /// превью и текст — два варианта одной записи.
  bool get dictated => _dictated.isNotEmpty && input.text.contains(_dictated);

  void sync(VoiceRecorder recorder) {
    // Пока пишется (превью — уже не запись: его текст идёт в само поле).
    if (recorder.active && recorder.transcribing) {
      _base ??= input.value;
      final text = compose(_base!.text, recorder.transcript);
      if (live.text != text) live.text = text;
      return;
    }
    if (_base == null) return;
    if (recorder.state == VoiceRecordState.preview) {
      if (!_applied) {
        _applied = true;
        // Текст поля могли поменять извне за запись — надиктованное в конец
        // тому, что есть.
        _inserted = compose(input.text, recorder.transcript);
        _dictated = recorder.transcript;
        _write(_inserted!);
      }
    } else if (!_applied && input.text == _base!.text) {
      // Отмена или слишком короткая запись: поле как было.
      _restore(_base!);
    }
    if (recorder.state == VoiceRecordState.idle) {
      _base = null;
      _applied = false;
      _inserted = null;
      _dictated = '';
    }
  }

  /// Голосовое отправлено: его текст убирается из поля — запись уходит либо
  /// голосом, либо текстом. Поле возвращается к тому, что было до записи
  /// (черновик и курсор). Текст после вставки правили или уже отправили —
  /// поле не трогаем.
  void sent() {
    final inserted = _inserted;
    if (inserted == null || input.text != inserted) return;
    _restore(_base ?? const TextEditingValue());
  }

  /// Поле как было; курсора в нём не было (поле пустое и не в фокусе) — в конец.
  void _restore(TextEditingValue value) {
    input.value = value.selection.isValid
        ? value
        : TextEditingValue(
            text: value.text,
            selection: TextSelection.collapsed(offset: value.text.length),
          );
  }

  void _write(String text) => input.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );

  /// Текст поля с надиктованным: в конец, через пробел.
  static String compose(String base, String transcript) {
    if (transcript.isEmpty) return base;
    if (base.isEmpty || _whitespace.hasMatch(base[base.length - 1])) return '$base$transcript';
    return '$base $transcript';
  }

  static final _whitespace = RegExp(r'\s');

  void dispose() => live.dispose();
}

/// Записанное и не отправленное голосовое (план 29): удалить, прослушать
/// (волна и время), отправить. Отправка голосового убирает его текст из поля
/// ввода (экраном, через [VoiceRecorder.onPreviewSent]); отправка текста
/// убирает превью — запись уходит либо голосом, либо текстом.
class VoicePreviewRow extends StatelessWidget {
  final VoiceRecorder recorder;
  final VoiceRecorderStyle style;

  /// Cupertino-вариант экрана: кнопки без всплывающих подсказок, подпись —
  /// только для скринридера.
  final bool cupertino;

  const VoicePreviewRow({super.key, required this.recorder, required this.style, required this.cupertino});

  static const _barHeight = 22.0;

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenChat;
    final preview = recorder.preview;
    if (preview == null) return const SizedBox.shrink();
    final message = preview.message;
    // Без записанной волны (короче опроса громкости) — ровная.
    final bars = message.waveform.isEmpty ? List<int>.filled(models.Message.voiceWaveformBars, 8) : message.waveform;
    final player = VoicePlayer.instance;
    // Как кнопке отправки текста (slow mode, флуд-лимит): кнопка есть, а
    // сообщение молча не встало бы в очередь.
    final canSend = recorder.canSend?.call() ?? true;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final current = player.currentID == message.id;
        final playing = player.isPlaying(message.id);
        // Играет — сколько прошло, иначе — длина.
        final seconds = current ? player.position.inSeconds : preview.seconds;
        final progress = player.progressOf(message.id);
        return Row(
          children: [
            RecordActionButton(
              cupertino: cupertino,
              icon: FontAwesomeIcons.trashCan,
              label: t.voicePreviewDelete,
              color: style.danger,
              onTap: () {
                HapticFeedback.lightImpact();
                recorder.discardPreview();
              },
            ),
            const SizedBox(width: 8),
            RecordActionButton(
              cupertino: cupertino,
              icon: playing ? FontAwesomeIcons.pause : FontAwesomeIcons.play,
              label: playing ? t.voicePreviewPause : t.voicePreviewPlay,
              color: style.onPrimary,
              background: style.primary,
              onTap: () => player.toggle(message),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: _barHeight,
                child: Row(
                  children: [
                    for (final (i, level) in bars.indexed)
                      Expanded(
                        child: Center(
                          child: Container(
                            width: 2.5,
                            height: _barHeight * (0.12 + 0.88 * (level.clamp(0, 31) / 31)),
                            decoration: BoxDecoration(
                              color: (i + 0.5) / bars.length <= progress ? style.primary : style.primary.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
              style: TextStyle(fontSize: 14, color: style.secondary, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
            const SizedBox(width: 8),
            RecordActionButton(
              cupertino: cupertino,
              icon: FontAwesomeIcons.arrowUp,
              label: t.voicePreviewSend,
              color: canSend ? style.onPrimary : style.secondary,
              background: canSend ? style.primary : style.surface,
              onTap: canSend ? recorder.sendPreview : null,
            ),
          ],
        );
      },
    );
  }
}

/// Кружок-значок действия записи: фон [background] (без него — прозрачный) и
/// значок [icon] или [child] (образец формы) внутри.
class RecordActionMark extends StatelessWidget {
  const RecordActionMark({super.key, this.color, this.icon, this.background, this.size = 36, this.child})
    : assert(icon != null || child != null);

  /// Цвет значка (для [child] задаёт он сам).
  final Color? color;
  final FaIconData? icon;
  final Widget? child;
  final Color? background;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: background, shape: BoxShape.circle),
    child: child ?? FaIcon(icon, size: size * 16 / 36, color: color),
  );
}

/// Кружок-действие записи (строки превью, экрана записи видео): iOS — кнопка
/// с подписью для скринридера, Android — `IconButton` со всплывающей
/// подсказкой. Внутри — значок [icon] или [child] (образец формы).
class RecordActionButton extends StatelessWidget {
  const RecordActionButton({
    super.key,
    required this.cupertino,
    required this.label,
    required this.color,
    required this.onTap,
    this.icon,
    this.child,
    this.background,
    this.size = 36,
  }) : assert(icon != null || child != null);

  final bool cupertino;
  final String label;
  final Color color;
  final FaIconData? icon;
  final Widget? child;
  final Color? background;
  final double size;

  /// `null` — действие недоступно (отправка в slow mode).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final mark = RecordActionMark(color: color, icon: icon, background: background, size: size, child: child);
    if (cupertino) {
      return Semantics(
        button: true,
        label: label,
        child: c.CupertinoButton(padding: EdgeInsets.zero, minimumSize: Size.zero, onPressed: onTap, child: mark),
      );
    }
    return m.IconButton(tooltip: label, onPressed: onTap, icon: mark);
  }
}
