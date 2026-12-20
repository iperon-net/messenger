import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../di.dart';
import '../logger.dart';

/// Интерфейс над плагином `speech_to_text` — для подмены в тестах. Один
/// экземпляр на приложение: плагин — синглтон и держит по одному
/// обработчику на всё, второй экземпляр перетёр бы их.
abstract interface class SpeechApi {
  /// Разрешение и распознаватель; на iOS заодно спрашивает разрешение на
  /// распознавание речи. `false` — разрешения нет или распознавателя нет.
  /// Обработчики ошибок и статусов плагин принимает только при первом
  /// вызове — их перенаправляет [attach].
  Future<bool> initialize();

  /// Направить обработчики общего плагина на эту диктовку (активна последняя
  /// прикреплённая). Без аргументов — отвязать: плагин не должен держать
  /// уничтоженную диктовку.
  void attach({
    void Function(SpeechRecognitionError error)? onError,
    void Function(String status)? onStatus,
    void Function(SpeechRecognitionResult result)? onResult,
  });

  /// Локали, которые устройство умеет распознавать (на iOS — локали
  /// словаря устройства, по ним же видно on-device-поддержку).
  Future<List<LocaleName>> locales();

  /// Начать слушать: строго на устройстве (iOS `requiresOnDeviceRecognition`,
  /// Android — офлайн-распознаватель и `EXTRA_PREFER_OFFLINE`), частичные
  /// результаты потоком в [onResult]. Бросает, только если платформа не может
  /// начать вовсе (нет on-device для языка, нет распознавателя); готовность и
  /// остальные сбои приходят колбэками через [attach]. Ждёт идущей отмены
  /// (общий плагин — чужая поздняя отмена не должна сорвать этот старт).
  Future<void> start({required String localeId, required void Function(SpeechRecognitionResult result) onResult});

  /// Закончить слушать без финального результата — накопленных частичных
  /// достаточно, они уже в поле и правятся руками. Ограничена таймаутом:
  /// зависший натив не должен держать отпущенный палец; бросает по таймауту
  /// и при сбое.
  Future<void> cancel();
}

class _PluginSpeechApi implements SpeechApi {
  // Плагин — синглтон: повторный initialize() игнорирует новые обработчики.
  // Храним колбэки активной диктовки и разворачиваем их в замыкания,
  // зарегистрированные при первой инициализации; результаты — так же, иначе
  // плагин держал бы последнюю диктовку и после dispose.
  void Function(SpeechRecognitionError error)? _onError;
  void Function(String status)? _onStatus;
  void Function(SpeechRecognitionResult result)? _onResult;

  /// Идущая отмена: плагин общий, и старт другой диктовки не должен обгонять её.
  Future<void>? _cancelling;

  @override
  Future<bool> initialize() =>
      SpeechToText().initialize(onError: (error) => _onError?.call(error), onStatus: (status) => _onStatus?.call(status));

  @override
  void attach({
    void Function(SpeechRecognitionError error)? onError,
    void Function(String status)? onStatus,
    void Function(SpeechRecognitionResult result)? onResult,
  }) {
    _onError = onError;
    _onStatus = onStatus;
    _onResult = onResult;
  }

  @override
  Future<List<LocaleName>> locales() => SpeechToText().locales();

  @override
  Future<void> start({required String localeId, required void Function(SpeechRecognitionResult result) onResult}) async {
    await _cancelling; // сама ограничена таймаутом
    _onResult = onResult;
    return SpeechToText().listen(
      onResult: (result) => _onResult?.call(result),
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        partialResults: true,
        onDevice: true,
        listenMode: ListenMode.dictation,
        cancelOnError: true,
      ),
    );
  }

  @override
  Future<void> cancel() {
    final cancel = _cancelling = SpeechToText().cancel().timeout(cancelTimeout);
    return cancel.whenComplete(() {
      if (identical(_cancelling, cancel)) _cancelling = null;
    });
  }

  /// Отмена обычно мгновенна; дольше — натив завис.
  static const cancelTimeout = Duration(seconds: 2);
}

/// Регионы по умолчанию для языков, у которых регион не повторяет код языка
/// (`en` ≠ `en-EN`). Остальные ищутся по первому совпадению в списке.
const _defaultRegions = {'en': 'US', 'ru': 'RU'};

/// Локаль распознавания: язык приложения → BCP-47 из поддерживаемых
/// устройством (`ru` → `ru-RU`, `en` → `en-US`). Нет поддержки — null,
/// зона «Текст» скрыта. Возвращается исходный идентификатор из списка — его
/// и получает плагин.
String? dictationLocaleId(String languageCode, Iterable<String> supported) {
  final code = languageCode.toLowerCase();
  // Устройства встречают и `ru_RU`, и `ru` — нормализуем разделитель.
  final byNormalized = {for (final locale in supported) locale.toLowerCase().replaceAll('_', '-'): locale};
  final matches = byNormalized.keys.where((locale) => locale == code || locale.startsWith('$code-')).toList()..sort();
  if (matches.isEmpty) return null;
  final region = _defaultRegions[code];
  final preferred = '$code-${region?.toLowerCase()}';
  return matches.contains(preferred) ? byNormalized[preferred] : byNormalized[matches.first];
}

/// Чем кончилась неудачная попытка диктовки — чем объяснить пользователю.
enum DictationFailure {
  /// Устройство не умеет: нет on-device-модели для языка приложения,
  /// распознавание запрещено. Зона «Текст» скрывается до перезапуска.
  unsupported,

  /// Распознавание не смогло начаться (занят звук, сбой плагина). Зона
  /// остаётся — следующая попытка может удаться.
  notStarted,
}

/// Ошибки плагина, после которых диктовки на этом устройстве не будет.
/// Плагин помечает `permanent: true` почти любую ошибку, включая тишину, —
/// пригодность устройства определяем по коду.
const _fatalErrors = {
  'error_assets_not_installed', // iOS 102: модель языка не скачана
  'error_speech_recognizer_disabled', // iOS 201
  'error_speech_recognizer_request_not_authorized', // iOS 1700
  'error_language_not_supported',
  'error_language_unavailable',
  'error_permission',
};

/// Ошибки конца фразы: распознаватель закончил сам (пауза в речи, лимит
/// запроса) — пока палец держат, слушание продолжается. Прочие ошибки
/// (сеть, занятый распознаватель, сбой звука) — слушание прекращается:
/// повторять одно и то же бессмысленно.
const _utteranceEndErrors = {'error_speech_timeout', 'error_no_match'};

/// Статусы конца запроса, после которых слушание продолжается: Android
/// шлёт notListening (ошибки приходят до него), iOS — done.
const _endStatuses = {SpeechToText.notListeningStatus, SpeechToText.doneStatus};

/// Диктовка при записи голосового (план 28): пока палец держит микрофон и
/// находится в зоне «Текст», речь распознаётся на устройстве — текст виден в
/// пилюле над панелью записи; отпускание на кружке отдаёт накопленное в поле
/// ввода. Флаг сервера (`Settings.voiceDictationEnabled`) и мобильность
/// проверяет вызывающая сторона, движок — только готовность устройства.
class VoiceDictation extends ChangeNotifier {
  VoiceDictation({
    SpeechApi? api,
    this.localesTimeout = defaultLocalesTimeout,
    this.startTimeout = defaultStartTimeout,
    this.restartDelay = defaultRestartDelay,
    this.restartBackoff = defaultRestartBackoff,
    this.maxEmptyRestarts = defaultMaxEmptyRestarts,
    this.finalDelay = defaultFinalDelay,
  }) : _api = api ?? sharedApi;

  static final SpeechApi sharedApi = _PluginSpeechApi();

  final SpeechApi _api;

  /// Владелец общего плагина — диктовка, начавшая слушать последней: на неё
  /// смотрят обработчики плагина, и только она гасит слушание. Подготовка
  /// чужого чата плагин не отбирает, dispose фонового чата не обрывает диктовку.
  static VoiceDictation? _owner;

  /// Плагин подтверждает старт только колбэком «listening»; дольше — сбой.
  static const defaultStartTimeout = Duration(seconds: 2);
  final Duration startTimeout;

  /// `locales()` Android умеет не отвечать вовсе (сбой `checkRecognitionSupport`
  /// глотается плагином) — не вешаем подготовку.
  static const defaultLocalesTimeout = Duration(seconds: 3);
  final Duration localesTimeout;

  /// Пауза перед новым запросом к распознавателю после конца фразы; фраза
  /// короче секунды (распознаватель тут же отдаёт «тишина») — длиннее, чтобы
  /// не крутить запросы впустую.
  static const defaultRestartDelay = Duration(milliseconds: 300);
  static const defaultRestartBackoff = Duration(milliseconds: 1000);
  final Duration restartDelay;
  final Duration restartBackoff;
  static const _shortListen = Duration(seconds: 1);

  /// Пауза после финального результата фразы — слушим дальше почти сразу:
  /// речь может продолжаться. Достаточно, чтобы плагин отпустил прошлый
  /// запрос (на одном сбойном SDK Android он освобождает распознаватель
  /// через 50 мс после cancel).
  static const defaultFinalDelay = Duration(milliseconds: 150);
  final Duration finalDelay;

  /// Подряд фраз без единого слова, после которых слушание прекращается:
  /// пользователь просто молчит с пальцем на экране.
  static const defaultMaxEmptyRestarts = 30;
  final int maxEmptyRestarts;

  /// Диктовка сорвалась: [DictationFailure.unsupported] — зона «Текст» скрыта до
  /// перезапуска, [DictationFailure.notStarted] — попытка не удалась.
  void Function(DictationFailure failure)? onFailure;

  /// Идущая подготовка: повторные нажатия не гоняют `initialize`/`locales`
  /// общего плагина параллельно.
  Future<void>? _preparing;

  /// Нативная инициализация прошла (разрешение есть, распознаватель есть).
  bool _prepared = false;

  /// Список локалей получен; иначе пробуем снова при следующем нажатии.
  bool _localesLoaded = false;
  List<String> _locales = const [];
  String? _localeId;

  /// Устройство не умеет (см. [_fatalErrors]) — зону «Текст» больше не
  /// показываем до перезапуска, запись голосового работает как раньше.
  bool _broken = false;
  bool _listening = false;

  /// Палец в зоне «Текст» — слушание нужно; распознаватель может закончить
  /// фразу сам, тогда запрос повторяется.
  bool _active = false;

  /// Фразы сессии; последняя — та, что говорится сейчас: частичные
  /// результаты и финал заменяют друг друга.
  final _phrases = <String>[''];
  int _emptyRestarts = 0;

  /// Номер сессии (одно удержание пальца) и номер запроса к распознавателю
  /// внутри неё: глушат поздние колбэки закончившихся.
  int _session = 0;
  int _request = 0;
  bool _disposed = false;

  Completer<DictationFailure?>? _pendingStart;
  Timer? _restart;

  /// Идущая отмена в плагине: новый запрос ждёт её, иначе натив ответит
  /// «занято» или новый запрос будет отменён вместе со старым.
  Future<void>? _cancelling;

  /// Перезапуск уже выполняется (ждёт отмену): повторное событие конца фразы
  /// не должно планировать второй запуск.
  bool _restarting = false;
  Stopwatch? _listenClock;
  String? _loggedLocale;

  /// Зону «Текст» можно показывать.
  bool get ready => !_disposed && _prepared && _localeId != null && !_broken;

  /// Идёт распознавание.
  bool get listening => _listening;

  /// Накопленный надиктованный текст.
  String get text => _phrases.where((phrase) => phrase.trim().isNotEmpty).map((phrase) => phrase.trim()).join(' ');

  Logger get _log => getIt.get<Logger>();

  /// Готовит движок к показу зоны «Текст»: инициализирует распознавание и
  /// выбирает локаль по языку приложения. Не бросает — недоступность просто
  /// скрывает зону. Первый вызов на iOS может показать системный запрос на
  /// распознавание речи; зовётся при нажатии микрофона, а не при открытии
  /// чата. Общий плагин при этом не трогает: его забирает [start].
  Future<void> prepare({required String languageCode}) async {
    if (_broken || _disposed) return;
    final running = _preparing;
    if (running != null) {
      // Предыдущая ещё идёт: дождёмся, потом пересчитаем локаль под свой язык.
      await running;
      if (_broken || _disposed) return;
    }
    return _preparing = _prepareNow(languageCode).whenComplete(() => _preparing = null);
  }

  Future<void> _prepareNow(String languageCode) async {
    if (!_prepared) {
      try {
        _prepared = await _api.initialize();
      } catch (e, s) {
        _log.handle(e, s, 'voice dictation: initialize failed');
        _broken = true;
        _notify();
        return;
      }
      if (!_prepared) {
        _log.warning('voice dictation: initialize returned false (permission denied or no recognizer)');
        _notify();
        return;
      }
    }
    if (!_localesLoaded) {
      try {
        final locales = await _api.locales().timeout(localesTimeout);
        _locales = locales.map((locale) => locale.localeId).toList();
        _localesLoaded = true;
      } catch (e, s) {
        // В том числе TimeoutException — плагин не ответил; попробуем при
        // следующем нажатии.
        _log.handle(e, s, 'voice dictation: locales failed');
      }
    }
    _localeId = dictationLocaleId(languageCode, _locales);
    if (_loggedLocale != '$_localeId/$languageCode') {
      _loggedLocale = '$_localeId/$languageCode';
      _log.info('voice dictation: prepared, locale ${_localeId ?? 'none'} for $languageCode (${_locales.length} locales)');
    }
    _notify();
  }

  /// Начать диктовку (палец дошёл до кружка «→A»). `true` — распознаватель
  /// слушает; `false` — не смог, и об этом уже сказано в [onFailure].
  Future<bool> start() async {
    final localeId = _localeId;
    if (_broken || !_prepared || localeId == null || _disposed) return false;
    final owner = _owner;
    if (!identical(owner, this) && (owner?._active ?? false)) {
      // В другом чате уже диктуют (вторым пальцем): плагин один.
      _log.warning('voice dictation: start refused, another dictation is listening');
      onFailure?.call(DictationFailure.notStarted);
      return false;
    }
    _owner = this;
    _api.attach(onError: _onError, onStatus: _onStatus);
    _restart?.cancel();
    _session++;
    _active = true;
    _phrases
      ..clear()
      ..add('');
    _emptyRestarts = 0;
    _notify();
    return _listen();
  }

  /// Один запрос к распознавателю в рамках текущей сессии.
  Future<bool> _listen() async {
    final session = _session;
    final request = ++_request;
    // Прошлая фраза закончилась — дальнейшее говорится в новую ячейку.
    _beginPhrase();
    final started = Completer<DictationFailure?>();
    _pendingStart = started;
    try {
      await _api
          .start(
            localeId: _localeId!,
            onResult: (result) {
              // Плата за общий плагин: без идентификатора запроса результат
              // чужого пришёл бы в этот обработчик. Свои идут только после
              // «listening» — всё, что раньше, осталось от прошлой сессии.
              if (session != _session || request != _request || _disposed || !_listening) return;
              _phrases[_phrases.length - 1] = result.recognizedWords;
              _notify();
              if (result.finalResult) _phraseDone();
            },
          )
          .timeout(startTimeout);
    } on TimeoutException {
      _log.warning('voice dictation: native start did not return within $startTimeout');
      // Натив может принять запрос уже после отмены — гасим повторно.
      _cancelLater('late cancel after start timeout');
      if (session != _session || _disposed) return false;
      return _fail(DictationFailure.notStarted);
    } catch (e, s) {
      // Бросает только iOS: нет on-device для языка или распознавателя.
      _log.handle(e, s, 'voice dictation: start rejected by platform');
      if (session != _session || _disposed) return false;
      return _fail(_classify(e));
    }
    // Плагин сообщает о готовности и сбоях только колбэками.
    final failure = await started.future.timeout(startTimeout, onTimeout: () => DictationFailure.notStarted);
    if (identical(_pendingStart, started)) _pendingStart = null;
    if (session != _session || _disposed) {
      // Палец отпустили, пока плагин стартовал: cancel мог уйти раньше, чем
      // натив начал слушать (плагин отвечает «некого отменять»), — гасим
      // сейчас и повторно позже.
      if (!_active) await _cancelIfFree('late cancel');
      _cancelLater('late cancel after abandoned start');
      return false;
    }
    if (failure != null) return _fail(failure);
    _listenClock = Stopwatch()..start();
    _log.info('voice dictation: listening');
    return true;
  }

  /// iOS бросает два сбоя «устройство не умеет»; остальное — мимолётное.
  DictationFailure _classify(Object error) {
    final message = error.toString();
    const incapable = ['on device recognition is not supported', 'Failed to create speech recognizer'];
    return incapable.any(message.contains) ? DictationFailure.unsupported : DictationFailure.notStarted;
  }

  /// Палец отпущен: погасить распознавание и вернуть накопленный текст
  /// (пустой — тихая запись, «Отменить запись» по решению плана). Обычное
  /// отпускание зовёт то же самое и игнорирует текст.
  Future<String> finish() async {
    final dictated = text.trim();
    _active = false;
    _restart?.cancel();
    _session++; // поздние результаты и завершение старта — мимо
    final pending = _pendingStart;
    _pendingStart = null;
    if (pending != null && !pending.isCompleted) pending.complete(DictationFailure.notStarted);
    _listening = false;
    _phrases
      ..clear()
      ..add('');
    await _cancelIfFree('cancel');
    _notify();
    return dictated;
  }

  /// Тестам: общий плагин остался у диктовки прошлого теста.
  @visibleForTesting
  static void debugResetOwner() => _owner = null;

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _active = false;
    _restart?.cancel();
    // Владелец плагина: гасим слушание (закрыли чат, не отпустив палец в
    // зоне) — микрофон не должен остаться активным.
    if (identical(_owner, this)) {
      _owner = null;
      // Общий плагин не должен держать уничтоженную диктовку.
      _api.attach();
      unawaited(_cancelQuietly('dispose'));
    }
    super.dispose();
  }

  void _onStatus(String status) {
    if (_disposed || !_active) return;
    _log.debug('voice dictation: status $status');
    if (status == SpeechToText.listeningStatus) {
      final wasListening = _listening;
      _listening = true;
      final pending = _pendingStart;
      if (pending != null && !pending.isCompleted) pending.complete(null);
      if (!wasListening) _notify();
      return;
    }
    // Плагин отдаёт «done» и вместо нативного doneNoResult (Dart-слой
    // подменяет): без ошибки это конец фразы, со сбоем следом придёт ошибка.
    if (!_endStatuses.contains(status)) return;
    // Финальный результат приходит до статуса или сразу после — повтор
    // начнётся не раньше паузы.
    final wasListening = _listening;
    _listening = false;
    if (wasListening) {
      _notify();
      _scheduleRestart();
    }
  }

  void _onError(SpeechRecognitionError error) {
    if (_disposed) return;
    _log.warning('voice dictation: error ${error.errorMsg} (permanent=${error.permanent})');
    final fatal = _fatalErrors.contains(error.errorMsg);
    final utteranceEnd = _utteranceEndErrors.contains(error.errorMsg);
    final wasListening = _listening;
    _listening = false;
    final pending = _pendingStart;
    if (pending != null && !pending.isCompleted) {
      // Старт не состоялся — причину разберёт _listen.
      pending.complete(fatal ? DictationFailure.unsupported : DictationFailure.notStarted);
      return;
    }
    if (fatal) {
      if (!_active && pending == null) {
        // Сессии нет — хвост прошлой: прерывать некого, но устройство не умеет.
        _broken = true;
        _log.warning('voice dictation: unsupported (outside a session)');
        _notify();
        return;
      }
      _fail(DictationFailure.unsupported);
      return;
    }
    if (wasListening) _notify();
    if (!_active) return;
    // Палец держат: «тишина» — фраза кончилась, слушаем дальше; сеть, занятый
    // распознаватель, сбой звука — повторять бессмысленно, и отложенный
    // статусом повтор тоже отменяем (iOS шлёт статус конца до ошибки).
    if (utteranceEnd) {
      _scheduleRestart();
    } else if (wasListening || _restart?.isActive == true) {
      _interrupt();
    }
  }

  void _beginPhrase() {
    if (_phrases.last.trim().isEmpty) return; // пустую ячейку не дублируем
    _phrases.add('');
    _emptyRestarts = 0;
  }

  /// Фраза готова — финальный результат. Палец всё ещё в зоне: слушаем
  /// дальше без паузы. Ждать статуса конца нельзя: Android держит
  /// распознаватель занятым ещё секунду после конца речи, и всё, что
  /// скажут за это время, пропадёт, — запрос гасим сами.
  void _phraseDone() {
    _listening = false;
    _notify();
    if (!_active) return;
    // Прошлый запрос гасим сами: ждать статуса конца нельзя.
    unawaited(_cancelIfFree('cancel after final result'));
    // Пустой «финал» — распознаватель ничего не услышал: считаем и ждём как тишину.
    if (_phrases.last.trim().isEmpty) {
      _scheduleRestart();
    } else {
      _scheduleRestart(after: finalDelay);
    }
  }

  /// Запрос кончился (финальный результат, «тишина»); палец всё ещё в
  /// зоне — после паузы [after] (иначе своя: см. константы) слушаем дальше.
  void _scheduleRestart({Duration? after}) {
    if (!_active || _restart?.isActive == true || _restarting) return;
    // Запрос без единого слова — распознаватель молчал; таких подряд немного
    // (считается и пустой «финальный» результат — иначе бесконечные повторы).
    if (_phrases.last.trim().isEmpty && ++_emptyRestarts > maxEmptyRestarts) {
      _interrupt();
      return;
    }
    final clock = _listenClock?..stop();
    final delay = after ?? (clock != null && clock.elapsed < _shortListen ? restartBackoff : restartDelay);
    _restart = Timer(delay, () => unawaited(_restartNow()));
  }

  /// Пауза вышла — слушаем дальше, когда плагин отпустил прошлый запрос.
  /// За время ожидания палец могли отпустить и нажать снова: чужую сессию
  /// не трогаем — у той свой запрос.
  Future<void> _restartNow() async {
    final session = _session;
    _restarting = true;
    try {
      await _cancelling;
      if (session == _session && _active && !_disposed && !_broken) await _listen();
    } finally {
      _restarting = false;
    }
  }

  /// Слушание в этой сессии прекращено; сказанное не теряется.
  void _interrupt() {
    _active = false;
    _restart?.cancel();
    // Ошибка могла прийти при живом распознавателе — гасим.
    unawaited(_cancelIfFree('cancel after interrupt'));
    _notify();
    onFailure?.call(DictationFailure.notStarted);
  }

  /// Слушание не состоялось: [DictationFailure.unsupported] прячет зону до
  /// перезапуска, [DictationFailure.notStarted] оставляет её.
  bool _fail(DictationFailure failure) {
    _active = false;
    _restart?.cancel();
    _listening = false;
    if (failure == DictationFailure.unsupported) _broken = true;
    _log.warning('voice dictation: $failure');
    // Плагин мог остаться слушать (ошибка пришла после старта) — гасим.
    unawaited(_cancelIfFree('cancel after $failure'));
    _notify();
    onFailure?.call(failure);
    return false;
  }

  /// Отмена могла уйти раньше, чем натив начал слушать — через [startTimeout]
  /// гасим повторно, если к тому времени ни у кого нет сессии.
  void _cancelLater(String what) {
    Timer(startTimeout, () {
      if (!_active) unawaited(_cancelIfFree(what));
    });
  }

  /// Плагин общий: пока другая диктовка слушает, его не трогаем.
  Future<void> _cancelIfFree(String what) {
    if (_someoneElseListening) return Future<void>.value();
    final cancel = _cancelling = _cancelQuietly(what);
    return cancel.whenComplete(() {
      if (identical(_cancelling, cancel)) _cancelling = null;
    });
  }

  bool get _someoneElseListening => !identical(_owner, this) && (_owner?._active ?? false);

  /// Таймаут внутри [SpeechApi.cancel]: зависший натив не должен держать
  /// отпущенный палец (`finish()` ждёт отмену).
  Future<void> _cancelQuietly(String what) async {
    try {
      await _api.cancel();
    } catch (e, s) {
      _log.handle(e, s, 'voice dictation: $what failed');
    }
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }
}
