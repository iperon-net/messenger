// Аудио-API LiveKit для интеграции с CallKit (AudioManager.setEngineAvailability
// / setAudioSessionManagementMode, AudioEngineAvailability, AudioSessionManagementMode)
// помечены @experimental в SDK 2.12, но это единственный поддерживаемый способ
// отдать владение AVAudioSession внешней call-системе (CallKit). Подавляем шум
// анализатора точечно для всего файла — иначе flutter analyze падает на warning.
// ignore_for_file: experimental_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:cryptography/cryptography.dart' show SimpleKeyPair;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart' show FlutterCallkitIncoming;
import 'package:flutter_webrtc/flutter_webrtc.dart' show DesktopCapturerSource, Helper, SourceType, WebRTC, desktopCapturer;
import 'package:grpc/grpc.dart' show StatusCode;
import 'package:http/http.dart' show ClientException;
import 'package:livekit_client/livekit_client.dart';
// BroadcastManager в публичный API livekit_client 2.14.0 не вынесен, а иначе
// попросить расширение трансляции закончить показ нельзя.
// ignore: implementation_imports
import 'package:livekit_client/src/managers/broadcast_manager.dart';
// ignore: implementation_imports
import 'package:livekit_client/src/support/websocket.dart' as sdk_websocket show WebSocketException;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'api.dart';
import 'call_audio_diagnostics.dart';
import 'call_pip_ios.dart';
import 'call_proximity.dart';
import 'auth.dart';
import 'components/call_permissions.dart';
import 'crypto.dart';
import 'di.dart';
import 'logger.dart';
import 'media_devices.dart';
import 'models.dart' as models;
import 'network_usage.dart';
import 'peer_names.dart';
import 'platform.dart';
import 'protobuf.dart';
import 'repositories/repositories.dart';
import 'settings.dart';
import 'utils.dart';

/// Capability `Subscribe` «эта десктоп-сессия принимает звонки» (сервер,
/// `Session.ReceivesCalls`; мобильные получают звонки всегда).
const callsCapability = 'calls';

/// Стадия звонка 1-на-1.
///
/// - [idle] — активного звонка нет;
/// - [outgoing] — мы позвонили, вошли в комнату LiveKit, ждём, пока абонент
///   подключится (отправлен `CALL_RING`);
/// - [incoming] — нам звонят, ждём решения пользователя (пришёл `CALL_RING`);
/// - [connecting] — мы согласились и подключаемся к комнате LiveKit;
/// - [active] — собеседник в комнате, медиа течёт через SFU;
/// - [ended] — звонок завершён/отклонён/сорвался (терминальное состояние).
enum CallStatus { idle, outgoing, incoming, connecting, active, ended }

/// Причина завершения звонка — для текста на экране «завершено».
// deviceBusy — локальное устройство занято ДРУГИМ звонком (сотовым/чужим VoIP):
// исходящий блокируется до его завершения (в отличие от busy — «занят абонент»).
// unavailable — исходящий не отвечен за таймаут дозвона (абонент недоступен/не
// берёт трубку): в отличие от hangup («я сам сбросил») показываем это звонящему.
/// [connectionLost] — разговор шёл, но связь с собеседником (или наша с SFU) так и
/// не восстановилась за окно переподключения (см. [Calls._peerGraceTimeout]).
/// [peerNotJoined] — разговор не состоялся, хотя звонок уже принят: на входящем мы
/// вошли в комнату, а звонящий за [Calls._peerJoinTimeout] так и не появился; на
/// исходящем собеседник прислал `CALL_ACCEPT`, но в комнату за то же время не вошёл
/// (см. [Calls._peerAccepted]).
/// [answeredElsewhere] — входящий, на который ответили НА ДРУГОМ УСТРОЙСТВЕ
/// владельца (multi-device `CALL_ACCEPT`): разговор состоялся, «пропущенным» его
/// записывать нельзя (см. [Calls._teardown]).
/// [callsDisabled] — исходящий не начат: у абонента «Входящие звонки» выключены
/// на всех устройствах (сервер ответил на `CALL_RING` `FailedPrecondition`, план
/// 41-device-session-accept). От [notAllowed] (гейт приватности) отличается
/// текстом алерта.
enum CallEndReason {
  none,
  hangup,
  rejected,
  failed,
  busy,
  notAllowed,
  callsDisabled,
  noConnection,
  deviceBusy,
  unavailable,
  connectionLost,
  peerNotJoined,
  answeredElsewhere,
}

/// Сбой установки звонка с известной причиной завершения — бросает
/// [Calls._connectRoom], вызывающий сворачивает звонок именно с ней (а не общим
/// `failed`).
final class _CallSetupException implements Exception {
  final CallEndReason reason;
  final String message;

  const _CallSetupException(this.reason, this.message);

  @override
  String toString() => '_CallSetupException(${reason.name}): $message';
}

/// Качество соединения звонка для индикатора на экране. Агрегируем из LiveKit
/// [ConnectionQuality] собеседника (см. [Calls._mapQuality]); `unknown` — пока
/// LiveKit не прислал оценку (индикатор не показываем).
enum CallQuality { unknown, poor, good, excellent }

/// Состояние сквозного шифрования (E2EE) медиа звонка для UI:
/// - [negotiating] — собеседник ещё не вошёл в комнату, исход не известен (наши
///   кадры до ключа не уходят вовсе — `discardFrameWhenCryptorNotReady`);
/// - [encrypted] — ключ комнаты выведен, медиа шифруется сквозно (SFU расшифровать
///   не может); в снимке заполнен `sas` для сверки;
/// - [unencrypted] — звонок без E2EE: у нас или у собеседника он выключен/не
///   поддерживается (старый клиент). UI показывает предупреждение.
enum CallEncryption { negotiating, encrypted, unencrypted }

/// Итог [Calls.invite].
enum CallInviteResult { sent, already, full, notAllowed, noConnection, failed }

/// Итог запуска или прекращения демонстрации экрана (план 27,
/// [Calls.startScreenShare] / [Calls.stopScreenShare]).
/// - [started] — дорожка опубликована, экран показывается;
/// - [stopped] — демонстрация (или её ожидание) прекращена;
/// - [pending] — открыт системный интерфейс (на iOS — пикер трансляции), дорожка
///   появится позже, по событию комнаты;
/// - [unavailable] — сейчас нельзя: нет комнаты, переподключение, флаг выключен
///   или звонок закончился, пока был открыт системный запрос;
/// - [permissionDenied] — пользователь не разрешил запись экрана (macOS) или
///   трансляцию (Android);
/// - [restartRequired] — разрешение на запись экрана только что выдано, но macOS
///   применит его лишь после перезапуска приложения (см. [Calls.desktopScreenSources]);
/// - [noSources] — на десктопе не нашлось ни экрана, ни окна. На Windows, где
///   разрешения на захват нет, пустой список — сбой натива, а не «дайте доступ»;
/// - [cancelled] — пользователь закрыл выбор источника, ничего не выбрав;
/// - [failed] — опубликовать дорожку не удалось.
enum CallScreenShareResult { started, stopped, pending, unavailable, permissionDenied, restartRequired, noSources, cancelled, failed }

/// Выбор источника демонстрации на десктопе (план 27): получает экраны и окна,
/// возвращает id выбранного или `null` — пользователь закрыл выбор.
typedef ScreenSourcePick = Future<String?> Function(List<DesktopCapturerSource> sources);

/// Участник группового звонка (кроме нас). [joined] — уже в комнате LiveKit;
/// `false` — приглашён и у него ещё звонит. Остальные поля — по его дорожкам в
/// комнате.
class CallParticipant {
  final List<int> userID;
  final bool joined;
  final bool micMuted;
  final bool videoOff;
  final bool speaking;

  /// Показывает экран (дорожка демонстрации опубликована и не muted) — метка на
  /// плитке группового звонка. Сама демонстрация идёт на сцену, см.
  /// [CallSnapshot.screenShareUserID].
  final bool screenSharing;

  const CallParticipant({
    required this.userID,
    this.joined = true,
    this.micMuted = false,
    this.videoOff = true,
    this.speaking = false,
    this.screenSharing = false,
  });

  @override
  bool operator ==(Object other) =>
      other is CallParticipant &&
      listEquals(other.userID, userID) &&
      other.joined == joined &&
      other.micMuted == micMuted &&
      other.videoOff == videoOff &&
      other.speaking == speaking &&
      other.screenSharing == screenSharing;

  @override
  int get hashCode => Object.hash(Object.hashAll(userID), joined, micMuted, videoOff, speaking, screenSharing);
}

/// Чем закончилось приглашение в групповой звонок (видят все участники).
enum CallInviteOutcome { declined, busy, noAnswer }

/// «Надя отклонила звонок» — последнее несостоявшееся приглашение; [seq] растёт
/// с каждым новым, по нему UI показывает короткую плашку.
@immutable
class CallInviteNotice {
  final List<int> userID;
  final CallInviteOutcome outcome;
  final int seq;

  const CallInviteNotice({required this.userID, required this.outcome, required this.seq});
}

/// Неизменяемый снимок текущего звонка. [Calls] публикует его в [Calls.snapshots]
/// на каждое изменение; [CallCubit] переводит снимок в состояние экрана.
@immutable
class CallSnapshot {
  final CallStatus status;
  final String callId;

  /// userID собеседника (12 байт ObjectID). Для исходящего — кому звоним, для
  /// входящего — кто звонит (сервер проставил `fromUserID`).
  final List<int> remoteUserID;

  /// true — видеозвонок, false — только аудио.
  final bool video;

  final bool micMuted;
  final bool cameraOff;
  final bool speakerOn;

  /// Микрофон СОБЕСЕДНИКА выключен. Отражает mute-состояние удалённой
  /// аудиодорожки в комнате LiveKit (события `TrackMuted`/`TrackUnmuted`), а не
  /// наш [micMuted]. `false`, пока участника/дорожки нет.
  final bool remoteMicMuted;

  /// Камера СОБЕСЕДНИКА выключена (или ещё не опубликована). При выключении
  /// камеры LiveKit мьютит видеодорожку, но НЕ отписывает её — без этого флага у
  /// нас на экране застыл бы последний кадр. Когда `true`, UI показывает аватар
  /// вместо рендера. Актуально только для видеозвонка.
  final bool remoteVideoOff;

  /// СОБЕСЕДНИК на удержании: его телефон занят другим (сотовым/системным)
  /// звонком, и звук нашего разговора у него прерван. Приходит от собеседника
  /// data-сообщением LiveKit (см. [Calls._holdTopic]). UI показывает «Собеседник
  /// на другой линии» вместо непонятной тишины. `false` вне активного звонка.
  final bool remoteOnHold;

  /// МЫ на другой линии: телефон занят другим (сотовым/чужим) звонком, и
  /// собеседник нас не слышит. Ставит монитор удержания ([Calls._checkHold]);
  /// UI поясняет пользователю, почему молчит разговор. `false` вне звонка.
  final bool localOnHold;

  /// МЫ переподключаемся к SFU (сеть пропала/сменилась) — LiveKit-SDK сам
  /// восстанавливает соединение ([RoomReconnectingEvent] → [RoomReconnectedEvent]).
  /// UI показывает «Переподключение…» вместо таймера.
  final bool reconnecting;

  /// СОБЕСЕДНИК пропал из комнаты без отбоя (у него пропала сеть) — ждём его
  /// возвращения [Calls._peerGraceTimeout], а не завершаем звонок сразу. UI
  /// показывает «Собеседник переподключается…».
  final bool remoteReconnecting;

  final CallEndReason endReason;

  /// Монотонный счётчик смены медиадорожек (local/remote video track). Дорожки
  /// LiveKit живут в сервисе [Calls] (не в снимке — они не immutable), а UI
  /// читает их геттерами; бамп этого счётчика меняет снимок и заставляет UI
  /// перечитать дорожки, даже когда прочие поля не изменились.
  final int mediaEpoch;

  /// Диагностическая строка-хлебные-крошки (этапы подключения к комнате).
  /// Показываем прямо на экране звонка для отладки на реальных устройствах без
  /// выгрузки логов. Уберём вместе с временным диалером.
  final String debug;

  /// Момент перехода звонка в [CallStatus.active] (соединение установлено) —
  /// точка отсчёта таймера разговора на экране. `null`, пока звонок не активен.
  final DateTime? connectedAt;

  /// Качество соединения собеседника (индикатор на экране). `unknown` — оценки
  /// ещё нет. См. [Calls._mapQuality].
  final CallQuality quality;

  /// Состояние сквозного шифрования медиа. См. [CallEncryption]. UI по нему
  /// показывает «замок»/SAS (encrypted) или предупреждение (unencrypted).
  final CallEncryption encryption;

  /// SAS (short authentication string) — 4 эмодзи для сверки от MITM. Непусто
  /// только когда шифрование [CallEncryption.encrypted]. См. [CallKeys.deriveSas].
  final List<String> sas;

  /// Групповой звонок (docs/plans/livekit-calls-migration.md, фаза 5): все, кроме
  /// нас, — в комнате и приглашённые. Пусто в звонке 1-на-1, пока никого не
  /// позвали; [group] — с момента первого приглашения (у приглашённого — с
  /// входящего: сервер прислал состав в `CallRing.participants`).
  final List<CallParticipant> participants;

  bool get group => participants.isNotEmpty;

  /// Групповой звонок: чьё видео / имя в мини-окне (PiP) и в [Calls.remoteVideoTrack]
  /// — говорящий, с видео в приоритете. Пусто в 1-на-1.
  final List<int> focusUserID;

  /// Последнее несостоявшееся приглашение (групповой звонок).
  final CallInviteNotice? inviteNotice;

  /// Мы показываем экран: дорожка демонстрации опубликована (см.
  /// [Calls._syncLocalScreenShare]). `false`, пока публикации нет.
  final bool localScreenShare;

  /// Идёт запуск демонстрации: ждём согласия пользователя или системный
  /// пикер, дорожки ещё нет. Снимается публикацией, ошибкой или таймаутом.
  final bool screenSharePending;

  /// Чей экран на сцене (12 байт ObjectID): в звонке 1-на-1 — собеседник, в
  /// группе — показавший последним. Пусто — демонстрации нет. Появление
  /// переводит звонок в видео ([video]), как включение камеры собеседником.
  final List<int> screenShareUserID;

  /// Номер ТЕКУЩЕЙ попытки подключения к комнате (см. [Calls._connectRoom]).
  /// 1 — первая: экран показывает просто «Соединение…»; ≥2 — после провала
  /// предыдущей попытки идёт ретрай, и экран поясняет «Соединение… · попытка
  /// N/M», чтобы соединение не выглядело зависшим. Актуально только в
  /// [CallStatus.connecting]; в остальных статусах значение не используется.
  final int connectAttempt;

  const CallSnapshot({
    this.status = CallStatus.idle,
    this.callId = '',
    this.remoteUserID = const [],
    this.video = false,
    this.micMuted = false,
    this.cameraOff = false,
    this.speakerOn = false,
    this.remoteMicMuted = false,
    this.remoteVideoOff = true,
    this.remoteOnHold = false,
    this.localOnHold = false,
    this.reconnecting = false,
    this.remoteReconnecting = false,
    this.endReason = CallEndReason.none,
    this.mediaEpoch = 0,
    this.debug = '',
    this.connectedAt,
    this.quality = CallQuality.unknown,
    this.encryption = CallEncryption.negotiating,
    this.sas = const [],
    this.participants = const [],
    this.focusUserID = const [],
    this.inviteNotice,
    this.localScreenShare = false,
    this.screenSharePending = false,
    this.screenShareUserID = const [],
    this.connectAttempt = 0,
  });

  CallSnapshot copyWith({
    CallStatus? status,
    String? callId,
    List<int>? remoteUserID,
    bool? video,
    bool? micMuted,
    bool? cameraOff,
    bool? speakerOn,
    bool? remoteMicMuted,
    bool? remoteVideoOff,
    bool? remoteOnHold,
    bool? localOnHold,
    bool? reconnecting,
    bool? remoteReconnecting,
    CallEndReason? endReason,
    int? mediaEpoch,
    String? debug,
    DateTime? connectedAt,
    CallQuality? quality,
    CallEncryption? encryption,
    List<String>? sas,
    List<CallParticipant>? participants,
    List<int>? focusUserID,
    CallInviteNotice? inviteNotice,
    bool? localScreenShare,
    bool? screenSharePending,
    List<int>? screenShareUserID,
    int? connectAttempt,
  }) {
    return CallSnapshot(
      status: status ?? this.status,
      callId: callId ?? this.callId,
      remoteUserID: remoteUserID ?? this.remoteUserID,
      video: video ?? this.video,
      micMuted: micMuted ?? this.micMuted,
      cameraOff: cameraOff ?? this.cameraOff,
      speakerOn: speakerOn ?? this.speakerOn,
      remoteMicMuted: remoteMicMuted ?? this.remoteMicMuted,
      remoteVideoOff: remoteVideoOff ?? this.remoteVideoOff,
      remoteOnHold: remoteOnHold ?? this.remoteOnHold,
      localOnHold: localOnHold ?? this.localOnHold,
      reconnecting: reconnecting ?? this.reconnecting,
      remoteReconnecting: remoteReconnecting ?? this.remoteReconnecting,
      endReason: endReason ?? this.endReason,
      mediaEpoch: mediaEpoch ?? this.mediaEpoch,
      debug: debug ?? this.debug,
      connectedAt: connectedAt ?? this.connectedAt,
      quality: quality ?? this.quality,
      encryption: encryption ?? this.encryption,
      sas: sas ?? this.sas,
      participants: participants ?? this.participants,
      focusUserID: focusUserID ?? this.focusUserID,
      inviteNotice: inviteNotice ?? this.inviteNotice,
      localScreenShare: localScreenShare ?? this.localScreenShare,
      screenSharePending: screenSharePending ?? this.screenSharePending,
      screenShareUserID: screenShareUserID ?? this.screenShareUserID,
      connectAttempt: connectAttempt ?? this.connectAttempt,
    );
  }
}

/// Сервис звонков 1-на-1 поверх **LiveKit SFU**. Сигналинг (SDP/ICE) целиком на
/// стороне LiveKit — этот сервис лишь:
///  - запрашивает у сервера токен доступа в комнату (`CALL_TOKEN`) и подключает
///    [Room] (room = `callId`);
///  - шлёт лёгкий `CALL_RING` для побудки адресата (сервер релеит в стрим и
///    дёргает call-пуш) и `CALL_HANGUP`/`CALL_REJECT` для отмены/отклонения;
///  - маппит события комнаты (`ParticipantConnected`, `TrackSubscribed`,
///    `Disconnected`) в единый [CallSnapshot] для UI.
///
/// Регистрируется в `get_it` (см. `di.dart`, `dependsOn: [API, Auth]`) и живёт
/// всё приложение — чтобы входящий ловился на любом экране. UI подписывается
/// через [CallCubit], навигацию на входящий делает [CallGate]. Публичный API
/// (`startCall/accept/reject/hangup/…` + [snapshots]) неизменен — под ним
/// раньше был ручной WebRTC, теперь LiveKit.
///
/// Только foreground: стрим [API] (по нему приходит `CALL_RING`) открыт лишь на
/// переднем плане; побудку из фона/убитого приложения обеспечивает push
/// (`lib/call_push.dart`), не тронутый переездом.
class Calls {
  final logger = getIt.get<Logger>();
  final api = getIt.get<API>();
  final auth = getIt.get<Auth>();
  final settings = getIt.get<Settings>();
  final utils = getIt.get<Utils>();
  final crypto = getIt.get<Crypto>();

  // iOS-канал к AppDelegate для явной активации/деактивации AVAudioSession на
  // пути без CallKit (см. [_setIosAudioSessionActive]). Маршрут на динамик/
  // разговорный переключает LiveKit `AudioManager.setSpeakerOutputPreferred`
  // (см. [toggleSpeaker]), а не этот канал.
  static const _callAudioChannel = MethodChannel('net.iperon.messenger/call_audio');

  // Канал детекта занятости телефона ДРУГИМ звонком (сотовым/чужим VoIP).
  // Реализация: iOS — SystemCallMonitor (CXCallObserver) в
  // ios/Runner/AppDelegate.swift; Android — AudioManager.getMode() в
  // MainActivity.kt. См. [_systemBusyByOtherCall].
  static const _systemCallChannel = MethodChannel('net.iperon.messenger/system_call');

  // Проигрыватель гудков (ringback) исходящего звонка: зациклённый тон
  // assets/audio/ringback.wav (425 Гц, 1с/4с — RU-стандарт) звучит, пока ждём
  // ответа абонента (статус outgoing), и глушится при подключении собеседника
  // ([_markActive]) или завершении ([_teardown]). Создаётся лениво в
  // [_startRingback]. Контекст сессии выставлен так, чтобы уживаться с активной
  // call-аудиосессией LiveKit/CallKit (mixWithOthers на iOS, без захвата
  // аудиофокуса на Android) и не глушить/не рвать её при play/stop.
  AudioPlayer? _ringback;

  static final AudioContext _ringbackAudioContext = AudioContext(
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playAndRecord,
      options: const {AVAudioSessionOptions.mixWithOthers, AVAudioSessionOptions.allowBluetooth},
    ),
    android: const AudioContextAndroid(
      isSpeakerphoneOn: false,
      stayAwake: false,
      contentType: AndroidContentType.speech,
      usageType: AndroidUsageType.voiceCommunication,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  // Проигрыватель сигнала «занято»: короткие гудки assets/audio/busy.wav
  // (425 Гц, 0.35с/0.35с — RU-стандарт) звучат один раз на стороне звонящего,
  // когда абонент отклонил вызов как занятый ([CallEndReason.busy]). В отличие от
  // ringback звонок к этому моменту уже завершается: call-аудиосессия LiveKit/
  // CallKit разобрана, поэтому контекст — обычное воспроизведение (playback), а не
  // playAndRecord. Создаётся лениво в [_startBusyTone].
  AudioPlayer? _busyTone;

  static final AudioContext _busyToneAudioContext = AudioContext(
    iOS: AudioContextIOS(category: AVAudioSessionCategory.playback, options: const {AVAudioSessionOptions.mixWithOthers}),
    android: const AudioContextAndroid(
      isSpeakerphoneOn: false,
      stayAwake: false,
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.notification,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  // Сигнал удержания (план 26): короткий тон assets/audio/hold.wav (425 Гц,
  // 0,35 с) для СОБЕСЕДНИКА — раз в [_holdToneEvery], пока наш абонент на
  // другой линии ([CallSnapshot.remoteOnHold]): иначе активный звонок без
  // звука выглядит пустым (IPR-Y0YCXQ). Первый сигнал — через [_holdToneFirst],
  // а не сразу: короткое удержание (чужой звонок, на который не ответили) не
  // успевает пикнуть. На мобильных играет нативно в аудиосессию звонка
  // (iOS — AVAudioPlayer, Android — MediaPlayer в потоке голосового звонка;
  // канал [_callAudioChannel], `playHoldTone`): audioplayers применяет свой
  // контекст к ОБЩЕЙ сессии — на Android это глобальные режим аудио и громкая
  // связь, посреди разговора их трогать нельзя. На десктопе сессии нет — там
  // audioplayers с контекстом гудков. См. [_syncHoldTone].
  static const _holdToneFirst = Duration(seconds: 1);
  static const _holdToneEvery = Duration(seconds: 5);
  AudioPlayer? _holdTone;
  Timer? _holdToneTimer;

  /// Один сигнал на десктопе. Поле, а не метод, ради теста таймера в
  /// fake-времени (test/calls/calls_test.dart): он подменяет проигрывание и
  /// считает вызовы — настоящему плееру нужны ответы нативных каналов, которых
  /// fake-зона теста не прокручивает.
  @visibleForTesting
  late Future<void> Function() holdToneDesktop = _playHoldToneDesktop;

  // Таймер отмены исходящего недозвона. Заводится на старте исходящего; если
  // абонент не подключился за [Settings.callRingTimeoutSeconds], сам вызывает
  // [hangup] → уходит `CALL_HANGUP`, и сервер снимает у абонента баннер входящего
  // cancel-пушем. Без этого недозвон, который звонящий бросил не нажав отбой,
  // оставляет у абонента висящий баннер. Снимается в [_markActive] (ответили) и
  // в [_teardown] (любое завершение). См. [_startRingTimeout]/[_cancelRingTimeout].
  Timer? _ringTimer;

  // Бэкстоп-таймер входящего (callee): если звонок так и не приняли за чуть
  // больше времени, чем каллер-таймаут ([_incomingTimeout]), локально сворачиваем
  // звонок — переход в `ended` дёргает [CallPush] `endCall` и гасит зависший
  // баннер. Нужен на случай, когда звонящего убили ДО срабатывания его таймера
  // (тогда `CALL_HANGUP`/cancel-пуш не придут). Маржа сверх каллер-таймаута —
  // чтобы штатную отмену обычно успевал сделать cancel-пуш, а этот таймер оставался
  // лишь страховкой. Снимается в [accept]/[reject]/[_teardown]. Работает только
  // пока Dart жив (foreground/фон); cold-start-баннер убитого приложения этим не
  // покрыт — там страхуют каллер-cancel и нативные таймауты (iOS 30с). См.
  // [_startIncomingTimeout]/[_cancelIncomingTimeout].
  Timer? _incomingTimer;

  // Сколько ждём ответа на входящий, прежде чем снять баннер как пропущенный.
  Duration get _incomingTimeout => Duration(seconds: settings.callRingTimeoutSeconds + 15);

  // Сторож соединения: после accept звонок висит в `connecting`, пока собеседник
  // не появится в комнате (ParticipantConnected → [_markActive] → active). У
  // `outgoing` от недозвона страхует [_ringTimer], у `incoming` — [_incomingTimer],
  // а у `connecting` своего таймаута нет: если собеседник так и не подключился, а
  // `CALL_HANGUP` не дошёл, teardown не позовёт никто и снимок навсегда застрянет
  // в `connecting` — `_hasActiveCall` останется true, и клиент будет
  // авто-отклонять (`_onRing` → «занято») все входящие до перезапуска приложения
  // («зомби-звонок»). Этот таймер — страховка от такого залипания. Снимается в
  // [_markActive]/[_teardown]. См. [_startConnectTimeout].
  Timer? _connectTimer;

  // Мы в комнате, а собеседника в ней нет: столько ждём его входа, затем
  // завершаем как [CallEndReason.peerNotJoined]. Входящий: звонящий не пришёл —
  // раньше так же ждал общий сторож [_incomingTimeout] (60 с тишины после
  // ответа, обращение IPR-QBWFCD). Исходящий: собеседник принял (`CALL_ACCEPT`),
  // но не вошёл — раньше звонящий до таймаута дозвона слушал гудки.
  // 30 с, а не 15: собеседнику после accept может понадобиться две попытки
  // подключения (по 10 с с паузой между ними, см. [_connectRoom]) — 15 с рвали
  // звонок на второй попытке. См. [_startPeerJoinTimeout].
  static const _peerJoinTimeout = Duration(seconds: 30);

  // Дедлайны сигналинга звонка и пауза одного повтора по новому соединению при
  // транспортной ошибке (см. [_requestCallToken]/[_deliverSignal]).
  static const _tokenTimeout = Duration(seconds: 10);
  static const _signalTimeout = Duration(seconds: 5);

  // Недавно отправленные сигналы (ключ → время): `CALL_HANGUP` и отказ шлют
  // несколько мест (кнопка, таймер дозвона, натив), и пока разбор не издал
  // `ended`, второй проход успевал отправить ещё один — собеседник получал три
  // отбоя без звонка (IPR-QBWFCD). На сервере повтор безвреден, но каждый
  // рассылает лишние cancel-пуши. Живут дольше сторожа входящего и нативного
  // таймаута баннера; [_teardown] их не чистит. См. [_sendRing].
  final _recentSignals = <String, DateTime>{};
  static const _recentSignalTtl = Duration(minutes: 5);

  // Входящие (callId → время), завершённые на этом устройстве без ответа:
  // отбой звонившего, «принято» на соседнем устройстве, отказ, cancel-пуш,
  // сторож входящего. «Принял» с нативного экрана по такому звонок больше не
  // поднимает звонок (см. [acceptFromPush]).
  final _settledIncoming = <String, DateTime>{};
  static const _settledIncomingTtl = Duration(minutes: 5);

  // Сколько раз пробуем начальный connect к комнате перед провалом звонка (см.
  // [_connectRoom]). Первый connect LiveKit не переигрывает сам, а на холодном
  // старте сеть ещё не готова — поэтому повторяем сами. Значение — из Remote
  // Config (`CALL_CONNECT_MAX_ATTEMPTS`), чтобы крутить без пересборки.
  int get _maxConnectAttempts => settings.callConnectMaxAttempts;

  // Таймауты подключения к комнате. `peerConnection` укорочен относительно
  // дефолтных 10 с SDK (из Remote Config `CALL_PEER_CONNECTION_TIMEOUT_SECONDS`),
  // чтобы мёртвая ICE-попытка отваливалась быстрее и повтор шёл живее; прочие —
  // как в [Timeouts.defaultTimeouts].
  Timeouts get _callTimeouts => Timeouts(
    connection: const Duration(seconds: 10),
    debounce: const Duration(milliseconds: 20),
    publish: const Duration(seconds: 10),
    subscribe: const Duration(seconds: 10),
    peerConnection: Duration(seconds: settings.callPeerConnectionTimeoutSeconds),
    iceRestart: const Duration(seconds: 10),
  );

  Room? _room;
  EventsListener<RoomEvent>? _roomListener;

  /// Трафик звонка для «Использования трафика» — живёт вместе с [_room].
  CallTraffic? _traffic;

  /// Диагностика звука звонка (статистика аудио, аудиосессия) — живёт вместе с
  /// [_room].
  CallAudioDiagnostics? _audioDiag;

  // Сквозное шифрование (E2EE) звонка. Медиа-кадры шифрует FrameCryptor LiveKit
  // симметричным ключом комнаты, которого SFU не знает. Ключ — ECDH эфемерных пар
  // X25519 + HKDF ([CallKeys]). Обмен публичными ключами — через сервер, но без
  // доступа к ключу комнаты: свой публичный ключ кладём в запрос `CALL_TOKEN`,
  // сервер вшивает его в JWT атрибутом участника [_e2eeAttribute], и собеседник
  // видит его атомарно со входом участника в комнату — раньше любой его дорожки.
  //
  // Инвариант против краша нативного FrameCryptor (underflow в decryptFrame на
  // коротком незашифрованном кадре, WebRTC-SDK m150): открытый кадр НИКОГДА не
  // должен попасть в включённый дешифратор. Поэтому:
  //  - E2EE решается до первой медиа-дорожки и не переключается посреди звонка в
  //    сторону «выкл» у того, кто шифрует для собеседника с дешифратором;
  //  - отключаем ([_applyPeerE2ee]) только если у собеседника НЕТ атрибута ключа —
  //    значит, у него нет и E2EE-менеджера, дешифровать ему нечем. Его дорожки
  //    опубликованы без шифрования (encryptionType none), и LiveKit не вешает на
  //    них наш дешифратор;
  //  - до вывода ключа наши кадры не уходят вовсе (`discardFrameWhenCryptorNotReady`).
  // Ключи живут только на время звонка (forward secrecy), чистятся в [_teardown].
  static const _e2eeAttribute = 'e2ee.pub';
  static const _e2eeRatchetSalt = 'iperon-call-e2ee-v1';
  SimpleKeyPair? _callKeyPair;
  BaseKeyProvider? _e2eeKeyProvider;
  // Публичный ключ собеседника (base64 из атрибута), из которого выведен текущий
  // ключ комнаты — чтобы не выводить его повторно на тот же ключ.
  String? _e2eePeerKey;
  // Последнее состояние шифратора по дорожке (`rx:<sid>` / `tx:<sid>`) — для
  // диагностики пишем в лог только изменения. Чистится в [_teardown].
  final _e2eeStates = <String, E2EEState>{};

  // Активные видеодорожки для рендера (аудио LiveKit проигрывает сам). Живут
  // здесь, а не в снимке (VideoTrack не immutable); UI читает их геттерами и
  // перечитывает по бампу CallSnapshot.mediaEpoch.
  VideoTrack? _localVideoTrack;
  VideoTrack? _remoteVideoTrack;

  // Демонстрация экрана (план 27). Дорожка на сцене — экран того, кого называет
  // [CallSnapshot.screenShareUserID]; своя не рендерится (на iOS трансляция
  // захватывает и само приложение). [_screenOrder] помнит, кто позже начал
  // показывать (identity → номер): сцена остаётся за ним, пока он не прекратит,
  // затем переходит к следующему по свежести. Чистятся в [_teardown].
  VideoTrack? _remoteScreenTrack;
  final _screenOrder = <String, int>{};
  int _screenSeq = 0;
  String _stageScreenIdentity = '';

  // Запуск демонстрации ([CallSnapshot.screenSharePending]): пока идёт
  // системный запрос (разрешение, выбор источника, пикер трансляции), дорожки
  // ещё нет. Ждём не дольше [_screenSharePendingTimeout] — если пользователь
  // просто закрыл системный интерфейс, события нет, и «Отменить» висел бы до
  // конца звонка. Заводится с каждым снимком в [_syncScreenSharePending].
  static const _screenSharePendingTimeout = Duration(seconds: 90);
  Timer? _screenSharePendingTimer;

  // Снятие публикации запущено из [stopScreenShare]: SDK убирает публикацию
  // первым действием, а дождаться может только сигналинга; пока ждём, события
  // комнаты не должны вернуть «показываем» из ещё не убранной публикации.
  // Сбрасывается по завершении снятия и в [_teardown].
  bool _screenShareStopping = false;

  /// Разрешение на запись экрана (macOS — «Запись экрана» в Системных
  /// настройках, Android — согласие на трансляцию; `Helper.requestCapturePermission`
  /// из flutter_webrtc). Поле, а не вызов, ради тестов: настоящему запросу
  /// нужен нативный канал.
  @visibleForTesting
  late Future<bool> Function() requestScreenCapturePermission = _requestScreenCapturePermission;

  /// Экраны и окна для демонстрации на десктопе (`desktopCapturer.getSources`).
  /// Поле ради тестов — как у [requestScreenCapturePermission].
  @visibleForTesting
  late Future<List<DesktopCapturerSource>> Function() screenShareSources = _desktopScreenSources;

  /// Спрашивать ли разрешение на захват, когда список источников пуст: macOS —
  /// «Запись экрана». На Windows разрешения нет — там пустой список означает
  /// сбой натива, и `Helper.requestCapturePermission` к тому же бросает вне
  /// Android/macOS. Поле ради тестов, как соседи.
  @visibleForTesting
  bool screenCapturePermissionRequired = !Platform.isWindows;

  // iOS: показ ведёт расширение трансляции (Broadcast Upload Extension). Снятие
  // публикации его не останавливает — расширение просят об этом отдельно
  // ([_finishIosBroadcast]). Поле, а не вызов, ради тестов: трансляции в тесте
  // нет. Вне iOS — no-op.
  static const _iosBroadcastStopTimeout = Duration(milliseconds: 500);
  @visibleForTesting
  late Future<void> Function() finishIosBroadcast = _finishIosBroadcast;

  // Позиция фронтальной/тыловой камеры для switchCamera.
  CameraPosition _cameraPosition = CameraPosition.front;

  CallSnapshot _snapshot = const CallSnapshot();

  /// callId последнего исходящего с этого устройства. Мультиаккаунт: если
  /// вызываемый залогинен здесь вторым аккаунтом, его «отбой входящего» (cancel-
  /// пуш, когда он ответил на другом устройстве) приходит сюда с тем же callId —
  /// натив показывает и снимает баннер, CallKit / ConnectionService шлёт ENDED.
  /// Свой исходящий мы в системный звонок не репортим, так что такой ENDED — не
  /// про него (см. [isOwnOutgoingCall], call_push.dart).
  String _outgoingCallId = '';

  /// Звонок [callId] — наш исходящий (начат [startCall] на этом устройстве).
  bool isOwnOutgoingCall(String callId) => callId.isNotEmpty && callId.toLowerCase() == _outgoingCallId.toLowerCase();
  final _snapshotController = StreamController<CallSnapshot>.broadcast();

  // Запросы «вывести экран звонка на передний план» — например, тап по
  // ongoing-нотификации активного звонка в шторке (Android). Отдельно от
  // снимков: статус звонка при этом не меняется, а [CallGate] должен снова
  // открыть `/call`, если пользователь до этого свернул его. См. lib/call_push.dart.
  final _focusController = StreamController<void>.broadcast();

  // Запросы «показать входящий через системную звонилку» (CallKit/
  // ConnectionService). Эмитятся ТОЛЬКО из foreground-приёма [_onRing] — когда
  // `CALL_RING` пришёл по живому стриму. Так входящий на переднем плане тоже
  // ведётся нативной call-системой (единый системный рингтон и UI, как из фона),
  // а не рисуется собственным экраном без звука. Слушает [CallPush], который
  // владеет зависимостью на flutter_callkit_incoming. См. lib/call_push.dart.
  final _incomingRingController = StreamController<CallSnapshot>.broadcast();

  // Запросы «снять нативный баннер входящего по callId» — независимо от снимка
  // этого isolate'а. Нужны для мультидевайса: когда звонок приняли/отменили на
  // другом устройстве владельца, у сиблинга баннер входящего мог быть поднят
  // ФОНОВЫМ isolate'ом из FCM (Android) — тогда в основном isolate снимок ещё
  // `idle`, и штатный teardown-по-снимку его не тронет. Здесь эмитим callId, а
  // [CallPush] зовёт `FlutterCallkitIncoming.endCall(callId)` напрямую. См.
  // [_dismissIncoming] и обработку CALL_ACCEPT/HANGUP/REJECT в [_handleSignal].
  final _incomingDismissController = StreamController<String>.broadcast();

  // Направление текущего звонка для журнала недавних. Ставится на старте
  // исходящего ([startCall]) и на подъёме входящего ([_onRing]/[acceptFromPush]),
  // читается в [_teardown] при записи строки журнала и сбрасывается там же в null
  // — между звонками остаётся null, чтобы разбор без активного звонка (dispose)
  // не записал фантомную строку.
  models.CallDirection? _logDirection;

  // Уведомление «в журнал звонков добавлена запись» — [CallsCubit] по нему
  // перечитывает список. Эмитится из [_recordCallLog] после успешной вставки.
  final _callLoggedController = StreamController<void>.broadcast();

  // Накапливаемая строка-диагностика текущего звонка (хлебные крошки этапов).
  String _diag = '';

  final List<StreamSubscription<Uint8List>> _signalSubs = [];

  // callId звонка, который пользователь уже принял в нативном экране (CallKit/
  // ConnectionService) из push — но CALL_RING по стриму мог ещё не прийти
  // (клиент только проснулся). Когда ring этого звонка дойдёт до [_onRing],
  // принимаем автоматически. См. lib/call_push.dart.
  String? _pushAcceptedCallId;

  // callId, для которого мы уже начали приём/подключение к комнате. Выставляется
  // СИНХРОННО (до первого await) в начале accept()/startCall() и служит защитой
  // от повторного приёма одного и того же звонка: нативный плагин
  // (flutter_callkit_incoming) может прислать событие «принял» дважды, и без
  // этого гарда оба вызова успевают пройти проверки статуса до первого await и
  // войти в одну комнату LiveKit с одинаковой identity — второй участник
  // выбивает первого, комната рвётся и звонок падает (ended:failed). Сбрасывается
  // в [_teardown].
  String? _handlingCallId;

  // Идёт подключение к комнате LiveKit. Выставляется СИНХРОННО в начале
  // [_connectRoom] (до await за CALL_TOKEN) и вместе с проверкой `_room != null`
  // гарантирует единственный вход в комнату: двойной accept от нативного плагина
  // не создаёт второй Room с той же identity (иначе сервер выбивает участника —
  // DUPLICATE_IDENTITY — и звонок мгновенно рвётся). Сбрасывается в [_teardown].
  bool _connectingRoom = false;

  // Звонок, которому принадлежит [_connectingRoom] и [_room] (ставится вместе с
  // флагом, до первого await). Гард `_connectRoom` пропускает второй вход; по
  // этому полю вызывающий отличает дубль того же звонка (первый вход ещё ведёт
  // его — ничего не делаем) от чужого остатка (звонок активен, а комнату не
  // получить — завершаем как failed, без `CALL_RING`). Сбрасывается в [_teardown].
  String? _connectingCallId;

  // Звонок, которому мы отправили инициирующий `CALL_RING` (см. [_ringPeer]).
  // Пока он не наш — абонент не вызван, и отбой ему не нужен: раньше отмена во
  // время «Соединение…» уходила собеседнику `CALL_HANGUP`-ом без звонка (в
  // IPR-QBWFCD пользователь получил три таких). Сбрасывается в [_teardown].
  String _ringSentCallId = '';

  // Комната LiveKit дошла до состояния «подключено» (`room.connect` завершился
  // успехом). До этого момента фаза подключения принадлежит самому `connect()`:
  // на транзиентный `RoomDisconnected` во время неё НЕ реагируем teardown-ом.
  // Иначе disconnect от выбитого дубля (DUPLICATE_IDENTITY) при внутреннем
  // реконнекте SDK рвёт ещё живой второй connect (`CLIENT_REQUEST_LEAVE`), а
  // осиротевший `room.connect()` висит до 10-секундного ICE-таймаута — звонок
  // падает без звука. Реальный провал connect бросит исключение (его ловит
  // [accept]); успех — выставит этот флаг, и только тогда disconnect = конец
  // звонка. Сбрасывается в [_teardown].
  bool _roomConnected = false;

  // iOS: отвечаем ли на ТЕКУЩИЙ звонок через CallKit (cold-start по VoIP-push,
  // активацию AVAudioSession ведёт CallKit). На iOS звонок ВСЕГДА идёт в режиме
  // `externalCallSystem` (сессией владеет внешняя система), а этот флаг решает,
  // КТО активирует сессию: CallKit (true → гейт движка по `didActivate`) или мы
  // сами нативно (false → см. [_iosManualAudioSession]). Ставится в
  // [acceptFromPush]/[_onRing] после гардов занятости (push чужого или занятого
  // звонка не должен переводить уже идущий звонок в CallKit-режим), сбрасывается
  // в [_teardown] (false).
  bool _viaCallKit = false;

  // iOS: звонок, для которого пришла активация CallKit (`ToggleAudioSession
  // isActive=true`). Событие не несёт callId — привязываем к снимку на момент
  // получения; по нему [_configureIosAudioForCall] не глушит уже включённый
  // движок (ранний `didActivate` мог обогнать конфигурацию). Сбрасывается в
  // [_teardown].
  String _callKitActivatedCallId = '';

  // iOS: watchdog активации CallKit (см. [_callKitActivationWatchdog]) —
  // запускается после подключения комнаты, отменяется в [_teardown] и при
  // снятии удержания ([_checkHold] перезапускает коротким).
  Timer? _audioWatchdogTimer;

  // Поколение watchdog-а: любое событие движка (didActivate/didDeactivate,
  // teardown, смена звонка) инвалидирует выполняющуюся попытку — отмены таймера
  // мало: попытка может висеть в `await inputChannelCount()` или ручной
  // активации (третье ревью №2).
  int _audioWatchdogGeneration = 0;

  // Активация CallKit для отложенного push-accept (`acceptFromPush` без
  // fromUserID): `didActivate` приходит ДО `_viaCallKit` и до ring —
  // запоминаем, чтобы конфигурация не заглушила движок (третье ревью №3).
  bool _pushAcceptedActivationSeen = false;

  // Ограниченные повторные попытки watchdog-а при нечитаемом состоянии сессии.
  int _callKitWatchdogRetries = 0;

  /// Ожидание watchdog-а активации CallKit после подключения комнаты.
  static const Duration _callKitActivationTimeout = Duration(seconds: 3);

  // iOS: сериализация операций доступности движка — конфигурация, didActivate/
  // didDeactivate и watchdog не должны перемежаться: финальное состояние
  // определяет порядок none/default, а не намерения (третье ревью №4).
  Future<void> _engineOpQueue = Future.value();

  /// iOS: выставляет доступность движка в общей очереди операций, перепроверяя
  /// актуальность звонка после каждого шага. Для `defaultAvailability` сразу
  /// применяет режим мьюта (`inputMixer` требует активную сессию).
  Future<void> _setEngineAvailabilitySerialized(AudioEngineAvailability availability, String callId) {
    final operation = _engineOpQueue.then((_) async {
      await _ensureWebRtcInitialized();
      if (_snapshot.callId != callId) return;
      await AudioManager.instance.setEngineAvailability(availability);
      if (_snapshot.callId != callId) return;
      if (availability == AudioEngineAvailability.defaultAvailability) await _applyMicMuteMode();
    });
    // Ошибка одной операции не рвёт очередь следующих.
    _engineOpQueue = operation.catchError((Object error, StackTrace stackTrace) {});
    return operation;
  }

  /// CallKit-путь: гейтить ли движок в `none` при конфигурации — только пока
  /// CallKit-активация для этого звонка не пришла. Ранний `didActivate` мог
  /// обогнать конфигурацию: повторный `none` убил бы рабочий микрофон
  /// (IPR-7Q82Q1).
  @visibleForTesting
  static bool shouldGateEngineForCallKit({required bool callKitActivated}) => !callKitActivated;

  /// Watchdog активации CallKit: решает по фактическому состоянию — звонок
  /// жив, комната наша, не на удержании и ввода сессии нет. Синтетический
  /// cold-start restore включает движок, но сессию не активирует — решаем по
  /// вводу, а не по флагам событий (второе ревью плана 34, критично).
  @visibleForTesting
  static bool watchdogShouldActivate({
    required bool callAlive,
    required bool isOurRoom,
    required bool onHold,
    required bool inputPresent,
  }) => callAlive && isOurRoom && !onHold && !inputPresent;

  // iOS: активировали ли мы AVAudioSession сами (исходящий/foreground без
  // CallKit). В этом режиме LiveKit держим в `externalCallSystem`, сессию
  // поднимаем нативно ДО `startCapture` (иначе гонка -4100 в `automatic` на
  // повторных звонках) и по завершении деактивируем нативно. Ставится в
  // [_configureIosAudioForCall], снимается в [_teardown].
  bool _iosManualAudioSession = false;

  // Звонок, который поднял [_iosManualAudioSession]. Гасит сессию только он:
  // поздние шаги свёрнутого звонка (настройка звука закончилась после отбоя)
  // не должны трогать сессию, уже поднятую следующим звонком.
  String _iosManualAudioSessionCallId = '';

  // Идёт ли уже разбор текущего звонка. `_teardown` зовётся из многих мест
  // (кнопка отбоя, CALL_HANGUP/REJECT по стриму, события LiveKit
  // Participant/RoomDisconnected, ошибки connect), а сам `room.disconnect()`
  // внутри него ПОРОЖДАЕТ эти события — то есть повторный вход в `_teardown`,
  // пока первый ещё висит в `room.dispose()`. Два конкурентных прохода дают два
  // одновременных нативных `RTCPeerConnection.close()` → use-after-free на
  // ICE-потоке libwebrtc (EXC_BAD_ACCESS 0x28), см. livekit client-sdk-flutter
  // #1186. Флаг сериализует разбор: первый вызов делает работу, остальные —
  // no-op. Сбрасывается в самом конце `_teardown`.
  bool _tearingDown = false;

  // Удержание: пока идёт звонок, раз в [_holdPollInterval] спрашиваем нативную
  // сторону, не занят ли телефон ДРУГИМ звонком (сотовым/чужим системным) —
  // тогда звук нашего разговора у нас прерван (iOS) или микрофон отдан телефонии
  // (Android). Смену состояния сообщаем собеседнику reliable data-сообщением
  // LiveKit с топиком [_holdTopic] (без proto/сервера — SFU просто релеит;
  // права publishData есть по умолчанию), и у него на экране появляется
  // «Собеседник на другой линии» вместо непонятной тишины. Опрос, а не события:
  // один и тот же канал на обеих платформах, а на Android режим аудио без
  // разрешений иначе не отследить. См. [_startHoldMonitor]/[_checkHold].
  static const _holdTopic = 'call.hold';
  static const _holdPollInterval = Duration(seconds: 1);

  // На удержании состояние повторяется собеседнику раз в столько тиков опроса:
  // единственное сообщение теряется на обрыве (у нас или у собеседника — тот
  // сбрасывает «на другой линии», вернувшись, см. [RoomReconnectingEvent]), а
  // застрявший баннер и сигнал удержания у него звучали бы до конца звонка.
  static const _holdRepeatEvery = 5;
  Timer? _holdTimer;
  bool _holdCheckInFlight = false;
  int _holdTicks = 0;
  // Поколение монитора удержания и номер текущей проверки: await'ы внутри
  // [_checkHold] (канал, отправка до 2 с) переживают смену звонка — устаревшая
  // проверка не должна мутировать состояние нового и не должна освобождать
  // слот [_holdCheckInFlight] вместо своей.
  int _holdGeneration = 0;
  int _holdCheckToken = 0;

  // Мы сами на удержании (состояние телефона по последнему опросу).
  bool _localOnHold = false;

  // Что из нашего удержания уже отправлено собеседнику, пока связь была (null —
  // ничего). Не ушло — повторяем каждым тиком ([_checkHold]).
  bool? _holdAnnounced;
  bool _holdSendFailed = false;

  // Переподключение. Пропажа собеседника из комнаты (`ParticipantDisconnected`)
  // больше не означает конец разговора: так же выглядит и обрыв сети у него (в
  // т.ч. CSFB — на время сотового звонка без VoLTE мобильный интернет пропадает),
  // и наш собственный полный реконнект (SDK при full restart эмитит disconnect
  // для всех удалённых участников). Настоящий отбой собеседник подтверждает
  // data-сообщением [_byeTopic] перед выходом (плюс `CALL_HANGUP` по стриму) —
  // тогда завершаем сразу. Иначе ждём его возвращения [_peerGraceTimeout] (окно
  // реконнекта LiveKit-SDK ≈ 45 с, см. `defaultRetryDelaysInMs`) и только потом
  // завершаем как [CallEndReason.connectionLost]. См. [_onPeerGone].
  static const _byeTopic = 'call.bye';

  // --- Групповой звонок (docs/plans/livekit-calls-migration.md, фаза 5) ---

  /// Предел участников вместе с нами (сервер, ServiceCallRooms, — тот же).
  static const maxParticipants = 8;

  /// Можно ли звать в звонок (Remote Config `GROUP_CALLS_ENABLED`) — кнопки
  /// «Добавить участника» / «Позвонить нескольким».
  bool get groupCallsEnabled => settings.groupCallsEnabled;

  /// Можно ли показать свой экран в звонке (`SCREEN_SHARE_ENABLED`) — пункт
  /// «Поделиться экраном» в меню звонка (план 27).
  bool get screenShareEnabled => settings.screenShareEnabled;

  /// Отладка (экран «Разработчик»): медиа только через TURN (`relay`) — проверка
  /// запасного пути turns:turn.iperon.net:443. В памяти, до перезапуска.
  static final forceRelay = ValueNotifier<bool>(false);

  /// Ключ комнаты группового звонка: участник, у которого он есть, передаёт его
  /// вошедшему ([_keyTopic], обёрнут под его публичный ключ — CallKeys.wrapRoomKey).
  static const _keyTopic = 'call.e2ee.key';

  /// Сколько звонит у приглашённого, пока не считаем приглашение несостоявшимся.
  static const _inviteTimeout = Duration(seconds: 60);

  /// Приглашённые нами и ещё не вошедшие: hex userID → userID.
  final _invited = <String, List<int>>{};
  final _inviteTimers = <String, Timer>{};

  /// Нас позвали в идущий звонок — его состав из `CallRing.participants` (пока
  /// сами не вошли в комнату и не видим её участников).
  List<List<int>> _invitedInto = const [];

  /// Ключ комнаты (32 байта), когда звонок шифрован: в 1-на-1 — выведенный из
  /// ECDH, в групповом — тот же, переданный приглашённым.
  Uint8List? _roomKey;

  /// Индекс ключа комнаты в кольце ключей LiveKit, которым мы шифруем. Ротация
  /// ([_rotateRoomKey]) кладёт новый ключ под следующий индекс: кадр несёт индекс
  /// в трейлере, поэтому старые и новые кадры расшифровываются одновременно.
  int _keyIndex = 0;

  /// Ключ/индекс [_pendingRoomKey], раздаваемые ротацией, которая ещё НЕ
  /// переключилась (ждёт [_keySwitchDelay]): вошедшим в этом окне их отправляет
  /// [_applyGroupE2ee], иначе новый участник остался бы на старом ключе.
  /// `null`/`-1` — ротации в полёте нет.
  Uint8List? _pendingRoomKey;
  int _pendingKeyIndex = -1;

  /// Сериализация ротаций: одновременные выбирали бы одинаковый индекс для
  /// разных ключей (индекс меняется только после переключения). Вторая ждёт —
  /// флагом [_rotateAgain] перезапускается после первой. [_rotateGeneration]
  /// инвалидирует выполняющуюся ротацию при teardown: иначе её finally стёр бы
  /// pending/флаги уже НОВОГО звонка (reset в [_resetGroup] обнуляет их до
  /// завершения старой корутины).
  bool _rotatingKeys = false;
  bool _rotateAgain = false;
  int _rotateGeneration = 0;

  Timer? _rotateTimer;
  static const _keyRingSize = 16;

  /// Пауза между раздачей нового ключа и переходом на него: остальные успевают
  /// его поставить, и наши кадры у них не теряются.
  static const _keySwitchDelay = Duration(milliseconds: 1500);

  /// Длина обёрнутого ключа (nonce 12 + ключ 32 + MAC 16); с индексом — на байт больше.
  static const _wrappedKeyLength = 60;

  /// Приглашения в групповом звонке (`{"u": hex, "s": ring|declined|busy|noAnswer}`):
  /// пригласивший сообщает остальным, кто ещё звонит и чем кончилось.
  static const _inviteTopic = 'call.invite';

  /// Приглашённые другими участниками и ещё не вошедшие: hex → userID.
  final _othersInvited = <String, List<int>>{};
  int _inviteNoticeSeq = 0;

  /// Мини-окно группового звонка: на ком фокус и когда переключились (не
  /// скачем между говорящими чаще [_focusHold]).
  String _focusIdentity = '';
  DateTime _focusAt = DateTime.fromMillisecondsSinceEpoch(0);
  static const _focusHold = Duration(seconds: 2);
  static const _peerGraceTimeout = Duration(seconds: 45);
  Timer? _peerGoneTimer;

  /// Текущий снимок без подписки (стартовое значение для UI).
  CallSnapshot get snapshot => _snapshot;

  /// Публикует снимок минуя комнату — для тестов: мониторы состояния в
  /// [_emit] (PiP, датчик приближения, сигнал удержания) срабатывают как в бою.
  @visibleForTesting
  set snapshot(CallSnapshot value) => _emit(value);

  /// Изменения снимка звонка (широковещательный поток).
  Stream<CallSnapshot> get snapshots => _snapshotController.stream;

  /// Запросы вывести экран текущего звонка на передний план (тап по
  /// ongoing-нотификации). [CallGate] переоткрывает `/call`, если звонок активен.
  Stream<void> get focusRequests => _focusController.stream;

  /// Запросы показать входящий через системную звонилку (foreground-приём по
  /// стриму). [CallPush] на каждый вызывает `showCallkitIncoming`. См. [_onRing].
  Stream<CallSnapshot> get incomingRings => _incomingRingController.stream;

  /// Запросы снять нативный баннер входящего по callId (звонок приняли/отменили
  /// на другом устройстве владельца, а баннер тут поднят фоновым isolate'ом —
  /// снимок этого isolate'а его не отражает). [CallPush] зовёт `endCall(callId)`.
  Stream<String> get incomingDismiss => _incomingDismissController.stream;

  /// Уведомления о добавлении записи в журнал звонков (после завершения звонка).
  /// Вкладка «Звонки» ([CallsCubit]) по нему перечитывает список.
  Stream<void> get callLogged => _callLoggedController.stream;

  /// Просит показать экран текущего звонка (если он активен). No-op, если звонка
  /// нет — [CallGate] сам проверит статус.
  void requestFocus() {
    if (!_focusController.isClosed) _focusController.add(null);
  }

  // Пользователь свернул экран звонка к чатам, находясь под passcode-локом
  // (кнопка на [CallView]). Под локом экран звонка рисуется поверх ScreenLock в
  // обход роутера, поэтому обычный pop/навигация недоступны — app-root прячет
  // экран (показывает ScreenLock) и переводит роутер на `/chats`. После ввода
  // кода навигатор пересобирается заново, и [CallGate] на маунте не должен
  // авто-открывать `/call` (иначе вместо чатов снова всплыл бы экран звонка) —
  // показываем только плашку возврата. Флаг одноразовый: [consumeMinimizeRequest]
  // читает и сбрасывает его.
  bool _minimizeRequested = false;

  /// Помечает, что пользователь свёл экран звонка к чатам из-под passcode-лока.
  void markMinimizeRequest() => _minimizeRequested = true;

  /// Читает и сбрасывает флаг [markMinimizeRequest]. Возвращает true один раз —
  /// [CallGate] на маунте пропускает авто-открытие `/call`.
  bool consumeMinimizeRequest() {
    final value = _minimizeRequested;
    _minimizeRequested = false;
    return value;
  }

  /// Локальная видеодорожка (картинка-в-картинке). null для аудиозвонка/до
  /// публикации/при выключенной камере.
  VideoTrack? get localVideoTrack => _localVideoTrack;

  /// Видеодорожка собеседника (на весь экран). null для аудиозвонка/пока трек
  /// не подписан.
  VideoTrack? get remoteVideoTrack => _remoteVideoTrack;

  /// Дорожка демонстрации на сцене ([CallSnapshot.screenShareUserID]) — для
  /// рендера. `null`, пока демонстрации нет или подписка не состоялась.
  VideoTrack? get remoteScreenTrack => _remoteScreenTrack;

  /// Наша дорожка демонстрации. Не рендерим: на iOS трансляция захватывает и
  /// само приложение («зеркальный коридор»). `null`, пока мы не показываем.
  VideoTrack? get localScreenTrack =>
      _room?.localParticipant?.getTrackPublicationBySource(TrackSource.screenShareVideo)?.track as VideoTrack?;

  Calls() {
    _signalSubs.addAll([
      api.on(MessageType.CALL_RING).listen((p) => _handleSignal(MessageType.CALL_RING, p)),
      api.on(MessageType.CALL_HANGUP).listen((p) => _handleSignal(MessageType.CALL_HANGUP, p)),
      api.on(MessageType.CALL_REJECT).listen((p) => _handleSignal(MessageType.CALL_REJECT, p)),
      api.on(MessageType.CALL_ACCEPT).listen((p) => _handleSignal(MessageType.CALL_ACCEPT, p)),
    ]);
    // iOS 18+: камера в фоне продолжает снимать, пока открыто мини-окно PiP. Если
    // система всё же прервала захват (блокировка экрана, окно не открылось), глушим
    // камеру — иначе у собеседника застыл бы последний кадр.
    CallPipIos.onCameraInterrupted = () {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) return;
      unawaited(pauseVideoForBackground());
    };
    // Android: «Прекратить» в уведомлении сервиса демонстрации экрана.
    if (Platform.isAndroid) _screenShareChannel.setMethodCallHandler(_onScreenShareServiceCall);
    // iOS: трансляция расширения, начатая вне запуска из этого звонка.
    if (Platform.isIOS) BroadcastManager().addListener(_onIosBroadcastChanged);
  }

  Future<void> _onScreenShareServiceCall(MethodCall call) async {
    // Сервис ждёт нашего `stop` и только затем гаснет: иначе система погасит и трансляцию раньше, чем снимется публикация (см. ScreenShareService.kt).
    if (call.method == 'stopped') await stopScreenShare();
  }

  // iOS: трансляция расширения началась, а запускать её было нельзя — системный
  // пикер пережил отмену, таймаут, конец звонка или выключение флага. Прекращаем
  // сразу: иначе индикатор записи висел бы, пока пользователь не остановит
  // трансляцию сам. Нужна ли она этому звонку, решает [strayBroadcast].
  void _onIosBroadcastChanged() {
    if (!BroadcastManager().isBroadcasting) return;
    if (!strayBroadcast(activeCall: _hasActiveCall, enabled: screenShareEnabled, tearingDown: _tearingDown)) return;
    logger.info('call: screen share broadcast without a start — stopping');
    unawaited(BroadcastManager().requestStop());
  }

  /// iOS: началась трансляция расширения ([BroadcastManager.isBroadcasting]), но
  /// звонка, которому её показать, нет — звонок не идёт ([activeCall]) или уже
  /// разбирается ([tearingDown]), либо флаг выключили ([enabled],
  /// `calls.screenShareEnabled`). Чистая — покрыта тестом.
  @visibleForTesting
  static bool strayBroadcast({required bool activeCall, required bool enabled, required bool tearingDown}) =>
      !(activeCall && enabled && !tearingDown);

  void _emit(CallSnapshot snapshot) {
    _snapshot = snapshot;
    _syncIosPip();
    _syncProximity();
    _syncHoldTone();
    _syncScreenSharePending();
    if (!_snapshotController.isClosed) _snapshotController.add(snapshot);
  }

  /// iOS: держит нативный PiP (мини-окно при сворачивании) в актуальном состоянии
  /// — разрешён на идущем видеозвонке, видео из текущей удалённой дорожки (пока
  /// идёт демонстрация — она, иначе камера собеседника). Зовётся
  /// на каждый снимок (дешёвый дедуп внутри [CallPipIos]). На разборе звонка PiP
  /// снимается явно и с await ДО `room.disconnect()` (см. [_teardown]); пока идёт
  /// разбор, не даём событиям комнаты включить его обратно.
  void _syncIosPip() {
    if (!Platform.isIOS) return;
    final status = _snapshot.status;
    final enabled = !_tearingDown && _snapshot.video && (status == CallStatus.active || status == CallStatus.connecting);
    final screen = _remoteScreenTrack;
    CallPipIos.sync(
      enabled: enabled,
      track: enabled ? (screen ?? _remoteVideoTrack) : null,
      videoOff: screen == null ? _snapshot.remoteVideoOff : false,
    );
  }

  /// Датчик приближения (экран гаснет у уха) — пока идёт звонок без
  /// картинки: дозвон, соединение, разговор; видео с выключенной камерой тоже.
  /// Входящий ещё звонит — экран нужен. На громкой связи / в гарнитуре натив
  /// датчик не включит сам (см. [CallProximity]).
  void _syncProximity() {
    final status = _snapshot.status;
    final talking = status == CallStatus.outgoing || status == CallStatus.connecting || status == CallStatus.active;
    CallProximity.sync(enabled: !_tearingDown && talking && (!_snapshot.video || _snapshot.cameraOff));
  }

  /// Добавляет этап в диагностику и тут же переиздаёт снимок, чтобы строка
  /// обновилась на экране звонка. [reset] очищает крошки (начало нового звонка).
  void _dbg(String token, {bool reset = false}) {
    _diag = reset ? token : (_diag.isEmpty ? token : '$_diag · $token');
    // Пишем крошки на уровне info (не debug): так та же цепочка, что видна на
    // экране звонка, попадает и в экран логов — по ней видно, на каком шаге
    // звонок умер (ring from push · token ok · room connected · …).
    logger.info('call: $_diag');
    _emit(_snapshot.copyWith(debug: _diag));
  }

  bool get _hasActiveCall => _snapshot.status != CallStatus.idle && _snapshot.status != CallStatus.ended;

  /// Идёт звонок (входящий, исходящий или разговор): другой входящий — «занято».
  bool get hasActiveCall => _hasActiveCall;

  /// Звонок [callId] всё ещё ведётся этим устройством: активен, не разбирается и
  /// не сменился, пока мы ждали (токен, `room.connect`, публикацию). Поздние
  /// шаги и ошибки законченного звонка проверяют его и следующий звонок не
  /// трогают.
  bool _callAlive(String callId) => !_tearingDown && _hasActiveCall && _snapshot.callId == callId;

  /// Наша ли комната [room] всё ещё: звонок [callId] жив, и в [_room] стоит она
  /// (не комната следующего звонка).
  bool _isOurRoom(String callId, Room room) => _callAlive(callId) && identical(room, _room);

  /// Сворачивает звонок [callId] по ошибке или результату подключения — только
  /// пока он ещё наш: поздняя ошибка уже разобранного звонка (отбой во время
  /// подключения, ошибка пришла следом) не должна прибивать следующий. С
  /// [notifyPeer] собеседнику уходит отбой ([_notifyCallEnded]): абонент уже
  /// вызван, а звонка не получилось — пусть узнает сразу, а не по таймауту.
  Future<void> _endIfAlive(String callId, CallEndReason reason, {bool notifyPeer = false}) async {
    if (!_callAlive(callId)) {
      logger.info('call: late result for $callId ignored (status=${_snapshot.status})');
      return;
    }
    if (notifyPeer) _notifyCallEnded();
    return _teardown(reason);
  }

  /// Запоминает ключ [key] на [ttl] и говорит, новый ли он (повтор за это время
  /// — `false`). Устаревшие заодно вычищаются.
  static bool _remember(Map<String, DateTime> recent, String key, Duration ttl) {
    final now = DateTime.now();
    recent.removeWhere((_, at) => now.difference(at) > ttl);
    if (recent.containsKey(key)) return false;
    recent[key] = now;
    return true;
  }

  /// Входящий [callId] завершён на этом устройстве без ответа (см.
  /// [_settledIncoming]) — «принял» с нативного экрана по нему звонок не поднимет.
  bool isSettledIncoming(String callId) {
    final at = _settledIncoming[callId];
    return at != null && DateTime.now().difference(at) <= _settledIncomingTtl;
  }

  /// Отмечает входящий [callId] завершённым без ответа. Звонит [CallPush], когда
  /// звонок снят мимо снимка этого isolate (cancel-пуш в фоне, нативный ENDED
  /// баннера из фонового пуша). No-op для пустого callId.
  void settleIncoming(String callId) {
    if (callId.isEmpty) return;
    _remember(_settledIncoming, callId, _settledIncomingTtl);
  }

  /// «Занято» на входящий [callId] от [fromUserID], показанный мимо [_onRing]
  /// (баннер из пуша, пока идёт другой звонок): как авто-отклонение в нём.
  Future<void> rejectBusy(String callId, List<int> fromUserID) async {
    if (fromUserID.isEmpty) return;
    _sendRing(MessageType.CALL_REJECT, toUserID: fromUserID, callId: callId, video: false, busy: true);
  }

  // ВРЕМЕННАЯ ДИАГНОСТИКА двойного входа в комнату (DUPLICATE_IDENTITY).
  // Пишем на info с легко грепаемым префиксом CALLDIAG — виден и в logcat, и в
  // in-app-логе. По pid/isolate/room# разделяем: второй изолят vs дырявый гард
  // vs reconnect самого LiveKit-SDK. Счётчик входов в _connectRoom — глобальный
  // на изолят (у второго изолята свой отсчёт с 0). Убрать после локализации.
  static int _connectSeq = 0;
  void _diag2(String token) {
    logger.info(
      'CALLDIAG pid=$pid iso=${Isolate.current.debugName} inst=${identityHashCode(this)} room#=${identityHashCode(_room)} | $token',
    );
  }

  // ---------------------------------------------------------------------------
  // Публичный API для UI
  // ---------------------------------------------------------------------------

  /// Инициирует исходящий звонок к [toUserID]. [video] — видеозвонок или только
  /// аудио. Входит в комнату LiveKit и будит абонента через `CALL_RING`.
  ///
  /// [others] — «Позвонить нескольким»: групповой звонок сразу. Комнату заводим
  /// на себя одного (`CALL_TOKEN` с нашим же userID), и каждому, включая
  /// [toUserID], звоним приглашением ([invite]) — у всех экран входящего с
  /// составом. Ключ комнаты (E2EE) создаём сами и раздаём входящим.
  Future<void> startCall({required List<int> toUserID, required bool video, List<List<int>> others = const []}) async {
    if (_hasActiveCall) {
      logger.warning('startCall ignored: call already in progress (${_snapshot.status})');
      return;
    }

    // Нет сети — не начинаем звонок и не открываем экран `/call`: иначе запрос
    // токена (`CALL_TOKEN`) висел бы в gRPC до таймаута (десятки секунд) без
    // обратной связи. Отдаём в UI причину noConnection терминальным снимком —
    // CallGate покажет алерт/плашку «нет интернета», не поднимая экран звонка.
    if (!await utils.hasNetwork()) {
      // Пока спрашивали сеть, мог прийти входящий — не затираем его терминальным
      // снимком «нет сети» (баннер входящего остался бы висеть).
      if (_hasActiveCall) return;
      logger.info('startCall aborted: no network connection');
      final noNetCallId = _generateCallId();
      _emit(
        CallSnapshot(
          status: CallStatus.ended,
          callId: noNetCallId,
          remoteUserID: toUserID,
          video: video,
          endReason: CallEndReason.noConnection,
        ),
      );
      // Звонок даже не начался (нет сети) — [_teardown] не зовётся, поэтому строку
      // журнала пишем здесь напрямую: исходящий с нулевой длительностью, в UI —
      // «Отменённый».
      unawaited(
        _recordCallLog(
          callId: noNetCallId,
          remoteUserID: toUserID,
          video: video,
          direction: models.CallDirection.outgoing,
          missed: false,
          durationSeconds: 0,
        ),
      );
      _scheduleIdleReset(noNetCallId);
      return;
    }

    // iOS: телефон уже занят ДРУГИМ звонком (сотовым/чужим VoIP через CallKit) —
    // не начинаем свой, иначе его аудиосессия конфликтует с идущим звонком.
    // Отдаём терминальный снимок deviceBusy — CallGate покажет алерт «вы уже в
    // звонке» и не откроет экран `/call`. Наши исходящие через CallKit не идут,
    // поэтому исключать свой callId не нужно.
    if (await _systemBusyByOtherCall()) {
      if (_hasActiveCall) return;
      logger.info('startCall aborted: device busy with another system call');
      final busyCallId = _generateCallId();
      _emit(
        CallSnapshot(
          status: CallStatus.ended,
          callId: busyCallId,
          remoteUserID: toUserID,
          video: video,
          endReason: CallEndReason.deviceBusy,
        ),
      );
      _scheduleIdleReset(busyCallId);
      return;
    }

    // За два await выше (сеть, системная занятость) мог прийти входящий — не
    // начинаем свой поверх него: иначе снимок входящего затрётся исходящим, а
    // его CallKit-баннер останется висеть до cancel-пуша звонящего, и принять
    // его будет невозможно.
    if (_hasActiveCall) {
      logger.warning('startCall ignored: call arrived while checking network/system');
      return;
    }

    final callId = _generateCallId();
    _handlingCallId = callId;
    _outgoingCallId = callId;
    _logDirection = models.CallDirection.outgoing;
    _emit(CallSnapshot(status: CallStatus.outgoing, callId: callId, remoteUserID: toUserID, video: video, speakerOn: video));
    _dbg('outgoing ${video ? 'video' : 'audio'}', reset: true);
    final group = others.isNotEmpty && groupCallsEnabled;
    if (group) {
      for (final userID in _othersFrom([toUserID, ...others]).take(maxParticipants - 1)) {
        _invited[_hex(userID)] = userID;
      }
      _syncParticipants();
    }

    try {
      final connected = await _connectRoom(
        callId: callId,
        remoteUserID: group ? auth.session.userID : toUserID,
        video: video,
        // Абонента будим сразу после входа в комнату, до публикации своего медиа
        // (см. [_ringPeer]): публикация может тянуться секундами, а абонент
        // должен звонить, пока звонящий уже в комнате. Групповой — как раньше,
        // приглашения после публикации: они идут по одному, и публикация не
        // должна ждать их всех.
        beforeMedia: group ? null : () => _ringPeer(callId: callId, toUserID: toUserID, video: video),
      );
      if (!connected) {
        // Гард не пустил, а звонок жив и его никто не ведёт (не дубль того же
        // звонка): комнату не получить — заканчиваем без `CALL_RING`, иначе
        // абонента позвали бы без комнаты.
        if (_connectingCallId != callId) await _endIfAlive(callId, CallEndReason.failed, notifyPeer: true);
        return;
      }
      if (group) {
        // По одному: в приглашении следующего уже видны предыдущие.
        final results = <CallInviteResult>[];
        for (final userID in List.of(_invited.values)) {
          // Звонок свернули, пока шло предыдущее приглашение, — остальных не зовём.
          if (!_callAlive(callId)) break;
          results.add(await _ringInvite(callId, userID));
        }
        if (!_callAlive(callId)) return;
        // Кто-то уже в комнате (вошёл раньше ответа RPC — см. [_ringInvite]) —
        // разговор идёт, «все приглашения провалились» его не роняет.
        if (!results.contains(CallInviteResult.sent) && (_room?.remoteParticipants.isEmpty ?? true)) {
          logger.info('startCall: no invite went through ($results)');
          await _teardown(
            results.every((result) => result == CallInviteResult.notAllowed) ? CallEndReason.notAllowed : CallEndReason.failed,
          );
          return;
        }
        _dbg('group ring sent');
        if (_snapshot.status == CallStatus.outgoing) {
          unawaited(_startRingback());
          _startRingTimeout(callId);
        }
      }
    } on _CallSetupException catch (error) {
      logger.info('call: setup failed — ${error.reason.name}: ${error.message}');
      // Абонент уже вызван, а подключение не сложилось — ему отбой.
      await _endIfAlive(callId, error.reason, notifyPeer: true);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      await _endIfAlive(callId, CallEndReason.failed, notifyPeer: true);
    }
  }

  /// Итог инициирующего `CALL_RING` по ответу сервера. `maybeRung` — абонент
  /// вызван или мог быть вызван (успех; транспортный провал — ответ потерялся,
  /// а звонок дошёл): такому нужен отбой, если звонок не состоится. Отказ
  /// сервера — не звонил. `reason` — чем свернуть звонок, `null` — состоялся.
  @visibleForTesting
  static ({bool maybeRung, CallEndReason? reason}) ringOutcome(APICallStatus status) {
    if (status.status == APIStatus.success) return (maybeRung: true, reason: null);
    if (API.isTransportFailure(status)) return (maybeRung: true, reason: CallEndReason.noConnection);
    // FailedPrecondition на RING — только «звонки выключены на всех устройствах
    // абонента» (план 41-device-session-accept): гейт приватности — PermissionDenied.
    if (status.statusCode == StatusCode.failedPrecondition) return (maybeRung: false, reason: CallEndReason.callsDisabled);
    return (maybeRung: false, reason: status.statusCode == StatusCode.permissionDenied ? CallEndReason.notAllowed : CallEndReason.failed);
  }

  /// Будит абонента исходящего 1-на-1 — сразу после нашего входа в комнату, до
  /// публикации своего медиа ([_connectRoom]). Раньше `CALL_RING` ждал
  /// `setMicrophoneEnabled` и камеру: пока публикация не закончилась, абонент
  /// молчал вместо гудков (на Mac 18.12 она не завершилась вовсе — отбой без
  /// звонка, IPR-QBWFCD). Инвариант сохранён: звонящий уже в комнате, когда у
  /// абонента звонит.
  ///
  /// Инициирующий RING идёт unary (не через стрим): только так до нас дойдёт
  /// ответ сервера. Гейт звонков отвечает PermissionDenied, если абонент
  /// запретил звонки не-контактам и мы у него не в книге, — звонок сворачивается
  /// как [CallEndReason.notAllowed] (абонент так и не зазвонит). Иной отказ
  /// сервера — [CallEndReason.failed]: абонента не звонил, и гудки не делают
  /// вид, что звоним. Не доставили обе попытки — [CallEndReason.noConnection].
  Future<void> _ringPeer({required String callId, required List<int> toUserID, required bool video}) async {
    final ringStatus = await _sendRingInitiating(toUserID: toUserID, callId: callId, video: video, alive: () => _callAlive(callId));
    final outcome = ringOutcome(ringStatus);
    if (!_callAlive(callId)) {
      // Отменили, пока шёл CALL_RING, — он мог дойти, и абонент звонит без
      // звонящего. Наш `hangup()` отбой не слал (RING ещё не был отправлен) —
      // шлём теперь, в обход дедупа. id вызванного ставим только после этой
      // проверки: поздний ответ прошлого звонка не должен закрыть отбой следующему.
      if (outcome.maybeRung) {
        _diag2('ring returned after teardown — hanging up just in case');
        _deliverSignal(
          MessageType.CALL_HANGUP,
          CallRing(callId: callId, toUserID: Uint8List.fromList(toUserID), video: video).writeToBuffer(),
        );
      }
      return;
    }
    if (outcome.maybeRung) _ringSentCallId = callId;
    if (outcome.reason case final reason?) {
      if (reason == CallEndReason.notAllowed) {
        logger.info('startCall denied by gate: not allowed to call this user');
        throw _CallSetupException(reason, 'server gate denied the call');
      }
      // Не доставили обе попытки — звонящему «нет связи», абоненту отбой уйдёт
      // из [startCall] (первая попытка могла дойти). Явный отказ сервера —
      // абонент не звонил, и гудки не делают вид, что звоним: раньше тут 45 с
      // звучал ringback, а потом «недоступен».
      logger.warning('startCall: ring failed ($ringStatus)');
      throw _CallSetupException(reason, reason == CallEndReason.noConnection ? 'ring not delivered' : 'ring rejected by server');
    }
    _dbg('ring sent');
    // Абонент вызван — заводим гудки до его подключения. Аудиосессия к этому
    // моменту уже поднята в [_connectRoom] (на iOS — нативно), так что ringback
    // играет в разговорный динамик, как в телефоне. Гасится в [_markActive] по
    // подключению собеседника или в [_teardown] при завершении. Если абонент
    // успел подключиться раньше (уже active) — не заводим. Тем же условием
    // заводим таймер отмены недозвона — иначе брошенный звонок оставит у абонента
    // висящий баннер входящего.
    if (_snapshot.status == CallStatus.outgoing && _snapshot.callId == callId) {
      unawaited(_startRingback());
      _startRingTimeout(callId);
    }
  }

  /// Принимает входящий звонок: подключается к той же комнате LiveKit. Отдельный
  /// сигнал «принял» не нужен — звонящий увидит нас как участника комнаты.
  Future<void> accept() async {
    if (_snapshot.status != CallStatus.incoming) {
      logger.warning('accept ignored: no incoming call');
      return;
    }

    // Синхронный дедуп: повторный accept того же звонка (двойное событие от
    // нативного плагина) отбрасываем до любого await, чтобы не войти в комнату
    // LiveKit дважды. Выставляем ДО _emit/await.
    if (_handlingCallId == _snapshot.callId) {
      logger.warning('accept ignored: already handling ${_snapshot.callId}');
      return;
    }
    _handlingCallId = _snapshot.callId;
    final callId = _snapshot.callId;
    // Приняли — бэкстоп-таймер входящего больше не нужен.
    _cancelIncomingTimeout();

    _emit(_snapshot.copyWith(status: CallStatus.connecting, connectAttempt: 1));
    _dbg('accepted');
    // Мультидевайс: сообщаем остальным устройствам владельца «принято здесь»,
    // чтобы у них снялся баннер входящего («ответили на другом устройстве»).
    // Шлём на СВОЙ userID; сервер разошлёт CALL_ACCEPT/cancel остальным
    // устройствам, исключив это (по сессии, deviceID и push-токенам). Своя NATS-копия придёт и
    // сюда, но отсечётся в [_handleSignal] (статус уже не `incoming`).
    // Fire-and-forget: задержка ответа не должна тормозить вход в комнату.
    final selfUserID = auth.session.userID;
    if (selfUserID.isNotEmpty) {
      _sendRing(MessageType.CALL_ACCEPT, toUserID: selfUserID, callId: callId, video: _snapshot.video);
    }
    // Страховка от залипания в `connecting`: если собеседник не войдёт в комнату
    // и отмена не придёт — свернём сами (см. [_connectTimer]).
    _startConnectTimeout(callId);

    try {
      final connected = await _connectRoom(callId: callId, remoteUserID: _snapshot.remoteUserID, video: _snapshot.video);
      if (!connected) {
        // Гард не пустил, а звонок жив и его никто не ведёт (не дубль) — комнату
        // не получить; звонящему — отбой.
        if (_connectingCallId != callId) await _endIfAlive(callId, CallEndReason.failed, notifyPeer: true);
      }
    } on _CallSetupException catch (error) {
      logger.info('call: setup failed — ${error.reason.name}: ${error.message}');
      // Наше подключение не удалось — звонящий узнаёт сразу, а не по таймауту дозвона.
      await _endIfAlive(callId, error.reason, notifyPeer: true);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      // ДИАГНОСТИКА (наблюдение, поведение не меняем): фиксируем, был ли звонок
      // уже active в момент ошибки connect — это сигнатура «осиротевший дубль
      // (DUPLICATE_IDENTITY) кинул ICE-таймаут поверх живой комнаты». По итогам
      // локализации здесь появится точечное подавление teardown.
      _diag2('accept catch: error (wasActive=${_snapshot.status == CallStatus.active} roomConnected=$_roomConnected) err=$error');
      await _endIfAlive(callId, CallEndReason.failed, notifyPeer: true);
    }
  }

  /// Принимает входящий звонок, инициированный из нативного экрана (CallKit/
  /// ConnectionService) по push.
  ///
  /// Ключевой момент: сервер релеит `CALL_RING` только в **живой** стрим и не
  /// переигрывает его при переподключении (см. `relayCallSignal`). Клиент,
  /// разбуженный из фона/убитого push-ом, открывает стрим уже ПОСЛЕ того, как
  /// ring улетел «в никуда», — ждать его в [_onRing] бессмысленно, входящий так
  /// и не поднимется. Поэтому поднимаем входящий прямо из данных push
  /// ([callId]/[fromUserID]/[video]) и сразу подключаемся к комнате.
  ///
  /// [fromUserID] может быть пустым, если натив не донёс `extra` — тогда падаем
  /// на старую схему: запоминаем [callId] и примем в [_onRing], если ring всё же
  /// придёт (foreground-гонка, когда стрим был жив).
  Future<void> acceptFromPush(String callId, {required List<int> fromUserID, required bool video}) async {
    // Повторное событие «принял» того же звонка от нативного плагина —
    // отбрасываем синхронно, до любого await (см. [_handlingCallId]).
    if (_handlingCallId == callId) {
      logger.warning('acceptFromPush ignored: already handling $callId');
      return;
    }
    // Звонок уже завершён на этом устройстве без ответа (отменён звонящим,
    // «принято» на соседнем устройстве, отклонён, cancel-пуш) — «принял» с
    // нативного экрана опоздал. Раньше такой звонок поднимался из данных push и
    // принимался уже законченным: `CALL_ACCEPT`, комната, отбой через полсекунды
    // (IPR-QBWFCD). Теперь только снимаем нативный экран.
    if (isSettledIncoming(callId)) {
      logger.info('acceptFromPush ignored: call $callId is already over');
      _dismissIncoming(callId);
      return;
    }
    // Входящий уже поднят по стриму (ring обогнал) — просто принимаем.
    // `_handlingCallId` НЕ выставляем здесь: [accept] сам ставит его синхронно
    // (до первого await), а преждевременная пометка заставила бы [accept] выйти
    // по собственному дедуп-гарду, не подключившись (крошка застрянет на приёме).
    if (_snapshot.status == CallStatus.incoming && _snapshot.callId == callId) {
      // Отвечаем через CallKit — активацией AVAudioSession владеет она, LiveKit
      // переводим в `externalCallSystem` с гейтом движка по `didActivate` (см.
      // [_viaCallKit]/[_configureIosAudioForCall]).
      _viaCallKit = true;
      await accept();
      return;
    }
    // Уже обрабатываем этот же звонок — не дублируем.
    if (_hasActiveCall && _snapshot.callId == callId) return;
    // Заняты другим звонком — не перебиваем.
    if (_hasActiveCall) return;

    if (fromUserID.isEmpty) {
      // Нет собеседника из push — подключиться к комнате нечем; ждём ring.
      _pushAcceptedCallId = callId;
      return;
    }

    // Поднимаем входящий из данных push и принимаем. `_viaCallKit` ставится
    // после гардов занятости: push чужого или занятого звонка не должен
    // переводить уже идущий звонок в CallKit-режим. `_handlingCallId` ставит
    // сам [accept] синхронно (до первого await) — повторный acceptFromPush после
    // этого отсечётся верхним гардом. Здесь его НЕ трогаем: иначе [accept] выйдет
    // по своему дедуп-гарду, не подключившись (крошка застрянет на приёме).
    _viaCallKit = true;
    _logDirection = models.CallDirection.incoming;
    _emit(CallSnapshot(status: CallStatus.incoming, callId: callId, remoteUserID: fromUserID, video: video, speakerOn: video));
    _dbg('ring from push', reset: true);
    await accept();
  }

  /// Нативный баннер входящего [callId] снят не нами: звонящий отменил, а
  /// отмена пришла пушем в фоновый isolate (или опередила показ — тогда плагин
  /// показ пропускает и шлёт ENDED). Сворачиваем снимок `incoming` без сигналов
  /// собеседнику — его звонок уже завершён, а `CALL_HANGUP` от нас лишь
  /// продублировал бы отбой.
  Future<void> endIncomingFromNative(String callId) async {
    // Завершённым считаем любой такой звонок: «принял» по нему больше не поднимет
    // звонок, даже если снимок этого isolate его и не знал (баннер из фонового пуша).
    settleIncoming(callId);
    if (_snapshot.status != CallStatus.incoming || _snapshot.callId != callId) return;
    await _teardown(CallEndReason.none);
  }

  /// Отклоняет звонок из нативного экрана по push. Если входящий уже поднят —
  /// обычный [reject]; иначе (ring ещё в пути) шлём `CALL_REJECT` напрямую по
  /// [fromUserID] из push, чтобы звонящий сразу увидел «отклонён».
  Future<void> rejectFromPush(String callId, List<int> fromUserID) async {
    _pushAcceptedCallId = null;
    settleIncoming(callId);
    if (_snapshot.status == CallStatus.incoming && _snapshot.callId == callId) {
      await reject();
      return;
    }
    // Без адресата отказ слать некуда (сервер ответит InvalidArgument).
    if (fromUserID.isEmpty) return;
    _sendRing(MessageType.CALL_REJECT, toUserID: fromUserID, callId: callId, video: false);
  }

  /// Отклоняет входящий звонок (посылает `CALL_REJECT`).
  Future<void> reject() async {
    if (_snapshot.status != CallStatus.incoming) return;
    _sendRing(MessageType.CALL_REJECT, toUserID: _snapshot.remoteUserID, callId: _snapshot.callId, video: _snapshot.video);
    await _teardown(CallEndReason.rejected);
  }

  /// Завершает текущий звонок (посылает `CALL_HANGUP` собеседнику).
  /// Завершает текущий звонок и шлёт абоненту `CALL_HANGUP` (сервер снимет у него
  /// баннер). [reason] по умолчанию `hangup` («я сам положил трубку»); таймаут
  /// недозвона передаёт `unavailable`, чтобы звонящему показать «Абонент
  /// недоступен» вместо «Звонок завершён».
  Future<void> hangup({CallEndReason reason = CallEndReason.hangup}) async {
    if (!_hasActiveCall) return;
    final callId = _snapshot.callId;
    // Сначала — «пока» собеседнику через комнату: по нему он завершит звонок
    // сразу, а не будет ждать нашего возвращения (см. [_byeTopic]). Не ждём
    // дольше доли секунды — отбой не должен тормозить.
    await _publishBye();
    // Пока публиковали «пока», звонок мог разобрать собеседник (bye/HANGUP), а
    // пользователь — начать следующий: список приглашённых, снимок и комната
    // ниже — уже чужие. Завершаем только свой звонок.
    if (!_callAlive(callId) || _tearingDown) return;
    if (_snapshot.group) {
      // Групповой звонок: остальные продолжают (о нашем уходе — «пока» и выход из
      // комнаты). Собеседник, которому мы звонили, так и не вошёл — снимаем его
      // входящий; если мы были последними — и ещё звонящие приглашения.
      final peer = _hex(_snapshot.remoteUserID);
      if (_snapshot.remoteUserID.isNotEmpty &&
          !_invited.containsKey(peer) &&
          !(_room?.remoteParticipants.values.any((p) => p.identity == peer) ?? false)) {
        _sendRing(MessageType.CALL_HANGUP, toUserID: _snapshot.remoteUserID, callId: _snapshot.callId, video: _snapshot.video);
      }
      if (!_othersRemain()) {
        for (final userID in _invited.values) {
          _sendRing(MessageType.CALL_HANGUP, toUserID: userID, callId: _snapshot.callId, video: _snapshot.video);
        }
      }
    } else if (_peerWasRung(_snapshot.callId)) {
      _sendRing(MessageType.CALL_HANGUP, toUserID: _snapshot.remoteUserID, callId: _snapshot.callId, video: _snapshot.video);
    }
    await _teardown(reason);
  }

  /// Вызван ли собеседник этим звонком — только тогда наш отбой (`CALL_HANGUP`)
  /// ему нужен. На входящем — всегда (нас позвали), на исходящем — после
  /// отправки `CALL_RING` ([_ringSentCallId]): отмена, пока соединялись с
  /// комнатой, собеседнику не видна — раньше он получал отбой без звонка.
  /// Гонку «отмена, пока `CALL_RING` в полёте» закрывает [_ringPeer].
  bool _peerWasRung(String callId) => _ringSentCallId == callId || _logDirection == models.CallDirection.incoming;

  /// Разговор оборвался без отбоя (собеседник пропал из комнаты / нас
  /// отключило от SFU) — всё равно шлём `CALL_HANGUP`: по нему сервер
  /// записывает звонок с длительностью в чат (журнал «Звонков»). Собеседнику
  /// он безвреден — его звонок уже не активен. Best-effort, без ожидания.
  void _notifyCallEnded() {
    // Групповой звонок журнал 1-на-1 не пишет, а отбой собеседнику завершил бы
    // его разговор с остальными.
    if (!_hasActiveCall || _snapshot.callId.isEmpty || _snapshot.group) return;
    if (!_peerWasRung(_snapshot.callId)) return;
    _sendRing(MessageType.CALL_HANGUP, toUserID: _snapshot.remoteUserID, callId: _snapshot.callId, video: _snapshot.video);
  }

  /// Включает/выключает микрофон.
  Future<void> toggleMic() async {
    final muted = !_snapshot.micMuted;
    // Состояние переключаем всегда — даже если участника/дорожки ещё нет (мьют на
    // стадии «соединение»). Реальное включение/выключение — только при наличии
    // участника; иначе выбранное состояние применит публикация ([_publishLocalMedia]
    // читает _snapshot.micMuted).
    await _room?.localParticipant?.setMicrophoneEnabled(!muted);
    _emit(_snapshot.copyWith(micMuted: muted));
    // Любое переключение микрофона (и mute, и unmute) переактивирует аудиодвижок
    // WebRTC, а тот сбрасывает выбранный выход обратно на разговорный (earpiece),
    // затирая ранее выбранный динамик (`setSpeakerOutputPreferred`). Поэтому,
    // если у пользователя включена громкая связь, переиздаём предпочтение
    // динамика — иначе после speaker→mute (или →unmute) звук уходил в телефон.
    if (_snapshot.speakerOn) {
      try {
        await AudioManager.instance.setSpeakerOutputPreferred(true);
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
    }
    _audioDiagEvent(muted ? 'mic-off' : 'mic-on');
  }

  /// Включает/выключает камеру (для видеозвонка).
  Future<void> toggleCamera() async {
    final participant = _room?.localParticipant;
    if (participant == null) return;
    final off = !_snapshot.cameraOff;
    // Включаем камеру только после того, как разрешение CAMERA выдано (иначе на
    // Android первый вызов setCameraEnabled упирается в системный диалог и
    // возвращает null — камера включалась бы лишь со второго тапа).
    if (!off && !await ensureCallCameraPermission()) return;
    final publication = await participant.setCameraEnabled(!off, cameraCaptureOptions: _cameraCaptureOptions());
    _localVideoTrack = off ? null : (publication?.track as VideoTrack?);
    _emit(_snapshot.copyWith(cameraOff: off, mediaEpoch: _snapshot.mediaEpoch + 1));
  }

  /// Апгрейд аудио→видео: включает локальную камеру в уже идущем аудиозвонке и
  /// промоутит звонок в видео. Отдельная точка от [toggleCamera], потому что в
  /// аудиозвонке камера ещё ни разу не публиковалась (флаг `cameraOff` при этом
  /// `false` по умолчанию — прямой toggle выключил бы камеру вместо включения).
  ///
  /// Собеседнику отдельный сигнал не нужен: LiveKit доставит новую видеодорожку
  /// как `TrackSubscribed`, и его сторона сама поднимет видео-UI (см. промоут в
  /// [_wireRoomEvents]/[_adoptRemoteTracks]). Идемпотентно: если звонок уже видео,
  /// это обычное включение камеры через [toggleCamera].
  Future<void> enableVideo() async {
    if (_snapshot.video) {
      if (_snapshot.cameraOff) await toggleCamera();
      return;
    }
    final participant = _room?.localParticipant;
    if (participant == null) return;
    // Дожидаемся разрешения CAMERA до первой публикации видеодорожки (см.
    // ensureCallCameraPermission) — иначе на Android апгрейд в видео срабатывал бы
    // только со второго тапа.
    if (!await ensureCallCameraPermission()) return;
    _cameraPosition = CameraPosition.front;
    final publication = await participant.setCameraEnabled(true, cameraCaptureOptions: _cameraCaptureOptions());
    _localVideoTrack = publication?.track as VideoTrack?;
    // Апгрейд аудио→видео включает громкую связь ТОЛЬКО на этом телефоне (том, где
    // нажали «Видео»): пользователь переходит от «телефон у уха» к «смотрю на
    // экран», поэтому динамик здесь уместен. Собеседнику маршрут НЕ навязываем —
    // его сторона лишь поднимет видео-UI по TrackSubscribed (см. [_wireRoomEvents]/
    // [_adoptRemoteTracks]) и динамик не трогает; у него уже выбран рабочий выход,
    // резкая смена на громкую связь была бы неожиданной. Маршрутом владеет LiveKit
    // (`setSpeakerOutputPreferred`, см. [toggleSpeaker]).
    try {
      await AudioManager.instance.setSpeakerOutputPreferred(true);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
    _emit(_snapshot.copyWith(video: true, cameraOff: false, speakerOn: true, mediaEpoch: _snapshot.mediaEpoch + 1));
    _dbg('video enabled');
  }

  /// Переключает динамик/разговорный (громкая связь).
  ///
  /// Маршрутом аудио звонка на ОБЕИХ платформах владеет LiveKit
  /// (`AudioManager.setSpeakerOutputPreferred`), а НЕ flutter_webrtc
  /// `Helper.setSpeakerphoneOn`: LiveKit безусловно отключает собственный
  /// audio-session-менеджмент flutter_webrtc (`audioSessionManagementEnabled`),
  /// поэтому нативный `enableSpeakerphone` в нём гейтится этим флагом и оказывается
  /// no-op (иконка `speakerOn` переключалась, а звук — нет). На iOS в режиме
  /// `externalCallSystem` `setSpeakerOutputPreferred` меняет только категорию/режим
  /// (`videoChat` = динамик / `voiceChat` = разговорный) + port override через
  /// движок и НЕ активирует сессию заново (`sessionActivationEnabled=false`), т.е.
  /// не рвёт внешнюю call-сессию (CallKit/наш `activateSession`).
  Future<void> toggleSpeaker() async {
    final on = !_snapshot.speakerOn;
    logger.info('call: toggleSpeaker -> $on (viaCallKit=$_viaCallKit, status=${_snapshot.status})');
    try {
      await AudioManager.instance.setSpeakerOutputPreferred(on);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
    _emit(_snapshot.copyWith(speakerOn: on));
    _audioDiagEvent(on ? 'speaker-on' : 'speaker-off');
  }

  /// Запускает демонстрацию экрана (план 27). Дорожку публикует SDK, состояние
  /// ([CallSnapshot.localScreenShare]) ставится только фактом публикации.
  ///
  /// - macOS: экраны и окна для выбора — [desktopScreenSources] (заодно
  ///   разрешение «Запись экрана»); [pickSource] получает список источников и
  ///   возвращает id выбранного, `null` — отмена. Без [pickSource] — первый экран;
  /// - Windows: тот же выбор источника, но без разрешения — захват по `sourceId`,
  ///   пустой список — [CallScreenShareResult.noSources];
  /// - Android: согласие на трансляцию (одноразовое — перед каждым запуском),
  ///   затем публикация;
  /// - iOS: SDK показывает системный пикер трансляции и отвечает сразу
  ///   ([CallScreenShareResult.pending]) — дорожка публикуется, когда
  ///   пользователь выберет в пикере Iperon.
  ///
  /// На время системных запросов стоит [CallSnapshot.screenSharePending]. Ошибки
  /// не бросает: отказ разрешения — [CallScreenShareResult.permissionDenied],
  /// сбой натива или публикации — [CallScreenShareResult.failed].
  Future<CallScreenShareResult> startScreenShare({ScreenSourcePick? pickSource}) async {
    // Повторный запуск (второй тап, пока открыт системный интерфейс) не нужен.
    if (_snapshot.localScreenShare) return CallScreenShareResult.started;
    if (_snapshot.screenSharePending) return CallScreenShareResult.pending;
    final room = _room;
    if (room == null ||
        !screenShareAllowed(
          supported: AppPlatform.hasScreenShare,
          enabled: screenShareEnabled,
          hasRoom: _roomConnected,
          reconnecting: _snapshot.reconnecting,
        )) {
      return CallScreenShareResult.unavailable;
    }

    final callId = _snapshot.callId;
    // Снимает ожидание, только пока звонок тот же: в завершённом оно уже снято разбором.
    void endPending() {
      if (_isOurRoom(callId, room) && _snapshot.screenSharePending) _emit(_snapshot.copyWith(screenSharePending: false));
    }

    // Захват не начался: сервис демонстрации на Android уже может быть запущен — гасим.
    Future<CallScreenShareResult> fail() async {
      await stopScreenShareService();
      endPending();
      return CallScreenShareResult.failed;
    }

    _emit(_snapshot.copyWith(screenSharePending: true));
    try {
      if (Platform.isIOS) {
        // Трансляция уже шла — дорожка публикуется сразу. Иначе SDK показал
        // системный пикер и вернул null: дорожку он опубликует, когда
        // пользователь выберет в нём Iperon.
        final publication = await room.localParticipant?.setScreenShareEnabled(
          true,
          screenShareCaptureOptions: screenShareOptions(ios: true, desktop: false),
        );
        if (!_isOurRoom(callId, room)) return CallScreenShareResult.unavailable;
        _syncLocalScreenShare();
        return publication?.track != null ? CallScreenShareResult.started : CallScreenShareResult.pending;
      }

      String? sourceId;
      if (AppPlatform.isDesktop) {
        final desktop = await desktopScreenSources();
        if (!_isOurRoom(callId, room)) return CallScreenShareResult.unavailable;
        final failure = desktop.failure;
        if (failure != null) {
          endPending();
          return failure;
        }
        final pick = pickSource;
        sourceId = pick == null ? _firstScreen(desktop.sources) : await pick(desktop.sources);
        if (!_isOurRoom(callId, room)) return CallScreenShareResult.unavailable;
        if (sourceId == null) {
          endPending();
          return CallScreenShareResult.cancelled;
        }
      } else {
        // Android: согласие на трансляцию — системный запрос (оно одноразовое,
        // поэтому перед каждым запуском), затем foreground-сервис: без него
        // захват не начнётся (см. [ScreenShareService] в android/…/).
        final permitted = await requestScreenCapturePermission();
        if (!_isOurRoom(callId, room)) return CallScreenShareResult.unavailable;
        if (!permitted) {
          endPending();
          return CallScreenShareResult.permissionDenied;
        }
        final serviceStarted = await startScreenShareService();
        if (!_isOurRoom(callId, room)) {
          await stopScreenShareService();
          return CallScreenShareResult.unavailable;
        }
        if (!serviceStarted) return await fail();
      }

      final publication = await room.localParticipant?.setScreenShareEnabled(
        true,
        screenShareCaptureOptions: screenShareOptions(ios: false, desktop: AppPlatform.isDesktop, sourceId: sourceId),
      );
      if (!_isOurRoom(callId, room)) return CallScreenShareResult.unavailable;
      endPending();
      // Состояние — по факту публикации: событие комнаты обычно уже пришло.
      _syncLocalScreenShare();
      return publication?.track != null ? CallScreenShareResult.started : await fail();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      return await fail();
    }
  }

  /// Экраны и окна для демонстрации на десктопе (план 27) — заодно проверка
  /// разрешения «Запись экрана»: без него (и пока выданное не вступило в силу —
  /// macOS применяет его после перезапуска приложения) список пуст. Не дали
  /// разрешение — [CallScreenShareResult.permissionDenied]; дали, но список
  /// всё ещё пуст — [CallScreenShareResult.restartRequired]. На Windows
  /// разрешения на захват нет ([screenCapturePermissionRequired] выключен):
  /// пустой список — [CallScreenShareResult.noSources], без системного запроса.
  @visibleForTesting
  Future<({CallScreenShareResult? failure, List<DesktopCapturerSource> sources})> desktopScreenSources() async {
    var sources = await screenShareSources();
    if (sources.isNotEmpty) return (failure: null, sources: sources);
    if (!screenCapturePermissionRequired) return (failure: CallScreenShareResult.noSources, sources: const <DesktopCapturerSource>[]);
    final permitted = await requestScreenCapturePermission();
    if (!permitted) return (failure: CallScreenShareResult.permissionDenied, sources: const <DesktopCapturerSource>[]);
    sources = await screenShareSources();
    if (sources.isEmpty) return (failure: CallScreenShareResult.restartRequired, sources: const <DesktopCapturerSource>[]);
    return (failure: null, sources: sources);
  }

  // Первый экран — источник по умолчанию, когда выбор источника не показываем.
  static String? _firstScreen(List<DesktopCapturerSource> sources) =>
      (sources.where((source) => source.type == SourceType.Screen).firstOrNull ?? sources.firstOrNull)?.id;

  // Ошибка натива (плагин недоступен) не подменяется пустым списком: иначе на
  // десктопе она оборачивалась бы советом перезапустить приложение. Бросает —
  // [startScreenShare] вернёт `failed`.
  Future<List<DesktopCapturerSource>> _desktopScreenSources() => desktopCapturer.getSources(types: [SourceType.Screen, SourceType.Window]);

  /// Прекращает демонстрацию экрана (план 27) — вместе с ожиданием запуска, если
  /// открыт системный интерфейс. Состояние ([CallSnapshot.localScreenShare])
  /// снимается по факту: публикацию убирает SDK. Ошибок не бросает.
  Future<CallScreenShareResult> stopScreenShare() async {
    // Ожидание — сразу: снятие публикации может ждать сигналинга.
    if (_snapshot.screenSharePending) _emit(_snapshot.copyWith(screenSharePending: false));
    // iOS: трансляцию заканчивает расширение, и до снятия публикации: сокет,
    // закрытый приложением первым, расширение считает сбоем и показывает ошибку.
    // По событию окончания SDK снимет публикацию сам; не успело расширение —
    // снимаем ниже сами.
    await finishIosBroadcast();
    final room = _room;
    if (room == null || localScreenTrack == null) {
      await stopScreenShareService();
      return CallScreenShareResult.stopped;
    }

    // «Показываем» снимаем сразу, не дожидаясь SFU: SDK первым действием убирает
    // публикацию и останавливает захват, дальше ждёт только переговоры с
    // сервером (при плохой сети — долго). [_screenShareStopping] не даёт событиям
    // комнаты вернуть «показываем» из ещё не убранной публикации.
    _screenShareStopping = true;
    _syncLocalScreenShare();
    try {
      await room.localParticipant?.setScreenShareEnabled(false);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
    _screenShareStopping = false;
    // По факту: снятие сорвалось и публикация осталась — возвращаем «показываем».
    _syncLocalScreenShare();
    // Android: публикация снята — foreground-сервис демонстрации больше не нужен.
    // Пока запускается новый показ или уже идёт — не трогаем: снятие могло ждать
    // сигналинга дольше, чем пользователь успел начать заново.
    if (!_snapshot.screenSharePending && !_snapshot.localScreenShare) await stopScreenShareService();
    return CallScreenShareResult.stopped;
  }

  static const _screenShareChannel = MethodChannel('net.iperon.messenger/screen_share');

  /// Android: запускает foreground-сервис демонстрации экрана
  /// (`ScreenShareService.kt`) — без него захват не начнётся. `true` — сервис
  /// вышел на передний план; `false` — система не позволила (нет согласия на
  /// трансляцию, запуск из фона) или натив недоступен. Вне Android — `true`.
  Future<bool> startScreenShareService() async {
    if (!Platform.isAndroid) return true;
    try {
      return await _screenShareChannel.invokeMethod<bool>('start') == true;
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      return false;
    }
  }

  /// Android: останавливает сервис демонстрации — после снятия публикации,
  /// вместе с завершением звонка или если захват не начался. Вне Android — no-op.
  Future<void> stopScreenShareService() async {
    if (!Platform.isAndroid) return;
    try {
      await _screenShareChannel.invokeMethod<void>('stop');
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  // iOS: просит расширение трансляции закончить показ (BroadcastManager.requestStop
  // из SDK — Darwin-уведомление iOS_BroadcastRequestStop; расширение отвечает
  // iOS_BroadcastStopped) и ждёт окончания не дольше [_iosBroadcastStopTimeout]:
  // по событию окончания SDK сам снимает публикацию. Просит и когда, по SDK,
  // трансляция не идёт: она могла начаться только что, в системном пикере, и
  // состояние SDK не успело обновиться. Ошибок не бросает: расширение не
  // ответило — показ прекратит пользователь системным интерфейсом.
  Future<void> _finishIosBroadcast() async {
    if (!Platform.isIOS) return;
    final broadcast = BroadcastManager();
    final ended = Completer<void>();
    void onChanged() {
      if (!broadcast.isBroadcasting && !ended.isCompleted) ended.complete();
    }

    broadcast.addListener(onChanged);
    try {
      await broadcast.requestStop();
      if (broadcast.isBroadcasting) await ended.future.timeout(_iosBroadcastStopTimeout, onTimeout: () {});
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    } finally {
      broadcast.removeListener(onChanged);
    }
  }

  /// Можно ли начать демонстрацию экрана: платформа умеет ([supported], см.
  /// [AppPlatform.hasScreenShare]), серверный флаг включён ([enabled],
  /// `calls.screenShareEnabled`), комната LiveKit подключена ([hasRoom]) и
  /// звонок не в переподключении ([reconnecting]). Чистая — покрыта тестом.
  @visibleForTesting
  static bool screenShareAllowed({required bool supported, required bool enabled, required bool hasRoom, required bool reconnecting}) =>
      supported && enabled && hasRoom && !reconnecting;

  // Ошибка натива — не отказ пользователя: бросает, [startScreenShare] вернёт
  // `failed` и покажет его (отказ в разрешении — это `false`).
  Future<bool> _requestScreenCapturePermission() => Helper.requestCapturePermission();

  /// Переиздаёт предпочтение динамика, если у пользователя выбрана громкая связь.
  /// Любая (пере)активация аудиодвижка WebRTC (подписка на аудиодорожку
  /// собеседника, mute/unmute) сбрасывает выбранный выход на разговорный
  /// (earpiece), затирая ранее выставленный динамик — поэтому предпочтение
  /// приходится переиздавать после таких событий. Не `force` — чтобы подключённая
  /// гарнитура (BT/проводная) сохраняла приоритет над динамиком (см. порядок
  /// preferredDeviceList в `LKAudioSwitchManager`). См. [toggleSpeaker].
  Future<void> _reassertSpeakerRoute() async {
    if (!_snapshot.speakerOn) return;
    try {
      await AudioManager.instance.setSpeakerOutputPreferred(true);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  // iOS: локальная камера приглушена из-за ухода приложения в фон (НЕ пользователем).
  // В фоне iOS прерывает `AVCaptureSession` (камера физически не снимает), но
  // приложение живёт ради аудиосессии CallKit, поэтому mute-сигнал успевает уйти.
  // Без него собеседник держал бы на экране застывший последний кадр. Флаг помнит,
  // что камеру надо вернуть на [resumeVideoAfterBackground]. На Android захват в
  // фоне продолжается — там не трогаем.
  bool _videoPausedByBackground = false;

  /// Уход приложения в фон во время видеозвонка (iOS): глушит локальную камеру,
  /// чтобы у собеседника показался аватар («камера выключена»), а не застывший
  /// последний кадр. No-op на Android (там фон не рвёт захват) и вне активного
  /// видеозвонка с включённой пользователем камерой.
  Future<void> pauseVideoForBackground() async {
    if (!Platform.isIOS) return;
    if (!_hasActiveCall || !_snapshot.video || _snapshot.cameraOff) return;
    final participant = _room?.localParticipant;
    if (participant == null) return;
    _videoPausedByBackground = true;
    try {
      await participant.setCameraEnabled(false);
      _localVideoTrack = null;
      _emit(_snapshot.copyWith(mediaEpoch: _snapshot.mediaEpoch + 1));
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// Возврат приложения из фона во время видеозвонка: восстанавливает камеру,
  /// приглушённую в [pauseVideoForBackground] (если пользователь сам её не
  /// выключил). Бампает `mediaEpoch`, чтобы синхронизировать состояние; сам UI
  /// поверх этого ещё и пересоздаёт видеорендереры (нативная поверхность после
  /// фона теряется). No-op вне активного видеозвонка.
  Future<void> resumeVideoAfterBackground() async {
    if (!_hasActiveCall) return;
    // Диагностика звука: после возврата из фона аудиосессия и маршрут могли
    // измениться (и на аудиозвонке тоже).
    _audioDiagEvent('resumed');
    if (!_snapshot.video) return;
    final restore = _videoPausedByBackground && !_snapshot.cameraOff;
    _videoPausedByBackground = false;
    final participant = _room?.localParticipant;
    if (restore && participant != null) {
      try {
        final publication = await participant.setCameraEnabled(true);
        _localVideoTrack = publication?.track as VideoTrack?;
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
    }
    _emit(_snapshot.copyWith(mediaEpoch: _snapshot.mediaEpoch + 1));
  }

  /// Переключает фронтальную/тыловую камеру.
  Future<void> switchCamera() async {
    final track = _localVideoTrack;
    if (track is! LocalVideoTrack) return;
    _cameraPosition = _cameraPosition.switched();
    await track.setCameraPosition(_cameraPosition);
  }

  /// Десктоп: сменить динамик на лету (выбор на экране звонка; сохранить
  /// выбор — [CommonCubit.setSpeaker]: подхватят настройки и следующий
  /// звонок). Комната ещё не подключена (входящий звонит) — выбор подхватит
  /// [_connectRoom] из настроек.
  Future<void> applyAudioOutput(String deviceId) async {
    try {
      await _room?.setAudioOutputDevice(MediaDevice(deviceId, '', 'audiooutput', null));
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace, 'call: applyAudioOutput');
    }
  }

  /// Десктоп: сменить камеру на лету (см. [applyAudioOutput]; сохраняет —
  /// [CommonCubit.setCamera]).
  Future<void> applyCamera(String deviceId) async {
    try {
      await _room?.setVideoInputDevice(MediaDevice(deviceId, '', 'videoinput', null));
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace, 'call: applyCamera');
    }
  }

  // ---------------------------------------------------------------------------
  // Приём сигналов управления звонком от сервера-реле
  // ---------------------------------------------------------------------------

  Future<void> _handleSignal(MessageType type, Uint8List payload) async {
    final CallRing ring;
    try {
      ring = CallRing.fromBuffer(payload);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      return;
    }

    final from = ring.fromUserID;
    logger.debug('call: <- $type callId=${ring.callId} from=${from.length}b status=${_snapshot.status}');

    switch (type) {
      case MessageType.CALL_RING:
        await _onRing(ring, from);
      case MessageType.CALL_HANGUP:
        // Групповой звонок: отбой одного не завершает разговор остальных — кто в
        // нём, видно по комнате (ушедший пропадает из неё).
        if (_snapshot.callId == ring.callId && _snapshot.group && _snapshot.status != CallStatus.incoming) {
          _syncParticipants();
          return;
        }
        if (_isCurrentPeer(ring.callId, from)) {
          await _teardown(CallEndReason.hangup);
        } else if (!_isHandling(ring.callId)) {
          // Собеседник отменил недозвон, а баннер тут поднят фоновым isolate'ом
          // (снимок ещё `idle`) — teardown-по-снимку не сработает, гасим нативно.
          // Звонок окончен: «принял» с нативного экрана по нему не поднимет звонок.
          settleIncoming(ring.callId);
          _dismissIncoming(ring.callId);
        }
      case MessageType.CALL_REJECT:
        // «Отклонено на другом устройстве»: сервер релеит отказ и нашему
        // аккаунту — устройству без push-токена (десктоп) и экрану входящего в
        // приложении больше негде узнать об отказе. Снимает только звонящий
        // входящий: звонок, принятый здесь, не трогает — иначе поздний отказ
        // соседнего устройства оборвал бы разговор. Копия на самом
        // отклонившем отсекается статусом (там звонок уже не `incoming`).
        if (listEquals(from, auth.session.userID)) {
          if (!_isHandling(ring.callId) && _snapshot.callId == ring.callId && _snapshot.status == CallStatus.incoming) {
            await _teardown(CallEndReason.rejected);
          } else if (!_isHandling(ring.callId)) {
            // Баннер мог быть поднят фоновым isolate'ом из FCM (снимок здесь
            // ещё `idle`), а обработчик `_onRing` этого callId — висеть в
            // ожидании системного канала: отмечаем звонок «завершён» (settled-
            // гард в `_onRing` не поднимет отклонённое) и гасим нативный баннер.
            settleIncoming(ring.callId);
            _dismissIncoming(ring.callId);
          }
          return;
        }
        // Приглашённый нами отказался (или занят) — убираем из «звонит».
        if (_snapshot.callId == ring.callId && _invited.containsKey(_hex(from))) {
          _settleInvite(_hex(from));
          unawaited(_publishInvite(_hex(from), ring.busy ? 'busy' : 'declined'));
          _noticeInvite(from, ring.busy ? CallInviteOutcome.busy : CallInviteOutcome.declined);
          _syncParticipants();
          // «Позвонить нескольким»: отказались все, никто не вошёл — свернуть.
          if (_snapshot.status == CallStatus.outgoing && _invited.isEmpty && !_othersRemain()) {
            await _teardown(ring.busy ? CallEndReason.busy : CallEndReason.rejected);
          }
          return;
        }
        // Reject осмыслен только до ответа. После `active` любой CALL_REJECT с
        // этим callId — это отбой ДРУГОГО устройства того же аккаунта (сиблинга,
        // где звонок ещё звонил), а не собеседника: игнорируем, чтобы не оборвать
        // уже идущий разговор. Мультидевайс: сигналинг адресуется по userID, и
        // `_isCurrentPeer` не отличает сиблинг от собеседника.
        if (_isCurrentPeer(ring.callId, from) && _snapshot.status != CallStatus.active) {
          // busy — абонент занят другим звонком (авто-отклонение в _onRing):
          // завершаем как «занято» (звонящий проиграет сигнал «занято»), иначе
          // это ручной отказ — «отклонено».
          await _teardown(ring.busy ? CallEndReason.busy : CallEndReason.rejected);
        }
      case MessageType.CALL_ACCEPT:
        // «Принято на другом устройстве владельца» (сервер разослал на все наши
        // устройства, кроме принявшего). Принявшее устройство сюда тоже попадает
        // своей же NATS-копией — его отсекает [_isHandling] (у него статус уже
        // `connecting`/`active`), иначе оно погасило бы собственный активный
        // звонок. Свой userID (`from`) с собеседником не сверяем — только callId.
        if (!_isHandling(ring.callId)) {
          if (_snapshot.callId == ring.callId && _snapshot.status == CallStatus.incoming) {
            // Баннер поднят в ЭТОМ isolate'е (foreground-приём по стриму) —
            // штатный разбор: снимет баннер через снимок. Разговор состоялся на
            // другом устройстве — в журнал пишем его как `answeredElsewhere`, а
            // не «пропущенный» (см. [_teardown]).
            await _teardown(CallEndReason.answeredElsewhere);
          } else {
            // Баннер мог быть поднят ФОНОВЫМ isolate'ом из FCM-пуша (Android): в
            // основном isolate снимок ещё `idle`, и `status==incoming` не
            // выполнится. Раньше это и оставляло у сиблинга висящий баннер, когда
            // ответили на другом устройстве. Гасим нативный баннер напрямую по
            // callId (идемпотентно: если баннера нет — no-op).
            settleIncoming(ring.callId);
            _dismissIncoming(ring.callId);
          }
        } else if (_snapshot.status == CallStatus.outgoing && !_snapshot.group && _isCurrentPeer(ring.callId, from)) {
          _peerAccepted(ring.callId);
        }
      default:
        break;
    }
  }

  Future<void> _onRing(CallRing ring, List<int> from) async {
    final ringSeenAt = DateTime.now();
    // Повторный/дублирующий ring текущего звонка — уже обрабатываем, игнорируем.
    if (_hasActiveCall && _isCurrentPeer(ring.callId, from)) {
      // Приняли из пуша раньше, чем дошёл звонок, — состав приглашения всё равно
      // нужен (групповой звонок).
      if (ring.participants.isNotEmpty && _invitedInto.isEmpty) {
        _invitedInto = _othersFrom(ring.participants);
        _syncParticipants();
      }
      return;
    }
    // Нас позвали ещё раз в звонок, в котором мы уже есть (другой участник), —
    // не «занято».
    if (_hasActiveCall && _snapshot.callId == ring.callId) return;

    // Новое приглашение того же звонка (в групповом зовут снова после отказа):
    // прежние сигналы по нему — уже не дубликаты, иначе второй отказ по тому же
    // callId съел бы дедуп в [_sendRing], и звонящий ждал бы недозвона вместо
    // «занято»/«отклонено». Снимаем и отметку «завершён»: повторный вызов можно
    // принять с нативного экрана, как первый.
    _recentSignals.removeWhere((key, _) => key.contains(':${ring.callId}:'));
    _settledIncoming.remove(ring.callId);

    // Заняты другим звонком — отвечаем «занято», текущий не трогаем. Флаг busy
    // отличает это авто-отклонение от ручного отказа: звонящий по нему проиграет
    // сигнал «занято» и покажет «Занято» вместо «Отклонено».
    if (_hasActiveCall) {
      _sendRing(MessageType.CALL_REJECT, toUserID: from, callId: ring.callId, video: false, busy: true);
      return;
    }

    // Телефон занят ДРУГИМ системным звонком (сотовым/чужим VoIP)? Один вызов
    // канала: пока он ждёт ответа, могло многое смениться — поэтому решение по
    // busy принимается НИЖЕ, после перепроверки владения (иначе busy-reject
    // ушёл бы на звонок, который мы уже приняли с нативного экрана). Свой ещё
    // не поднятый CallKit-баннер этого же входящего исключаем по callId
    // (важно для iOS), чтобы не принять его за чужой звонок. Работает, когда
    // RING долетел по живому стриму (приложение на переднем плане); приём из
    // фонового пуша идёт мимо этой ветки (нативный баннер входящего).
    final busy = await _systemBusyByOtherCall(excludeCallId: ring.callId);
    // 1) Этот же звонок приняли с нативного экрана (push-accept → наш снимок):
    // busy-reject бы «отменил» собственный принятый звонок — просто выходим.
    if (_hasActiveCall && _isCurrentPeer(ring.callId, from)) return;
    // 2) Звонящий отменил звонок (HANGUP → settleIncoming с новой отметкой
    // времени). «Воскрешать» отменённое нельзя: отметки, появившиеся ПОСЛЕ
    // начала обработки этого ring, отменяют его (более старые сняты выше как
    // повторное приглашение группы).
    final settled = _settledIncoming[ring.callId];
    if (settled != null && settled.isAfter(ringSeenAt)) return;
    // 3) Поднялся другой активный звонок или телефон занят системным.
    if (_hasActiveCall || busy) {
      logger.info('call: busy by another system call — rejecting incoming ${ring.callId}');
      _sendRing(MessageType.CALL_REJECT, toUserID: from, callId: ring.callId, video: false, busy: true);
      return;
    }

    _logDirection = models.CallDirection.incoming;
    _invitedInto = _othersFrom(ring.participants);
    _emit(
      CallSnapshot(
        status: CallStatus.incoming,
        callId: ring.callId,
        remoteUserID: from,
        video: ring.video,
        speakerOn: ring.video,
        participants: [for (final userID in _invitedInto) CallParticipant(userID: userID)],
      ),
    );
    _dbg('ring recv', reset: true);

    // Пользователь уже принял звонок в нативном экране из push, пока ring ехал
    // по стриму — принимаем сразу, не дожидаясь второго действия. Отвечаем через
    // CallKit (см. [acceptFromPush]) — активацией сессии владеет она.
    if (_pushAcceptedCallId == ring.callId) {
      _pushAcceptedCallId = null;
      _viaCallKit = true;
      // didActivate уже приходил, пока ring ехал (см. [setAudioEngineActive]) —
      // конфигурация не заглушит движок.
      if (_pushAcceptedActivationSeen) {
        _callKitActivatedCallId = ring.callId;
        _pushAcceptedActivationSeen = false;
      }
      await accept();
      return;
    }

    // Бэкстоп на висящий баннер: если не ответят и звонящий не снимет звонок —
    // сами свернём через [_incomingTimeout] (см. [_startIncomingTimeout]).
    _startIncomingTimeout(ring.callId);

    // Foreground-приём: ring пришёл по живому стриму (в этом состоянии сервер не
    // слал call-пуш — гейт по онлайн-сессии). Просим [CallPush] показать входящий
    // через системную звонилку — так на переднем плане играет системный рингтон и
    // UI ведёт CallKit/ConnectionService, как из фона. Ответ/отбой прилетят
    // обратно тем же путём (onEvent → acceptFromPush/rejectFromPush), а отмену
    // звонящим (`CALL_HANGUP`/`CALL_REJECT`) снимет [_teardown] → endCall.
    if (!_incomingRingController.isClosed) _incomingRingController.add(_snapshot);
  }

  // ---------------------------------------------------------------------------
  // Комната LiveKit
  // ---------------------------------------------------------------------------

  /// Запрашивает у сервера токен (`CALL_TOKEN`), подключает [Room] к комнате
  /// `callId` и публикует локальное медиа.
  ///
  /// Возвращает `true`, когда комната подключена и звонок [callId] продолжается.
  /// `false` — комната не наша, продолжать нечего: звонок свёрнут по пути (отбой,
  /// cancel-пуш — пока ждали токен, `room.connect` или публикацию) либо вход
  /// заблокирован гардом. Свёрнутому звонку комната больше не достаётся: раньше
  /// токен возвращался после отбоя, комната подключалась уже никому не нужная и
  /// оставалась в `_room`, а следующий звонок уходил без комнаты.
  ///
  /// [beforeMedia] — сразу после входа в комнату, до публикации своего медиа
  /// (исходящий будит в нём абонента — не ждёт микрофона, см. [_ringPeer]).
  ///
  /// Бросает [_CallSetupException] (причина завершения известна — гейт звонков,
  /// сеть) или прочую ошибку подключения: вызывающий сворачивает звонок как
  /// [CallEndReason.failed], но только пока звонок [callId] ещё его.
  Future<bool> _connectRoom({
    required String callId,
    required List<int> remoteUserID,
    required bool video,
    Future<void> Function()? beforeMedia,
  }) async {
    // Единственный вход в комнату. Двойной accept от плагина приводит сюда дважды;
    // `_room` выставляется только ПОСЛЕ await за токеном, поэтому одной проверки
    // `_room != null` мало — оба вызова успели бы увидеть null. Синхронный
    // `_connectingRoom` (до первого await) закрывает это окно: второй вызов
    // выходит, не создавая второй Room (иначе DUPLICATE_IDENTITY и мгновенный
    // обрыв). Свёрнутый звонок снимает флаг в [_teardown], так что следующий
    // звонок гард пропускает, а поздние шаги прошлого по [_callAlive] выходят,
    // ничего не тронув. Сбрасывается в [_teardown].
    final seq = ++_connectSeq;
    _diag2('_connectRoom ENTER seq=$seq callId=$callId _room=${_room != null} _connecting=$_connectingRoom _handling=$_handlingCallId');
    if (_room != null || _connectingRoom) {
      logger.warning('_connectRoom skipped: already connecting/connected ($callId)');
      _diag2('_connectRoom SKIP seq=$seq (guard hit)');
      return false;
    }
    _connectingRoom = true;
    _connectingCallId = callId;
    _diag2('_connectRoom PASS seq=$seq (guard passed, connecting)');

    // iOS: выставляем режим аудио LiveKit под путь ответа (CallKit vs foreground)
    // ДО любого await. На CallKit-пути это гейтит движок (externalCallSystem +
    // engineAvailability=none) раньше, чем CallKit успеет прислать `didActivate`
    // (его триггерит активация сессии плагином на ответе). Иначе флип движка в
    // `default` по didActivate мог бы прийти в окне ожидания токена и быть затёрт
    // последующим `none` — движок остался бы выключен, звонок без звука.
    await _configureIosAudioForCall(callId: callId, alive: () => _callAlive(callId));
    if (!_callAlive(callId)) {
      // Свернули, пока настраивали звук: сессию, поднятую нами, гасим сами —
      // teardown звонка о ней ещё не знал. Если только её не поднял следующий.
      _diag2('call gone during audio setup — skip');
      await _releaseManualAudioSession(callId: callId);
      return false;
    }
    // Держим gRPC-стрим живым на всё время звонка: на iOS CallKit забирает
    // передний план (приходит paused/hidden), и без этого сигналинг звонка
    // дропался бы с `foreground=false`. Снимается в [_teardown].
    api.setCallActive(true);

    // Готовим E2EE до запроса токена: публичный ключ уходит в запросе и
    // вшивается в JWT (см. [_e2eeAttribute]). null — звонок без E2EE (выключен в
    // настройках или платформа без FrameCryptor): ключа в запросе нет, и
    // собеседник по отсутствию атрибута тоже пойдёт без шифрования.
    final e2eePublicKey = await _setupCallE2ee(callId: callId);
    if (!_callAlive(callId)) return false;
    final e2eeOptions = _e2eeKeyProvider == null ? null : E2EEOptions(keyProvider: _e2eeKeyProvider!);
    // «Позвонить нескольким»: попарного ключа не будет — ключ комнаты наш.
    if (e2eeOptions != null && _invited.isNotEmpty && _invitedInto.isEmpty && _roomKey == null) await _createRoomKey(callId: callId);
    if (!_callAlive(callId)) {
      _diag2('call gone before token — skip');
      return false;
    }
    if (e2eeOptions == null && _hasActiveCall) {
      _emit(_snapshot.copyWith(encryption: CallEncryption.unencrypted, sas: const []));
    }

    final request = CallToken_Request(callId: callId, toUserID: Uint8List.fromList(remoteUserID), e2eePublicKey: e2eePublicKey);
    final (status, payload) = await _requestCallToken(request.writeToBuffer(), alive: () => _callAlive(callId));

    // Отбой или cancel-пуш пришли, пока ждали токен: комната не нужна, не создаём
    // её (см. выше).
    if (!_callAlive(callId)) {
      _diag2('token arrived after teardown — skip');
      return false;
    }

    if (status.status != APIStatus.success || payload == null) {
      // Транспортная ошибка и после повтора по новому соединению — сети нет,
      // звонящему показываем «нет соединения», а не общий сбой.
      final unreachable = API.isTransportFailure(status);
      throw _CallSetupException(
        unreachable ? CallEndReason.noConnection : CallEndReason.failed,
        'call token request failed: ${status.error}',
      );
    }

    final response = CallToken_Response.fromBuffer(payload);
    if (response.url.isEmpty || response.token.isEmpty) {
      throw StateError('call token response empty');
    }
    _dbg('token ok');
    // Запоминаем адрес SFU для прогрева при следующем входящем (см.
    // [prewarmSignal]); fire-and-forget, ошибки глотаются.
    unawaited(_cacheLiveKitUrl(response.url));

    // Подключаемся к комнате с ограниченным числом повторов. Встроенный
    // авто-реконнект LiveKit включается ТОЛЬКО после первого успешного connect;
    // провал самого первого connect SDK не переигрывает — ретраим сами и
    // медиа-фазу ([MediaConnectException]: ICE/PeerConnection), и сигнальную
    // («висящий» ws: `TimeoutException`, HTTP-апгрейд не ws: SDK
    // WebSocketException). На холодном старте (приём из VoIP-push) сеть/радио
    // ещё поднимаются — короткий повтор с чистой комнатой обычно ловит уже
    // прогретую сеть. Дедлайн первой попытки НЕ укорачиваем (была попытка
    // `connection: 4 с`): комната успешной попытки 1 несёт эти опции и дальше,
    // и реконнекты УЖЕ ИДУЩЕГО разговора сжались бы до 4 с (SDK использует
    // `timeouts.connection` в путях reconnect). `_connectingRoom` держим
    // взведённым на весь цикл (гард от повторного входа) и снимаем после
    // успеха; при полном провале его сбросит [_teardown].
    //
    // Риск ретрая сигнального таймаута: `future.timeout` в SDK не отменяет
    // «висящий» ws — дозревший ПОСЛЕ входа повтора сокет выкинет повтор как
    // DUPLICATE_IDENTITY. Окно узкое (зависание снимается за секунды после
    // восстановления сети, пауза между попытками 0.4–0.8 с его частично
    // съедает), а редкий поздний дозрев ловит диагностика «accept catch:
    // wasActive» — уже наблюдаемый в проде след.
    final maxAttempts = _maxConnectAttempts;
    final timeouts = _callTimeouts;
    var attempt = 0;
    // Комната текущей попытки — держим её локально, а не через `_room`: после
    // await в `_room` может уже не быть нашей (teardown забрал её, а следующий
    // звонок поставил свою). Все шаги после await сверяются с ней же.
    Room? created;
    while (true) {
      attempt++;
      // `stopAudioCaptureOnMute: false` — критично для маршрута аудио. По
      // умолчанию LiveKit на mute ОСТАНАВЛИВАЕТ захват, а на unmute
      // перезапускает его, что пересоздаёт аудиодвижок WebRTC и переконфигурирует
      // AVAudioSession → выбранный динамик сбрасывался на разговорный (earpiece).
      // С `false` mute лишь снимает `enabled` дорожки, движок и аудиосессия
      // продолжают жить, маршрут не трогается. Режим мьюта (`inputMixer`) на iOS
      // довыставляем в [_configureIosAudioForCall] — он тоже держит движок/сессию.
      // `e2eeOptions` — общий провайдер ключей на все попытки (от Room не
      // зависит); E2EE-менеджер LiveKit поднимается сам в room.connect.
      // Десктоп: микрофон, динамик и камера из «Общие → Звонки» (null — системные).
      final devices = AppPlatform.isDesktop ? await MediaDevices.callDevices() : null;
      if (!_callAlive(callId)) return false;
      final room = Room(
        roomOptions: RoomOptions(
          defaultAudioCaptureOptions: AudioCaptureOptions(deviceId: devices?.microphone, stopAudioCaptureOnMute: false),
          defaultCameraCaptureOptions: CameraCaptureOptions(deviceId: devices?.camera),
          defaultAudioOutputOptions: AudioOutputOptions(deviceId: devices?.speaker),
          // Демонстрация экрана (план 27): параметры по платформе.
          defaultScreenShareCaptureOptions: screenShareOptions(ios: Platform.isIOS, desktop: AppPlatform.isDesktop),
          // Не кодировать слои simulcast, которые сейчас никто не смотрит
          // (групповой звонок: плитки маленькие). adaptiveStream пока не включаем:
          // он ставит на паузу видео без видимого Flutter-рендерера, а мини-окно
          // iOS PiP рисует нативно.
          dynacast: true,
          e2eeOptions: e2eeOptions,
        ),
      );
      created = room;
      _room = room;
      _traffic?.stop();
      _traffic = CallTraffic(room)..start();
      _audioDiag?.stop();
      _audioDiag = CallAudioDiagnostics(room)..start();
      _diag2('Room CREATED seq=$seq attempt=$attempt room#=${identityHashCode(room)} url=${response.url}');
      _roomListener = room.createListener();
      _wireRoomEvents(_roomListener!);

      try {
        _diag2('room.connect CALL seq=$seq attempt=$attempt room#=${identityHashCode(room)}');
        await room.connect(
          response.url,
          response.token,
          connectOptions: ConnectOptions(
            timeouts: timeouts,
            rtcConfiguration: forceRelay.value
                ? const RTCConfiguration(iceTransportPolicy: RTCIceTransportPolicy.relay)
                : const RTCConfiguration(),
          ),
        );
        _diag2('room.connect DONE seq=$seq attempt=$attempt room#=${identityHashCode(room)}');
        break;
      } on Object catch (error, stackTrace) {
        // Ретраим только временные сбои подключения (список типов — в
        // комментарии над циклом). Наружу: сервер отклонил токен и [CertificatePinningException]
        // с программными ошибками. Нюанс: SDK маркирует NotAllowed ЛЮБОЙ ответ
        // validate с HTTP ≥ 400, включая временные 5xx — фатален только 4xx
        // (неожиданный токен/гейт), 5xx ретраим как обычный сетевой сбой.
        if (error is ConnectException &&
            error.reason == ConnectionErrorReason.NotAllowed &&
            error.statusCode >= 400 &&
            error.statusCode < 500) {
          rethrow;
        }
        if (error is! MediaConnectException &&
            error is! ConnectException &&
            error is! TimeoutException &&
            error is! SocketException &&
            error is! HandshakeException &&
            error is! ClientException &&
            error is! sdk_websocket.WebSocketException) {
          rethrow;
        }
        logger.warning('room.connect attempt $attempt/$maxAttempts failed: $error');
        logger.handle(error, stackTrace);
        _diag2('room.connect FAILED seq=$seq attempt=$attempt room#=${identityHashCode(room)} err=$error');
        // Пока ждали `room.connect`, звонок могли свернуть (отбой) — его teardown
        // уже забрал и разобрал эту комнату, а поле `_room` мог занять следующий
        // звонок. Чужого не трогаем и выходим молча.
        if (!_isOurRoom(callId, room)) {
          _diag2('room.connect failed after teardown — skip');
          return false;
        }
        _dbg(error is MediaConnectException ? 'ice timeout #$attempt' : 'signal connect failed #$attempt');
        // Разбираем полуоткрытую комнату перед повтором: слушатель + сам Room.
        // `_roomConnected` ещё false — RoomDisconnected на этой фазе teardown не
        // запускает (см. [_wireRoomEvents]).
        await _dropRoom(room);
        // Свернули во время разбора — выходим, не поднимая «соединение» поверх
        // уже завершённого снимка. Исчерпали попытки — пробрасываем; вызывающий
        // свернёт звонок как failed.
        if (!_callAlive(callId)) return false;
        if (attempt >= maxAttempts) rethrow;
        // Между попытками показываем «соединение» (на прошлой попытке могли
        // пометить active по ParticipantConnected) и сбрасываем состояние медиа
        // уже мёртвой комнаты. Исходящий, который ещё не звонил, остаётся
        // `outgoing`: по этому статусу `_ringPeer` заводит гудки и таймер
        // дозвона, а сторож «собеседник не подключился» — только для принятых
        // входящих (`connecting`).
        final betweenAttempts = _snapshot.status == CallStatus.outgoing ? CallStatus.outgoing : CallStatus.connecting;
        // connectAttempt: attempt + 1 — счётчик СЛЕДУЮЩЕЙ попытки: экран покажет
        // «Соединение… · попытка N/M» на время паузы и всей следующей попытки,
        // пока не подключится (сброс — на входе в connecting следующего звонка).
        _emit(
          _snapshot.copyWith(
            status: betweenAttempts,
            remoteMicMuted: false,
            mediaEpoch: _snapshot.mediaEpoch + 1,
            connectAttempt: attempt + 1,
          ),
        );
        // Перевзводим общий сторож «зависли в connecting»: ранний
        // ParticipantConnected (звонящий был в комнате, попытка всё равно
        // упала) снял его, а ретрай может зависнуть (например, validate без
        // таймаута в SDK) — без сторожа звонок остался бы навсегда. Исходящий
        // (status outgoing) ведёт таймаут дозвона — ему сторож не нужен.
        if (betweenAttempts == CallStatus.connecting) _startConnectTimeout(callId);
        await Future<void>.delayed(Duration(milliseconds: 400 * attempt));
        if (!_callAlive(callId)) return false;
      }
    }
    // Вышли из цикла — по успешному `room.connect` (при остальных исходах
    // вернулись выше). Комната попытки всё ещё должна быть нашей.
    final room = created;
    if (!_isOurRoom(callId, room)) {
      _diag2('room.connect finished after teardown — skip');
      return false;
    }

    _connectingRoom = false;
    _roomConnected = true;
    _dbg('room connected');
    _startHoldMonitor();

    // iOS CallKit-путь: если `didActivate` не придёт и после подключения
    // комнаты, движок останется заглушенным и микрофон не заработает
    // (IPR-7Q82Q1: 13 c звонка с tx=0, все снапшоты сессии `0in in=[]`).
    // Watchdog сэмплит фактическое состояние ввода сессии и при отсутствии
    // активирует её и движок сам.
    if (Platform.isIOS && _viaCallKit) {
      _audioWatchdogTimer?.cancel();
      _audioWatchdogTimer = Timer(_callKitActivationTimeout, () => unawaited(_callKitActivationWatchdog(callId)));
    }

    // Групповой звонок: в комнате уже несколько участников — состав до E2EE (он
    // решает, ключ попарный или общий).
    _syncParticipants();

    // Приняли входящий, а звонящего в комнате нет: ждём его [_peerJoinTimeout],
    // не общий сторож (см. [_startPeerJoinTimeout]).
    if (_snapshot.status == CallStatus.connecting && room.remoteParticipants.isEmpty) _startPeerJoinTimeout(callId);

    // Собеседник уже в комнате (мы принимаем звонок) — решаем E2EE по его атрибуту
    // ДО публикации своего медиа. Если его ещё нет (мы звоним), решим на
    // ParticipantConnected; до тех пор наши кадры отбрасываются (ключа нет).
    if (e2eeOptions != null) {
      for (final participant in room.remoteParticipants.values) {
        await _applyPeerE2ee(participant);
        if (!_isOurRoom(callId, room)) return false;
      }
    }

    // Абонент вызван (или приглашения отправлены) до публикации нашего медиа.
    if (beforeMedia != null) await beforeMedia();
    // Свернули, пока шёл колбэк (отмена при отправке CALL_RING): публиковать
    // некому.
    if (!_isOurRoom(callId, room)) return false;

    await _publishLocalMedia(video: video);
    if (!_isOurRoom(callId, room)) return false;

    // Начальный маршрут аудио. Для аудиозвонка ожидается разговорный динамик
    // (earpiece), для видео — громкая связь (speaker), см. `speakerOn`. Маршрутом
    // на обеих платформах владеет LiveKit (`setSpeakerOutputPreferred`, см.
    // [toggleSpeaker]): на iOS в `externalCallSystem` он выставляет режим
    // (`videoChat`=динамик / `voiceChat`=разговорный) через движок, не активируя
    // сессию заново.
    try {
      await AudioManager.instance.setSpeakerOutputPreferred(_snapshot.speakerOn);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
    if (!_isOurRoom(callId, room)) return false;
    // Диагностика звука: сессия и маршрут после начальной настройки звонка.
    unawaited(CallAudioDiagnostics.logSession('connected'));

    // Собеседник мог войти в комнату раньше нас (мы принимаем звонок) — тогда
    // события ParticipantConnected/TrackSubscribed уже прошли; переводим в
    // active по факту присутствия участника.
    if (room.remoteParticipants.isNotEmpty) {
      _adoptRemoteTracks();
      _syncRemoteMic();
      _markActive();
    }
    return true;
  }

  /// Разбирает нашу комнату, не дошедшую до «подключено», перед повторной
  /// попыткой: слушателя, трафик, диагностику, PiP-трек и сам Room. Поля
  /// обнуляются синхронно, до await: `_teardown`, случись он во время разбора,
  /// уже не найдёт комнату и не разберёт её второй раз.
  Future<void> _dropRoom(Room room) async {
    final listener = _roomListener;
    _roomListener = null;
    _room = null;
    _traffic?.stop();
    _traffic = null;
    _audioDiag?.stop();
    _audioDiag = null;
    _remoteVideoTrack = null;
    try {
      await listener?.dispose();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
    // iOS PiP: отцепляем нативный рендерер от дорожки умирающей комнаты до её
    // разбора (см. [CallPipIos]).
    await CallPipIos.detachTrack();
    try {
      await room.dispose();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// Принудительно инициализирует нативный WebRTC (создаёт
  /// `RTCPeerConnectionFactory` + audio device module). В flutter_webrtc фабрика
  /// создаётся только в нативном `initialize:`, который с Dart-стороны дёргается
  /// лишь при первом реальном использовании WebRTC (коннект комнаты / getUserMedia).
  /// AudioManager ходит к `peerConnectionFactory.audioDeviceModule` и кидает
  /// «audio device module is unavailable», если его зовут раньше — поэтому
  /// [_configureIosAudioForCall] и [setAudioEngineActive] дожидаются его первыми.
  ///
  /// `WebRTC.initialize` идемпотентен по флагу `initialized`, НО флаг выставляется
  /// только по завершении нативного `initialize:` (синхронный блокирующий вызов на
  /// главном потоке). Два конкурентных вызова (наш `_configureIosAudioForCall` +
  /// `setAudioEngineActive` по CallKit `didActivate`) успели бы оба увидеть флаг
  /// снятым. Мемоизируем сам Future: все конкурентные вызывающие ждут ОДИН нативный
  /// `initialize:`. No-op вне iOS.
  Future<void>? _webRtcInit;

  Future<void> _ensureWebRtcInitialized() {
    if (!Platform.isIOS) return Future<void>.value();
    return _webRtcInit ??= WebRTC.initialize();
  }

  /// iOS: настраивает режим аудио LiveKit под путь ответа на ТЕКУЩИЙ звонок.
  /// Вызывается на каждый коннект (режим — глобальный синглтон AudioManager,
  /// поэтому его надо выставлять под каждый звонок, а не один раз).
  ///
  ///  • [_viaCallKit] (cold-start по VoIP-push): `externalCallSystem` — LiveKit
  ///    ставит категорию `PlayAndRecord`, но НЕ активирует сессию сам; движок
  ///    держим выключенным (`AudioEngineAvailability.none`) и поднимаем в
  ///    [setAudioEngineActive] по событию CallKit `didActivate`. Активацией
  ///    владеет CallKit: нативный `AppDelegate` репортит входящий с
  ///    `configureAudioSession = true`, плагин на `CXAnswerCallAction` ставит
  ///    `PlayAndRecord`+`setActive(true)` → CallKit шлёт `provider(didActivate:)`
  ///    → `ACTION_CALL_TOGGLE_AUDIO_SESSION` → [setAudioEngineActive]. Так LiveKit
  ///    не активирует сессию сам — нет гонки `startCapture` на ещё не готовой
  ///    сессии (ошибка -4100), которая ловилась в `automatic` на cold-start.
  ///  • иначе (foreground-ответ по стриму / исходящий, без CallKit):
  ///    `automatic` — LiveKit сам ставит категорию, активирует сессию и рулит
  ///    движком по жизненному циклу комнаты (как на Android).
  ///
  /// `WebRTC.initialize` — идемпотентная прогрузка нативной фабрики, нужна до
  /// обращения к AudioManager (см. [_ensureWebRtcInitialized]). No-op вне iOS.
  ///
  /// [callId] и [alive] — звонок, для которого настраиваем звук, и жив ли он
  /// ещё: пока идёт настройка, его могут свернуть, и тогда поднятую нами сессию
  /// гасим сами (`_teardown` свернутого о ней ещё не знал) — но только если её
  /// не успел поднять следующий звонок.
  Future<void> _configureIosAudioForCall({required String callId, bool Function()? alive}) async {
    if (!Platform.isIOS) return;
    try {
      await _ensureWebRtcInitialized();
      if (alive != null && !alive()) return;
      // На iOS всегда отдаём AVAudioSession внешней call-системе — LiveKit сам её
      // НЕ активирует. Так избегаем гонки `startCapture` на ещё не активной сессии
      // в `automatic` (ошибка -4100), которая всплывает на повторных исходящих, и
      // не даём mute/unmute переконфигурировать сессию (рвал соединение).
      await AudioManager.instance.setAudioSessionManagementMode(AudioSessionManagementMode.externalCallSystem);
      if (alive != null && !alive()) return;
      if (_viaCallKit) {
        // Сессию активирует CallKit → гейт движка до `didActivate`. Публикация
        // микрофона/подписка на удалённое аудио, сделанные пока движок выключен,
        // сохраняются — defaultAvailability разрешает запуск обоих направлений
        // (контракт SDK, audio_manager.dart:201-214). Активация могла уже
        // прийти (событие обогнало конфигурацию) — тогда движок не глушим:
        // повторный `none` убил бы рабочий микрофон (IPR-7Q82Q1: didActivate
        // за звонок не пришёл вовсе, tx=0). Если после открытия движка ввод
        // сессии так и не появился — восстановит watchdog (stage 2).
        if (shouldGateEngineForCallKit(callKitActivated: _callKitActivatedCallId == callId)) {
          await _setEngineAvailabilitySerialized(AudioEngineAvailability.none, callId);
        } else {
          await _setEngineAvailabilitySerialized(AudioEngineAvailability.defaultAvailability, callId);
        }
      } else {
        // Нет CallKit (исходящий/foreground) → внешняя система активации — это мы.
        // Поднимаем сессию нативно ДО подключения/публикации, затем открываем
        // движок. Явная активация (вместо ленивой в automatic) убирает гонку -4100.
        await _activateIosSessionManually(callId, alive: () => alive == null || alive());
      }
      if (alive != null && !alive()) return;
      // Диагностика звука: какая сессия получилась до подключения комнаты.
      unawaited(CallAudioDiagnostics.logSession('configured'));
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// iOS: активирует AVAudioSession нативно и открывает движок LiveKit — общий
  /// путь исходящего/foreground-входящего ([_configureIosAudioForCall]) и
  /// watchdog-фоллбэка CallKit-ветки (`didActivate` не пришёл, ввода нет —
  /// IPR-7Q82Q1). Захватывает владение сессией ([_iosManualAudioSession]) до
  /// первого await; [alive] проверяется после каждой операции — свёрнутый или
  /// сменённый звонок освобождает сессию сам и не оставляет включённый движок
  /// следующему.
  Future<void> _activateIosSessionManually(String callId, {required bool Function() alive}) async {
    // Владение сессией берём ДО активации: пока она идёт, звонок могут свернуть
    // и начать следующий — тогда поздние шаги свёрнутого увидят, что сессия уже
    // не его, и не тронут её.
    _iosManualAudioSessionCallId = callId;
    await _setIosAudioSessionActive(true);
    // Активация удалась — фиксируем владение до проверок живости: иначе
    // [_releaseManualAudioSession] не увидит сессию своей и активная сессия
    // утечёт (третье ревью №4). Если владение забрал следующий звонок — его
    // забота.
    if (_iosManualAudioSessionCallId != callId) return;
    _iosManualAudioSession = true;
    if (!alive()) {
      await _releaseManualAudioSession(callId: callId);
      return;
    }
    await _setEngineAvailabilitySerialized(AudioEngineAvailability.defaultAvailability, callId);
    if (_iosManualAudioSessionCallId != callId || !alive()) {
      await _releaseManualAudioSession(callId: callId);
      return;
    }
  }

  /// iOS без CallKit: гасим аудиосессию, поднятую нами ([_iosManualAudioSession]).
  /// Так завершается звонок ([_teardown]) и выходит настройка звука звонка,
  /// свёрнутого, пока сессию поднимали. No-op, если сессию поднимали не мы.
  /// С [callId] — только когда сессию поднял именно этот звонок: свёрнутый
  /// звонок не гасит сессию следующего.
  Future<void> _releaseManualAudioSession({String? callId}) async {
    if (!_iosManualAudioSession) return;
    if (callId != null && _iosManualAudioSessionCallId != callId) return;
    _iosManualAudioSession = false;
    _iosManualAudioSessionCallId = '';
    try {
      await _setIosAudioSessionActive(false);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// iOS: переводит мьют микрофона в режим `inputMixer` — глушение узла микшера
  /// без остановки/перезапуска аудиодвижка и без переактивации AVAudioSession
  /// (в отличие от дефолтного `voiceProcessing`, который к тому же проигрывает
  /// системный «бип» на mute). Вместе с `stopAudioCaptureOnMute: false` (см.
  /// [Room] в [_connectRoom]) это не даёт mute/unmute сбрасывать выбранный
  /// аудио-маршрут (динамик → earpiece). Режим — engine-wide, задаём под каждый
  /// звонок после того, как аудиосессия разрешает запись (иначе натив бросит
  /// AudioSessionException). Ошибку глушим — mute продолжит работать в дефолтном
  /// режиме. No-op вне iOS.
  Future<void> _applyMicMuteMode() async {
    if (!Platform.isIOS) return;
    try {
      await AudioManager.instance.setMicrophoneMuteMode(MicrophoneMuteMode.inputMixer);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// iOS: активирует/деактивирует AVAudioSession нативно (см.
  /// ios/Runner/AppDelegate.swift) для звонка без CallKit. No-op вне iOS.
  Future<void> _setIosAudioSessionActive(bool active) async {
    if (!Platform.isIOS) return;
    await _callAudioChannel.invokeMethod<void>(active ? 'activateSession' : 'deactivateSession');
  }

  /// iOS: заполняет Now Playing (имя + аватар собеседника) через нативный
  /// MPNowPlayingInfoCenter, чтобы шапка системного пикера аудио-маршрутов
  /// (AVRoutePickerView) показывала имя вместо дефолтного «Нет аудио». Зовётся из
  /// [CallCubit] по мере разрешения имени/аватара. Очищается в [_teardown]
  /// ([_clearIosNowPlaying]). No-op вне iOS. См. ios/Runner/AppDelegate.swift.
  Future<void> setIosNowPlaying({required String title, String? subtitle, Uint8List? artwork}) async {
    if (!Platform.isIOS || title.isEmpty) return;
    try {
      await _callAudioChannel.invokeMethod<void>('setNowPlaying', {
        'title': title,
        if (subtitle != null && subtitle.isNotEmpty) 'subtitle': subtitle,
        'artwork': ?artwork,
      });
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// iOS: очищает Now Playing при завершении звонка — иначе метаданные (и имя в
  /// шапке пикера) висели бы между звонками. No-op вне iOS.
  Future<void> _clearIosNowPlaying() async {
    if (!Platform.isIOS) return;
    try {
      await _callAudioChannel.invokeMethod<void>('clearNowPlaying');
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// Включает/выключает WebRTC-аудиодвижок LiveKit по событию CallKit
  /// ToggleAudioSession (`provider(didActivate:)`/`didDeactivate:`), которое
  /// прилетает из [CallPush]. Значимо только на CallKit-пути
  /// ([_viaCallKit] → `externalCallSystem`): там активацией сессии владеет
  /// CallKit, и движок LiveKit надо поднять ровно в окне между didActivate и
  /// didDeactivate. На пути без CallKit (исходящий/foreground) таких событий нет —
  /// сессию активируем сами, а доступность движка выставляем прямо в
  /// [_configureIosAudioForCall]; здесь вызов игнорируется (`!_viaCallKit`).
  ///
  /// [source] — для диагностики: реальное событие CallKit (`callkit`) или
  /// синтетический cold-start restore (`cold-start`). Событие не несёт callId —
  /// привязываем к снимку на момент вызова и перепроверяем после каждого await:
  /// запоздавший toggle чужого или завершённого звонка не должен менять наш
  /// движок (второе ревью плана 34).
  Future<void> setAudioEngineActive(bool active, {String source = 'callkit'}) async {
    logger.info('call: ToggleAudioSession event received (isActive=$active, source=$source)');
    if (!Platform.isIOS) return;
    // Активация для отложенного push-accept (`acceptFromPush` без fromUserID):
    // `didActivate` приходит до `_viaCallKit` и до ring — запоминаем, чтобы
    // конфигурация при accept не заглушила движок (третье ревью №3).
    if (active && !_viaCallKit && _pushAcceptedCallId != null) _pushAcceptedActivationSeen = true;
    if (!_viaCallKit) return;
    // Решение фиксируется синхронно, до любого await: параллельная конфигурация
    // должна видеть включённый движок и не глушить его (IPR-7Q82Q1).
    final callId = _snapshot.callId;
    if (callId.isEmpty) return;
    // Любая активность движка инвалидирует выполняющуюся попытку watchdog-а:
    // отмены таймера мало, попытка может висеть в await диагностики/активации
    // (третье ревью №2).
    _audioWatchdogGeneration++;
    if (active) {
      // Поздний настоящий didActivate (не синтетический cold-start): владение
      // сессией передаём CallKit — тогда release ручной сессии не погасит
      // активацию CallKit (третье-четвёртое ревью: гонка владения).
      if (source == 'callkit-event' && _iosManualAudioSessionCallId == callId) {
        _iosManualAudioSession = false;
        _iosManualAudioSessionCallId = '';
      }
      _callKitActivatedCallId = callId;
      _callKitWatchdogRetries = 0;
    } else {
      // Деактивация — системное прерывание (удержание, чужой звонок): движок
      // гасим всегда; после подтверждённого снятия удержания [_checkHold]
      // перезапускает watchdog, и он поднимет сессию и движок заново.
      _callKitActivatedCallId = '';
      _audioWatchdogTimer?.cancel();
    }
    try {
      // CallKit `didActivate` на cold-start может обогнать создание фабрики в
      // `_connectRoom` → `_configureIosAudioForCall`. Операции доступности идут
      // через общую очередь — она сама ждёт мемоизированный init.
      if (_snapshot.callId != callId) return;
      await _setEngineAvailabilitySerialized(active ? AudioEngineAvailability.defaultAvailability : AudioEngineAvailability.none, callId);
      if (_snapshot.callId != callId) return;
      // Диагностика звука: сессия, активированная CallKit, и что идёт после.
      _audioDiagEvent(active ? 'callkit-on' : 'callkit-off');
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// Диагностика звука (см. [CallAudioDiagnostics]): снимок аудиосессии по
  /// событию звонка и выборка RTP-статистики через 3 секунды — сразу после
  /// события приросты ещё нулевые. Комнаты нет (событие до подключения) — только
  /// снимок.
  void _audioDiagEvent(String reason) {
    unawaited(CallAudioDiagnostics.logSession(reason));
    final diag = _audioDiag;
    if (diag == null) return;
    unawaited(
      Future<void>.delayed(const Duration(seconds: 3), () async {
        // Звонок завершился или комната пересоздана за эти 3 секунды.
        if (identical(diag, _audioDiag)) await diag.sampleNow();
      }),
    );
  }

  /// iOS CallKit-путь: если `didActivate` не пришёл и после подключения комнаты,
  /// движок остаётся заглушенным и микрофон не работает (IPR-7Q82Q1: 13 c звонка
  /// с tx=0, все снапшоты сессии `0in in=[]`, входящий звук при этом шёл).
  /// Решает по фактическому вводу сессии, а не по флагам событий: синтетический
  /// cold-start restore включает движок без нативной активации и не должен
  /// отменять проверку. Ввода нет и звонок жив — активируем сессию и движок сами
  /// (то же, что делает не-CallKit путь), затем восстанавливаем маршрут динамика.
  Future<void> _callKitActivationWatchdog(String callId) async {
    // Поколение: didActivate/didDeactivate/teardown/смена звонка инвалидируют
    // выполняющуюся попытку (третье ревью №2).
    final generation = _audioWatchdogGeneration;
    try {
      if (_tearingDown || _snapshot.callId != callId || !_viaCallKit) return;
      final room = _room;
      if (room == null || !_isOurRoom(callId, room)) return;
      final inputs = await CallAudioDiagnostics.inputChannelCount();
      if (generation != _audioWatchdogGeneration || _tearingDown || _snapshot.callId != callId) return;
      // `null` — состояние сессии прочитать не удалось: неизвестно, работает ли
      // микрофон, — не активируем вслепую; ограниченная повторная попытка
      // (третье ревью №8).
      final inputPresent = inputs != null && inputs > 0;
      if (inputs == null ||
          !watchdogShouldActivate(
            callAlive: !_tearingDown && _snapshot.callId == callId && _roomConnected,
            isOurRoom: _room != null && _isOurRoom(callId, _room!),
            onHold: _localOnHold,
            inputPresent: inputPresent,
          )) {
        if (inputs == null && generation == _audioWatchdogGeneration && _callKitWatchdogRetries < 3) {
          _callKitWatchdogRetries++;
          _audioWatchdogTimer?.cancel();
          _audioWatchdogTimer = Timer(const Duration(seconds: 1), () => unawaited(_callKitActivationWatchdog(callId)));
        }
        return;
      }
      _callKitWatchdogRetries = 0;
      logger.warning('call: callkit activation watchdog: no didActivate and no session input — activating manually');
      await _activateIosSessionManually(
        callId,
        alive: () =>
            generation == _audioWatchdogGeneration &&
            !_tearingDown &&
            _snapshot.callId == callId &&
            !_localOnHold &&
            _room != null &&
            _isOurRoom(callId, _room!),
      );
      if (generation != _audioWatchdogGeneration || _tearingDown || _snapshot.callId != callId) return;
      // Stage 2: проверяем результат восстановления — включение движка могло
      // не поднять capture/render для треков, опубликованных до него
      // (IPR-8CGJEQ: ручная активация прошла, сессия осталась '0in in=[]',
      // tx=0, rx samples=0). При неудаче — однократный принудительный цикл
      // default → none → activateSession → default единой операцией очереди
      // (верификация Codex: штатный API ADM, закрывает оба направления).
      final inputsAfterStage1 = await CallAudioDiagnostics.inputChannelCount();
      if (generation != _audioWatchdogGeneration || _tearingDown || _snapshot.callId != callId) return;
      final stage1Restored = inputsAfterStage1 != null && inputsAfterStage1 > 0;
      logger.info(
        'call: callkit activation watchdog: stage 1 done, inputs=${inputsAfterStage1 ?? "n/a"} '
        'engine=${_describeEngineState()}',
      );
      if (!stage1Restored && _callKitWatchdogRetries < 3) {
        _callKitWatchdogRetries++;
        final recovery = _engineOpQueue.then((_) async {
          await _ensureWebRtcInitialized();
          // Единый предикат актуальности: операции ниже — нативные
          // активации/деактивации AVAudioSession, их нельзя выполнять ни для
          // разобранного звонка, ни на удержании (удержание меняет
          // `_localOnHold` БЕЗ смены поколения — проверяем его отдельно).
          bool actual() => generation == _audioWatchdogGeneration && !_tearingDown && !_localOnHold && _snapshot.callId == callId;
          if (!actual()) return;
          await AudioManager.instance.setEngineAvailability(AudioEngineAvailability.none);
          if (!actual()) return;
          await _setIosAudioSessionActive(true);
          if (!actual()) return;
          await AudioManager.instance.setEngineAvailability(AudioEngineAvailability.defaultAvailability);
          if (!actual()) return;
          await _applyMicMuteMode();
        });
        _engineOpQueue = recovery.catchError((Object error, StackTrace stackTrace) {
          logger.handle(error, stackTrace);
        });
        await recovery;
        if (generation != _audioWatchdogGeneration || _tearingDown || _snapshot.callId != callId) return;
        final inputsAfterStage2 = await CallAudioDiagnostics.inputChannelCount();
        logger.info(
          'call: callkit activation watchdog: stage 2 done, inputs=${inputsAfterStage2 ?? "n/a"} '
          'engine=${_describeEngineState()}',
        );
      }
      try {
        await AudioManager.instance.setSpeakerOutputPreferred(_snapshot.speakerOn);
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// iOS: строка состояния аудиодвижка LiveKit (recording/playout) — для
  /// диагностики watchdog-а: отличает «SDK не запросил запуск движка» от
  /// «запросил, но сессия не заработала».
  String _describeEngineState() {
    try {
      final state = AudioManager.instance.audioEngineState;
      return 'recording=${state.isRecordingEnabled} playout=${state.isPlayoutEnabled}';
    } catch (error) {
      return 'recording=? playout=?';
    }
  }

  Future<void> _publishLocalMedia({required bool video}) async {
    final participant = _room?.localParticipant;
    if (participant == null) return;

    _cameraPosition = CameraPosition.front;
    // Публикуем микрофон с учётом текущего mute: пользователь мог выключить его
    // ещё на стадии «соединение» (до публикации дорожки — тогда toggleMic лишь
    // выставил снимок micMuted, реального трека не было). Раньше здесь стояло
    // безусловное `true`, и публикация затирала это выключение — кнопка
    // показывала «выкл», а собеседник слышал звук.
    await participant.setMicrophoneEnabled(!_snapshot.micMuted);
    // Разрешение CAMERA — до первой публикации видеодорожки, чтобы на Android
    // видеозвонок «с нуля» поднимал камеру с первого раза (см.
    // ensureCallCameraPermission). Отказ не валит звонок — остаёмся в аудио.
    // Нас позвали в групповой звонок — входим с выключенной камерой (включит
    // сам): в сетке до 8 плиток, и не каждый готов сразу в кадр.
    if (video && _invitedInto.isNotEmpty) {
      _emit(_snapshot.copyWith(cameraOff: true, mediaEpoch: _snapshot.mediaEpoch + 1));
      _dbg('published audio (group: camera off)');
      return;
    }
    // Пользователь мог выключить камеру, пока звонок поднимался (кнопка
    // доступна ещё в outgoing/connecting): уважаем его выбор — иначе
    // `_publishLocalMedia` вернул бы камеру поверх `toggleCamera`, и она
    // стримила бы при выключенной в UI.
    if (video && !_snapshot.cameraOff && await ensureCallCameraPermission()) {
      if (_snapshot.cameraOff) {
        _dbg('published audio (camera off during permission)');
        return;
      }
      final publication = await participant.setCameraEnabled(true, cameraCaptureOptions: _cameraCaptureOptions());
      _localVideoTrack = publication?.track as VideoTrack?;
      _emit(_snapshot.copyWith(mediaEpoch: _snapshot.mediaEpoch + 1));
    }
    _dbg('published ${video ? 'audio+video' : 'audio'}');
  }

  /// Захват камеры. Групповой звонок — не выше 540p: плитки маленькие, а
  /// каждый поток SFU раздаёт до 7 участникам (1-на-1 — 720p из [RoomOptions]).
  /// Действует при создании дорожки: камера, включённая ещё в 1-на-1, остаётся
  /// 720p (маленьким плиткам dynacast отдаёт нижний слой simulcast).
  CameraCaptureOptions? _cameraCaptureOptions() {
    if (!_snapshot.group && _invited.isEmpty && _invitedInto.isEmpty) return null;
    final defaults = _room?.roomOptions.defaultCameraCaptureOptions ?? const CameraCaptureOptions();
    return defaults.copyWith(params: VideoParametersPresets.h540_169, cameraPosition: _cameraPosition);
  }

  /// Параметры демонстрации экрана (план 27): телефон — 720p / 15 кадров в
  /// секунду (камера и так нагружает кодировщик), десктоп — 1080p / 15. На iOS
  /// захват идёт только через Broadcast Upload Extension
  /// (`useiOSBroadcastExtension`): без флага плагин снял бы экран самого
  /// приложения. [sourceId] — выбранные экран или окно на десктопе.
  @visibleForTesting
  static ScreenShareCaptureOptions screenShareOptions({required bool ios, required bool desktop, String? sourceId}) =>
      ScreenShareCaptureOptions(
        useiOSBroadcastExtension: ios,
        sourceId: sourceId,
        maxFrameRate: 15,
        params: desktop ? VideoParametersPresets.screenShareH1080FPS15 : VideoParametersPresets.screenShareH720FPS15,
      );

  // ---------------------------------------------------------------------------
  // E2EE звонка
  // ---------------------------------------------------------------------------

  /// Готовит E2EE для звонка: эфемерная пара X25519 + провайдер ключей LiveKit.
  /// Возвращает наш публичный ключ (32 байта) для `CALL_TOKEN` или `null`, если
  /// звонок идёт без E2EE (выключен в настройках, нет FrameCryptor на платформе,
  /// ошибка). Повторный вызов в рамках звонка переиспользует уже готовую пару.
  ///
  /// [callId] — звонок, для которого готовим: если его свернули, пока генерировались
  /// ключи, пара не запоминается — teardown звонка ключи уже вычистил, а следующий
  /// звонок мог поставить свои.
  Future<Uint8List?> _setupCallE2ee({String? callId}) async {
    final existing = _callKeyPair;
    if (existing != null && _e2eeKeyProvider != null) {
      return crypto.callKeys.publicKeyBytes(existing);
    }
    if (!lkPlatformSupportsE2EE()) {
      logger.warning('call: e2ee not supported on this platform, connecting without it');
      return null;
    }
    final settingsDevice = await getIt.get<Repositories>().settingsDevice.getAll();
    // Позвали в групповой звонок — входим с E2EE всегда: звонок уже шифрован (или
    // нет — тогда нас переведут на открытое по участникам без ключа).
    if (!settingsDevice.callsE2ee && _invitedInto.isEmpty) {
      logger.info('call: e2ee disabled in settings, connecting without it');
      return null;
    }
    try {
      final keyPair = await crypto.callKeys.generateKeyPair();
      final publicKey = await crypto.callKeys.publicKeyBytes(keyPair);
      final keyProvider = await BaseKeyProvider.create(ratchetSalt: _e2eeRatchetSalt, discardFrameWhenCryptorNotReady: true);
      if (callId != null && !_callAlive(callId)) return null;
      _callKeyPair = keyPair;
      _e2eeKeyProvider = keyProvider;
      _dbg('e2ee ready');
      return publicKey;
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      _callKeyPair = null;
      _e2eeKeyProvider = null;
      return null;
    }
  }

  /// Решает E2EE по атрибуту собеседника [participant] (мы сами — с E2EE):
  /// - атрибута нет → собеседник без E2EE (выключен у него или старый клиент):
  ///   отключаем FrameCryptor, медиа идёт открытым, снимок — `unencrypted`.
  ///   Безопасно для краша: без атрибута у собеседника нет E2EE-менеджера, а на
  ///   его нешифрованные дорожки LiveKit наш дешифратор не вешает;
  /// - атрибут есть → выводим общий ключ комнаты и ставим в провайдер, снимок —
  ///   `encrypted` + SAS. Шифрование при этом не выключаем никогда: собеседник
  ///   дешифрует, и открытый кадр уронил бы его FrameCryptor.
  /// Битый ключ собеседника — только лог: звонок остаётся без звука (наши кадры
  /// без ключа отбрасываются), но открытым медиа не пойдёт.
  Future<void> _applyPeerE2ee(RemoteParticipant participant) async {
    final keyPair = _callKeyPair;
    final keyProvider = _e2eeKeyProvider;
    final room = _room;
    if (keyPair == null || keyProvider == null || room == null) return;
    // Крипта ниже с await'ами: после каждого сверяемся со СВОИМ звонком —
    // иначе результат прошлого звонка (ключ, SAS, снятие шифрования) попал бы
    // в состояние следующего.
    final callId = _snapshot.callId;

    final encoded = participant.attributes[_e2eeAttribute] ?? '';
    if (_snapshot.group) return _applyGroupE2ee(participant, encoded);
    if (encoded.isEmpty) {
      if (_e2eePeerKey != null || _snapshot.encryption == CallEncryption.unencrypted) return;
      logger.info('call: peer has no e2ee key, media goes unencrypted');
      _dbg('e2ee off (peer)');
      try {
        await room.setE2EEEnabled(false);
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
      if (_isOurRoom(callId, room)) _emit(_snapshot.copyWith(encryption: CallEncryption.unencrypted, sas: const []));
      return;
    }
    if (encoded == _e2eePeerKey) return;

    try {
      final remotePublicKey = base64.decode(encoded);
      final roomKey = await crypto.callKeys.deriveRoomKey(keyPair: keyPair, remotePublicKey: remotePublicKey, callId: callId);
      await keyProvider.setRawKey(roomKey);
      if (!_isOurRoom(callId, room)) return;
      _roomKey = roomKey;
      // SAS для сверки от MITM — оба конца выводят из одного ключа одинаковые 4
      // эмодзи (см. [CallKeys.deriveSas]).
      final sas = await crypto.callKeys.deriveSas(roomKey);
      if (!_isOurRoom(callId, room)) return;
      _e2eePeerKey = encoded;
      _dbg('e2ee on');
      // SAS — публичная строка сверки (те же эмодзи, что на экране звонка): по
      // двум логам устройств видно, вывели ли стороны один и тот же ключ.
      logger.info('call: e2ee key established sas=${sas.join()}');
      _emit(_snapshot.copyWith(encryption: CallEncryption.encrypted, sas: sas));
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  // ---------------------------------------------------------------------------
  // Групповой звонок
  // ---------------------------------------------------------------------------

  String _hex(List<int> userID) => utils.bytesToHex(Uint8List.fromList(userID));

  /// Состав из приглашения без нас самих.
  List<List<int>> _othersFrom(List<List<int>> userIDs) {
    final self = _hex(auth.session.userID);
    return [
      for (final userID in userIDs)
        if (_hex(userID) != self) userID,
    ];
  }

  /// В комнате есть кто-то, кроме нас (и кроме [except]).
  bool _othersRemain({String? except}) => _room?.remoteParticipants.values.any((participant) => participant.identity != except) ?? false;

  /// Приглашённый вошёл / отказался / не ответил — больше не «звонит».
  void _settleInvite(String hex) {
    _inviteTimers.remove(hex)?.cancel();
    _invited.remove(hex);
  }

  void _resetGroup() {
    for (final timer in _inviteTimers.values) {
      timer.cancel();
    }
    _inviteTimers.clear();
    _invited.clear();
    _invitedInto = const [];
    _roomKey = null;
    _keyIndex = 0;
    _pendingRoomKey = null;
    _pendingKeyIndex = -1;
    _rotatingKeys = false;
    _rotateAgain = false;
    _rotateGeneration++;
    _rotateTimer?.cancel();
    _rotateTimer = null;
    _othersInvited.clear();
    _focusIdentity = '';
  }

  /// Пересобирает [CallSnapshot.participants]: кто в комнате (с mute / камерой /
  /// «говорит»), кто ещё звонит (приглашён нами), а до входа в комнату — состав
  /// из приглашения. Звонок 1-на-1 (никого не звали, в комнате один) не трогаем.
  void _syncParticipants() {
    if (!_hasActiveCall) return;
    final room = _room;
    final remote = room?.remoteParticipants.values.toList() ?? const <RemoteParticipant>[];
    final group = _snapshot.group || _invited.isNotEmpty || _othersInvited.isNotEmpty || _invitedInto.isNotEmpty || remote.length > 1;
    if (!group) return;

    final list = <CallParticipant>[];
    final seen = <String>{};
    for (final participant in remote) {
      final userID = utils.hexToBytes(participant.identity);
      if (userID.isEmpty) continue;
      seen.add(participant.identity);
      var videoOff = true;
      var screenSharing = false;
      for (final publication in participant.videoTrackPublications) {
        if (publication.source == TrackSource.camera) {
          videoOff = publication.muted;
        } else if (publication.source == TrackSource.screenShareVideo && !publication.muted) {
          screenSharing = true;
        }
      }
      list.add(
        CallParticipant(
          userID: userID,
          micMuted: participant.isMuted,
          videoOff: videoOff,
          screenSharing: screenSharing,
          speaking: participant.isSpeaking,
        ),
      );
    }
    for (final MapEntry(key: hex, value: userID) in [..._invited.entries, ..._othersInvited.entries]) {
      if (seen.add(hex)) list.add(CallParticipant(userID: userID, joined: false));
    }
    // Пока сами не в комнате — кто в звонке, знаем только из приглашения.
    if (!_roomConnected) {
      for (final userID in _invitedInto) {
        if (seen.add(_hex(userID))) list.add(CallParticipant(userID: userID));
      }
    }
    if (!listEquals(list, _snapshot.participants)) {
      _emit(_snapshot.copyWith(participants: list, mediaEpoch: _snapshot.mediaEpoch + 1));
    }
    _syncFocus();
  }

  /// Групповой звонок: на ком фокус мини-окна (PiP) — говорящий с включённой
  /// камерой, иначе тот, на ком уже фокус, если у него есть видео, иначе первый с
  /// видео, иначе говорящий / первый в комнате. Его дорожка становится
  /// [remoteVideoTrack] (её берут мини-окна iOS и Android). Не переключаемся чаще
  /// [_focusHold], пока текущий в комнате и с видео.
  void _syncFocus() {
    final room = _room;
    if (room == null || !_snapshot.group) return;
    final remote = room.remoteParticipants.values.toList();
    if (remote.isEmpty) return;

    VideoTrack? videoOf(RemoteParticipant participant) {
      for (final publication in participant.videoTrackPublications) {
        final track = publication.track;
        if (publication.source == TrackSource.camera && !publication.muted && track is VideoTrack) return track;
      }
      return null;
    }

    final speakers = room.activeSpeakers.whereType<RemoteParticipant>().toList();
    final current = remote.where((participant) => participant.identity == _focusIdentity).firstOrNull;
    final currentHasVideo = current != null && videoOf(current) != null;
    final holding = currentHasVideo && DateTime.now().difference(_focusAt) < _focusHold;

    final next = holding
        ? current
        : speakers.where((participant) => videoOf(participant) != null).firstOrNull ??
              (currentHasVideo ? current : null) ??
              remote.where((participant) => videoOf(participant) != null).firstOrNull ??
              speakers.firstOrNull ??
              current ??
              remote.first;

    final track = videoOf(next);
    final focusChanged = next.identity != _focusIdentity;
    if (focusChanged) {
      _focusIdentity = next.identity;
      _focusAt = DateTime.now();
    }
    if (!focusChanged && identical(track, _remoteVideoTrack) && (track == null) == _snapshot.remoteVideoOff) return;
    _remoteVideoTrack = track;
    _emit(
      _snapshot.copyWith(focusUserID: utils.hexToBytes(next.identity), remoteVideoOff: track == null, mediaEpoch: _snapshot.mediaEpoch + 1),
    );
  }

  /// Пригласивший сообщает остальным участникам, кто ещё звонит и чем кончилось
  /// приглашение ([_inviteTopic]).
  Future<void> _publishInvite(String hex, String state) async {
    final participant = _room?.localParticipant;
    if (participant == null || (_room?.remoteParticipants.isEmpty ?? true)) return;
    try {
      await participant.publishData(utf8.encode(jsonEncode({'u': hex, 's': state})), reliable: true, topic: _inviteTopic);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  void _onInviteEvent(List<int> data) {
    final Map<String, dynamic> event;
    try {
      event = jsonDecode(utf8.decode(data)) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final hex = event['u'] as String? ?? '';
    final userID = utils.hexToBytes(hex);
    if (userID.isEmpty || hex == _hex(auth.session.userID)) return;
    switch (event['s']) {
      case 'ring':
        final inRoom = _room?.remoteParticipants.values.any((participant) => participant.identity == hex) ?? false;
        if (!inRoom) _othersInvited[hex] = userID;
      case 'declined':
        _othersInvited.remove(hex);
        _noticeInvite(userID, CallInviteOutcome.declined);
      case 'busy':
        _othersInvited.remove(hex);
        _noticeInvite(userID, CallInviteOutcome.busy);
      case 'noAnswer':
        _othersInvited.remove(hex);
        _noticeInvite(userID, CallInviteOutcome.noAnswer);
    }
    _syncParticipants();
  }

  void _noticeInvite(List<int> userID, CallInviteOutcome outcome) {
    if (!_hasActiveCall) return;
    _emit(
      _snapshot.copyWith(
        inviteNotice: CallInviteNotice(userID: userID, outcome: outcome, seq: ++_inviteNoticeSeq),
      ),
    );
  }

  /// Видео участника группового звонка (камера включена и подписались) — для
  /// плитки сетки; `null` — показываем аватар.
  VideoTrack? remoteVideoTrackOf(List<int> userID) {
    final identity = _hex(userID);
    final participant = _room?.remoteParticipants.values.where((p) => p.identity == identity).firstOrNull;
    if (participant == null) return null;
    for (final publication in participant.videoTrackPublications) {
      if (publication.source == TrackSource.camera && !publication.muted) {
        final track = publication.track;
        if (track is VideoTrack) return track;
      }
    }
    return null;
  }

  /// Позвать [userID] в идущий звонок (тот же callId — та же комната): сервер
  /// проверит, что мы в звонке, место есть (не больше [maxParticipants]) и что
  /// адресат принимает звонки от нас, и позвонит ему как обычный входящий.
  Future<CallInviteResult> invite(List<int> userID) async {
    if (!groupCallsEnabled) return CallInviteResult.notAllowed;
    if (_room == null || !_roomConnected || !(_snapshot.status == CallStatus.active || _snapshot.status == CallStatus.outgoing)) {
      return CallInviteResult.failed;
    }
    final hex = _hex(userID);
    final inCall = _room?.remoteParticipants.values.any((participant) => participant.identity == hex) ?? false;
    if (inCall || _invited.containsKey(hex) || hex == _hex(auth.session.userID)) return CallInviteResult.already;
    if (1 + (_room?.remoteParticipants.length ?? 0) + _invited.length >= maxParticipants) return CallInviteResult.full;

    _invited[hex] = userID;
    _syncParticipants();
    return _ringInvite(_snapshot.callId, userID);
  }

  /// Звонок-приглашение уже внесённому в [_invited]: ждёт ответа
  /// [_inviteTimeout], отказ сервера убирает из «звонит».
  Future<CallInviteResult> _ringInvite(String callId, List<int> userID) async {
    final hex = _hex(userID);
    final status = await _sendRingInitiating(toUserID: userID, callId: callId, video: _snapshot.video, alive: () => _callAlive(callId));
    // Звонок уже свёрнут (снимок `ended` ещё хранит callId) или приглашённого
    // убрали из «звонит» — поздний успех ничего не заводит: таймер и публикация
    // приглашения остались бы от разобранного звонка.
    if (!_callAlive(callId)) return CallInviteResult.failed;
    if (!_invited.containsKey(hex)) {
      // Но приглашённый мог УЖЕ ВОЙТИ в комнату (ParticipantConnected снял
      // приглашение раньше ответа RPC) — это успех, а не провал: иначе
      // «no invite went through» ронял бы уже идущий разговор.
      final joined = _room?.remoteParticipants.values.any((participant) => participant.identity == hex) ?? false;
      return joined ? CallInviteResult.sent : CallInviteResult.failed;
    }
    if (status.status == APIStatus.success) {
      unawaited(_publishInvite(hex, 'ring'));
      _inviteTimers[hex] = Timer(_inviteTimeout, () {
        if (_snapshot.callId != callId || !_invited.containsKey(hex)) return;
        _settleInvite(hex);
        unawaited(_publishInvite(hex, 'noAnswer'));
        _noticeInvite(userID, CallInviteOutcome.noAnswer);
        _syncParticipants();
        // «Позвонить нескольким»: никто так и не ответил (уже вошедшие в
        // комнату держат разговор — см. [_ringInvite]).
        if (_snapshot.status == CallStatus.outgoing &&
            _invited.isEmpty &&
            !_othersRemain() &&
            (_room?.remoteParticipants.isEmpty ?? true)) {
          unawaited(hangup(reason: CallEndReason.unavailable));
        }
      });
      return CallInviteResult.sent;
    }
    _settleInvite(hex);
    _syncParticipants();
    return switch (status.statusCode) {
      StatusCode.permissionDenied => CallInviteResult.notAllowed,
      StatusCode.resourceExhausted => CallInviteResult.full,
      StatusCode.unavailable || StatusCode.deadlineExceeded => CallInviteResult.noConnection,
      _ => CallInviteResult.failed,
    };
  }

  /// E2EE группового звонка — ключ комнаты один на всех:
  /// - ключ у нас есть, у вошедшего есть публичный ключ — передаём ему ключ
  ///   комнаты, обёрнутый под его ключ ([_keyTopic]);
  /// - ключа ещё нет (нас только позвали) — ждём его от участников; у кого-то
  ///   из участников нет E2EE — звонок открытый, выключаем шифрование;
  /// - звонок открытый — ничего не делаем.
  /// Ушедшему участнику ключ меняем ([_rotateRoomKey]).
  Future<void> _applyGroupE2ee(RemoteParticipant participant, String encoded) async {
    final room = _room;
    final keyPair = _callKeyPair;
    if (room == null || keyPair == null || _snapshot.encryption == CallEncryption.unencrypted) return;
    final callId = _snapshot.callId;
    final roomKey = _roomKey;
    if (roomKey != null) {
      if (encoded.isEmpty) {
        logger.warning('call: group participant without e2ee joined an encrypted call');
        return;
      }
      // Согласованный снимок ДО await'ов: текущий ключ/индекс и pending ротации
      // (она могла уже идти). После отправки pending мог быть поглощён —
      // недостающий ключ дозылет сама ротация (повторная рассылка вошедшим).
      final currentIndex = _keyIndex;
      final pending = _pendingRoomKey;
      final pendingIndex = _pendingKeyIndex;
      try {
        await _sendRoomKey(room, participant.identity, encoded, roomKey, currentIndex);
        if (!_isOurRoom(callId, room)) return;
        _dbg('e2ee key sent');
        // Вошли в окне ротации: текущий ключ ещё старый, новый лежит в
        // pending — отправляем его вошедшему сразу, иначе он остался бы на
        // старом ключе до переключения/следующей ротации.
        if (pending != null && !listEquals(pending, roomKey)) {
          await _sendRoomKey(room, participant.identity, encoded, pending, pendingIndex);
          if (!_isOurRoom(callId, room)) return;
          _dbg('e2ee pending key sent');
        }
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
      return;
    }
    if (encoded.isEmpty) {
      logger.info('call: group participant without e2ee, media goes unencrypted');
      try {
        await room.setE2EEEnabled(false);
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
      if (_isOurRoom(callId, room)) _emit(_snapshot.copyWith(encryption: CallEncryption.unencrypted, sas: const []));
    }
  }

  /// Новый ключ комнаты (32 случайных байта) — групповой звонок начали мы.
  /// [callId] — как в [_setupCallE2ee]: свёрнутому звонку ключ не оставляем.
  Future<void> _createRoomKey({String? callId}) async {
    final keyProvider = _e2eeKeyProvider;
    if (keyProvider == null) return;
    try {
      final random = Random.secure();
      final roomKey = Uint8List.fromList(List<int>.generate(32, (_) => random.nextInt(256)));
      await keyProvider.setRawKey(roomKey);
      if (callId != null && !_callAlive(callId)) return;
      _roomKey = roomKey;
      _keyIndex = 0;
      final sas = await crypto.callKeys.deriveSas(roomKey);
      _dbg('e2ee group key created');
      if (_hasActiveCall) _emit(_snapshot.copyWith(encryption: CallEncryption.encrypted, sas: sas));
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// Ключ комнаты от участника [from]: нас позвали в шифрованный звонок или ключ
  /// сменили ([_rotateRoomKey]). Сообщение — `[индекс] + обёрнутый ключ` (старые
  /// клиенты — без индекса, индекс 0). Первый ключ ставим и сразу им шифруем
  /// (поверх попарного — если к нашему входу в комнате оставался один участник,
  /// мы могли принять звонок за 1-на-1); новый при смене — сначала ставим, а
  /// шифровать им начинаем через [_keySwitchDelay], когда он есть у всех.
  Future<void> _onGroupKey(RemoteParticipant? from, List<int> data) async {
    final keyPair = _callKeyPair;
    final keyProvider = _e2eeKeyProvider;
    final room = _room;
    final encoded = from?.attributes[_e2eeAttribute] ?? '';
    if (keyPair == null || keyProvider == null || room == null || encoded.isEmpty) return;
    final indexed = data.length == _wrappedKeyLength + 1;
    final index = indexed ? data[0] % _keyRingSize : 0;
    final wrapped = Uint8List.fromList(indexed ? data.sublist(1) : data);
    final callId = _snapshot.callId;
    try {
      final roomKey = await crypto.callKeys.unwrapRoomKey(
        keyPair: keyPair,
        remotePublicKey: base64.decode(encoded),
        callId: callId,
        wrapped: wrapped,
      );
      // После крипты поля сервиса могут принадлежать другому звонку.
      if (!_isOurRoom(callId, room)) return;
      if (index == _keyIndex && listEquals(_roomKey, roomKey)) return;
      final first = _roomKey == null;
      await keyProvider.setRawKey(roomKey, keyIndex: index);
      if (!_isOurRoom(callId, room)) return;
      _e2eePeerKey = encoded;
      if (first) {
        logger.info('call: group e2ee key received (index $index)');
        await _useRoomKey(room, callId, roomKey, index);
        return;
      }
      logger.info('call: group e2ee key rotated (index $index)');
      await Future<void>.delayed(_keySwitchDelay);
      // `ended`-снимок СОХРАНЯЕТ callId — гард «callId не сменился» проходит и
      // после teardown, и ключ прошлого звонка утёк бы в следующий. Жив ли
      // именно ЭТОТ звонок в ЭТОЙ комнате.
      if (!_isOurRoom(callId, room)) return;
      await _useRoomKey(room, callId, roomKey, index);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// Шифруем ключом [roomKey] под индексом [index]; SAS — от него.
  /// [room]/[callId] — комната-владелец операции: после await'ов сверяемся с
  /// ней, чтобы ключ и SAS прошлого звонка не уехали в следующий. Вызывающие
  /// проверяют `_callAlive`/`_isOurRoom` ДО вызова.
  Future<void> _useRoomKey(Room room, String callId, Uint8List roomKey, int index) async {
    _roomKey = roomKey;
    _keyIndex = index;
    try {
      await room.e2eeManager?.setKeyIndex(index);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
    if (!_isOurRoom(callId, room)) return;
    final sas = await crypto.callKeys.deriveSas(roomKey);
    if (!_isOurRoom(callId, room)) return;
    _dbg('e2ee key #$index');
    logger.info('call: group e2ee key #$index sas=${sas.join()}');
    _emit(_snapshot.copyWith(encryption: CallEncryption.encrypted, sas: sas));
  }

  /// Ключ [roomKey] с индексом [index] — участнику [identity], обёрнутый под его
  /// публичный ключ [encoded] (атрибут `e2ee.pub`). [room] передаёт вызывающий:
  /// после await'ов поля сервиса могут уже принадлежать другому звонку.
  Future<void> _sendRoomKey(Room room, String identity, String encoded, Uint8List roomKey, int index) async {
    final keyPair = _callKeyPair;
    if (keyPair == null) return;
    final wrapped = await crypto.callKeys.wrapRoomKey(
      keyPair: keyPair,
      remotePublicKey: base64.decode(encoded),
      callId: _snapshot.callId,
      roomKey: roomKey,
    );
    await room.localParticipant?.publishData(
      Uint8List.fromList([index, ...wrapped]),
      reliable: true,
      destinationIdentities: [identity],
      topic: _keyTopic,
    );
  }

  /// Участник ушёл из группового звонка — через секунду (несколько ушедших
  /// подряд — одна смена) меняем ключ комнаты.
  void _scheduleRotate() {
    if (!_snapshot.group || _roomKey == null || _snapshot.encryption != CallEncryption.encrypted) return;
    _rotateTimer?.cancel();
    final callId = _snapshot.callId;
    _rotateTimer = Timer(const Duration(seconds: 1), () {
      if (_snapshot.callId == callId) unawaited(_rotateRoomKey());
    });
  }

  /// Смена ключа комнаты, чтобы ушедший не мог расшифровать продолжение звонка.
  /// Меняет один — участник с наименьшим identity среди оставшихся (все считают
  /// его одинаково): новый ключ под следующим индексом кольца — каждому
  /// оставшемуся, обёрнутым под его ключ; шифровать им — через [_keySwitchDelay].
  Future<void> _rotateRoomKey() async {
    // Сериализация: индекс кольца меняется только после переключения, поэтому
    // две параллельные ротации выбрали бы ОДИН индекс для РАЗНЫХ ключей
    // (рассинхрон ключа и SAS у участников). Вторую откладываем.
    if (_rotatingKeys) {
      _rotateAgain = true;
      return;
    }
    _rotatingKeys = true;
    final generation = _rotateGeneration;
    // Вся операция привязана к конкретной комнате: после await поля сервиса
    // могут принадлежать уже следующему звонку — рассылать в чужую нельзя.
    final room = _room;
    try {
      final keyProvider = _e2eeKeyProvider;
      final local = room?.localParticipant?.identity;
      if (room == null || keyProvider == null || local == null) return;
      final remote = room.remoteParticipants.values.toList();
      if (remote.isEmpty) return;
      final identities = [local, ...remote.map((participant) => participant.identity)]..sort();
      if (identities.first != local) return;

      final callId = _snapshot.callId;
      final random = Random.secure();
      final roomKey = Uint8List.fromList(List<int>.generate(32, (_) => random.nextInt(256)));
      final index = (_keyIndex + 1) % _keyRingSize;
      // Пока не переключились (ждём [_keySwitchDelay]), текущий ключ ещё
      // старый: вошедшим в этом окне отправляем и новый (см. [_applyGroupE2ee]).
      _pendingRoomKey = roomKey;
      _pendingKeyIndex = index;
      try {
        await keyProvider.setRawKey(roomKey, keyIndex: index);
        for (final participant in remote) {
          // Комната сменилась (teardown + новый звонок) — рассылка в чужую.
          if (generation != _rotateGeneration || !identical(room, _room)) return;
          final encoded = participant.attributes[_e2eeAttribute] ?? '';
          if (encoded.isEmpty) continue;
          await _sendRoomKey(room, participant.identity, encoded, roomKey, index);
        }
        logger.info('call: group e2ee key rotated by us (index $index)');
        await Future<void>.delayed(_keySwitchDelay);
        // См. комментарий в [_onGroupKey]: гард по снимку проходит и после
        // teardown (ended сохраняет callId) — ключ прошлого звонка утёк бы в
        // следующий. Жив ли именно ЭТОТ звонок в ЭТОЙ комнате.
        if (generation != _rotateGeneration || !_isOurRoom(callId, room)) return;
        // Появившиеся за время ротации не были в initial-списке — досылаем
        // ключ им (гарантия вместо гонки с pending-путём в [_applyGroupE2ee]).
        // Снимок: итерация с await по живой map роняла бы на изменении состава.
        for (final participant in room.remoteParticipants.values.toList()) {
          // Смена владельца (новый звонок в той же комнате) — дальше ключ
          // прошлого звонка писать нельзя, включая `_useRoomKey` ниже.
          if (generation != _rotateGeneration || !identical(room, _room)) return;
          if (remote.any((element) => element.identity == participant.identity)) continue;
          final encoded = participant.attributes[_e2eeAttribute] ?? '';
          if (encoded.isEmpty) continue;
          await _sendRoomKey(room, participant.identity, encoded, roomKey, index);
        }
        if (generation != _rotateGeneration || !identical(room, _room)) return;
        await _useRoomKey(room, callId, roomKey, index);
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      } finally {
        // Свой pending/флаги стираем только в своём поколении: teardown
        // нового звонка уже всё сбросил и мог завести новые.
        if (generation == _rotateGeneration) {
          _pendingRoomKey = null;
          _pendingKeyIndex = -1;
        }
      }
    } finally {
      if (generation == _rotateGeneration) {
        _rotatingKeys = false;
        if (_rotateAgain) {
          _rotateAgain = false;
          if (_callAlive(_snapshot.callId)) unawaited(_rotateRoomKey());
        }
      }
    }
  }

  void _wireRoomEvents(EventsListener<RoomEvent> listener) {
    listener
      ..on<ParticipantConnectedEvent>((event) {
        _dbg('peer joined');
        // Собеседник вернулся после обрыва — продолжаем разговор.
        _cancelPeerGone();
        _markActive();
        _settleInvite(event.participant.identity);
        _othersInvited.remove(event.participant.identity);
        _syncParticipants();
        // Мы уже на удержании, а собеседник вошёл (пере-вошёл) только сейчас —
        // прошлое сообщение он не видел, повторяем.
        _resendHold();
        // Атрибуты из JWT приходят вместе с ParticipantInfo — раньше его дорожек.
        if (_e2eeKeyProvider != null) unawaited(_applyPeerE2ee(event.participant));
      })
      ..on<TrackSubscribedEvent>((event) {
        final track = event.track;
        // Демонстрация экрана (наша или собеседника) — не камера: сцену
        // пересчитает [_syncScreenShare] в конце обработчика.
        final screenShare = event.publication.source == TrackSource.screenShareVideo;
        if (track is VideoTrack && screenShare) {
          _dbg('remote screen');
        } else if (track is VideoTrack) {
          _remoteVideoTrack = track;
          _dbg('remote video');
          // Апгрейд аудио→видео со стороны собеседника: он включил камеру в
          // звонке, начатом как аудио. Промоутим снимок в видео, чтобы наш экран
          // показал его картинку на весь экран и поднял видео-контролы. `cameraOff`
          // выставляем по факту НАШЕЙ публикации: камера собеседника не должна
          // включать нашу — если мы свою не публиковали, она остаётся выключенной
          // (иначе фон/возврат из фона поднял бы её через resumeVideoAfterBackground,
          // а тумблер показывал бы «камера включена» при выключенной камере).
          _emit(_snapshot.copyWith(video: true, cameraOff: _localVideoTrack == null, mediaEpoch: _snapshot.mediaEpoch + 1));
        } else if (track is AudioTrack) {
          // Подписка на аудиодорожку собеседника (пере)активирует аудиодвижок
          // WebRTC, а он сбрасывает выход на разговорный (earpiece), затирая
          // динамик, выставленный один раз при коннекте ([_connectRoom]). Для
          // видеозвонка это выглядело как «громкая связь не включается сразу».
          // Переиздаём предпочтение динамика (не forced — гарнитура сохраняет
          // приоритет), как это уже делается на [toggleMic].
          unawaited(_reassertSpeakerRoute());
          // Диагностика звука: снимок сессии после (пере)запуска движка и первые
          // кадры собеседника в статистике.
          _audioDiagEvent('remote-audio');
        }
        // Подписались на аудиодорожку собеседника — считываем её начальное
        // mute-состояние. TrackMuted/Unmuted летят только ПОСЛЕ подписки (SDK
        // навешивает слушателя на трек в момент подписки), поэтому исходный мьют
        // ловим здесь, иначе индикатор не появится до первого переключения.
        _syncRemoteMic();
        _syncRemoteVideo();
        _syncParticipants();
        _syncScreenShare();
        _markActive();
      })
      ..on<TrackUnsubscribedEvent>((event) {
        if (identical(event.track, _remoteVideoTrack)) {
          _remoteVideoTrack = null;
          _emit(_snapshot.copyWith(mediaEpoch: _snapshot.mediaEpoch + 1));
        }
        _syncRemoteVideo();
        _syncParticipants();
        _syncScreenShare();
      })
      // Собеседник выключил/включил микрофон или камеру (или опубликовал дорожку
      // уже замьюченной) — отражаем состояние удалённых дорожек в снимке для
      // индикатора (аудио) и подмены рендера аватаром (видео). Свои (локальные)
      // события игнорируем — их ведут [toggleMic]/[toggleCamera].
      ..on<TrackMutedEvent>((event) {
        _syncRemoteMic();
        _syncRemoteVideo();
        _syncParticipants();
        _syncScreenShare();
      })
      ..on<TrackUnmutedEvent>((event) {
        _syncRemoteMic();
        _syncRemoteVideo();
        _syncParticipants();
        _syncScreenShare();
      })
      ..on<TrackPublishedEvent>((event) {
        _syncRemoteMic();
        _syncRemoteVideo();
        _syncParticipants();
        _syncScreenShare();
      })
      ..on<TrackUnpublishedEvent>((event) {
        _syncRemoteVideo();
        _syncParticipants();
        _syncScreenShare();
      })
      // Групповой звонок: подсветка говорящего (и фокус мини-окна).
      ..on<ActiveSpeakersChangedEvent>((event) => _syncParticipants())
      // Диагностика E2EE: нативный шифратор шлёт состояние дорожки при изменении.
      // `rx` в kMissingKey/kDecryptionFailed = «нет звука»: кадры собеседника
      // отбрасываются до декодера. Одинаковые подряд состояния не дублируем.
      ..on<TrackE2EEStateEvent>((event) {
        final key = '${event.participant is LocalParticipant ? 'tx' : 'rx'}:${event.publication.sid}';
        if (_e2eeStates[key] == event.state) return;
        _e2eeStates[key] = event.state;
        logger.info('call: e2ee $key ${event.state.name}');
      })
      // Новая своя дорожка (включили камеру после смены ключа) — её шифратор
      // LiveKit создаёт с индексом 0; переводим на текущий.
      ..on<LocalTrackPublishedEvent>((event) {
        // Наша демонстрация экрана появилась — факт публикации, не запуск.
        _syncLocalScreenShare();
        if (_keyIndex == 0) return;
        final index = _keyIndex;
        unawaited(
          Future<void>.delayed(const Duration(milliseconds: 300), () async {
            if (_keyIndex == index) await _room?.e2eeManager?.setKeyIndex(index);
          }),
        );
      })
      // Сняли публикацию (в том числе SDK — когда пользователь прекратил
      // трансляцию iOS системным интерфейсом).
      ..on<LocalTrackUnpublishedEvent>((event) => _syncLocalScreenShare())
      ..on<ParticipantConnectionQualityUpdatedEvent>((event) {
        // Индикатор показывает качество собеседника — локального участника
        // игнорируем. Обновляем только для живого звонка.
        if (event.participant is LocalParticipant || !_hasActiveCall) return;
        final quality = _mapQuality(event.connectionQuality);
        if (quality == _snapshot.quality) return;
        _emit(_snapshot.copyWith(quality: quality));
      })
      // Собеседник сообщил о (снятии) удержания — его телефон занят другим
      // звонком. См. [_holdTopic].
      ..on<DataReceivedEvent>((event) {
        if (!_hasActiveCall) return;
        // Собеседник положил трубку — завершаем сразу, не дожидаясь
        // ParticipantDisconnected и окна переподключения.
        if (event.topic == _byeTopic) {
          _dbg('peer bye');
          // Групповой звонок: ушёл один — остальные продолжают.
          if (_othersRemain(except: event.participant?.identity)) {
            _syncParticipants();
            return;
          }
          unawaited(_teardown(CallEndReason.hangup));
          return;
        }
        if (event.topic == _keyTopic) {
          unawaited(_onGroupKey(event.participant, event.data));
          return;
        }
        if (event.topic == _inviteTopic) {
          _onInviteEvent(event.data);
          return;
        }
        if (event.topic != _holdTopic) return;
        final onHold = utf8.decode(event.data, allowMalformed: true) == '1';
        logger.info('call: remote on hold=$onHold');
        if (onHold != _snapshot.remoteOnHold) _emit(_snapshot.copyWith(remoteOnHold: onHold));
      })
      ..on<ParticipantDisconnectedEvent>((event) {
        // Собеседник пропал из комнаты без «пока» ([_byeTopic]) — обрыв связи
        // (у него или наш full restart), а не отбой. Ждём возвращения.
        _dbg('peer left');
        // Групповой звонок: пока в комнате кто-то есть — убираем ушедшего и
        // меняем ключ комнаты: ушедший его знает ([_rotateRoomKey]).
        if (_room?.remoteParticipants.isNotEmpty ?? false) {
          _syncParticipants();
          _scheduleRotate();
          return;
        }
        _syncParticipants();
        _onPeerGone();
      })
      ..on<RoomReconnectingEvent>((event) {
        _dbg('reconnecting');
        // Пока нас не было, собеседник мог снять удержание — его сообщение до
        // нас не дошло. Считаем удержание снятым: если он всё ещё на другой
        // линии, состояние придёт повторно ([_holdRepeatEvery]).
        if (_hasActiveCall) _emit(_snapshot.copyWith(reconnecting: true, remoteOnHold: false));
      })
      ..on<RoomReconnectedEvent>((event) {
        _dbg('reconnected');
        if (!_hasActiveCall) return;
        _emit(_snapshot.copyWith(reconnecting: false));
        // Комната пересобрана после обрыва: демонстрации могли начаться или
        // закончиться, пока нас не было.
        _syncScreenShare();
        _syncLocalScreenShare();
        // Пока нас не было, собеседник мог пропустить смену удержания.
        _resendHold();
      })
      ..on<RoomDisconnectedEvent>((event) {
        _diag2('RoomDisconnected reason=${event.reason} _roomConnected=$_roomConnected status=${_snapshot.status}');
        // Нас отключило от SFU (сеть/сервер). Реагируем только после того, как
        // `room.connect` подтвердил подключение (`_roomConnected`). Во время
        // самой фазы подключения disconnect может прийти от выбитого дубля при
        // внутреннем реконнекте SDK — teardown тут прибил бы ещё живой connect
        // и дал бы ложный ICE-таймаут (см. [_roomConnected]).
        // SDK исчерпал попытки реконнекта (≈45 с) — связь не вернулась.
        if (_hasActiveCall && _roomConnected) {
          _dbg('room disconnected');
          _notifyCallEnded();
          _teardown(_snapshot.connectedAt != null ? CallEndReason.connectionLost : CallEndReason.failed);
        }
      });
  }

  // Пересчитывает mute-состояние микрофона собеседника по текущим аудиодорожкам
  // удалённых участников и переиздаёт снимок, если оно изменилось. Пока
  // удалённого участника нет (дозвон/соединение) — индикатора нет; после его
  // подключения микрофон считаем выключенным, когда его аудиодорожки ещё нет
  // (участник не опубликовал) — индикатор появится/исчезнет по факту публикации.
  // Для звонка 1-на-1 берём первого удалённого участника. Вызывается из событий
  // комнаты и при late-join.
  void _syncRemoteMic() {
    final room = _room;
    if (room == null) return;
    final participant = room.remoteParticipants.values.firstOrNull;
    // Пока собеседник не подключился к комнате (стадия дозвона/соединения) —
    // индикатора нет: `remoteMicMuted=false`. Иначе наш локальный mute шлёт
    // `TrackMutedEvent`, обработчик которого зовёт этот метод, а `isMuted`
    // отсутствующего участника вернул бы `true` — и на аватарке ложно
    // загоралось бы «собеседник выключил микрофон» ещё до ответа.
    // Когда участник есть, `isMuted` читает метаданные публикации (обновляются с
    // сервера всегда, даже до подписки на дорожку) и трактует отсутствие аудио
    // как «выключен».
    final muted = participant?.isMuted ?? false;
    logger.info('call: remote mic muted=$muted (participants=${room.remoteParticipants.length})');
    if (muted == _snapshot.remoteMicMuted) return;
    _emit(_snapshot.copyWith(remoteMicMuted: muted));
  }

  // Пересчитывает состояние камеры собеседника по его видеопубликации и
  // переиздаёт снимок, если оно изменилось. При выключении камеры LiveKit мьютит
  // дорожку (не отписывает), поэтому ориентируемся на `muted` публикации камеры;
  // нет публикации камеры — считаем выключенной. Без этого удалённый видел бы
  // застывший последний кадр (см. [CallSnapshot.remoteVideoOff]).
  void _syncRemoteVideo() {
    final room = _room;
    // Групповой звонок: «собеседник» — фокус мини-окна ([_syncFocus]).
    if (room == null || _snapshot.group) return;
    final participant = room.remoteParticipants.values.firstOrNull;
    var off = true;
    if (participant != null) {
      for (final publication in participant.videoTrackPublications) {
        if (publication.source == TrackSource.camera) {
          off = publication.muted;
          break;
        }
      }
    }
    if (off == _snapshot.remoteVideoOff) return;
    logger.info('call: remote video off=$off');
    _emit(_snapshot.copyWith(remoteVideoOff: off));
  }

  // ---------------------------------------------------------------------------
  // Демонстрация экрана (план 27)
  // ---------------------------------------------------------------------------

  /// Показывает ли участник экран: публикация демонстрации есть и не muted
  /// (LiveKit мьютит дорожку, а не отписывает). Метаданные приходят всегда —
  /// и до подписки.
  static bool _sharesScreen(RemoteParticipant participant) {
    for (final publication in participant.videoTrackPublications) {
      if (publication.source == TrackSource.screenShareVideo && !publication.muted) return true;
    }
    return false;
  }

  /// Кто держит сцену, когда показывают несколько: [current], пока показывает;
  /// иначе начавший показывать последним ([order] — когда участник начал,
  /// больше значит позже). `null` — демонстраций нет. Чистая, покрыта тестом.
  static String? stageSharer({required String? current, required Map<String, int> order}) {
    if (current != null && order.containsKey(current)) return current;
    String? latest;
    for (final identity in order.keys) {
      if (latest == null || order[identity]! > order[latest]!) latest = identity;
    }
    return latest;
  }

  /// Порядок «кто позже начал»: новые показывающие получают следующий номер
  /// ([seq] — последний выданный), переставшие забываются (их новая
  /// демонстрация считается заново). Чистая, покрыта тестом.
  static ({Map<String, int> order, int nextSeq}) shareOrder(Map<String, int> previous, Set<String> sharing, int seq) {
    final order = <String, int>{};
    for (final identity in sharing) {
      order[identity] = previous[identity] ?? ++seq;
    }
    return (order: order, nextSeq: seq);
  }

  // Пересчитывает сцену демонстрации по публикациям комнаты: кто показывает
  // ([CallSnapshot.screenShareUserID]) и его дорожка ([remoteScreenTrack]).
  // Зовётся из событий комнаты; ничего не издаёт, пока ничего не поменялось.
  void _syncScreenShare() {
    final room = _room;
    if (room == null || !_hasActiveCall) return;

    final remote = room.remoteParticipants.values.toList();
    final sharing = {
      for (final participant in remote)
        if (_sharesScreen(participant)) participant.identity,
    };
    final updated = shareOrder(_screenOrder, sharing, _screenSeq);
    _screenOrder
      ..clear()
      ..addAll(updated.order);
    _screenSeq = updated.nextSeq;

    final stage = stageSharer(current: _stageScreenIdentity, order: _screenOrder);
    _stageScreenIdentity = stage ?? '';
    final userID = stage == null ? const <int>[] : utils.hexToBytes(stage);

    VideoTrack? track;
    if (userID.isNotEmpty) {
      final participant = remote.where((p) => p.identity == stage).firstOrNull;
      for (final publication in participant?.videoTrackPublications ?? const <RemoteTrackPublication>[]) {
        final candidate = publication.track;
        if (publication.source == TrackSource.screenShareVideo && !publication.muted && candidate is VideoTrack) {
          track = candidate as VideoTrack;
          break;
        }
      }
    }

    final changed = !listEquals(userID, _snapshot.screenShareUserID) || !identical(track, _remoteScreenTrack);
    _remoteScreenTrack = track;
    if (!changed) return;

    logger.info('call: remote screen share ${userID.isEmpty ? 'stopped' : 'from $stage'}');
    // Демонстрация появилась — звонок теперь видео: на главном экране сцена и
    // видео-контролы, как при включении камеры собеседником.
    final appeared = userID.isNotEmpty && _snapshot.screenShareUserID.isEmpty;
    _emit(_snapshot.copyWith(screenShareUserID: userID, video: appeared ? true : null, mediaEpoch: _snapshot.mediaEpoch + 1));
  }

  // Наша демонстрация: [CallSnapshot.localScreenShare] — по факту публикации
  // дорожки. Её публикует и снимает SDK (на iOS — по событиям расширения
  // трансляции), в том числе когда пользователь прекратил показывать
  // системным интерфейсом. Публикация снимает и ожидание запуска.
  void _syncLocalScreenShare() {
    final sharing = !_screenShareStopping && localScreenTrack != null;
    if (sharing == _snapshot.localScreenShare) return;

    logger.info('call: screen share local=$sharing');
    _emit(
      _snapshot.copyWith(
        localScreenShare: sharing,
        screenSharePending: sharing ? false : null,
        // Аудиозвонок стал видео: собеседник смотрит наш экран.
        video: sharing ? true : null,
        mediaEpoch: _snapshot.mediaEpoch + 1,
      ),
    );
  }

  // Держит таймер ожидания запуска ([CallSnapshot.screenSharePending]): по
  // истечении — как «Отменить» ([stopScreenShare]). Зовётся с каждым снимком.
  void _syncScreenSharePending() {
    final pending = _snapshot.screenSharePending && !_tearingDown;
    if (pending == (_screenSharePendingTimer != null)) return;
    if (pending) {
      _screenSharePendingTimer = Timer(_screenSharePendingTimeout, () {
        _screenSharePendingTimer = null;
        if (!_snapshot.screenSharePending) return;
        logger.info('call: screen share pending timeout');
        unawaited(stopScreenShare());
      });
    } else {
      _cancelScreenSharePending();
    }
  }

  void _cancelScreenSharePending() {
    _screenSharePendingTimer?.cancel();
    _screenSharePendingTimer = null;
  }

  // Забирает уже опубликованные видеодорожки присутствующих участников (когда мы
  // подключились после них — события подписки уже прошли).
  void _adoptRemoteTracks() {
    final room = _room;
    if (room == null) return;
    _syncScreenShare();
    for (final participant in room.remoteParticipants.values) {
      for (final publication in participant.videoTrackPublications) {
        // Дорожка демонстрации ушла на сцену выше; здесь — только камера.
        final track = publication.track;
        if (track is VideoTrack && publication.source != TrackSource.screenShareVideo) {
          _remoteVideoTrack = track;
          // Собеседник вошёл в комнату с уже включённой камерой (или мы приняли
          // после апгрейда) — промоутим звонок в видео, см. TrackSubscribed.
          // `cameraOff` по факту нашей публикации — камера собеседника не включает
          // нашу.
          _emit(_snapshot.copyWith(video: true, cameraOff: _localVideoTrack == null, mediaEpoch: _snapshot.mediaEpoch + 1));
          return;
        }
      }
    }
  }

  // Запускает гудки исходящего (зациклённый ringback). Идемпотентно: повторный
  // вызов не создаёт второй проигрыватель. Ошибки проигрывания глушим — гудки
  // косметика, звонок из-за них падать не должен.
  Future<void> _startRingback() async {
    try {
      final player = _ringback ??= AudioPlayer();
      await player.setAudioContext(_ringbackAudioContext);
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(0.6);
      await player.play(AssetSource('audio/ringback.wav'));
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  // Глушит гудки. Проигрыватель не диспозим (переиспользуем на следующий звонок);
  // финальный dispose — в [dispose].
  Future<void> _stopRingback() async {
    final player = _ringback;
    if (player == null) return;
    try {
      await player.stop();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  // Проигрывает сигнал «занято» один раз (файл содержит несколько гудков и сам
  // затихает — цикл не включаем). Ошибки глушим: сигнал косметика. Вызывается из
  // [_teardown] уже после разбора звонка, поэтому переиспользует не call-сессию, а
  // собственную playback-сессию audioplayers.
  Future<void> _startBusyTone() => _playTone('audio/busy.wav', volume: 0.6);

  /// Сигнал «звонок завершён» (assets/audio/call_end.wav, два нисходящих тона
  /// ~0.4 с). Тот же плеер и контекст, что у «занято».
  Future<void> _startEndTone() => _playTone('audio/call_end.wav', volume: 0.5);

  /// Нужен ли сигнал завершения: разговор состоялся (любой исход), либо наш
  /// исходящий закончился без ответа (отклонён/недоступен/не соединилось). Не
  /// звучит на входящем без ответа (отклонили/пропустили — рингтон и так был) и
  /// на служебных исходах (блок до старта, запрет звонков).
  static bool _shouldPlayEndTone(CallEndReason reason, {required models.CallDirection? direction, required DateTime? connectedAt}) {
    switch (reason) {
      case CallEndReason.none:
      case CallEndReason.busy:
      case CallEndReason.deviceBusy:
      case CallEndReason.notAllowed:
      case CallEndReason.callsDisabled:
      // Разговор не состоялся — сигнала завершения нет.
      case CallEndReason.peerNotJoined:
      case CallEndReason.answeredElsewhere:
        return false;
      case CallEndReason.hangup:
      case CallEndReason.rejected:
      case CallEndReason.failed:
      case CallEndReason.noConnection:
      case CallEndReason.unavailable:
      case CallEndReason.connectionLost:
        return connectedAt != null || direction == models.CallDirection.outgoing;
    }
  }

  Future<void> _playTone(String asset, {required double volume}) async {
    try {
      final player = _busyTone ??= AudioPlayer();
      await player.setAudioContext(_busyToneAudioContext);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(volume);
      await player.play(AssetSource(asset));
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  // Глушит сигнал «занято». Проигрыватель не диспозим (переиспользуем); финальный
  // dispose — в [dispose].
  Future<void> _stopBusyTone() async {
    final player = _busyTone;
    if (player == null) return;
    try {
      await player.stop();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  // Сигнал удержания (план 26): сверяем нужность с текущим таймером. Зовётся с
  // каждым снимком — сигнал снимается и при пропаже собеседника, и при
  // переподключении, и при разборе звонка.
  void _syncHoldTone() {
    final needed = holdToneNeeded(_snapshot);
    if (needed == (_holdToneTimer != null)) return;
    if (needed) {
      _startHoldTone();
    } else {
      _stopHoldTone();
    }
  }

  /// Нужен ли сигнал удержания для снимка [snapshot]: только в разговоре 1-на-1.
  /// В групповом удержание не синхронизируется; при переподключении любой из
  /// сторон состояние удержания неактуально — собеседник пришлёт его заново.
  @visibleForTesting
  static bool holdToneNeeded(CallSnapshot snapshot) =>
      snapshot.status == CallStatus.active &&
      !snapshot.group &&
      snapshot.remoteOnHold &&
      !snapshot.reconnecting &&
      !snapshot.remoteReconnecting;

  void _startHoldTone() {
    _holdToneTimer = Timer(_holdToneFirst, () {
      _holdToneTimer = Timer.periodic(_holdToneEvery, (_) => unawaited(_playHoldTone()));
      unawaited(_playHoldTone());
    });
    logger.info('call: hold tone started');
  }

  void _stopHoldTone() {
    if (_holdToneTimer == null) return;
    _holdToneTimer?.cancel();
    _holdToneTimer = null;
    logger.info('call: hold tone stopped');
  }

  // Один сигнал (0,35 с). Мобильные — натив в текущую сессию звонка; ошибки
  // глушим, как у гудков: сигнал косметика, звонок из-за него падать не должен.
  Future<void> _playHoldTone() async {
    try {
      if (AppPlatform.isDesktop) {
        await holdToneDesktop();
      } else if (await _callAudioChannel.invokeMethod<bool>('playHoldTone') != true) {
        logger.warning('call: hold tone not played');
      }
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  // Десктоп: audioplayers с контекстом гудков (сессии звонка здесь нет).
  Future<void> _playHoldToneDesktop() async {
    final player = _holdTone ??= AudioPlayer();
    await player.setAudioContext(_ringbackAudioContext);
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setVolume(0.4);
    await player.play(AssetSource('audio/hold.wav'));
  }

  // Заводит таймер отмены исходящего недозвона (см. [_ringTimer]). По истечении —
  // если абонент так и не подключился (звонок ещё в статусе outgoing именно с
  // этим callId) — вешаем трубку сами. `hangup` шлёт `CALL_HANGUP` (сервер снимет
  // баннер у абонента) и делает `_teardown`. Привязка к callId защищает от гонки:
  // если пока таймер тикал начался другой звонок, старый таймер его не тронет
  // (хотя [_cancelRingTimeout] в [_teardown] и так снимает предыдущий).
  void _startRingTimeout(String callId) {
    _cancelRingTimeout();
    _ringTimer = Timer(Duration(seconds: settings.callRingTimeoutSeconds), () {
      if (_snapshot.status == CallStatus.outgoing && _snapshot.callId == callId) {
        _dbg('ring timeout — cancelling unanswered call');
        unawaited(hangup(reason: CallEndReason.unavailable));
      }
    });
  }

  void _cancelRingTimeout() {
    _ringTimer?.cancel();
    _ringTimer = null;
  }

  // Заводит бэкстоп-таймер входящего (см. [_incomingTimer]). По истечении — если
  // звонок всё ещё «звонит» (статус incoming именно с этим callId, т.е. не приняли
  // и не отменили) — локально сворачиваем: `ended` → [CallPush] снимет баннер.
  void _startIncomingTimeout(String callId) {
    _cancelIncomingTimeout();
    _incomingTimer = Timer(_incomingTimeout, () {
      if (_snapshot.status == CallStatus.incoming && _snapshot.callId == callId) {
        _dbg('incoming timeout — dismissing unanswered call');
        unawaited(_teardown(CallEndReason.none));
      }
    });
  }

  void _cancelIncomingTimeout() {
    _incomingTimer?.cancel();
    _incomingTimer = null;
  }

  // Заводит сторож перехода `connecting` → `active` (см. [_connectTimer]). По
  // истечении — если звонок всё ещё «соединяется» именно с этим callId (собеседник
  // не вошёл в комнату и отмена не пришла) — принудительно сворачиваем как failed,
  // возвращая машину звонков в idle.
  void _startConnectTimeout(String callId) {
    _cancelConnectTimeout();
    _connectTimer = Timer(_incomingTimeout, () {
      if (_hasActiveCall && _snapshot.status == CallStatus.connecting && _snapshot.callId == callId) {
        _dbg('connect timeout — peer never joined, tearing down');
        unawaited(_teardown(CallEndReason.failed));
      }
    });
  }

  void _cancelConnectTimeout() {
    _connectTimer?.cancel();
    _connectTimer = null;
  }

  // Собеседник принял наш исходящий 1-на-1: дальше ждём его в комнате, а не
  // ответа — гудки и таймер дозвона снимаются, звонок «соединяется», и за входом
  // собеседника следит [_startPeerJoinTimeout]. Раньше `CALL_ACCEPT` в статусе
  // `outgoing` ничего не делал: собеседник принять успел, а войти нет (упало
  // приложение, сбой подключения на старой сборке без отбоя) — звонящий до
  // таймаута дозвона слушал гудки и снимал звонок как неотвеченный. Дубликат
  // (второе устройство собеседника) и `CALL_ACCEPT` после начала разговора не
  // проходят по статусу; групповые звонки и «позвонить нескольким» — по адресату
  // ([_isCurrentPeer]).
  void _peerAccepted(String callId) {
    unawaited(_stopRingback());
    _cancelRingTimeout();
    _dbg('accepted');
    _emit(_snapshot.copyWith(status: CallStatus.connecting, connectAttempt: 1));
    _startPeerJoinTimeout(callId);
  }

  // Заменяет общий сторож на [_peerJoinTimeout], когда мы ждём собеседника в
  // комнате: приняли входящий и вошли, а звонящего в ней нет (см. [_connectTimer]),
  // либо собеседник принял наш исходящий ([_peerAccepted]). По истечении — звонок
  // всё ещё «соединяется» и собеседник так и не пришёл — завершаем как
  // [CallEndReason.peerNotJoined]; другой стороне уходит `CALL_HANGUP`, иначе её
  // дозвон слушает гудки до собственного таймаута. Собеседник уже в комнате, но
  // статус не стал active (медленная подписка) — остаётся общий сторож.
  // Снимается в [_markActive]/[_teardown] вместе с [_connectTimer].
  void _startPeerJoinTimeout(String callId) {
    _cancelConnectTimeout();
    _connectTimer = Timer(_peerJoinTimeout, () {
      if (!_hasActiveCall || _snapshot.callId != callId || _snapshot.status != CallStatus.connecting) return;
      if (_room?.remoteParticipants.isNotEmpty ?? false) {
        _startConnectTimeout(callId);
        return;
      }
      _dbg('peer did not join — ending call');
      _notifyCallEnded();
      unawaited(_teardown(CallEndReason.peerNotJoined));
    });
  }

  // Переводит звонок в active, если он ещё жив и не завершён.
  void _markActive() {
    if (!_hasActiveCall) return;
    if (_snapshot.status == CallStatus.active) return;
    // Абонент ответил — гудки и таймеры дозвона/соединения больше не нужны.
    unawaited(_stopRingback());
    _cancelRingTimeout();
    _cancelConnectTimeout();
    // Ставим точку отсчёта таймера разговора ровно на переход в active.
    _emit(_snapshot.copyWith(status: CallStatus.active, connectedAt: DateTime.now()));
    _dbg('active');
  }

  /// Маппит LiveKit [ConnectionQuality] в [CallQuality] для индикатора.
  /// `lost` трактуем как `poor` (соединение есть, но плохое).
  static CallQuality _mapQuality(ConnectionQuality quality) {
    switch (quality) {
      case ConnectionQuality.excellent:
        return CallQuality.excellent;
      case ConnectionQuality.good:
        return CallQuality.good;
      case ConnectionQuality.poor:
      case ConnectionQuality.lost:
        return CallQuality.poor;
      case ConnectionQuality.unknown:
        return CallQuality.unknown;
    }
  }

  Future<void> _teardown(CallEndReason reason) async {
    // Повторный вход (в т.ч. из события LiveKit, которое породил наш же
    // `room.disconnect()` ниже) — выходим, чтобы не запустить второй
    // конкурентный `pc.close()` (см. [_tearingDown]).
    if (_tearingDown) return;
    // Звонок уже разобран целиком: собеседник прислал bye, пока наш `hangup`
    // ждал публикацию, или завершили два пути одновременно. `_tearingDown`
    // уже false, `_room` пуст — это закончившийся прошлый звонок, повторный
    // проход издал бы лишний `ended`-снимок и второй раз тронул бы натив
    // (broadcast/аудиосессию).
    if (_snapshot.status == CallStatus.ended && _room == null) return;
    _tearingDown = true;

    final wasActive = _hasActiveCall;
    final remote = _snapshot.remoteUserID;
    final video = _snapshot.video;
    final callId = _snapshot.callId;
    // Данные для журнала звонков фиксируем ДО разбора: направление и момент
    // соединения (по нему считаем длительность и «отвечен ли звонок»).
    final direction = _logDirection;
    final connectedAt = _snapshot.connectedAt;

    // Разбор комнаты может бросить/зависнуть (гонка реконнекта SDK и `pc.close()`,
    // upstream livekit #1186). Что бы ни упало внутри — в `finally` мы ОБЯЗАНЫ
    // эмитнуть `ended`, назначить сброс в `idle` и снять `_tearingDown`. Иначе
    // снимок застревал бы в не-`idle` статусе, `_hasActiveCall` оставался бы
    // `true`, и клиент авто-отклонял бы (`_onRing` → «занято») все входящие до
    // перезапуска приложения — «зомби-звонок».
    try {
      // Гасим гудки исходящего (если играли) и снимаем таймеры дозвона/входящего —
      // звонок завершается/переходит дальше. Заодно глушим возможный ещё звучащий
      // сигнал «занято» от предыдущего завершения.
      unawaited(_stopRingback());
      unawaited(_stopBusyTone());
      _cancelRingTimeout();
      _cancelIncomingTimeout();
      _cancelConnectTimeout();
      _cancelScreenSharePending();
      // Watchdog активации CallKit: отменяем и инвалидируем синхронно до любого
      // await — иначе поздний тик/продолжение подняли бы сессию/движок уже
      // завершённого звонка.
      _audioWatchdogTimer?.cancel();
      _audioWatchdogTimer = null;
      _audioWatchdogGeneration++;
      _pushAcceptedActivationSeen = false;
      // iOS: трансляцию расширения заканчиваем до разбора комнаты — иначе сокет
      // закроется первым, и расширение покажет ошибку (см. [stopScreenShare]).
      await finishIosBroadcast();
      _stopHoldMonitor();
      _stopHoldTone();
      _resetGroup();
      _cancelPeerGone();

      _pushAcceptedCallId = null;
      _handlingCallId = null;
      _connectingRoom = false;
      _connectingCallId = null;
      _ringSentCallId = '';
      _roomConnected = false;
      _viaCallKit = false;
      _callKitActivatedCallId = '';
      // Звонок вёлся этим устройством и закончен: «принял» с нативного экрана по
      // нему больше не поднимет звонок (см. [_settledIncoming]).
      if (wasActive) settleIncoming(callId);

      // E2EE звонка — эфемерные ключи живут только на время звонка (forward
      // secrecy). Провайдер ключей уходит вместе с Room; здесь выбрасываем пару и
      // ссылки.
      _callKeyPair = null;
      _e2eeKeyProvider = null;
      _e2eePeerKey = null;
      _e2eeStates.clear();
      // Звонок завершён — отпускаем удержание стрима (вернётся к foreground-гейту).
      api.setCallActive(false);

      _localVideoTrack = null;
      _remoteVideoTrack = null;
      _remoteScreenTrack = null;
      _screenOrder.clear();
      _screenSeq = 0;
      _stageScreenIdentity = '';
      _screenShareStopping = false;
      // Демонстрация экрана прекращается вместе со звонком. Захват останавливаем
      // здесь же, не дожидаясь dispose комнаты (он может зависнуть — см. ниже):
      // индикатор записи экрана не должен пережить звонок. Повторный stop при
      // dispose SDK идемпотентен.
      try {
        await localScreenTrack?.stop();
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
      // Android: foreground-сервис демонстрации гаснет вместе со звонком.
      unawaited(stopScreenShareService());
      // iOS PiP: отцепляем нативный рендерер от удалённой дорожки и закрываем
      // мини-окно ДО `room.disconnect()` — рендерер не должен пережить peer
      // connection, на треке которого висит (см. [CallPipIos]).
      await CallPipIos.disable();

      // Забираем комнату синхронно (до await), чтобы повторный вход видел null.
      final room = _room;
      _room = null;
      // Статистику больше не читаем: дальше разбор peer connection.
      _traffic?.stop();
      _traffic = null;
      _audioDiag?.stop();
      _audioDiag = null;

      if (room != null) {
        // `disconnect()` — ПЕРВЫМ действием разбора, до диспоза слушателя и всего
        // прочего. Внутри `engine.disconnect()` сразу ставит `_isClosed = true`, а
        // авто-реконнект SDK стартует только при `!_isClosed` (engine.dart). Если
        // собеседник вышел, SFU может прислать LeaveRequest RECONNECT → движок лезет
        // пересоздавать ICE-транспорты параллельно нашему teardown → две гонки
        // `pc.close()` и падение на ICE-потоке (upstream livekit #1186). Ранний
        // `_isClosed` подавляет этот реконнект — окно гонки сужается до минимума.
        // Полностью баг лечится только в SDK (#1186), см. память проекта.
        try {
          await room.disconnect();
        } catch (error, stackTrace) {
          logger.handle(error, stackTrace);
        }
      }

      try {
        await _roomListener?.dispose();
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
      _roomListener = null;

      if (room != null) {
        try {
          await room.dispose();
        } catch (error, stackTrace) {
          logger.handle(error, stackTrace);
        }
      }

      // iOS без CallKit: сессию активировали мы — деактивируем нативно после того,
      // как движок остановлен (room disconnected/disposed). Иначе активная сессия
      // осталась бы висеть между звонками. На CallKit-пути деактивацией владеет
      // CallKit (`didDeactivate`), сами не трогаем.
      await _releaseManualAudioSession();

      // iOS: снимаем Now Playing (имя/аватар в шапке пикера маршрутов) —
      // независимо от CallKit-пути, т.к. метаданные ставятся на экране звонка.
      await _clearIosNowPlaying();
    } finally {
      _diag = _diag.isEmpty ? 'ended:${reason.name}' : '$_diag · ended:${reason.name}';
      _emit(CallSnapshot(status: CallStatus.ended, callId: callId, remoteUserID: remote, video: video, endReason: reason, debug: _diag));

      // Абонент занят другим звонком — проигрываем сигнал «занято». Запускаем
      // здесь, после разбора комнаты и деактивации call-аудиосессии выше, чтобы
      // сигнал звучал на собственной playback-сессии audioplayers, а не поверх
      // умирающей call-сессии. Файл затихает сам за ~3с; снимок к тому времени
      // сбросится в idle ([_scheduleIdleReset]) — это плеер не останавливает.
      if (reason == CallEndReason.busy) {
        unawaited(_startBusyTone());
      } else if (_shouldPlayEndTone(reason, direction: direction, connectedAt: connectedAt)) {
        // Короткий сигнал «звонок завершён» (как в Telegram) — на той же
        // playback-сессии, что и «занято».
        unawaited(_startEndTone());
      }

      // Пишем строку журнала звонков (сервер историю не хранит). Только для
      // реального звонка: направление известно (взведено в startCall/_onRing/
      // acceptFromPush) и есть собеседник. `_logDirection` сбрасываем, чтобы
      // повторный разбор без активного звонка (dispose) не записал фантом.
      if (direction != null && remote.isNotEmpty && callId.isNotEmpty) {
        final answered = connectedAt != null;
        final durationSeconds = answered ? DateTime.now().difference(connectedAt).inSeconds : 0;
        // Пропущенный — входящий, на который не ответили и который сами не
        // отклонили (отклонённый показываем как обычный входящий, не красным).
        // «Ответили на другом устройстве» — разговор состоялся, не пропущенный.
        final missed =
            direction == models.CallDirection.incoming &&
            !answered &&
            reason != CallEndReason.rejected &&
            reason != CallEndReason.answeredElsewhere;
        unawaited(
          _recordCallLog(
            callId: callId,
            remoteUserID: remote,
            video: video,
            direction: direction,
            missed: missed,
            durationSeconds: durationSeconds < 0 ? 0 : durationSeconds,
          ),
        );
      }
      _logDirection = null;
      // Флаг фоновой паузы камеры не должен переживать звонок: иначе на
      // следующем видеозвонке возврат из фона считал бы камеру приглушённой
      // (см. [pauseVideoForBackground]).
      _videoPausedByBackground = false;

      // `ended` — переходное состояние (краткая обратная связь на нашем экране).
      // Сбрасываем его в idle через паузу, иначе снимок «завис» бы на «завершён»
      // до следующего звонка: когда звонок прошёл целиком на локскрине/в фоне
      // (CallKit), кадры не рендерятся и pop экрана в [CallGate] мог не отработать —
      // при возврате в приложение висел бы экран «Звонок завершён». Сброс отменяет
      // сам себя, если уже стартовал новый звонок (проверка по callId).
      _scheduleIdleReset(callId);

      // Комната разобрана — повторный `pc.close()` уже невозможен; снимаем флаг,
      // чтобы следующий звонок мог завершиться.
      _tearingDown = false;
    }
  }

  /// Пишет строку журнала звонков и уведомляет подписчиков ([callLogged]). Имя
  /// собеседника берём снимком из кэша профиля (может быть пусто — тогда UI
  /// покажет «Неизвестный»); аватар в списке подтягивается «вживую» по userID.
  /// Best-effort: ошибки логируем, но звонок из-за журнала падать не должен.
  Future<void> _recordCallLog({
    required String callId,
    required List<int> remoteUserID,
    required bool video,
    required models.CallDirection direction,
    required bool missed,
    required int durationSeconds,
  }) async {
    try {
      final repositories = getIt.get<Repositories>();
      // Журнал — по аккаунту; звонок пережил выход — записывать некому.
      final ownerID = auth.session.userID;
      if (ownerID.isEmpty) return;
      var displayName = '';
      try {
        displayName = await peerDisplayName(remoteUserID);
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }

      // Чат записи (IPR-7Q82Q1): по нему бэкфиллится peer, если на устройстве
      // диалог не знал собеседника. Не нашёлся — пусто, дозаполнит sync.
      List<int>? chatID;
      try {
        chatID = (await repositories.chats.dialogByPeer(userID: ownerID, peerUserID: remoteUserID))?.chatID;
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }

      await repositories.callLogs.insert(
        ownerID: ownerID,
        chatID: chatID,
        log: models.CallLog(
          callID: callId,
          userID: Uint8List.fromList(remoteUserID),
          displayName: displayName,
          direction: direction,
          video: video,
          missed: missed,
          durationSeconds: durationSeconds,
          createdAt: DateTime.now(),
        ),
      );

      if (!_callLoggedController.isClosed) _callLoggedController.add(null);
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// Сбрасывает снимок в [CallStatus.idle] через паузу после завершения звонка,
  /// если к тому моменту всё ещё показан тот же завершённый звонок ([callId]).
  void _scheduleIdleReset(String callId) {
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (_snapshotController.isClosed) return;
      if (_snapshot.status == CallStatus.ended && _snapshot.callId == callId) {
        _emit(const CallSnapshot());
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Утилиты
  // ---------------------------------------------------------------------------

  // Собеседник пропал из комнаты без «пока». Если звонок ещё не был в разговоре
  // (дозвон/соединение) — прежнее поведение: сразу конец. Иначе показываем
  // «Собеседник переподключается…» и ждём его [_peerGraceTimeout]; вернулся
  // ([ParticipantConnectedEvent]) — продолжаем, нет — завершаем.
  void _onPeerGone() {
    if (!_hasActiveCall || _tearingDown) return;
    if (_snapshot.status != CallStatus.active) {
      _notifyCallEnded();
      unawaited(_teardown(CallEndReason.hangup));
      return;
    }
    if (_peerGoneTimer != null) return;
    final callId = _snapshot.callId;
    // Удержание собеседника больше не актуально — вернётся, пришлёт заново.
    _emit(_snapshot.copyWith(remoteReconnecting: true, remoteOnHold: false));
    _peerGoneTimer = Timer(_peerGraceTimeout, () {
      _peerGoneTimer = null;
      if (!_hasActiveCall || _snapshot.callId != callId) return;
      if (_room?.remoteParticipants.isNotEmpty ?? false) {
        _emit(_snapshot.copyWith(remoteReconnecting: false));
        return;
      }
      _dbg('peer did not return');
      _notifyCallEnded();
      unawaited(_teardown(CallEndReason.connectionLost));
    });
  }

  void _cancelPeerGone() {
    _peerGoneTimer?.cancel();
    _peerGoneTimer = null;
    if (_hasActiveCall && _snapshot.remoteReconnecting) _emit(_snapshot.copyWith(remoteReconnecting: false));
  }

  Future<void> _publishBye() async {
    final participant = _room?.localParticipant;
    if (participant == null || !_roomConnected) return;
    try {
      await participant.publishData(utf8.encode('1'), reliable: true, topic: _byeTopic).timeout(const Duration(milliseconds: 500));
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    }
  }

  /// CallKit сменил удержание нашего звонка (см. lib/call_push.dart) — сверяем
  /// состояние сразу, не дожидаясь следующего тика опроса.
  void onSystemHold() {
    if (_holdTimer != null) unawaited(_checkHold());
  }

  /// После обрыва (нашего или собеседника) отправленное удержание больше не
  /// считается доставшим: собеседник мог пропустить и «на другой линии», и его
  /// снятие (вернувшись, он сбрасывает плашку сам). Шлём заново сразу, а не
  /// вышло (связь ещё не вернулась) — повторит ближайший тик: [_holdAnnounced]
  /// не сходится с [_localOnHold].
  void _resendHold() {
    if (_localOnHold || _holdAnnounced == true) unawaited(_publishHold(_localOnHold));
  }

  void _startHoldMonitor() {
    _stopHoldMonitor();
    _holdTimer = Timer.periodic(_holdPollInterval, (_) => unawaited(_checkHold()));
  }

  void _stopHoldMonitor() {
    _holdTimer?.cancel();
    _holdTimer = null;
    _holdGeneration++;
    _holdCheckInFlight = false;
    _holdTicks = 0;
    _localOnHold = false;
    _holdAnnounced = null;
    _holdSendFailed = false;
  }

  // Один тик опроса удержания: сверяем занятость телефона другим звонком с
  // последним отправленным состоянием и при смене шлём его собеседнику.
  Future<void> _checkHold() async {
    if (_holdCheckInFlight || !_roomConnected || !Platform.isIOS && !Platform.isAndroid) return;
    _holdCheckInFlight = true;
    final token = ++_holdCheckToken;
    final generation = _holdGeneration;
    final callId = _snapshot.callId;
    bool alive() => token == _holdCheckToken && generation == _holdGeneration && _holdTimer != null && callId == _snapshot.callId;
    try {
      final onHold =
          await _systemCallChannel.invokeMethod<bool>('isOnOtherCall', {
            // Свои CallKit-звонки — не «другой»: не только текущий, но и
            // завершаемые входящие (см. [holdExclude]).
            'exclude': holdExclude(callId, _settledIncoming.keys),
            // iOS: звонящий (ещё не отвеченный) сотовый уже прерывает нашу
            // аудиосессию, если звонок идёт мимо CallKit; при CallKit-звонке
            // звук прерывается только при ответе (а он у нас = завершение
            // нашего, supportsHolding=false), поэтому ringing там не считаем.
            'includeRinging': !_viaCallKit,
          }) ??
          false;
      // Звонок мог смениться/завершиться, пока ждали ответа канала.
      if (!alive()) return;
      _holdTicks++;
      final changed = onHold != _localOnHold;
      if (changed) {
        _localOnHold = onHold;
        logger.info('call: local on hold=$onHold');
        _emit(_snapshot.copyWith(localOnHold: onHold));
      }
      if (holdNeedsPublish(onHold: onHold, changed: changed, announced: _holdAnnounced, tick: _holdTicks)) {
        await _publishHold(onHold);
        // Отправка ждёт до 2 с — состояние могло смениться, пока она шла.
        if (!alive()) return;
      }
      // Другой звонок закончился — возвращаем себе звук. iOS без CallKit: после
      // прерывания сессия могла остаться неактивной, поднимаем её заново (отказ
      // уже активной глушим, см. [_reactivateIosAudioSession]) и переиздаём
      // динамик.
      if (changed && !onHold) {
        if (_iosManualAudioSession) await _reactivateIosAudioSession();
        if (!alive()) return;
        // CallKit-звонок мог остаться на удержании после чужого звонка (iOS не
        // всегда снимает его сам) — просим снять. Уже снятый — no-op у плагина.
        // Звук поднимется по didActivate → ToggleAudioSession.
        if (Platform.isIOS && _viaCallKit) {
          await FlutterCallkitIncoming.holdCall(callId, isOnHold: false);
          // IPR-7Q82Q1: если активация CallKit так и не пришла (push-accept при
          // живом приложении), микрофон после удержания всё ещё мёртв —
          // перезапускаем watchdog коротким таймером всегда: он сам уходит,
          // если ввод сессии уже есть (синтетический cold-start restore движок
          // включает, но сессию не активирует — решает сэмпл ввода).
          if (!alive()) return;
          _audioWatchdogTimer?.cancel();
          _audioWatchdogTimer = Timer(const Duration(seconds: 1), () => unawaited(_callKitActivationWatchdog(callId)));
        }
        await _reassertSpeakerRoute();
      }
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
    } finally {
      // Слот освобождаем только своей проверке: устаревшая (звонок сменился)
      // не должна открыть его во время уже идущей следующей.
      if (token == _holdCheckToken) _holdCheckInFlight = false;
    }
  }

  /// Отправлять ли состояние удержания в этом тике: при смене; пока прошлое
  /// отправление не ушло ([announced] — что уже дошло, null — ничего); а на
  /// удержании — ещё и раз в [_holdRepeatEvery] тиков (состояние могло
  /// потеряться на обрыве).
  @visibleForTesting
  static bool holdNeedsPublish({required bool onHold, required bool changed, required bool? announced, required int tick}) =>
      changed || onHold != (announced ?? false) || onHold && tick % _holdRepeatEvery == 0;

  /// UUID своих CallKit-звонков, которые монитор удержания ([_checkHold]) не
  /// должен считать чужими: текущий и входящие, которые баннер показывает или
  /// только что снял ([_settledIncoming]). Второй входящий Iperon во время
  /// разговора отклоняется как «занято», но его CallKit-баннер живёт ещё доли
  /// секунды — без исключения тик опроса принимал его за чужой звонок, и
  /// собеседнику мигало «на другой линии» (IPR-Y0YCXQ). Натив сравнивает UUID в
  /// нижнем регистре — приводим и наши.
  @visibleForTesting
  static List<String> holdExclude(String callId, Iterable<String> settledIncoming) {
    final exclude = {callId.toLowerCase(), for (final id in settledIncoming) id.toLowerCase()};
    return exclude.where((id) => id.isNotEmpty).toList();
  }

  /// Возвращает себе аудиосессию после чужого звонка (путь без CallKit). Отказ
  /// активации — не сбой: сессию могли и не забирать (короткое удержание), либо
  /// приложение в этот момент свёрнуто. Пишем warning, а не exception: такой
  /// отчёт в Crashlytics ничего не рассказывает.
  Future<void> _reactivateIosAudioSession() async {
    try {
      await _setIosAudioSessionActive(true);
    } on PlatformException catch (error) {
      logger.warning('call: audio session re-activation after hold failed (${error.code})');
    }
  }

  /// Шлёт состояние удержания собеседнику и запоминает отправленное
  /// ([_holdAnnounced]); false — не ушло, повторит следующий тик
  /// ([holdNeedsPublish]). Без связи не шлём: SDK дожидается переподключения —
  /// монитор удержания за ним не стоит, надёжнее повторить самому, когда связь
  /// вернётся. Первая ошибка уходит в журнал ошибок, повторы (за обрыв их будет
  /// десяток) — в debug.
  Future<bool> _publishHold(bool onHold) async {
    final room = _room;
    final participant = room?.localParticipant;
    if (room == null || participant == null || room.connectionState != ConnectionState.connected) return false;
    // Отправка ждёт до 2 с и может пережить звонок: записи в состояние
    // монитора (`_holdAnnounced`/`_holdSendFailed`) валидны только в своей
    // комнате — иначе они испортят данные нового звонка.
    final callId = _snapshot.callId;
    try {
      await participant.publishData(utf8.encode(onHold ? '1' : '0'), reliable: true, topic: _holdTopic).timeout(const Duration(seconds: 2));
      if (!_isOurRoom(callId, room)) return false;
      _holdAnnounced = onHold;
      _holdSendFailed = false;
      return true;
    } on TimeoutException {
      logger.debug('call: hold state send timed out');
      return false;
    } catch (error, stackTrace) {
      if (!_isOurRoom(callId, room)) return false;
      if (_holdSendFailed) {
        logger.debug('call: hold state send failed again');
      } else {
        _holdSendFailed = true;
        logger.handle(error, stackTrace);
      }
      return false;
    }
  }

  /// Занят ли телефон ДРУГИМ системным звонком — сотовым (GSM/VoLTE) или чужим
  /// VoIP-приложением. Занятость СВОИМ in-app-звонком сюда не входит (её знает
  /// [_hasActiveCall]). Платформенно:
  ///  - iOS: `CXCallObserver` (CallKit); собственный CallKit-звонок исключаем по
  ///    [excludeCallId] (его UUID == callId).
  ///  - Android: `AudioManager.getMode()` без разрешений (см. MainActivity);
  ///    [excludeCallId] там не нужен — свой звонок в окно проверки не попадает.
  /// На прочих платформах и при отсутствии канала — false, чтобы не ломать звонки.
  Future<bool> _systemBusyByOtherCall({String? excludeCallId}) async {
    if (!Platform.isIOS && !Platform.isAndroid) return false;
    try {
      // Натив сравнивает UUID в нижнем регистре.
      final exclude = excludeCallId != null ? <String>[excludeCallId.toLowerCase()] : const <String>[];
      final busy = await _systemCallChannel.invokeMethod<bool>('hasActiveExternalCall', {'exclude': exclude});
      return busy ?? false;
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      return false;
    }
  }

  /// Отправляет управляющий сигнал звонка (`CALL_HANGUP`, `CALL_REJECT`,
  /// `CALL_ACCEPT`) unary-вызовом с подтверждением сервера (см.
  /// [_deliverSignal]) — не ждёт доставки: отбой и отказ завершаются сразу.
  ///
  /// Через стрим сигнал терялся, когда тот молчал на «осиротевшем» сокете
  /// (IPR-QBWFCD: отбой 12:11:19 не дошёл, собеседник слушал гудки). Сервер
  /// обрабатывает unary-сигнал тем же обработчиком, что и сигнал из стрима.
  ///
  /// Один сигнал на звонок: повтор того же сигнала тому же адресату за
  /// [_recentSignalTtl] отбрасывается. `CALL_HANGUP` шлют и `hangup`, и
  /// `_notifyCallEnded` (ушёл из комнаты), и `CallPush` по нативному `ENDED`, и
  /// пока разбор не издал `ended`, второй проход уходил следом; «занято» шлют
  /// `_onRing` (звонок по стриму) и [rejectBusy] (тот же звонок по push). Серверу
  /// повтор безвреден, но каждый рассылает лишние cancel-пуши. Новое приглашение
  /// того же звонка дедуп сбрасывает ([_onRing]): повторный отказ после
  /// повторного приглашения — не дубль.
  void _sendRing(MessageType type, {required List<int> toUserID, required String callId, required bool video, bool busy = false}) {
    final key = '$type:$callId:${_hex(toUserID)}';
    if (!_remember(_recentSignals, key, _recentSignalTtl)) {
      logger.info('call: duplicate $type for $callId skipped');
      return;
    }
    // fromUserID проставит сервер из сессии — здесь не заполняем.
    _deliverSignal(type, CallRing(callId: callId, toUserID: Uint8List.fromList(toUserID), video: video, busy: busy).writeToBuffer());
  }

  // ---------------------------------------------------------------------------
  // Прогрев сигнального соединения LiveKit (см. [prewarmSignal]).
  // ---------------------------------------------------------------------------

  // Файл в кэше приложения с последним wss-адресом SFU из ответа CALL_TOKEN.
  // Кэш, а не БД: потеря файла безвредна (прогрев просто не случится до
  // первого звонка), а схемы миграций ради одной строки нет. Устройство-шир —
  // вне AccountScope, где temporary directory и живёт.
  static const _livekitUrlCacheName = 'livekit_url';

  // Повторный прогрев в течение этого окна не нужен: соединение уже тёплое
  // (пуш-повторы, второй входящий на мультидевайсе).
  static const _prewarmWindow = Duration(minutes: 1);
  static DateTime? _prewarmedAt;

  /// Греет сетевой путь до SFU при приёме входящего (вызывается из [CallPush]
  /// ПОСЛЕ показа системного баннера, fire-and-forget): первый TCP/TLS-коннект
  /// после холодного пробуждения приложения часто чёрной дырой умирает в сети
  /// (радио спит) — а второй проходит мгновенно. Прогрев выполняет «первое
  /// соединение» заранее, чтобы к тапу «принять» путь был тёплым; сам по себе
  /// он НЕ даёт готовый сокет — `room.connect` открывает свой, и ретраи
  /// (см. [_connectRoom]) остаются страховкой. Ответ сервера не важен — важен
  /// сам коннект. Ошибки глотаются: не прогрелись — тот же fallback.
  static Future<void> prewarmSignal() async {
    if (!Platform.isIOS && !Platform.isAndroid) return;
    final now = DateTime.now();
    final last = _prewarmedAt;
    if (last != null && now.difference(last) < _prewarmWindow) return;
    _prewarmedAt = now;
    try {
      final url = await _readCachedLiveKitUrl();
      if (url == null || url.isEmpty) return;
      final httpUrl = url.replaceFirst('wss://', 'https://').replaceFirst('ws://', 'http://');
      final uri = Uri.parse(httpUrl);
      // Реальный путь входа сигнала (401 без токена — нормально: важен TLS).
      final target = Uri(scheme: uri.scheme, host: uri.host, port: uri.hasPort ? uri.port : null, path: '/rtc/validate');
      final client = HttpClient();
      try {
        client.connectionTimeout = const Duration(seconds: 5);
        final request = await client.openUrl('HEAD', target);
        await request.close().timeout(const Duration(seconds: 5));
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      // Прогрев косметика — в лог не шумим: падение прогрева ничего не ломает.
    }
  }

  static Future<void> _cacheLiveKitUrl(String url) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, _livekitUrlCacheName));
      await file.writeAsString(url, flush: true);
    } catch (_) {
      // Кэш косметика — нет файла, нет прогрева.
    }
  }

  static Future<String?> _readCachedLiveKitUrl() async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, _livekitUrlCacheName));
      return await file.exists() ? await file.readAsString() : null;
    } catch (_) {
      return null;
    }
  }

  /// Доставляет сигнал звонка unary-вызовом: дедлайн [_signalTimeout]; транспортная
  /// ошибка — пересоздание канала и один повтор по новому соединению (см.
  /// [API.resetConnection]). Не бросается: ошибки в лог.
  void _deliverSignal(MessageType type, Uint8List payload) {
    unawaited(() async {
      try {
        final status = await _sendWithFreshRetry(type, payload);
        if (status.status != APIStatus.success) logger.warning('call: $type not delivered ($status)');
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
    }());
  }

  /// Unary-вызов сигналинга с дедлайном [_signalTimeout] и одним повтором после
  /// [API.resetConnection], если первая попытка упала на транспорте: дедлайн,
  /// `unavailable` или `unknown` означают, что соединение могло «осиротеть» —
  /// сеть уже работает, а сокет не закрылся (в IPR-QBWFCD `CALL_TOKEN` ушёл по
  /// такому и ждал 30 с, когда свежий запрос проходил за полсекунды). Повтор по
  /// тому же каналу бесполезен — он то же соединение и есть. С [alive] повтор
  /// только пока условие выполняется: инициирующий RING будит абонента, и
  /// будить некого, если звонок уже свернули; отбой же повторяем всегда.
  Future<APICallStatus> _sendWithFreshRetry(MessageType type, Uint8List payload, {bool Function()? alive}) async {
    final first = await api.unaryEncoded(type, payload, timeout: _signalTimeout);
    if (!API.isTransportFailure(first)) return first;
    if (alive != null && !alive()) {
      logger.info('call: $type not retried — the call is over ($first)');
      return first;
    }
    logger.info('call: $type failed on transport ($first) — resetting connection, retrying');
    await api.resetConnection();
    // Пересоздание канала — тоже await: звонок могли свернуть и за него.
    if (alive != null && !alive()) {
      logger.info('call: $type not sent after reset — the call is over');
      return first;
    }
    return api.unaryEncoded(type, payload, timeout: _signalTimeout);
  }

  /// Токен комнаты (`CALL_TOKEN`): как [_sendWithFreshRetry], но с дедлайном
  /// [_tokenTimeout] и телом ответа. Свёрнутому звонку канал не пересоздаём:
  /// сброс общего соединения прервал бы стрим приложения — в том числе во
  /// время следующего звонка.
  Future<(APICallStatus, Uint8List?)> _requestCallToken(Uint8List payload, {required bool Function() alive}) async {
    const type = MessageType.CALL_TOKEN;
    final (firstStatus, firstPayload) = await api.unaryEncodedWithResponse(type, payload, timeout: _tokenTimeout);
    if (!API.isTransportFailure(firstStatus)) return (firstStatus, firstPayload);
    if (!alive()) {
      logger.info('call: token not retried — the call is over ($firstStatus)');
      return (firstStatus, firstPayload);
    }
    logger.info('call: token failed on transport ($firstStatus) — resetting connection, retrying');
    await api.resetConnection();
    if (!alive()) {
      logger.info('call: token not requested after reset — the call is over');
      return (firstStatus, firstPayload);
    }
    return api.unaryEncodedWithResponse(type, payload, timeout: _tokenTimeout);
  }

  /// Инициирующий CALL_RING (unary) — возвращает статус вызова, чтобы поймать
  /// отказ сервера (гейт звонков — PermissionDenied). В отличие от [_sendRing],
  /// здесь важен ответ сервера. Доставка та же: дедлайн, при транспортной ошибке
  /// — новое соединение и один повтор, пока звонок жив ([alive]).
  Future<APICallStatus> _sendRingInitiating({
    required List<int> toUserID,
    required String callId,
    required bool video,
    required bool Function() alive,
  }) {
    final ring = CallRing(callId: callId, toUserID: Uint8List.fromList(toUserID), video: video);
    // fromUserID проставит сервер из сессии — здесь не заполняем.
    return _sendWithFreshRetry(MessageType.CALL_RING, ring.writeToBuffer(), alive: alive);
  }

  // Совпадает ли сигнал с текущим звонком: тот же callId и тот же собеседник.
  bool _isCurrentPeer(String callId, List<int> from) {
    return _snapshot.callId == callId && listEquals(_snapshot.remoteUserID, from);
  }

  /// Ведёт ли ЭТО устройство сам звонок [callId] (мы его инициировали или
  /// приняли) — тогда управляющие сигналы мультидевайса (CALL_ACCEPT «принято на
  /// другом устройстве» и т.п.) не должны гасить наш собственный активный звонок.
  /// `_handlingCallId` ставится синхронно в [accept]/[startCall] ещё до смены
  /// статуса, поэтому проверяем и его, и текущий не-терминальный статус.
  bool _isHandling(String callId) {
    if (_handlingCallId == callId) return true;
    if (_snapshot.callId != callId) return false;
    return _snapshot.status == CallStatus.connecting || _snapshot.status == CallStatus.active;
  }

  /// Просит [CallPush] снять нативный баннер входящего по [callId], даже если
  /// снимок этого isolate'а звонок не отражает (баннер поднят фоновым isolate'ом
  /// из FCM). No-op, если баннера нет.
  void _dismissIncoming(String callId) {
    if (callId.isEmpty) return;
    if (!_incomingDismissController.isClosed) _incomingDismissController.add(callId);
  }

  // callId обязан быть валидным UUID: на iOS flutter_callkit_incoming кладёт его
  // прямо в CallKit как `CXProvider` UUID, и при невалидной строке молча НЕ
  // репортит входящий (`reportNewIncomingCall` не вызывается) — баннер входящего
  // звонка не показывается вовсе. Прежний `<micros>-[#hash]` этому не
  // удовлетворял. Заодно это имя комнаты LiveKit. Генерируем UUID v4 из
  // криптослучайных байт, без внешнего пакета (`uuid` — лишь транзитивная зависимость).
  String _generateCallId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // версия 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // вариант 10xx
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).toList();
    return '${hex.sublist(0, 4).join()}-${hex.sublist(4, 6).join()}-'
        '${hex.sublist(6, 8).join()}-${hex.sublist(8, 10).join()}-'
        '${hex.sublist(10, 16).join()}';
  }

  Future<void> dispose() async {
    if (Platform.isAndroid) _screenShareChannel.setMethodCallHandler(null);
    if (Platform.isIOS) BroadcastManager().removeListener(_onIosBroadcastChanged);
    // Натив держит колбэк на жизнь процесса: оставленный «стрелкой» он держал
    // бы ссылку на старый инстанс сервиса.
    CallPipIos.onCameraInterrupted = null;
    for (final sub in _signalSubs) {
      await sub.cancel();
    }
    _signalSubs.clear();
    await _teardown(CallEndReason.none);
    await _ringback?.dispose();
    _ringback = null;
    await _busyTone?.dispose();
    _busyTone = null;
    await _holdTone?.dispose();
    _holdTone = null;
    await _snapshotController.close();
    await _focusController.close();
    await _incomingRingController.close();
    await _incomingDismissController.close();
    await _callLoggedController.close();
  }
}
