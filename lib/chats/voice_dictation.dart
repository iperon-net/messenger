import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../di.dart';
import '../logger.dart';
import 'voice_capture_bridge.dart';

/// Мост Android отказал в звуке записи: распознаватель не читает трубу (см.
/// `_PluginSpeechApi.cancel` — почему на Android плагин, и план 29, шаг 8).
const _fedUnsupported = 'audio_source_unsupported';

/// Интерфейс над распознавателем речи — для подмены в тестах. Один экземпляр
/// на приложение: плагин и нативный мост держат по одному обработчику на всё,
/// второй экземпляр перетёр бы их.
abstract interface class SpeechApi {
  /// Разрешение и распознаватель; на iOS заодно спрашивает разрешение на
  /// распознавание речи. `false` — разрешения нет или распознавателя нет.
  /// Обработчики ошибок и статусов плагин принимает только при первом
  /// вызове — их перенаправляет [attach].
  Future<bool> initialize();

  /// Разрешения уже даны — проверка молчаливая, без системного запроса
  /// ([initialize] при первом вызове его показывает). Для подготовки заранее,
  /// пока пользователь микрофон не трогал.
  Future<bool> get hasPermission;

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
  /// достаточно, они уже в поле и правятся руками. На Android — гарантированно:
  /// даже если плагин считает, что слушать уже некого (см. реализацию).
  /// Ограничена таймаутом: зависший натив не должен держать отпущенный палец;
  /// бросает по таймауту и при сбое. [restarting] — запрос начнут заново
  /// (конец фразы): реализация может приберечь звук до нового запроса.
  Future<void> cancel({bool restarting = false});

  /// Звука больше не будет: распознаватель доводит сказанное до финального
  /// результата (см. [VoiceDictation.finish]). У плагина конца звука нет.
  Future<void> endAudio();

  /// Порция звука записи (PCM16 моно) — распознавателю, когда микрофон
  /// держит запись голосового, а не распознаватель (см. [VoiceDictation.fed]).
  Future<void> feed(Uint8List pcm);
}

/// Словарь ошибок моста Android — тот же, что у плагина, плюс свой код: см.
/// [_fedUnsupported].

/// Плагин ведёт себя по-платформенно (см. `_PluginSpeechApi.cancel` и
/// статус конца в [VoiceDictation]); в тестах платформа задаётся явно.
final bool _hostIsAndroid = !kIsWeb && Platform.isAndroid;

/// Идущая инициализация общего плагина: натив отвечает «только одна за раз»
/// второй параллельной (два чата открылись одновременно — каждый готовит
/// диктовку), и тот движок навсегда решил бы, что устройство не умеет. Все
/// ждут одну.
Future<bool>? _pluginInitializing;

Future<bool> _initializePluginOnce(Future<bool> Function() initialize) =>
    _pluginInitializing ??= initialize().whenComplete(() => _pluginInitializing = null);

class _PluginSpeechApi implements SpeechApi {
  _PluginSpeechApi({bool? android}) : android = android ?? _hostIsAndroid;

  /// Плагин Android врёт о состоянии «слушаю» (см. [cancel]).
  final bool android;

  // Плагин — синглтон: повторный initialize() игнорирует новые обработчики.
  // Храним колбэки активной диктовки и разворачиваем их в замыкания,
  // зарегистрированные при первой инициализации; результаты — так же, иначе
  // плагин держал бы последнюю диктовку и после dispose.
  void Function(SpeechRecognitionError error)? _onError;
  void Function(String status)? _onStatus;
  void Function(SpeechRecognitionResult result)? _onResult;

  /// Идущая отмена: плагин общий, и старт другой диктовки не должен обгонять её.
  Future<void>? _cancelling;

  /// Параметры последнего старта — их же повторяет принудительная отмена.
  SpeechListenOptions? _options;

  /// Идущие принудительные отмены: пока хоть одна не закончилась, статусы и
  /// ошибки плагина — её события, а не диктовки.
  int _forcing = 0;

  @override
  Future<bool> initialize() => _initializePluginOnce(
    () => SpeechToText().initialize(
      onError: (error) {
        if (_forcing == 0) _onError?.call(error);
      },
      onStatus: (status) {
        if (_forcing == 0) _onStatus?.call(status);
      },
    ),
  );

  @override
  Future<bool> get hasPermission => SpeechToText().hasPermission;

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
    final options = SpeechListenOptions(
      localeId: localeId,
      partialResults: true,
      onDevice: true,
      listenMode: ListenMode.dictation,
      cancelOnError: true,
    );
    _options = options;
    return SpeechToText().listen(onResult: (result) => _onResult?.call(result), listenOptions: options);
  }

  @override
  Future<void> cancel({bool restarting = false}) {
    // Гасим события только принудительной пары: обычная отмена — как была.
    final forced = _force;
    if (forced) _forcing++;
    final cancel = _cancelling = _stopRecognizer().timeout(cancelTimeout).whenComplete(() {
      if (forced) _forcing--;
    });
    return cancel.whenComplete(() {
      if (identical(_cancelling, cancel)) _cancelling = null;
    });
  }

  /// Распознаватель плагина слушает микрофон сам — чужой звук не принимает.
  @override
  Future<void> feed(Uint8List pcm) => Future<void>.value();

  /// Конца звука у плагина нет: накопленный текст забирает `finish`,
  /// распознаватель гасит `cancel` (на Android он принудительный — обычный
  /// `stop` там обрывается состоянием плагина).
  @override
  Future<void> endAudio() => Future<void>.value();

  /// Принудительная отмена — на Android и когда через нас уже стартовали.
  bool get _force => android && _options != null;

  /// Гасит распознаватель, даже когда плагин думает, что слушать уже некого.
  ///
  /// Android-плагин отменяет только из своего состояния «слушаю», а состояние
  /// это врёт: офлайн-распознаватель Google сообщает `onEndOfSpeech` дважды за
  /// сессию, плагин держит таймер только второго, и первый («сирота») через
  /// секунду после конца речи отмечает «не слушаю» — хотя сессия жива. После
  /// этого `cancel` уходит в пустоту: микрофон остаётся открытым после
  /// отпускания пальца, а следующий старт получает `error_client`. Поэтому
  /// перед отменой стартуем: плагин либо ответит «уже слушаю» (тогда это
  /// обычная отмена), либо вернёт себе флаг «слушаю» — и отмена доходит до
  /// распознавателя. События пары до диктовки не доходят (см. `cancel`).
  Future<void> _stopRecognizer() async {
    if (!_force) return SpeechToText().cancel();
    final starting = SpeechToText().listen(onResult: (_) {}, listenOptions: _options!);
    try {
      // Отмена — вдогонку, не дожидаясь ответа на старт: иначе распознаватель
      // успеет ответить на него «занято» (сессия-то жива), плагин снова решит,
      // что слушать некому, — и отмене снова будет некого гасить.
      await SpeechToText().cancel();
    } finally {
      // Старт мог и не пройти — не важно: отмену уже послали. Его сбой
      // глушим, иначе останется непойманным.
      await starting.then((_) {}, onError: (Object e) => getIt.get<Logger>().debug('voice dictation: forced cancel start rejected: $e'));
    }
  }

  /// Отмена обычно мгновенна; дольше — натив завис.
  static const cancelTimeout = Duration(seconds: 2);
}

/// Распознаватель через нативный мост (план 29; iOS и Android): микрофон
/// держит запись голосового и отдаёт звук [feed]-ом — плагин `speech_to_text`
/// чужой звук не принимает. Разрешение и локали — по-прежнему у плагина: тот же
/// системный диалог и те же ошибки. События моста приходят с самого начала, в
/// отличие от плагина, — обработчики просто перенаправляются в [attach].
class _BridgeSpeechApi implements SpeechApi {
  /// [initialize], [locales] и [hasPermission] — как у плагина (для тестов
  /// подменяются); [onDiagnostic] — куда писать диагностику моста (по
  /// умолчанию — в журнал приложения).
  _BridgeSpeechApi({
    VoiceCaptureBridge? bridge,
    Future<bool> Function()? initialize,
    Future<List<LocaleName>> Function()? locales,
    Future<bool> Function()? hasPermission,
    void Function(String text)? onDiagnostic,
  }) : _bridge = bridge ?? const MethodChannelVoiceCaptureBridge(),
       _initialize = initialize ?? SpeechToText().initialize,
       _locales = locales ?? SpeechToText().locales,
       _hasPermission = hasPermission ?? (() => SpeechToText().hasPermission),
       onDiagnostic = onDiagnostic ?? _logDiagnostic {
    _bridge.events.listen(_onEvent);
  }

  final VoiceCaptureBridge _bridge;
  void Function(SpeechRecognitionError error)? _onError;
  void Function(String status)? _onStatus;
  void Function(SpeechRecognitionResult result)? _onResult;

  /// Диагностика моста ([SpeechBridgeDiagnostic]): строка в журнал — что
  /// распознаватель делает со звуком записи.
  void Function(String text) onDiagnostic;

  static void _logDiagnostic(String text) => getIt.get<Logger>().info('voice dictation: bridge $text');

  /// Идущая отмена: старт не должен её обгонять.
  Future<void>? _cancelling;

  final Future<bool> Function() _initialize;
  final Future<List<LocaleName>> Function() _locales;
  final Future<bool> Function() _hasPermission;

  @override
  Future<bool> initialize() => _initializePluginOnce(_initialize);

  @override
  Future<bool> get hasPermission => _hasPermission();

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
  Future<List<LocaleName>> locales() => _locales();

  @override
  Future<void> start({required String localeId, required void Function(SpeechRecognitionResult result) onResult}) async {
    await _cancelling;
    _onResult = onResult;
    return _bridge.startRecognition(localeId);
  }

  @override
  Future<void> cancel({bool restarting = false}) {
    final cancel = _cancelling = _bridge.cancelRecognition(restarting: restarting).timeout(_PluginSpeechApi.cancelTimeout);
    return cancel.whenComplete(() {
      if (identical(_cancelling, cancel)) _cancelling = null;
    });
  }

  @override
  Future<void> endAudio() => _bridge.endRecognition();

  @override
  Future<void> feed(Uint8List pcm) => _bridge.feed(pcm);

  void _onEvent(SpeechBridgeEvent event) {
    switch (event) {
      case SpeechBridgeStatus(:final value):
        _onStatus?.call(value);
      case SpeechBridgeError(:final message):
        _onError?.call(SpeechRecognitionError(message, true));
      case SpeechBridgeResult(:final alternates, :final isFinal):
        _onResult?.call(
          SpeechRecognitionResult([
            for (final alternate in alternates) SpeechRecognitionWords(alternate.words, null, alternate.confidence),
          ], (isFinal ? ResultType.finalResult : ResultType.partial).value),
        );
      case SpeechBridgeDiagnostic(:final text):
        onDiagnostic(text);
    }
  }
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

/// Локаль по умолчанию, когда список языков недоступен — плагин его не
/// ответил или его не спрашивали (Android с мостом, см.
/// `VoiceDictation._skipLocales`): язык приложения с известным регионом
/// (`ru` → `ru-RU`). Умеет ли устройство этот язык, подтвердит или отвергнет
/// сам старт распознавания (`error_language_unavailable` и прочие — сбой
/// устройства, как и по списку; на Android язык без модели на устройстве мост
/// заменяет языком устройства — `VoiceSpeech.retryInDeviceLocale`).
String? defaultDictationLocale(String languageCode) {
  final code = languageCode.toLowerCase();
  final region = _defaultRegions[code];
  return region == null ? null : '$code-$region';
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

/// Ошибки «распознаватель занят»: на старте запроса значит, что прошлую
/// сессию плагин не погасил (Android, см. `_PluginSpeechApi.cancel`).
const _busyErrors = {'error_client', 'error_busy'};

/// Статусы конца запроса, после которых слушание продолжается (iOS — done;
/// Android шлёт notListening/done перед ошибкой, но там запрос кончают
/// только ошибка и финальный результат — см. `VoiceDictation._onStatus`).
const _endStatuses = {SpeechToText.notListeningStatus, SpeechToText.doneStatus};

/// Диктовка при записи голосового (план 28): пока палец держит микрофон и
/// находится в зоне «Текст», речь распознаётся на устройстве — текст виден в
/// пилюле над панелью записи; отпускание на кружке отдаёт накопленное в поле
/// ввода. Флаг сервера (`Settings.voiceDictationEnabled`) и мобильность
/// проверяет вызывающая сторона, движок — только готовность устройства.
class VoiceDictation extends ChangeNotifier {
  VoiceDictation({
    SpeechApi? api,
    bool? android,
    bool? fed,
    Future<bool> Function()? fedSupported,
    bool? segmented,
    this.localesTimeout = defaultLocalesTimeout,
    this.startTimeout = defaultStartTimeout,
    this.startGrace = defaultStartGrace,
    this.restartDelay = defaultRestartDelay,
    this.restartBackoff = defaultRestartBackoff,
    this.maxEmptyRestarts = defaultMaxEmptyRestarts,
    this.finalDelay = defaultFinalDelay,
    this.finalWait = defaultFinalWait,
  }) : android = android ?? _hostIsAndroid,
       fed = fed ?? !(android ?? _hostIsAndroid),
       segmented = segmented ?? false,
       _api = api ?? _platformApi(android ?? _hostIsAndroid),
       _fedSupported = fedSupported ?? _probePlatformFed(api: api, android: android ?? _hostIsAndroid, fed: fed);

  /// Проверка моста — только у настоящей платформенной прослойки Android, чья
  /// модель не задана явно: тесты с фейками и с явным `fed` её не получают.
  static Future<bool> Function()? _probePlatformFed({required SpeechApi? api, required bool android, required bool? fed}) =>
      android && api == null && fed == null ? () => const MethodChannelVoiceCaptureBridge().supported() : null;

  /// Прослойка распознавателя — одна на процесс, а не на чат: плагин
  /// регистрирует обработчики при первой инициализации и игнорирует
  /// последующие, вторая прослойка не получала бы ни статусов, ни результатов —
  /// во втором открытом чате диктовка не начиналась («Не удалось распознать
  /// речь», 0.0.714).
  static final Map<bool, SpeechApi> _platformApis = {};
  static SpeechApi _platformApi(bool android) =>
      _platformApis.putIfAbsent(android, () => android ? _PluginSpeechApi(android: true) : _BridgeSpeechApi());

  /// Настоящая прослойка для тестов (Android — с подменой платформы плагина).
  @visibleForTesting
  static SpeechApi platformApi({required bool android}) => _platformApi(android);

  /// Мост Android — общий на процесс, как плагин: канал у моста один на всё.
  static final SpeechApi _androidBridgeApi = _BridgeSpeechApi();

  /// Настоящий мост для тестов (с подменой канала; [onDiagnostic] — собрать
  /// диагностику моста, без него она идёт в журнал, как в приложении).
  @visibleForTesting
  static SpeechApi bridgeApi(
    VoiceCaptureBridge bridge, {
    Future<bool> Function()? initialize,
    Future<List<LocaleName>> Function()? locales,
    Future<bool> Function()? hasPermission,
    void Function(String text)? onDiagnostic,
  }) =>
      _BridgeSpeechApi(bridge: bridge, initialize: initialize, locales: locales, hasPermission: hasPermission, onDiagnostic: onDiagnostic);

  /// Android-плагин: статус конца запроса — не конец (см. [_onStatus]), «занято»
  /// на старте лечится повтором, отмена — принудительная.
  final bool android;

  /// Микрофон держит запись голосового, а распознавателю отдаём её звук
  /// ([feed]): запись и текст одновременно (план 29). На iOS — всегда; на
  /// Android — после подготовки, если мост ответил, что распознаватель умеет
  /// читать звук записи ([_upgradeToFed]). Не умеет — распознаватель слушает
  /// микрофон сам (жест плана 28, цели «Текст»); туда же возвращаемся, если
  /// распознаватель отказался от нашего звука уже в работе ([_refuseFed]).
  bool fed;

  /// Сессия распознавателя — сегментная (мост Android): одна сессия на всю
  /// запись, финал фразы её не кончает — слушание продолжается само, новая
  /// фраза ложится в новую ячейку текста. Иначе (плагин, мост iOS) финал
  /// кончает запрос, и движок стартует новый.
  bool segmented;

  SpeechApi _api;

  /// Прослойка, пишущая файл идущей записи с текстом (мост): порции [feed]
  /// идут ей до конца записи — и после того, как распознаватель отказался от
  /// нашего звука посреди записи ([_refuseFed]): файл пишет мост, без порций
  /// голосовое обрезалось бы на месте отказа.
  SpeechApi? _recordingApi;

  /// Умеет ли натив кормить распознаватель звуком записи (Android, см. [fed]).
  final Future<bool> Function()? _fedSupported;

  /// Владелец общего плагина — диктовка, начавшая слушать последней: на неё
  /// смотрят обработчики плагина, и только она гасит слушание. Подготовка
  /// чужого чата плагин не отбирает, dispose фонового чата не обрывает диктовку.
  static VoiceDictation? _owner;

  /// Плагин подтверждает старт только колбэком «listening»; дольше — сбой.
  static const defaultStartTimeout = Duration(seconds: 2);
  final Duration startTimeout;

  /// Запрос, сорвавшийся «занято» раньше этого срока после старта, считается
  /// не начавшимся: прошлую сессию плагин не погасил, лечится повтором.
  static const defaultStartGrace = Duration(seconds: 1);
  final Duration startGrace;
  bool _busyRetried = false;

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

  /// Ожидание финального результата после конца звука ([finish]): последние
  /// слова не теряются, но отпускание не висит — тишину в конце распознаватель
  /// не финализирует, ждём до таймаута.
  static const defaultFinalWait = Duration(milliseconds: 500);
  final Duration finalWait;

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

  /// Мост в этом процессе уже был нашим ([_upgradeToFed]): отсюда список
  /// языков плагина не спрашивает ни один чат — и после отказа моста
  /// ([_leaveFed]): отказ натив запоминает на весь процесс, новый чат снова
  /// уходит плагину.
  static bool _bridgeUsed = false;

  /// Список языков не спрашиваем — Android, где мост наш (сейчас или раньше):
  /// язык подтвердит сама сессия распознавания, а запрос списка плагином —
  /// временный распознаватель с `checkRecognitionSupport` и `destroy` — после
  /// первой же сессии моста убивает все следующие (`error_server_disconnected`,
  /// эмулятор API 36). До первой сессии безвреден, поэтому плагин без моста
  /// (Android ниже 13) его спрашивает, как раньше. Список к тому же умеет
  /// вовсе не отвечать: сбой `checkRecognitionSupport` плагин глотает
  /// (0.0.716 — на телефоне с Android каждое нажатие оставалось без текста).
  bool get _skipLocales => android && (fed || _bridgeUsed);

  /// Список языков в этом процессе уже не ответил. Открытие чата его больше не
  /// спрашивает — запрос без ответа остаётся висеть в системе (Android без
  /// моста: временный распознаватель плагина ждёт сессии, которая не создаётся),
  /// — спрашивает только нажатие ([prepare] с повтором).
  static bool _localesFailed = false;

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

  /// Ждём финальный результат после конца звука ([_awaitFinal]): финал,
  /// конец запроса или ошибка текущего запроса завершают ожидание.
  Completer<void>? _finalArrived;
  Stopwatch? _listenClock;

  /// Сколько времени прошло с выдачи запроса плагину: «занято» различается по
  /// нему, а плагин Android отвечает ошибкой раньше, чем движок узнает старт.
  Stopwatch? _requestClock;

  /// Первый черновик этой записи уже в журнале (следующие — не в счёт).
  bool _draftLogged = false;
  String? _loggedLocale;

  /// Зону «Текст» можно показывать.
  bool get ready => !_disposed && _prepared && _localeId != null && !_broken;

  /// Идёт распознавание.
  bool get listening => _listening;

  /// Накопленный надиктованный текст.
  String get text => _phrases.where((phrase) => phrase.trim().isNotEmpty).map((phrase) => phrase.trim()).join(' ');

  /// Порция звука записи — распознавателю и в файл голосового (запись с
  /// текстом, см. [_recordingApi]). Сбой не ловим: тот же вызов в нативе пишет
  /// порцию и в файл — недошедшая порция означает дыру в голосовом, решает
  /// владелец.
  Future<void> feed(Uint8List pcm) {
    final api = _recordingApi;
    if (_disposed || api == null) return Future<void>.value();
    return api.feed(pcm);
  }

  Logger get _log => getIt.get<Logger>();

  /// Готовит движок к показу зоны «Текст»: инициализирует распознавание и
  /// выбирает локаль по языку приложения. Не бросает — недоступность просто
  /// скрывает зону. Первый вызов может показать системный запрос разрешений;
  /// без запроса — [prepareIfPermitted]. Общий плагин при этом не трогает:
  /// его забирает [start]. [retryLocales] — `false` у подготовки при открытии
  /// чата: список языков, который уже не ответил, не переспрашивает.
  Future<void> prepare({required String languageCode, bool retryLocales = true}) async {
    if (_broken || _disposed) return;
    if (retryLocales) _localesFailed = false;
    final running = _preparing;
    if (running != null) {
      // Предыдущая ещё идёт: дождёмся, потом пересчитаем локаль под свой язык.
      await running;
      if (_broken || _disposed) return;
    }
    return _preparing = _prepareNow(languageCode).whenComplete(() => _preparing = null);
  }

  /// Готовит движок заранее — при открытии чата, чтобы первое нажатие уже
  /// было записью с текстом, а не классической записью (готовность узнаём на
  /// нажатии). Только когда разрешения уже даны: системный запрос здесь не к
  /// месту, пользователь микрофон ещё не трогал. Не бросает.
  Future<void> prepareIfPermitted({required String languageCode}) async {
    if (_broken || _disposed) return;
    var permitted = _prepared; // инициализировались — разрешение есть
    if (!permitted) {
      try {
        permitted = await _api.hasPermission;
      } catch (e, s) {
        _log.handle(e, s, 'voice dictation: permission check failed');
        return;
      }
    }
    if (permitted) await prepare(languageCode: languageCode, retryLocales: false);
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
    // Чат закрыли, пока инициализировались: дальше (мост, список языков)
    // закрытому делать нечего — список языков на Android и вовсе вредит
    // распознавателю чатов, что открыты.
    if (_disposed) return;
    // Android: сначала мост. Умеет читать звук записи — список языков плагина
    // не нужен (и вреден, см. [_skipLocales]): язык даём по умолчанию, его
    // подтверждает сама сессия. Без моста — как раньше: список выбирает
    // локаль для плагина.
    if (!fed) await _upgradeToFed();
    if (_disposed) return;
    if (!_localesLoaded && !_skipLocales && !_localesFailed) {
      try {
        final locales = await _api.locales().timeout(localesTimeout);
        _locales = locales.map((locale) => locale.localeId).toList();
        _localesLoaded = true;
      } catch (e, s) {
        // В том числе TimeoutException — плагин не ответил; попробуем при
        // следующем нажатии.
        _localesFailed = true;
        _log.handle(e, s, 'voice dictation: locales failed');
      }
    }
    // Списка не было — локаль по умолчанию (язык подтвердит старт), кроме
    // плагина Android: ответ на наш запрос может прийти с опозданием и убить
    // уже идущую сессию (см. [_skipLocales]), там дождёмся списка. Список
    // есть, языка в нём нет — устройство его не умеет.
    _localeId =
        dictationLocaleId(languageCode, _locales) ??
        (_localesLoaded || (android && !_skipLocales) ? null : defaultDictationLocale(languageCode));
    if (_loggedLocale != '$fed/$_localeId/$languageCode') {
      _loggedLocale = '$fed/$_localeId/$languageCode';
      final source = _localesLoaded
          ? '${_locales.length} locales'
          : _localeId == null
          ? 'no locale list'
          : 'default locale, no locale list';
      _log.info(
        'voice dictation: prepared, locale ${_localeId ?? 'none'} for $languageCode ($source), '
        '${fed ? 'recognizer takes the recording audio' : 'recognizer listens itself'}',
      );
    }
    _notify();
  }

  /// Android: распознаватель умеет читать звук записи (`VoiceCaptureBridge.supported`)
  /// — запись с текстом, как на iOS, через мост. Не умеет — остаёмся с плагином и
  /// жестом плана 28. Не бросает: мост не ответил — как «не умеет», проверим при
  /// следующем нажатии.
  Future<void> _upgradeToFed() async {
    final probe = _fedSupported;
    if (probe == null) return;
    var supported = false;
    try {
      supported = await probe().timeout(localesTimeout);
    } catch (e, s) {
      _log.handle(e, s, 'voice dictation: fed support check failed');
    }
    if (!supported || _disposed) return;
    _api = _androidBridgeApi;
    segmented = true;
    fed = true;
    _bridgeUsed = true;
    _log.info('voice dictation: recognizer takes the recording audio (Android bridge)');
  }

  /// Распознаватель отказался от звука записи (см. [_fedUnsupported]): слушание
  /// этой записи прекращено — тост как при любом сбое распознавания, голосовое
  /// пишется дальше; со следующего нажатия — плагин и жест плана 28.
  void _refuseFed(Completer<DictationFailure?>? pending) {
    // Мост гасит сессию сам (или не начинал) — ему и отмену, пока он ещё наша прослойка.
    unawaited(_cancelIfFree('cancel after unsupported audio source'));
    _leaveFed();
    if (pending != null && !pending.isCompleted) {
      // Старт не состоялся — причину разберёт и объяснит `_listen`.
      pending.complete(DictationFailure.notStarted);
      return;
    }
    _interrupt();
  }

  void _leaveFed() {
    fed = false;
    segmented = false;
    _api = _platformApi(true);
    _log.warning('voice dictation: recognizer does not take the recording audio, back to the plugin');
  }

  /// Начать диктовку (палец дошёл до цели «Текст»). `true` — распознаватель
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
    // Запись с текстом: её файл пишет эта прослойка — до конца записи.
    _recordingApi = fed ? _api : null;
    _api.attach(onError: _onError, onStatus: _onStatus);
    _restart?.cancel();
    _session++;
    _active = true;
    _busyRetried = false;
    _draftLogged = false;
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
    _requestClock = Stopwatch()..start();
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
              // В журнал — длина, не текст: его выгружают целиком.
              final chars = result.recognizedWords.trim().length;
              if (result.finalResult) {
                _log.info('voice dictation: phrase, $chars chars');
                _finalArrived?.complete();
                if (segmented) {
                  // Сегментная сессия слушает дальше сама: новая фраза — в новую ячейку.
                  _beginPhrase();
                } else {
                  _phraseDone();
                }
              } else if (!_draftLogged) {
                // Первая речь, которую распознаватель понял, — и через сколько:
                // «слушаю, а текста нет» (0.0.717 на телефоне) видно в журнале сразу.
                _draftLogged = true;
                _log.info('voice dictation: first draft ${_listenClock?.elapsedMilliseconds ?? 0} ms after listening, $chars chars');
              }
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
      // Бросает мост: нет on-device для языка или распознавателя (iOS), а на
      // Android — распознаватель не читает звук записи (уже показано раньше).
      final refused = e is PlatformException && e.code == _fedUnsupported;
      _log.handle(
        e,
        s,
        refused ? 'voice dictation: recognizer does not take the recording audio' : 'voice dictation: start rejected by platform',
      );
      if (session != _session || _disposed) {
        if (refused) _leaveFed();
        return false;
      }
      final failed = _fail(refused ? DictationFailure.notStarted : _classify(e));
      if (refused) _leaveFed();
      return failed;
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
  /// отпускание зовёт то же самое и игнорирует текст. [awaitFinal] — `false`,
  /// когда финальный результат не нужен (запись отменяют): не ждём его.
  Future<String> finish({bool awaitFinal = true}) async {
    // Слушание ещё шло: конец звука — и финальный результат последних слов
    // (см. [_awaitFinal]). Слушание при этом уже не продолжаем.
    if (awaitFinal && _active && _listening && fed) {
      _active = false;
      await _awaitFinal();
    }
    final dictated = text.trim();
    _active = false;
    _recordingApi = null;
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

  /// Конец звука (план 29): распознаватель доводит сказанное до финального
  /// результата — последние слова, уже отданные ему, не теряются. Ждём
  /// недолго ([finalWait]): тишину в конце распознаватель не финализирует,
  /// успевшим ограничиваемся.
  Future<void> _awaitFinal() async {
    final arrived = _finalArrived = Completer<void>();
    try {
      await _api.endAudio().timeout(finalWait);
      await arrived.future.timeout(finalWait, onTimeout: () {});
    } catch (e, s) {
      // Конец звука не прошёл или натив не ответил — сказанное до него возвращаем.
      _log.handle(e, s, 'voice dictation: endAudio failed');
    } finally {
      if (identical(_finalArrived, arrived)) _finalArrived = null;
    }
    // Ни финала, ни конца сессии: распознаватель получил конец звука и молчит.
    if (!arrived.isCompleted) _log.info('voice dictation: no result after the end of audio within ${finalWait.inMilliseconds} ms');
  }

  /// Запрос кончился статусом, а финальный результат летит следом, другим
  /// событием: даём ему долететь.
  void _finalSoon() {
    final arrived = _finalArrived;
    if (arrived == null || arrived.isCompleted) return;
    Future<void>.delayed(const Duration(milliseconds: 120), () {
      if (!arrived.isCompleted) arrived.complete();
    });
  }

  /// Тестам: общее состояние движка осталось от прошлого теста — плагин за
  /// его диктовкой, признак моста за его записью с текстом, список языков за
  /// его сбоем.
  @visibleForTesting
  static void debugResetOwner() {
    _owner = null;
    _bridgeUsed = false;
    _localesFailed = false;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _active = false;
    _recordingApi = null;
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
    if (_disposed) return;
    if (_endStatuses.contains(status)) _finalSoon();
    if (!_active) return;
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
    // Плагин Android: статус конца — не конец. Ошибка придёт следом, и её
    // ждём; без ошибки это «ложный конец» — плагин решил, что слушать некому, а
    // распознаватель жив (см. `_PluginSpeechApi.cancel`): слушим дальше, иначе
    // повтор на живой сессии получает error_client. Мост (на Android — со
    // звуком записи) ведёт сессию сам и концом не врёт.
    if (android && !fed) return;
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
    // Финального результата у этого запроса уже не будет.
    _finalArrived?.complete();
    final fatal = _fatalErrors.contains(error.errorMsg);
    final utteranceEnd = _utteranceEndErrors.contains(error.errorMsg);
    final wasListening = _listening;
    _listening = false;
    final pending = _pendingStart;
    if (fed && error.errorMsg == _fedUnsupported) return _refuseFed(pending);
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
    // Палец держат: «тишина» — фраза кончилась, слушаем дальше; «занято» на
    // старте — не погашена прошлая сессия, гасим и пробуем снова. Сеть, сбой
    // звука — повторять бессмысленно, и отложенный статусом повтор тоже
    // отменяем (iOS шлёт статус конца до ошибки).
    if (utteranceEnd || (wasListening && _retryBusy(error.errorMsg))) {
      _scheduleRestart();
    } else if (wasListening || _restart?.isActive == true) {
      _interrupt();
    }
  }

  /// «Занято» сразу после старта на Android: плагин не погасил прошлую
  /// сессию. Один раз за удержание гасим её принудительно — и слушаем дальше,
  /// пользователю нечего объяснять.
  bool _retryBusy(String message) {
    if (!android || _busyRetried || !_busyErrors.contains(message)) return false;
    final clock = _requestClock;
    if (clock == null || clock.elapsed > startGrace) return false; // сбой не на старте
    _busyRetried = true;
    _log.warning('voice dictation: recognizer busy at start, cancelling hard and retrying');
    unawaited(_cancelIfFree('cancel after busy start'));
    return true;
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
    // Пустой «финал» — распознаватель ничего не услышал: считаем и ждём как
    // тишину.
    final scheduled = _scheduleRestart(after: _phrases.last.trim().isEmpty ? null : finalDelay);
    // Прошлый запрос гасим сами: ждать статуса конца нельзя. Отмена — уже
    // после плана перезапуска: мост видит, что звук копить для нового запроса.
    if (scheduled) unawaited(_cancelIfFree('cancel after final result'));
  }

  /// Запрос кончился (финальный результат, «тишина»); палец всё ещё в
  /// зоне — после паузы [after] (иначе своя: см. константы) слушаем дальше.
  /// `false` — перезапуска не будет: он уже намечен или молчание надоело.
  bool _scheduleRestart({Duration? after}) {
    if (!_active || _restart?.isActive == true || _restarting) return false;
    // Запрос без единого слова — распознаватель молчал; таких подряд немного
    // (считается и пустой «финальный» результат — иначе бесконечные повторы).
    if (_phrases.last.trim().isEmpty && ++_emptyRestarts > maxEmptyRestarts) {
      _interrupt();
      return false;
    }
    final clock = _listenClock?..stop();
    final delay = after ?? (clock != null && clock.elapsed < _shortListen ? restartBackoff : restartDelay);
    _restart = Timer(delay, () => unawaited(_restartNow()));
    return true;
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
      // Перезапуск намечен или ждёт этой отмены — новый запрос заберёт накопленный звук.
      await _api.cancel(restarting: _restarting || (_restart?.isActive ?? false));
    } catch (e, s) {
      _log.handle(e, s, 'voice dictation: $what failed');
    }
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }
}
