import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../di.dart';
import '../logger.dart';

/// Интерфейс над плагином `speech_to_text` — для подмены в тестах. Один
/// экземпляр на приложение: плагин держит один method channel, второй
/// экземпляр перетёр бы его обработчики.
abstract interface class SpeechApi {
  /// Разрешение и распознаватель; на iOS заодно спрашивает разрешение на
  /// распознавание речи. `false` — разрешения нет или распознавателя нет.
  Future<bool> initialize({void Function(SpeechRecognitionError error)? onError, void Function(String status)? onStatus});

  /// Локали, которые устройство умеет распознавать (на iOS — локали
  /// словаря устройства, по ним же видно on-device-поддержку).
  Future<List<LocaleName>> locales();

  /// Начать слушать: строго на устройстве (iOS `requiresOnDeviceRecognition`,
  /// Android — офлайн-распознаватель и `EXTRA_PREFER_OFFLINE`), частичные
  /// результаты потоком в [onResult]; постоянные ошибки — в [onError] из
  /// [initialize]. Бросает при сбое старта.
  Future<void> start({required String localeId, required void Function(SpeechRecognitionResult result) onResult});

  /// Закончить слушать без финального результата — накопленных частичных
  /// достаточно, они уже в поле и правятся руками.
  Future<void> cancel();
}

class _PluginSpeechApi implements SpeechApi {
  // Плагин — синглтон: повторный initialize() игнорирует новые обработчики.
  // Храним колбэки активной диктовки и разворачиваем их в замыкания,
  // зарегистрированные при первой инициализации.
  void Function(SpeechRecognitionError error)? _onError;
  void Function(String status)? _onStatus;

  @override
  Future<bool> initialize({void Function(SpeechRecognitionError error)? onError, void Function(String status)? onStatus}) {
    _onError = onError;
    _onStatus = onStatus;
    return SpeechToText().initialize(onError: (error) => _onError?.call(error), onStatus: (status) => _onStatus?.call(status));
  }

  @override
  Future<List<LocaleName>> locales() => SpeechToText().locales();

  @override
  Future<void> start({required String localeId, required void Function(SpeechRecognitionResult result) onResult}) => SpeechToText().listen(
    onResult: onResult,
    listenOptions: SpeechListenOptions(
      localeId: localeId,
      partialResults: true,
      onDevice: true,
      listenMode: ListenMode.dictation,
      cancelOnError: true,
    ),
  );

  @override
  Future<void> cancel() => SpeechToText().cancel();
}

/// Регионы по умолчанию для языков, у которых регион не повторяет код языка
/// (`en` ≠ `en-EN`). Остальные ищутся по первому совпадению в списке.
const _defaultRegions = {'en': 'US', 'ru': 'RU'};

/// Локаль распознавания: язык приложения → BCP-47 из поддерживаемых
/// устройством (`ru` → `ru-RU`, `en` → `en-US`). Нет поддержки — null,
/// зона «→A» скрыта. Возвращается исходный идентификатор из списка — его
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

/// Диктовка при записи голосового (план 28): пока палец держит микрофон и
/// находится в зоне «→A», речь распознаётся на устройстве — текст виден в
/// пилюле над панелью записи; отпускание на кружке отдаёт накопленное в поле
/// ввода. Флаг сервера (`Settings.voiceDictationEnabled`) и мобильность
/// проверяет вызывающая сторона, движок — только готовность устройства.
class VoiceDictation extends ChangeNotifier {
  VoiceDictation({SpeechApi? api}) : _api = api ?? sharedApi;

  static final SpeechApi sharedApi = _PluginSpeechApi();

  final SpeechApi _api;

  bool _prepared = false;
  List<String> _locales = const [];
  String? _localeId;

  /// На этом запуске приложения распознавание сорвалось (отказ, постоянный
  /// сбой) — зону «→A» больше не показываем, запись голосового работает
  /// как раньше.
  bool _broken = false;
  bool _listening = false;
  String _text = '';

  /// Номер сессии слушания: гасит поздние результаты и завершения старта
  /// из прошлой сессии после быстрого `finish()`.
  int _session = 0;
  bool _disposed = false;

  /// Зону «→A» можно показывать.
  bool get ready => !_disposed && _prepared && _localeId != null && !_broken;

  /// Идёт распознавание.
  bool get listening => _listening;

  /// Накопленный надиктованный текст (частичные результаты поверх друг друга).
  String get text => _text;

  /// Готовит движок к показу зоны «→A»: инициализирует распознавание и
  /// выбирает локаль по языку приложения. Не бросает — недоступность просто
  /// скрывает зону. Первый вызов на iOS может показать системный запрос на
  /// распознавание речи; зовётся при нажатии микрофона, а не при открытии
  /// чата. Повторные вызовы переподключают обработчики общего плагина на
  /// эту диктовку (плагин — синглтон, активна последняя).
  Future<void> prepare({required String languageCode}) async {
    if (_broken || _disposed) return;
    try {
      _prepared = await _api.initialize(
        onError: (error) {
          // Временные ошибки (тишина, «не расслышал») не убивают фичу.
          if (error.permanent) _break();
        },
      );
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'voice dictation initialize failed');
      _broken = true;
      _notify();
      return;
    }
    if (_prepared && _locales.isEmpty) {
      try {
        _locales = (await _api.locales()).map((locale) => locale.localeId).toList();
      } catch (e, s) {
        getIt.get<Logger>().handle(e, s, 'voice dictation locales failed');
        _broken = true;
      }
    }
    _localeId = _prepared ? dictationLocaleId(languageCode, _locales) : null;
    _notify();
  }

  /// Начать диктовку (палец дошёл до кружка «→A»). `false` — сорвалось,
  /// зона скрывается до конца запуска.
  Future<bool> start() async {
    final localeId = _localeId;
    if (_broken || !_prepared || localeId == null || _disposed) return false;
    final session = ++_session;
    _text = '';
    try {
      await _api.start(
        localeId: localeId,
        onResult: (result) {
          if (session != _session || _disposed) return;
          _text = result.recognizedWords;
          _notify();
        },
      );
    } catch (e, s) {
      getIt.get<Logger>().handle(e, s, 'voice dictation start failed');
      // Сбой устаревшей сессии (finish успел раньше) новую не трогает.
      if (session == _session && !_disposed) _break();
      return false;
    }
    if (session != _session || _disposed) return false;
    _listening = true;
    _notify();
    return true;
  }

  /// Палец отпущен: погасить распознавание и вернуть накопленный текст
  /// (пустой — тихая запись, «Отменить запись» по решению плана). Обычное
  /// отпускание зовёт то же самое и игнорирует текст.
  Future<String> finish() async {
    final text = _text.trim();
    _session++; // поздние результаты и завершение старта — мимо
    _listening = false;
    _text = '';
    if (_prepared) {
      try {
        await _api.cancel();
      } catch (e, s) {
        getIt.get<Logger>().handle(e, s, 'voice dictation cancel failed');
      }
    }
    _notify();
    return text;
  }

  @override
  void dispose() {
    _disposed = true;
    // Dispose при живом слушании (закрыли чат, не отпустив палец в зоне):
    // гасим распознавание — микрофон не должен остаться активным.
    unawaited(
      _api.cancel().catchError((Object e, StackTrace s) {
        getIt.get<Logger>().handle(e, s, 'voice dictation dispose cancel');
      }),
    );
    super.dispose();
  }

  void _break() {
    _broken = true;
    _listening = false;
    _text = '';
    _notify();
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }
}
