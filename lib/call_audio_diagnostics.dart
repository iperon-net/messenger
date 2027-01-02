// Audio-обработка LiveKit (AudioManager.getAudioProcessingState) помечена
// @experimental в SDK 2.14, но это единственный способ узнать, какая реализация
// эхоподавления реально работает на устройстве. Подавляем шум анализатора
// точечно для файла — иначе flutter analyze падает на warning.
// ignore_for_file: experimental_member_use
import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' show StatsReport;
import 'package:livekit_client/livekit_client.dart';

import 'audio_routes.dart';
import 'di.dart';
import 'logger.dart';

/// Диагностика звука звонка. Пока идёт звонок, читает RTP-статистику аудио
/// (вход и выход) и снимок аудиосессии и пишет их в лог с префиксом `CALLAUDIO`:
/// по логу ОДНОГО устройства видно, где умирает звук.
///
///  • `rx` — аудиодорожка собеседника (subscriber PC). `bytes`/`pkts` растут, а
///    `samples` стоит на нуле — кадры приходят, но до декодера не доходят (как
///    правило, не прошла расшифровка — подтверждается строками `call: e2ee`).
///    `samples` растут, а звука нет — PCM на выходе есть, проблема в
///    воспроизведении: аудиосессия или маршрут (`session`).
///    `lvl`/`energy` берутся из RTP-заголовка, до расшифровки, — по ним видно,
///    что собеседник говорит не в тишину.
///  • `tx` — наш микрофон (publisher PC): `samples` растут — захват идёт,
///    стоит на нуле — микрофон не захватывается. После `|` — как наш поток видит
///    SFU (`remote-inbound-rtp`).
///  • `session` — категория/режим/опции AVAudioSession и текущие входы/выходы
///    (iOS; на Android — выходы audioswitch, `*` — активный; на Windows —
///    устройство вывода по умолчанию, громкость и mute устройства и приложения
///    в микшере, см. [CallAudioDiagnostics.formatWindowsSession]). В
///    периодических выборках пишется только при изменении.
///  • `processing` — какая реализация эхоподавления/шумодава работает.
///
/// Первые секунды звонка (установление сессии, первые кадры) опрашиваются часто,
/// дальше — реже; по событиям (подписка на дорожку, mute) звонок берёт разовую
/// выборку через [sampleNow]. Статистику читаем только у живой комнаты: `stop()`
/// зовётся синхронно до `room.disconnect()`, иначе гонка с `pc.close()` (как в
/// `CallTraffic`).
class CallAudioDiagnostics {
  CallAudioDiagnostics(this._room);

  final Room _room;

  static const _channel = MethodChannel('net.iperon.messenger/call_audio');

  /// Интервалы первых выборок: секунды 1, 3, 6, 10 от начала.
  static const _firstDelays = [1, 2, 3, 4];

  /// Дальше — раз в 15 секунд, а после двух минут звонка — раз в 30.
  static const _steadyDelay = Duration(seconds: 15);
  static const _lateAfter = Duration(minutes: 2);
  static const _lateDelay = Duration(seconds: 30);

  Timer? _timer;
  DateTime? _startedAt;
  var _polling = false;

  /// Последние отчёты входящих/исходящих дорожек по id: прирост считается от них.
  final _last = <String, StatsReport>{};

  /// Последний снимок сессии в выборках (пишем только изменения).
  String? _lastSession;
  var _processingLogged = false;
  var _processingAttempts = 0;
  final _warned = <String>{};

  Duration get _elapsed => _startedAt == null ? Duration.zero : DateTime.now().difference(_startedAt!);

  // ---------------------------------------------------------------------------
  // Выборки
  // ---------------------------------------------------------------------------

  void start() {
    if (_timer != null) return;
    _startedAt = DateTime.now();
    _schedule();
  }

  /// Синхронно, до `room.disconnect()`: дальше статистику не читаем.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _startedAt = null;
    _last.clear();
    _lastSession = null;
    _processingLogged = false;
    _processingAttempts = 0;
  }

  /// Разовая выборка по событию звонка. Пропускается, если выборка уже идёт.
  Future<void> sampleNow() => _poll();

  void _schedule() {
    _timer = Timer(nextDelay(_elapsed), () async {
      await _poll();
      // `stop()` могли позвать во время выборки.
      if (_timer != null) _schedule();
    });
  }

  Future<void> _poll() async {
    if (_polling) return;
    _polling = true;
    try {
      final tag = '[${_elapsed.inSeconds}s]';
      // Peer connection'ы — только у движка комнаты (internal в SDK): публичная
      // статистика дорожек разбирает лишь часть полей.
      // ignore: invalid_use_of_internal_member
      final engine = _room.engine;
      // ignore: invalid_use_of_internal_member
      final subscriber = engine.subscriber;
      // ignore: invalid_use_of_internal_member
      final publisher = engine.publisher;

      if (subscriber != null) {
        final reports = await subscriber.pc.getStats();
        if (_timer == null) return;
        final inbound = reports.where((report) => report.type == 'inbound-rtp' && _isAudio(report)).toList();
        for (final report in inbound) {
          _log('rx$tag ${formatInbound(report, _last[report.id])}');
          _last[report.id] = report;
        }
        // Дорожка собеседника подписана, а входящего потока в статистике нет —
        // кадры до нас не доходят вовсе. Пишем один раз.
        final remoteAudio = _room.remoteParticipants.values
            .expand((participant) => participant.trackPublications.values)
            .where((publication) => publication.kind == TrackType.AUDIO && publication.track != null)
            .length;
        if (inbound.isEmpty && remoteAudio > 0 && _warned.add('no-inbound')) {
          _log('rx$tag no inbound audio report (remote audio tracks: $remoteAudio)');
        }
      }
      if (publisher != null) {
        final reports = await publisher.pc.getStats();
        if (_timer == null) return;
        final byId = {for (final report in reports) report.id: report};
        for (final report in reports.where((report) => report.type == 'outbound-rtp' && _isAudio(report))) {
          final remoteId = report.values['remoteId'] as String?;
          _log('tx$tag ${formatOutbound(report, remoteId == null ? null : byId[remoteId], _last[report.id])}');
          _last[report.id] = report;
        }
      }

      final session = await describeSession();
      if (_timer == null) return;
      if (session != _lastSession) {
        _lastSession = session;
        _log('session$tag $session');
      }

      // Читаем, пока не получится: фабрика WebRTC появляется не сразу (null), а
      // после ошибки повторять бессмысленно.
      if (!_processingLogged && _processingAttempts < 5) {
        _processingAttempts++;
        try {
          final processing = await AudioManager.instance.getAudioProcessingState();
          if (_timer == null) return;
          if (processing == null) return;
          _processingLogged = true;
          _log(
            'processing ec=${processing.echoCancellation.effective.value} ns=${processing.noiseSuppression.effective.value} '
            'agc=${processing.autoGainControl.effective.value} hpf=${processing.highPassFilter.effective.value} '
            'module=${processing.hasAudioProcessingModule}',
          );
        } catch (error) {
          _processingLogged = true;
          _warn('processing state unavailable: $error');
        }
      }
    } catch (error) {
      // Ранние выборки попадают в ещё не поднятый peer connection — не засоряем
      // лог повторами одной и той же ошибки (текст у неё каждый раз новый,
      // различаем по типу).
      if (_warned.add(error.runtimeType.toString())) getIt.get<Logger>().warning('CALLAUDIO sample failed: $error');
    } finally {
      _polling = false;
    }
  }

  /// Предупреждение в лог; повтор с тем же текстом за звонок не пишем.
  void _warn(String text) {
    if (_warned.add(text)) getIt.get<Logger>().warning('CALLAUDIO $text');
  }

  // ---------------------------------------------------------------------------
  // Снимок аудиосессии по событиям (активация CallKit, mute, динамик, возврат
  // из фона)
  // ---------------------------------------------------------------------------

  /// Пишет снимок аудиосессии с причиной [reason]: `CALLAUDIO session[<reason>]`.
  static Future<void> logSession(String reason) async {
    getIt.get<Logger>().info('CALLAUDIO session[$reason] ${await describeSession()}');
  }

  /// Фактическое число входных каналов активной аудиосессии (iOS); `null` —
  /// прочитать нечего (не iOS, сессия ещё не настроена, ошибка канала). Для
  /// watchdog-а активации CallKit в [Calls]: `0` — ввода нет, микрофон работать
  /// не может (IPR-7Q82Q1: 13 c звонка с tx=0 при `0in in=[]`).
  static Future<int?> inputChannelCount() async {
    if (!Platform.isIOS) return null;
    try {
      final state = await _channel.invokeMapMethod<dynamic, dynamic>('sessionState');
      if (state == null) return null;
      final inputs = _num(state['inputChannels']);
      return inputs?.toInt();
    } catch (error, stackTrace) {
      getIt.get<Logger>().handle(error, stackTrace);
      return null;
    }
  }

  /// Строка состояния аудиосессии платформы; `n/a`, где прочитать нечего.
  static Future<String> describeSession() async {
    try {
      if (Platform.isIOS) {
        final state = await _channel.invokeMapMethod<dynamic, dynamic>('sessionState');
        if (state != null) return formatSession(state);
      } else if (Platform.isWindows) {
        // Снимок раннера: устройство вывода по умолчанию, громкость, mute —
        // см. [formatWindowsSession].
        final state = await _channel.invokeMapMethod<dynamic, dynamic>('sessionState');
        if (state != null) return formatWindowsSession(state);
      } else if (Platform.isAndroid) {
        final routes = await AudioRoutes.instance.list();
        final outputs = routes.map(
          (route) => '${route.active ? '*' : ''}${route.type.name}${route.productName.isEmpty ? '' : ':${route.productName}'}',
        );
        return 'outputs=[${outputs.join(', ')}]';
      }
    } catch (error, stackTrace) {
      getIt.get<Logger>().handle(error, stackTrace);
    }
    return 'n/a';
  }

  // ---------------------------------------------------------------------------
  // Формирование строк — чистые функции, покрыты тестами
  // ---------------------------------------------------------------------------

  /// Интервал до следующей выборки: часто в первые секунды, реже дальше.
  @visibleForTesting
  static Duration nextDelay(Duration elapsed) {
    var sampleAt = 0;
    for (final delay in _firstDelays) {
      sampleAt += delay;
      if (elapsed.inSeconds < sampleAt) return Duration(seconds: delay);
    }
    return elapsed < _lateAfter ? _steadyDelay : _lateDelay;
  }

  /// Входящее аудио: счётчики с приростом с прошлой выборки ([previous]).
  @visibleForTesting
  static String formatInbound(StatsReport report, StatsReport? previous) {
    final now = report.values;
    final before = previous?.values;
    final parts = <String>[
      _track(now),
      _counter(now, before, 'bytesReceived', 'bytes'),
      _counter(now, before, 'packetsReceived', 'pkts'),
      _counter(now, before, 'packetsLost', 'lost'),
      _counter(now, before, 'totalSamplesReceived', 'samples'),
    ];
    _fixed(parts, now, 'jitter', 'jit', 1, scale: 1000, unit: 'ms');
    _fixed(parts, now, 'audioLevel', 'lvl', 2);
    _fixed(parts, now, 'totalAudioEnergy', 'energy', 1);
    _text(parts, now, 'decoderImplementation', 'dec');
    _nonZero(parts, now, 'concealedSamples', 'concealed');
    _nonZero(parts, now, 'nackCount', 'nack');
    return parts.join(' ');
  }

  /// Исходящее аудио; [remote] — парный `remote-inbound-rtp` (взгляд SFU).
  @visibleForTesting
  static String formatOutbound(StatsReport report, StatsReport? remote, StatsReport? previous) {
    final now = report.values;
    final before = previous?.values;
    final parts = <String>[
      _track(now),
      _counter(now, before, 'bytesSent', 'bytes'),
      _counter(now, before, 'packetsSent', 'pkts'),
      _counter(now, before, 'totalSamplesSent', 'samples'),
    ];
    _fixed(parts, now, 'audioLevel', 'lvl', 2);
    _fixed(parts, now, 'totalAudioEnergy', 'energy', 1);
    _text(parts, now, 'encoderImplementation', 'enc');
    final line = parts.join(' ');
    final sfu = remote?.values;
    if (sfu == null) return line;
    final seen = <String>[];
    _fixed(seen, sfu, 'packetsLost', 'lost', 0);
    _fixed(seen, sfu, 'jitter', 'jit', 1, scale: 1000, unit: 'ms');
    _fixed(seen, sfu, 'roundTripTime', 'rtt', 0, scale: 1000, unit: 'ms');
    return seen.isEmpty ? line : '$line | sfu ${seen.join(' ')}';
  }

  /// Снимок `AVAudioSession` с нативной стороны (см. `AudioSessionSnapshot` в
  /// ios/Runner/AppDelegate.swift).
  @visibleForTesting
  static String formatSession(Map<dynamic, dynamic> state) {
    final options = (state['options'] as List?)?.whereType<String>().toList() ?? const [];
    final parts = <String>[
      if (state['category'] case final String category) 'cat=$category',
      if (state['mode'] case final String mode) 'mode=$mode',
      'opts=[${options.join(',')}]',
      _fixedOne(state, 'sampleRate', 'sr', 0),
      '${_int(state['inputChannels'])}in/${_int(state['outputChannels'])}out',
      _fixedOne(state, 'ioBufferMs', 'buf', 1, unit: 'ms'),
      _fixedOne(state, 'inputGain', 'gain', 2),
      _fixedOne(state, 'outputVolume', 'vol', 2),
      'input=${state['inputAvailable'] == true ? 'on' : 'off'}',
      'otherAudio=${state['otherAudioPlaying'] == true ? 'yes' : 'no'}',
      'in=${_list(state['inputs'])}',
      'out=${_list(state['outputs'])}',
    ];
    return parts.join(' ');
  }

  /// Снимок аудиовыхода Windows с нативной стороны раннера (`sessionState`
  /// канала `call_audio`, windows/runner/audio_output.cpp): `out` — устройство
  /// по умолчанию для связи (в него играет WebRTC, пока не выбран динамик),
  /// `media` — общесистемное по умолчанию (в него играют гудки audioplayers;
  /// пишется, когда оно другое), `vol`/`mute` — громкость и mute устройства,
  /// `app`/`appMute` — приложения в микшере, `outputs` — активные устройства,
  /// `last` — почему не открылся последний файл рингтона или проверки
  /// динамика (когда такое было). `?` — прочитать не удалось.
  @visibleForTesting
  static String formatWindowsSession(Map<dynamic, dynamic> state) {
    final output = state['output'];
    final console = state['consoleOutput'];
    // null — значения нет (натив не смог спросить): не путать с «выключено».
    String flag(String key) => switch (state[key]) {
      null => '?',
      true => 'on',
      _ => 'off',
    };
    final parts = <String>[
      output is String && output.isNotEmpty ? 'out=${_short(output)}' : 'out=?',
      if (console is String && console.isNotEmpty && console != output) 'media=${_short(console)}',
      _fixedOne(state, 'volume', 'vol', 2),
      'mute=${flag('muted')}',
      _fixedOne(state, 'appVolume', 'app', 2),
      'appMute=${flag('appMuted')}',
      'outputs=${_list(state['outputs'])}',
      // Текст ошибки короткий и целиком важен (код в конце) — не режем.
      if (state['lastError'] case final String last when last.isNotEmpty) 'last=$last',
    ];
    return parts.join(' ');
  }

  static bool _isAudio(StatsReport report) => report.values['kind'] == 'audio' || report.values['mediaType'] == 'audio';

  static String _track(Map<dynamic, dynamic> values) {
    final track = (values['trackIdentifier'] as String?) ?? '';
    return 'track=${track.length > 8 ? track.substring(0, 8) : track} ssrc=${_int(values['ssrc'])}';
  }

  /// Счётчик: полное значение и прирост с прошлой выборки. Меньше прежнего —
  /// транспорт пересоздан (переподключение), пишем `reset`.
  static String _counter(Map<dynamic, dynamic> now, Map<dynamic, dynamic>? before, String key, String name) {
    final value = _num(now[key]);
    if (value == null) return '$name=?';
    final old = before == null ? null : _num(before[key]);
    if (old == null) return '$name=${value.toInt()}';
    return value < old ? '$name=${value.toInt()}(reset)' : '$name=${value.toInt()}(+${(value - old).toInt()})';
  }

  static void _fixed(
    List<String> parts,
    Map<dynamic, dynamic> values,
    String key,
    String name,
    int digits, {
    num scale = 1,
    String unit = '',
  }) {
    final value = _num(values[key]);
    if (value == null) return;
    parts.add('$name=${(value * scale).toStringAsFixed(digits)}$unit');
  }

  static String _fixedOne(Map<dynamic, dynamic> values, String key, String name, int digits, {String unit = ''}) {
    final parts = <String>[];
    _fixed(parts, values, key, name, digits, unit: unit);
    return parts.isEmpty ? '$name=?' : parts.single;
  }

  static void _text(List<String> parts, Map<dynamic, dynamic> values, String key, String name) {
    final value = values[key];
    if (value is String && value.isNotEmpty) parts.add('$name=$value');
  }

  static void _nonZero(List<String> parts, Map<dynamic, dynamic> values, String key, String name) {
    final value = _num(values[key]);
    if (value != null && value > 0) parts.add('$name=${value.toInt()}');
  }

  static String _list(Object? value) {
    final items = value is List ? value.whereType<String>().map(_short).toList() : const <String>[];
    return '[${items.join(', ')}]';
  }

  /// Имена Bluetooth-устройств бывают длинными — в лог достаточно начала.
  static String _short(String item) => item.length > 40 ? '${item.substring(0, 40)}…' : item;

  static num? _num(Object? value) => switch (value) {
    final num n => n,
    final String s => num.tryParse(s),
    _ => null,
  };

  static int _int(Object? value) => _num(value)?.toInt() ?? 0;

  static void _log(String line) => getIt.get<Logger>().info('CALLAUDIO $line');
}
