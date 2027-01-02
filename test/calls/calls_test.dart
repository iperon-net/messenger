import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' show DesktopCapturerSource, SourceType, ThumbnailSize;
import 'package:grpc/grpc.dart' show StatusCode;
import 'package:messenger/api.dart';
import 'package:messenger/auth.dart';
import 'package:messenger/calls.dart';
import 'package:messenger/crypto.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/protobuf/protos/call_v1.pb.dart';
import 'package:messenger/protobuf/protos/v1.pb.dart' show MessageType;
import 'package:messenger/repositories/repositories.dart';
import 'package:messenger/settings.dart';
import 'package:messenger/utils.dart';

import '../support/fake_api.dart';

// Транспортная ошибка unary-вызова (`unavailable`): соединение могло
// «осиротеть», клиент пересоздаёт канал и повторяет один раз.
const _transportError = APICallStatus(status: APIStatus.error, statusCode: StatusCode.unavailable, error: 'unavailable');
// Ответ сервера, не связанный с транспортом (`internal`): повтор бессмыслен.
const _serverError = APICallStatus(status: APIStatus.error, statusCode: StatusCode.internal, error: 'test');
const _okStatus = APICallStatus(status: APIStatus.success, statusCode: 0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final me = List<int>.filled(12, 1);
  final peer = List<int>.filled(12, 2);
  final other = List<int>.filled(12, 3);
  const callID = '0f4ba7a4-46bd-4f24-9ea4-1e483cb01c74';

  late CallsFakeApi api;
  late FakeUtils utils;
  late FakeCallLogs callLogs;
  late Calls calls;

  const audioChannels = [MethodChannel('xyz.luan/audioplayers'), MethodChannel('xyz.luan/audioplayers.global')];

  setUp(() async {
    for (final channel in audioChannels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (_) async => null);
    }
    api = CallsFakeApi();
    utils = FakeUtils();
    callLogs = FakeCallLogs();
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    getIt.registerSingleton<API>(api);
    getIt.registerSingleton<Auth>(FakeAuth(models.Session(userID: me)));
    getIt.registerSingleton<Settings>(FakeSettings());
    getIt.registerSingleton<Utils>(utils);
    getIt.registerSingleton<Crypto>(FakeCrypto());
    getIt.registerSingleton<Repositories>(FakeRepositories(callLogs));
    calls = Calls();
  });

  tearDown(() async {
    await calls.dispose();
    await api.dispose();
    await getIt.reset();
  });

  CallRing ring({String id = callID, List<int>? from, bool video = false, bool busy = false}) =>
      CallRing(callId: id, fromUserID: from ?? peer, video: video, busy: busy);

  Future<void> receive(MessageType type, CallRing message) async {
    api.emitMessage(type, message.writeToBuffer());
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  // Сигналы уходят unary в фоне, не дожидаясь доставки, — даём им дойти.
  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

  Iterable<MessageType> sentTypes() => api.unaryCalls.map((call) => call.type);
  Iterable<MessageType> tokenCalls() => sentTypes().where((type) => type == MessageType.CALL_TOKEN);

  test('исходящий без сети завершается noConnection и пишется в локальный журнал', () async {
    await calls.startCall(toUserID: peer, video: true);

    expect(calls.snapshot.status, CallStatus.ended);
    expect(calls.snapshot.endReason, CallEndReason.noConnection);
    expect(calls.snapshot.remoteUserID, peer);
    expect(calls.snapshot.video, isTrue);
    expect(calls.snapshot.callId, matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(api.unaryCalls, isEmpty);
    expect(api.sentMessages, isEmpty);
    await Future<void>.delayed(Duration.zero);
    expect(callLogs.logs, hasLength(1));
    expect(callLogs.logs.single.direction, models.CallDirection.outgoing);
    expect(callLogs.logs.single.missed, isFalse);
    expect(callLogs.logs.single.durationSeconds, 0);
  });

  test('входящий RING создаёт снимок и одно системное уведомление, дубль игнорируется', () async {
    final rings = <CallSnapshot>[];
    final sub = calls.incomingRings.listen(rings.add);

    await receive(MessageType.CALL_RING, ring(video: true));
    await receive(MessageType.CALL_RING, ring(video: true));

    expect(calls.snapshot.status, CallStatus.incoming);
    expect(calls.snapshot.callId, callID);
    expect(calls.snapshot.remoteUserID, peer);
    expect(calls.snapshot.video, isTrue);
    expect(calls.snapshot.speakerOn, isTrue);
    expect(calls.hasActiveCall, isTrue);
    expect(rings, hasLength(1));
    expect(api.unaryCalls, isEmpty);
    await sub.cancel();
  });

  test('второй входящий во время звонка получает busy, текущий не меняется', () async {
    await receive(MessageType.CALL_RING, ring());
    await receive(MessageType.CALL_RING, ring(id: 'second', from: other, video: true));

    expect(calls.snapshot.callId, callID);
    expect(calls.snapshot.remoteUserID, peer);
    expect(calls.snapshot.video, isFalse);
    expect(api.sentMessages, isEmpty);
    expect(sentTypes(), [MessageType.CALL_REJECT]);
    final rejection = CallRing.fromBuffer(api.unaryCalls.single.payload);
    expect(rejection.callId, 'second');
    expect(rejection.toUserID, other);
    expect(rejection.busy, isTrue);
  });

  test('reject отправляет CALL_REJECT и сохраняет отклонённый, не пропущенный вызов', () async {
    await receive(MessageType.CALL_RING, ring());

    await calls.reject();
    await settle();

    expect(calls.snapshot.status, CallStatus.ended);
    expect(calls.snapshot.endReason, CallEndReason.rejected);
    expect(api.sentMessages, isEmpty);
    expect(sentTypes(), [MessageType.CALL_REJECT]);
    expect(CallRing.fromBuffer(api.unaryCalls.single.payload).toUserID, peer);
    expect(api.callActive, [false]);
    expect(callLogs.logs.single.direction, models.CallDirection.incoming);
    expect(callLogs.logs.single.missed, isFalse);
  });

  test('hangup отправляет CALL_HANGUP и помечает неотвеченный входящий пропущенным', () async {
    await receive(MessageType.CALL_RING, ring());

    await calls.hangup();
    await settle();

    expect(calls.snapshot.endReason, CallEndReason.hangup);
    expect(api.sentMessages, isEmpty);
    expect(sentTypes(), [MessageType.CALL_HANGUP]);
    expect(CallRing.fromBuffer(api.unaryCalls.single.payload).callId, callID);
    expect(callLogs.logs.single.missed, isTrue);
  });

  test('удалённый HANGUP завершает входящий без ответного сигнала', () async {
    await receive(MessageType.CALL_RING, ring());

    await receive(MessageType.CALL_HANGUP, ring());

    expect(calls.snapshot.status, CallStatus.ended);
    expect(calls.snapshot.endReason, CallEndReason.hangup);
    expect(api.sentMessages, isEmpty);
    expect(api.unaryCalls, isEmpty);
  });

  test('сигнал чужого callId не затрагивает текущий входящий', () async {
    await receive(MessageType.CALL_RING, ring());

    await receive(MessageType.CALL_REJECT, ring(id: 'other-call'));

    expect(calls.snapshot.status, CallStatus.incoming);
    expect(calls.snapshot.callId, callID);
    expect(api.unaryCalls, isEmpty);
  });

  test('CALL_ACCEPT с другого устройства завершает локальный входящий', () async {
    await receive(MessageType.CALL_RING, ring());

    await receive(MessageType.CALL_ACCEPT, ring(from: me));

    expect(calls.snapshot.status, CallStatus.ended);
    // Разговор состоялся на другом устройстве — не «пропущенный».
    expect(calls.snapshot.endReason, CallEndReason.answeredElsewhere);
    expect(api.unaryCalls, isEmpty);
    expect(callLogs.logs.single.missed, isFalse);
  });

  test('CALL_ACCEPT без локального снимка снимает нативный баннер по callId', () async {
    final dismissed = <String>[];
    final sub = calls.incomingDismiss.listen(dismissed.add);

    await receive(MessageType.CALL_ACCEPT, ring(from: me));

    expect(calls.snapshot.status, CallStatus.idle);
    expect(dismissed, [callID]);
    expect(calls.isSettledIncoming(callID), isTrue);
    await sub.cancel();
  });

  test('повреждённый сигнал не меняет состояние', () async {
    api.emitMessage(MessageType.CALL_RING, [0xff, 0xff]);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(calls.snapshot.status, CallStatus.idle);
    expect(api.unaryCalls, isEmpty);
  });

  test('rejectFromPush без локального входящего отправляет CALL_REJECT unary', () async {
    await calls.rejectFromPush(callID, peer);
    await settle();

    expect(api.sentMessages, isEmpty);
    expect(sentTypes(), [MessageType.CALL_REJECT]);
    final rejection = CallRing.fromBuffer(api.unaryCalls.single.payload);
    expect(rejection.callId, callID);
    expect(rejection.toUserID, peer);
    expect(rejection.busy, isFalse);
    expect(calls.snapshot.status, CallStatus.idle);
    expect(api.unaryTimeouts, [const Duration(seconds: 5)]);
  });

  test('endIncomingFromNative завершает только совпавший входящий', () async {
    await receive(MessageType.CALL_RING, ring());

    await calls.endIncomingFromNative('other-call');
    expect(calls.snapshot.status, CallStatus.incoming);

    await calls.endIncomingFromNative(callID);
    expect(calls.snapshot.status, CallStatus.ended);
    expect(calls.snapshot.endReason, CallEndReason.none);
    expect(api.unaryCalls, isEmpty);
  });

  test('ошибка CALL_TOKEN после accept завершает звонок failed, освобождает API и ставит в известность звонящего', () async {
    await receive(MessageType.CALL_RING, ring());

    await calls.accept();
    await settle();

    expect(calls.snapshot.status, CallStatus.ended);
    expect(calls.snapshot.endReason, CallEndReason.failed);
    expect(tokenCalls(), hasLength(1));
    expect(sentTypes(), unorderedEquals([MessageType.CALL_ACCEPT, MessageType.CALL_TOKEN, MessageType.CALL_HANGUP]));
    final accepted = CallRing.fromBuffer(api.unaryCalls.firstWhere((call) => call.type == MessageType.CALL_ACCEPT).payload);
    expect(accepted.toUserID, me);
    final hangup = CallRing.fromBuffer(api.unaryCalls.firstWhere((call) => call.type == MessageType.CALL_HANGUP).payload);
    expect(hangup.toUserID, peer);
    expect(api.resetConnectionCount, 0);
    expect(api.callActive, [true, false]);
    expect(callLogs.logs.single.direction, models.CallDirection.incoming);
  });

  test('повторный accept не создаёт второй запрос CALL_TOKEN', () async {
    api.gateToken = Completer<void>();
    await receive(MessageType.CALL_RING, ring());

    final first = calls.accept();
    await calls.accept();
    expect(calls.snapshot.status, CallStatus.connecting);
    api.gateToken!.complete();
    await first;

    expect(tokenCalls(), hasLength(1));
    expect(calls.snapshot.endReason, CallEndReason.failed);
  });

  test('ошибка CALL_TOKEN на исходящем сохраняет направление и причину failed, абонента не зовёт', () async {
    utils.network = true;

    await calls.startCall(toUserID: peer, video: false);
    await settle();

    expect(calls.snapshot.status, CallStatus.ended);
    expect(calls.snapshot.endReason, CallEndReason.failed);
    expect(calls.isOwnOutgoingCall(calls.snapshot.callId), isTrue);
    expect(sentTypes(), [MessageType.CALL_TOKEN]);
    final token = CallToken_Request.fromBuffer(api.unaryCalls.single.payload);
    expect(token.toUserID, peer);
    expect(api.sentMessages, isEmpty);
    expect(api.resetConnectionCount, 0);
    expect(callLogs.logs.single.direction, models.CallDirection.outgoing);
  });

  test('групповой RING сохраняет участников без нас самих', () async {
    await receive(MessageType.CALL_RING, CallRing(callId: callID, fromUserID: peer, participants: [me, peer, other]));

    expect(calls.snapshot.group, isTrue);
    expect(calls.snapshot.participants.map((participant) => participant.userID), [peer, other]);
    expect(calls.snapshot.remoteUserID, peer);
  });

  test('флаг демонстрации экрана читается из настроек', () {
    final settings = getIt.get<Settings>() as FakeSettings;
    expect(calls.screenShareEnabled, isFalse);

    settings.screenShareEnabled = true;

    expect(calls.screenShareEnabled, isTrue);
  });

  test('сцена демонстрации: текущий держит, пока показывает, затем — начавший позже', () {
    const order = {'a': 1, 'b': 3, 'c': 2};

    // Сцену никто не держит — показывает начавший последним.
    expect(Calls.stageSharer(current: null, order: order), 'b');
    // Держащий сцену продолжает показывать и остаётся, хотя кто-то начал позже.
    expect(Calls.stageSharer(current: 'a', order: order), 'a');
    // Перестал показывать — сцена уходит к самому свежему из оставшихся.
    expect(Calls.stageSharer(current: 'gone', order: {'a': 1, 'c': 2}), 'c');
    // Показывать больше некому.
    expect(Calls.stageSharer(current: 'a', order: const {}), isNull);
  });

  test('порядок демонстраций: новый показывающий получает следующий номер, переставший забывается', () {
    final first = Calls.shareOrder(const {}, {'a', 'b'}, 0);
    expect(first.order, {'a': 1, 'b': 2});
    expect(first.nextSeq, 2);

    // «a» продолжает показывать — номер прежний; «c» начал позже, «b» закончил.
    final second = Calls.shareOrder(first.order, {'a', 'c'}, first.nextSeq);
    expect(second.order['a'], first.order['a']);
    expect(second.order['c'], 3);
    expect(second.order, isNot(contains('b')));
    expect(second.nextSeq, 3);

    // Прекратил и начал заново — новая демонстрация считается заново.
    final paused = Calls.shareOrder(second.order, {'a'}, second.nextSeq);
    final restart = Calls.shareOrder(paused.order, {'a', 'c'}, paused.nextSeq);
    expect(restart.order['c'], greaterThan(restart.order['a']!));
  });

  test('параметры демонстрации: на iOS — только через расширение, телефон 720p, десктоп 1080p', () {
    final ios = Calls.screenShareOptions(ios: true, desktop: false);
    expect(ios.useiOSBroadcastExtension, isTrue);
    expect(ios.maxFrameRate, 15);
    expect(ios.params.dimensions.width, 1280);

    final android = Calls.screenShareOptions(ios: false, desktop: false);
    expect(android.useiOSBroadcastExtension, isFalse);
    expect(android.params, ios.params);

    final mac = Calls.screenShareOptions(ios: false, desktop: true, sourceId: 'screen:1');
    expect(mac.useiOSBroadcastExtension, isFalse);
    expect(mac.deviceId, 'screen:1');
    expect(mac.params.dimensions.width, 1920);
  });

  test('демонстрацию можно запустить только на умеющей платформе, с флагом, комнатой и вне переподключения', () {
    bool allowed({bool supported = true, bool enabled = true, bool hasRoom = true, bool reconnecting = false}) =>
        Calls.screenShareAllowed(supported: supported, enabled: enabled, hasRoom: hasRoom, reconnecting: reconnecting);

    expect(allowed(), isTrue);
    expect(allowed(supported: false), isFalse);
    expect(allowed(enabled: false), isFalse);
    expect(allowed(hasRoom: false), isFalse);
    expect(allowed(reconnecting: true), isFalse);
  });

  test(
    'источники демонстрации на десктопе: пустой список без разрешения, после отказа — не дали, после разрешения — источник или перезапуск',
    () async {
      var permissionRequests = 0;
      var granted = false;
      var sources = <DesktopCapturerSource>[];
      calls
        ..screenCapturePermissionRequired = true
        ..requestScreenCapturePermission = () async {
          permissionRequests++;
          return granted;
        }
        ..screenShareSources = () async => sources;

      // Разрешение уже есть — список не пуст, системный запрос не нужен.
      sources = [FakeScreenSource('screen:0')];
      final ready = await calls.desktopScreenSources();
      expect(ready.failure, isNull);
      expect(ready.sources.single.id, 'screen:0');
      expect(permissionRequests, 0);

      // Списка нет — запрашиваем разрешение; отказали.
      sources = const [];
      granted = false;
      expect((await calls.desktopScreenSources()).failure, CallScreenShareResult.permissionDenied);
      expect(permissionRequests, 1);

      // Разрешили — источники появились.
      granted = true;
      var listings = 0;
      calls.screenShareSources = () async =>
          ++listings == 1 ? const [] : [FakeScreenSource('screen:1'), FakeScreenSource('window:2', type: SourceType.Window)];
      final permitted = await calls.desktopScreenSources();
      expect(permitted.failure, isNull);
      expect(permitted.sources.map((source) => source.id), ['screen:1', 'window:2']);

      // Разрешили, но macOS применяет разрешение только после перезапуска приложения.
      calls.screenShareSources = () async => const [];
      expect((await calls.desktopScreenSources()).failure, CallScreenShareResult.restartRequired);
    },
  );

  test('источники демонстрации на Windows: разрешения нет — пустой список сразу своя ошибка, без системного запроса', () async {
    var permissionRequests = 0;
    var listings = 0;
    calls
      ..screenCapturePermissionRequired = false
      ..requestScreenCapturePermission = () async {
        permissionRequests++;
        return true;
      }
      ..screenShareSources = () async =>
          ++listings == 1 ? const [] : [FakeScreenSource('screen:0'), FakeScreenSource('window:1', type: SourceType.Window)];

    // Пустой список: не «дайте разрешение», не «перезапустите» — своя ошибка, без запроса.
    final empty = await calls.desktopScreenSources();
    expect(empty.failure, CallScreenShareResult.noSources);
    expect(empty.sources, isEmpty);
    expect(permissionRequests, 0);
    expect(listings, 1);

    // Нашлись — как на macOS.
    final found = await calls.desktopScreenSources();
    expect(found.failure, isNull);
    expect(found.sources.map((source) => source.id), ['screen:0', 'window:1']);
    expect(permissionRequests, 0);
  });

  test('запуск демонстрации без комнаты или с выключенным флагом недоступен и снимок не меняет', () async {
    final settings = getIt.get<Settings>() as FakeSettings;
    var permissionRequests = 0;
    calls.requestScreenCapturePermission = () async {
      permissionRequests++;
      return true;
    };

    // Флаг выключен (так по умолчанию): до системного запроса разрешения дело не доходит.
    expect(await calls.startScreenShare(), CallScreenShareResult.unavailable);
    expect(permissionRequests, 0);
    expect(calls.snapshot.screenSharePending, isFalse);

    settings.screenShareEnabled = true;
    // Флаг включён, но звонка нет — комнаты LiveKit тоже.
    expect(await calls.startScreenShare(), CallScreenShareResult.unavailable);
    expect(permissionRequests, 0);
    expect(calls.snapshot.screenSharePending, isFalse);
    expect(calls.snapshot.localScreenShare, isFalse);
    expect(calls.snapshot.status, CallStatus.idle);
  });

  test('повторный запуск во время показа или ожидания не начинает второй', () async {
    // Снимок публикуем напрямую: комнаты в юнит-тесте нет.
    calls.snapshot = const CallSnapshot(status: CallStatus.active, callId: callID, remoteUserID: [2], localScreenShare: true);
    expect(await calls.startScreenShare(), CallScreenShareResult.started);

    calls.snapshot = const CallSnapshot(status: CallStatus.active, callId: callID, remoteUserID: [2], screenSharePending: true);
    expect(await calls.startScreenShare(), CallScreenShareResult.pending);
    expect(calls.snapshot.screenSharePending, isTrue);
  });

  test('«Отменить» в ожидании запуска снимает ожидание и ничего не публикует', () async {
    calls.snapshot = const CallSnapshot(status: CallStatus.active, callId: callID, remoteUserID: [2], screenSharePending: true);

    expect(await calls.stopScreenShare(), CallScreenShareResult.stopped);
    expect(calls.snapshot.screenSharePending, isFalse);
    expect(calls.snapshot.localScreenShare, isFalse);
    expect(calls.snapshot.status, CallStatus.active);

    // Нечего прекращать — тоже «прекращено», без изменений.
    expect(await calls.stopScreenShare(), CallScreenShareResult.stopped);
    expect(calls.snapshot.screenSharePending, isFalse);
  });

  test('остановка на iOS сначала заканчивает трансляцию расширения — и в ожидании, и в показе', () async {
    var finishes = 0;
    calls.finishIosBroadcast = () async => finishes++;

    calls.snapshot = const CallSnapshot(status: CallStatus.active, callId: callID, remoteUserID: [2], screenSharePending: true);
    expect(await calls.stopScreenShare(), CallScreenShareResult.stopped);
    expect(calls.snapshot.screenSharePending, isFalse);
    expect(finishes, 1);

    // Показ шёл: публикации в юнит-тесте нет, но расширение всё равно просят закончить —
    // иначе трансляция пережила бы снятие.
    calls.snapshot = const CallSnapshot(status: CallStatus.active, callId: callID, remoteUserID: [2], localScreenShare: true);
    expect(await calls.stopScreenShare(), CallScreenShareResult.stopped);
    expect(finishes, 2);
  });

  test('чужая трансляция расширения (iOS): без звонка, при разборе или с выключенным флагом — гасим', () {
    bool stray({bool activeCall = true, bool enabled = true, bool tearingDown = false}) =>
        Calls.strayBroadcast(activeCall: activeCall, enabled: enabled, tearingDown: tearingDown);

    // Наш запуск: звонок идёт, флаг включён.
    expect(stray(), isFalse);
    expect(stray(activeCall: false), isTrue);
    expect(stray(enabled: false), isTrue);
    expect(stray(tearingDown: true), isTrue);
  });

  test('сбой натива не маскируется пустым списком источников или отказом в разрешении — бросает дальше', () async {
    calls.screenShareSources = () async => throw StateError('no native capturer');
    await expectLater(calls.desktopScreenSources(), throwsStateError);

    calls.screenCapturePermissionRequired = true;
    calls.screenShareSources = () async => const [];
    calls.requestScreenCapturePermission = () async => throw StateError('no permission channel');
    await expectLater(calls.desktopScreenSources(), throwsStateError);
  });

  test('разбор звонка дожидается конца трансляции расширения (iOS) и затем завершается', () async {
    final finished = Completer<void>();
    calls.finishIosBroadcast = () => finished.future;
    calls.snapshot = const CallSnapshot(status: CallStatus.active, callId: callID, remoteUserID: [2], localScreenShare: true);

    final hangup = calls.hangup();
    await settle();
    // Трансляция ещё идёт — звонок не завершаем: иначе сокет закроется первым.
    expect(calls.snapshot.status, CallStatus.active);

    finished.complete();
    await hangup;
    expect(calls.snapshot.status, CallStatus.ended);
    expect(calls.snapshot.localScreenShare, isFalse);
  });

  test('разбор звонка снимает и демонстрацию, и её ожидание', () async {
    calls.snapshot = const CallSnapshot(
      status: CallStatus.active,
      callId: callID,
      remoteUserID: [2],
      localScreenShare: true,
      screenSharePending: true,
      screenShareUserID: [3],
    );

    await calls.hangup();

    expect(calls.snapshot.status, CallStatus.ended);
    expect(calls.snapshot.localScreenShare, isFalse);
    expect(calls.snapshot.screenSharePending, isFalse);
    expect(calls.snapshot.screenShareUserID, isEmpty);
  });

  test('toggleMic без комнаты меняет только локальный снимок', () async {
    await calls.toggleMic();
    expect(calls.snapshot.micMuted, isTrue);

    await calls.toggleMic();
    expect(calls.snapshot.micMuted, isFalse);
    expect(api.unaryCalls, isEmpty);
  });

  test('запрос минимизации потребляется один раз, focus транслируется подписчику', () async {
    var focusCount = 0;
    final sub = calls.focusRequests.listen((_) => focusCount++);

    expect(calls.consumeMinimizeRequest(), isFalse);
    calls.markMinimizeRequest();
    expect(calls.consumeMinimizeRequest(), isTrue);
    expect(calls.consumeMinimizeRequest(), isFalse);
    calls.requestFocus();
    await Future<void>.delayed(Duration.zero);
    expect(focusCount, 1);
    await sub.cancel();
  });

  // --- Токен комнаты: дедлайн, новое соединение и повтор (план 25) ---

  test('токен: транспортная ошибка — канал пересоздан, повтор с тем же дедлайном, звонок продолжается', () async {
    utils.network = true;
    api.tokenResults.add((_transportError, null));
    // Повтор прошёл, но с пустым телом — звонок завершится обычным сбоем подключения,
    // не «нет связи»: до комнаты дело не доходит (без нативного LiveKit).
    api.tokenResults.add((_okStatus, Uint8List(0)));

    await calls.startCall(toUserID: peer, video: false);
    await settle();

    expect(api.resetConnectionCount, 1);
    expect(tokenCalls(), hasLength(2));
    expect(api.tokenTimeouts, [const Duration(seconds: 10), const Duration(seconds: 10)]);
    expect(sentTypes(), everyElement(MessageType.CALL_TOKEN));
    expect(calls.snapshot.endReason, CallEndReason.failed);
    expect(api.callActive, [true, false]);
  });

  test('токен: две транспортные ошибки — исходящий завершается noConnection', () async {
    utils.network = true;
    api.tokenResults
      ..add((_transportError, null))
      ..add((const APICallStatus(status: APIStatus.error, statusCode: StatusCode.deadlineExceeded, error: 'deadline'), null));

    await calls.startCall(toUserID: peer, video: false);

    expect(calls.snapshot.status, CallStatus.ended);
    expect(calls.snapshot.endReason, CallEndReason.noConnection);
    expect(api.resetConnectionCount, 1);
    expect(sentTypes(), [MessageType.CALL_TOKEN, MessageType.CALL_TOKEN]);
    expect(api.callActive, [true, false]);
  });

  test('токен: две транспортные ошибки на принятом входящем — noConnection и отбой звонящему', () async {
    await receive(MessageType.CALL_RING, ring());
    api.tokenResults
      ..add((_transportError, null))
      ..add((_transportError, null));

    await calls.accept();
    await settle();

    expect(calls.snapshot.endReason, CallEndReason.noConnection);
    expect(api.resetConnectionCount, 1);
    expect(tokenCalls(), hasLength(2));
    expect(sentTypes().where((type) => type == MessageType.CALL_HANGUP), hasLength(1));
  });

  test('токен: ошибка сервера — failed без пересоздания канала и повтора', () async {
    utils.network = true;

    await calls.startCall(toUserID: peer, video: false);

    expect(calls.snapshot.endReason, CallEndReason.failed);
    expect(api.resetConnectionCount, 0);
    expect(tokenCalls(), hasLength(1));
  });

  // --- Свёрнутый звонок не оставляет после себя комнату (план 25) ---

  test('отбой во время запроса токена: исходящий заканчивается один раз, без CALL_RING и отбоя', () async {
    utils.network = true;
    api.gateToken = Completer<void>();
    var ended = 0;
    final sub = calls.snapshots.listen((snapshot) {
      if (snapshot.status == CallStatus.ended) ended++;
    });

    final call = calls.startCall(toUserID: peer, video: false);
    await Future<void>.delayed(Duration.zero);
    expect(sentTypes(), [MessageType.CALL_TOKEN]);
    await calls.hangup();
    api.gateToken!.complete();
    await call;
    await settle();

    expect(calls.snapshot.status, CallStatus.ended);
    expect(calls.snapshot.endReason, CallEndReason.hangup);
    expect(ended, 1);
    expect(sentTypes(), [MessageType.CALL_TOKEN]);
    expect(api.callActive, [true, false]);
    expect(callLogs.logs, hasLength(1));
    await sub.cancel();
  });

  test('отбой во время запроса токена: принятый входящий заканчивается один раз', () async {
    await receive(MessageType.CALL_RING, ring());
    api.gateToken = Completer<void>();
    var ended = 0;
    final sub = calls.snapshots.listen((snapshot) {
      if (snapshot.status == CallStatus.ended) ended++;
    });

    final call = calls.accept();
    await Future<void>.delayed(Duration.zero);
    expect(calls.snapshot.status, CallStatus.connecting);
    await calls.hangup();
    api.gateToken!.complete();
    await call;
    await settle();

    expect(ended, 1);
    expect(calls.snapshot.endReason, CallEndReason.hangup);
    expect(api.callActive, [true, false]);
    expect(sentTypes(), [MessageType.CALL_ACCEPT, MessageType.CALL_TOKEN, MessageType.CALL_HANGUP]);
    expect(callLogs.logs, hasLength(1));
    await sub.cancel();
  });

  test('поздний ответ токена прошлого звонка не трогает следующий', () async {
    utils.network = true;
    final staleGate = api.gateToken = Completer<void>();
    var ended = 0;
    final sub = calls.snapshots.listen((snapshot) {
      if (snapshot.status == CallStatus.ended) ended++;
    });

    final stale = calls.startCall(toUserID: peer, video: false);
    await Future<void>.delayed(Duration.zero);
    await calls.hangup();
    final staleCallId = calls.snapshot.callId;

    // Следующий звонок начинается, пока прошлый ждёт токен, и завершается сам.
    api.gateToken = null;
    await calls.startCall(toUserID: other, video: false);
    await settle();
    final nextCallId = calls.snapshot.callId;
    expect(nextCallId, isNot(staleCallId));
    expect(ended, 2);

    staleGate.complete();
    await stale;
    await settle();

    expect(ended, 2);
    expect(calls.snapshot.callId, nextCallId);
    expect(calls.snapshot.remoteUserID, other);
    expect(calls.snapshot.endReason, CallEndReason.failed);
    expect(api.callActive, [true, false, true, false]);
    expect(sentTypes(), [MessageType.CALL_TOKEN, MessageType.CALL_TOKEN]);
    await sub.cancel();
  });

  // --- Сигналы идут unary с подтверждением и не дублируются (план 25) ---

  test('CALL_HANGUP идёт unary с дедлайном 5 с; транспортная ошибка — новый канал и один повтор', () async {
    await receive(MessageType.CALL_RING, ring());
    api.enqueueUnaryResult(MessageType.CALL_HANGUP, _transportError);

    await calls.hangup();
    await settle();

    expect(api.sentMessages, isEmpty);
    expect(sentTypes(), [MessageType.CALL_HANGUP, MessageType.CALL_HANGUP]);
    expect(api.unaryTimeouts, [const Duration(seconds: 5), const Duration(seconds: 5)]);
    expect(api.resetConnectionCount, 1);
    expect(calls.snapshot.endReason, CallEndReason.hangup);
  });

  test('два hangup подряд отправляют один CALL_HANGUP', () async {
    await receive(MessageType.CALL_RING, ring());

    await Future.wait([calls.hangup(), calls.hangup()]);
    await settle();

    expect(sentTypes(), [MessageType.CALL_HANGUP]);
    expect(calls.snapshot.endReason, CallEndReason.hangup);
  });

  test('«занято» из RING по стриму и из push — один CALL_REJECT', () async {
    await receive(MessageType.CALL_RING, ring());
    await receive(MessageType.CALL_RING, ring(id: 'second', from: other));
    await calls.rejectBusy('second', other);
    await settle();

    expect(sentTypes(), [MessageType.CALL_REJECT]);
    final rejection = CallRing.fromBuffer(api.unaryCalls.single.payload);
    expect(rejection.callId, 'second');
    expect(rejection.busy, isTrue);
    expect(calls.snapshot.callId, callID);
  });

  // --- Ложное удержание на второй входящий (план 26): сам `_checkHold` идёт
  // только на iOS/Android и только с подключённой комнатой — здесь проверяем
  // список исключения, который он передаёт нативу. ---

  test('монитор удержания не считает чужими текущий и завершаемые входящие звонки', () {
    const settled = 'A694879F-612D-4071-A51D-D9EE433B121B';

    expect(Calls.holdExclude(callID, const []), [callID]);
    expect(Calls.holdExclude(callID, [settled]), [callID, settled.toLowerCase()]);
    // Тот же звонок в другом регистре — одна запись; пустые id не попадают в список.
    expect(Calls.holdExclude(callID.toUpperCase(), [callID, '']), [callID]);
  });

  // --- Сигнал удержания (план 26): комнаты в юнит-тесте нет — снимок
  // публикуем напрямую и смотрим, когда заводится и снимается таймер. ---

  test('сигнал удержания нужен только в разговоре 1-на-1, пока собеседник на другой линии', () {
    CallSnapshot snapshot({
      CallStatus status = CallStatus.active,
      bool onHold = true,
      bool reconnecting = false,
      bool remoteReconnecting = false,
      List<CallParticipant> participants = const [],
    }) => CallSnapshot(
      status: status,
      callId: callID,
      remoteOnHold: onHold,
      reconnecting: reconnecting,
      remoteReconnecting: remoteReconnecting,
      participants: participants,
    );

    expect(Calls.holdToneNeeded(snapshot()), isTrue);
    expect(Calls.holdToneNeeded(snapshot(onHold: false)), isFalse);
    expect(Calls.holdToneNeeded(snapshot(status: CallStatus.connecting)), isFalse);
    // Групповой звонок: удержание не синхронизируется.
    expect(Calls.holdToneNeeded(snapshot(participants: [CallParticipant(userID: other)])), isFalse);
    // Переподключение любой из сторон: состояние удержания неактуально.
    expect(Calls.holdToneNeeded(snapshot(reconnecting: true)), isFalse);
    expect(Calls.holdToneNeeded(snapshot(remoteReconnecting: true)), isFalse);
  });

  test('состояние удержания уходит при смене, пока не дошло, и повторяется на удержании', () {
    bool needs({bool onHold = false, bool changed = false, bool? announced, int tick = 1}) =>
        Calls.holdNeedsPublish(onHold: onHold, changed: changed, announced: announced, tick: tick);

    // В начале звонка ничего не шлём: «не на удержании» — состояние по умолчанию.
    expect(needs(), isFalse);
    // Смена — всегда, в обе стороны.
    expect(needs(onHold: true, changed: true), isTrue);
    expect(needs(announced: true, changed: true), isTrue);
    // Не ушло (обрыв, отказ publish) — повторяем каждым тиком, пока не совпадёт.
    expect(needs(onHold: true, announced: false), isTrue);
    expect(needs(announced: true), isTrue);
    expect(needs(onHold: true, announced: true), isFalse);
    expect(needs(), isFalse);
    // На удержании — раз в 5 тиков: сообщение могло потеряться на обрыве у собеседника.
    expect(needs(onHold: true, announced: true, tick: 5), isTrue);
    expect(needs(onHold: true, announced: true, tick: 6), isFalse);
    expect(needs(onHold: true, announced: true, tick: 10), isTrue);
  });

  testWidgets('сигнал удержания звучит с паузой, пока собеседник на другой линии, и снимается', (tester) async {
    // Время двигает tester.pump, а не настенные часы: под нагрузкой в CI тест не
    // флапает. Сам объект создаём и разбираем в настоящей зоне (runAsync): разбор
    // ждёт ответы нативных каналов, которых fake-зона не прокручивает. Таймер
    // сигнала заводится снимком внутри теста и управляется fake-временем;
    // проигрывание подменено — просто считаем сигналы.
    late Calls tone;
    var plays = 0;
    await tester.runAsync(() async => tone = Calls()..holdToneDesktop = () async => plays++);
    const active = CallSnapshot(status: CallStatus.active, callId: callID, remoteUserID: [2]);
    const onHold = CallSnapshot(status: CallStatus.active, callId: callID, remoteUserID: [2], remoteOnHold: true);

    // Разговор без удержания — тишина.
    tone.snapshot = active;
    await tester.pump(const Duration(seconds: 30));
    expect(plays, 0);

    // Собеседник ушёл на чужой звонок: первый сигнал — через секунду, дальше — с периодом.
    tone.snapshot = onHold;
    await tester.pump(const Duration(milliseconds: 999));
    expect(plays, 0);
    await tester.pump(const Duration(milliseconds: 1));
    expect(plays, 1);
    await tester.pump(const Duration(seconds: 5));
    expect(plays, 2);
    await tester.pump(const Duration(seconds: 5));
    expect(plays, 3);

    // Вернулся к разговору — сигнал снят.
    tone.snapshot = active;
    await tester.pump(const Duration(seconds: 60));
    expect(plays, 3);

    await tester.runAsync(tone.dispose);
  });

  testWidgets('ожидание запуска демонстрации снимается само через 90 секунд', (tester) async {
    // Как у сигнала удержания: время двигает tester.pump, объект разбираем в настоящей зоне.
    late Calls sharing;
    await tester.runAsync(() async => sharing = Calls());
    const pending = CallSnapshot(status: CallStatus.active, callId: callID, remoteUserID: [2], screenSharePending: true);

    // Пользователь закрыл системный интерфейс, не начав показывать: события нет.
    sharing.snapshot = pending;
    await tester.pump(const Duration(seconds: 90) - const Duration(milliseconds: 1));
    expect(sharing.snapshot.screenSharePending, isTrue);
    await tester.pump(const Duration(milliseconds: 1));
    expect(sharing.snapshot.screenSharePending, isFalse);
    expect(sharing.snapshot.localScreenShare, isFalse);
    expect(sharing.snapshot.status, CallStatus.active);

    // Внутри окна ожидание стоит.
    sharing.snapshot = pending;
    await tester.pump(const Duration(seconds: 30));
    expect(sharing.snapshot.screenSharePending, isTrue);

    // Разбор звонка снимает ожидание раньше таймаута.
    sharing.snapshot = const CallSnapshot(status: CallStatus.ended, callId: callID, remoteUserID: [2]);
    await tester.pump(const Duration(seconds: 60));
    expect(sharing.snapshot.screenSharePending, isFalse);

    await tester.runAsync(sharing.dispose);
  });

  test('повторное приглашение того же звонка: второй отказ не съедается дедупом', () async {
    // Групповой звонок: отказались — нас позвали снова под тем же callId.
    await receive(MessageType.CALL_RING, ring());
    await calls.reject();
    await receive(MessageType.CALL_RING, ring());
    expect(calls.snapshot.status, CallStatus.incoming);

    await calls.reject();
    await settle();

    expect(sentTypes(), [MessageType.CALL_REJECT, MessageType.CALL_REJECT]);
    expect(calls.snapshot.endReason, CallEndReason.rejected);
  });

  test('после отказа повторное приглашение того же звонка снова принимается с нативного экрана', () async {
    await calls.rejectFromPush(callID, peer);
    await settle();
    expect(calls.isSettledIncoming(callID), isTrue);

    // Групповой звонок: зовут снова под тем же callId.
    await receive(MessageType.CALL_RING, ring());

    await calls.acceptFromPush(callID, fromUserID: peer, video: false);
    await settle();

    expect(calls.snapshot.remoteUserID, peer);
    expect(tokenCalls(), hasLength(1));
  });

  test('транспортная ошибка токена по уже свёрнутому звонку не пересоздаёт канал и не повторяется', () async {
    utils.network = true;
    final gate = api.gateToken = Completer<void>();
    final call = calls.startCall(toUserID: peer, video: false);
    await Future<void>.delayed(Duration.zero);
    await calls.hangup();

    api.tokenResults.add((_transportError, null));
    gate.complete();
    await call;
    await settle();

    expect(api.resetConnectionCount, 0);
    expect(sentTypes(), [MessageType.CALL_TOKEN]);
    expect(calls.snapshot.endReason, CallEndReason.hangup);
  });

  // --- Отказ на другом устройстве аккаунта доходит и по стриму (план 25) ---

  test('CALL_REJECT от своего аккаунта снимает входящий: отклонено на другом устройстве', () async {
    await receive(MessageType.CALL_RING, ring());

    await receive(MessageType.CALL_REJECT, ring(from: me));
    await settle();

    expect(calls.snapshot.status, CallStatus.ended);
    expect(calls.snapshot.endReason, CallEndReason.rejected);
    // Отклонённый — не пропущенный; в ответ ни отбоев, ни отказов.
    expect(callLogs.logs.single.missed, isFalse);
    expect(api.unaryCalls, isEmpty);

    // Копия отказа на самом отклонившем устройстве ничего не делает.
    await receive(MessageType.CALL_RING, ring());
    await calls.reject();
    await receive(MessageType.CALL_REJECT, ring(from: me));
    await settle();
    expect(sentTypes(), [MessageType.CALL_REJECT]);
    expect(calls.snapshot.endReason, CallEndReason.rejected);
  });

  test('CALL_REJECT от своего аккаунта не трогает звонок, принятый здесь', () async {
    api.gateToken = Completer<void>();
    await receive(MessageType.CALL_RING, ring());
    final accepted = calls.accept();
    await Future<void>.delayed(Duration.zero);
    expect(calls.snapshot.status, CallStatus.connecting);

    // Поздний отказ соседнего устройства (баннер там ещё звенел).
    await receive(MessageType.CALL_REJECT, ring(from: me));
    expect(calls.snapshot.status, CallStatus.connecting);

    api.gateToken!.complete();
    await accepted;
    await settle();
    expect(calls.snapshot.endReason, CallEndReason.failed);
    expect(sentTypes(), unorderedEquals([MessageType.CALL_ACCEPT, MessageType.CALL_TOKEN, MessageType.CALL_HANGUP]));
  });

  // --- Звонящий после CALL_ACCEPT (план 25, решение 2026-12-19): сам сторож 15 с
  // и `CALL_HANGUP` собеседнику — e2e (нужна комната), здесь — переход. ---

  test('CALL_ACCEPT от собеседника переводит исходящий из «вызова» в «соединение»', () async {
    utils.network = true;
    api.gateToken = Completer<void>();
    final call = calls.startCall(toUserID: peer, video: false);
    await Future<void>.delayed(Duration.zero);
    expect(calls.snapshot.status, CallStatus.outgoing);
    final outgoing = calls.snapshot.callId;

    // Копия «принято» от своего аккаунта — не ответ собеседника.
    await receive(MessageType.CALL_ACCEPT, ring(id: outgoing, from: me));
    expect(calls.snapshot.status, CallStatus.outgoing);

    await receive(MessageType.CALL_ACCEPT, ring(id: outgoing));
    expect(calls.snapshot.status, CallStatus.connecting);
    expect(calls.snapshot.debug, contains('accepted'));

    // Дубликат (второе устройство собеседника) ничего не меняет.
    await receive(MessageType.CALL_ACCEPT, ring(id: outgoing));
    expect(calls.snapshot.status, CallStatus.connecting);

    api.gateToken!.complete();
    await call;
    await settle();
    expect(calls.snapshot.endReason, CallEndReason.failed);
    expect(sentTypes(), [MessageType.CALL_TOKEN]);
  });

  // --- Ответ сервера на инициирующий RING (план 25): сам RING идёт после входа в
  // комнату, которого юнит-тест без нативного LiveKit не проходит, — поэтому
  // проверяем классификацию ответа, а не доставку. ---

  test('классификация ответа на CALL_RING: доставлен, не доставлен, отказ гейта, иной отказ сервера', () {
    const denied = APICallStatus(status: APIStatus.error, statusCode: StatusCode.permissionDenied, error: 'denied');

    // Доставлен: звонок продолжается.
    expect(Calls.ringOutcome(_okStatus), (maybeRung: true, reason: null));
    // Ответ потерялся, а звонок мог дойти: «нет связи», но абоненту нужен отбой.
    expect(Calls.ringOutcome(_transportError), (maybeRung: true, reason: CallEndReason.noConnection));
    // Гейт звонков: абонент не звонил, звонку — не разрешено.
    expect(Calls.ringOutcome(denied), (maybeRung: false, reason: CallEndReason.notAllowed));
    // «Входящие звонки» выключены на всех устройствах абонента (план 41): звонок
    // не начат, алерт — про выключенные звонки, а не про контакты.
    const noAcceptingDevice = APICallStatus(status: APIStatus.error, statusCode: StatusCode.failedPrecondition, error: 'calls.disabled');
    expect(Calls.ringOutcome(noAcceptingDevice), (maybeRung: false, reason: CallEndReason.callsDisabled));
    // Иной отказ сервера: абонент не звонил, гудки не заводятся.
    expect(Calls.ringOutcome(_serverError), (maybeRung: false, reason: CallEndReason.failed));
  });

  // --- Завершённый входящий не принимается с нативного экрана (план 25) ---

  test('после отбоя звонившего «принял» с нативного экрана звонок не поднимает', () async {
    final dismissed = <String>[];
    final sub = calls.incomingDismiss.listen(dismissed.add);
    await receive(MessageType.CALL_RING, ring());
    await receive(MessageType.CALL_HANGUP, ring());

    await calls.acceptFromPush(callID, fromUserID: peer, video: false);
    await settle();

    expect(calls.snapshot.status, CallStatus.ended);
    expect(calls.snapshot.endReason, CallEndReason.hangup);
    expect(api.unaryCalls, isEmpty);
    // До комнаты дело не дошло: стрим для звонка не удерживали.
    expect(api.callActive, isNot(contains(true)));
    expect(dismissed, [callID]);
    await sub.cancel();
  });

  test('после «принято» на другом устройстве «принял» с нативного экрана звонок не поднимает', () async {
    await receive(MessageType.CALL_RING, ring());
    await receive(MessageType.CALL_ACCEPT, ring(from: me));

    await calls.acceptFromPush(callID, fromUserID: peer, video: false);
    await settle();

    expect(calls.snapshot.endReason, CallEndReason.answeredElsewhere);
    expect(api.unaryCalls, isEmpty);
  });

  test('после отказа с нативного экрана повторный «принял» звонок не поднимает', () async {
    await calls.rejectFromPush(callID, peer);
    await settle();
    expect(sentTypes(), [MessageType.CALL_REJECT]);

    await calls.acceptFromPush(callID, fromUserID: peer, video: false);
    await settle();

    expect(sentTypes(), [MessageType.CALL_REJECT]);
    expect(calls.snapshot.status, CallStatus.idle);
  });

  test('звонок, снятый cancel-пушем мимо снимка, больше не принимается', () async {
    final dismissed = <String>[];
    final sub = calls.incomingDismiss.listen(dismissed.add);
    calls.settleIncoming(callID);

    await calls.acceptFromPush(callID, fromUserID: peer, video: false);
    await settle();

    expect(calls.snapshot.status, CallStatus.idle);
    expect(api.unaryCalls, isEmpty);
    expect(dismissed, [callID]);
    await sub.cancel();
  });

  test('endIncomingFromNative запоминает чужой для снимка звонок как завершённый', () async {
    await calls.endIncomingFromNative(callID);
    expect(calls.snapshot.status, CallStatus.idle);
    expect(calls.isSettledIncoming(callID), isTrue);
    expect(api.unaryCalls, isEmpty);
  });

  test('незавершённый звонок с нативного экрана принимается как раньше', () async {
    await calls.acceptFromPush(callID, fromUserID: peer, video: false);
    await settle();

    expect(calls.snapshot.remoteUserID, peer);
    expect(tokenCalls(), hasLength(1));
    expect(sentTypes(), unorderedEquals([MessageType.CALL_ACCEPT, MessageType.CALL_TOKEN, MessageType.CALL_HANGUP]));
    // Звонок вёлся этим устройством и закончен — повторный «принял» по нему ничего не поднимет.
    expect(calls.isSettledIncoming(callID), isTrue);
  });
}

final class CallsFakeApi extends FakeApi {
  final callActive = <bool>[];
  Completer<void>? gateToken;

  /// Результаты `CALL_TOKEN` по очереди; пусто — ошибка сервера ([_serverError]).
  final tokenResults = <(APICallStatus, Uint8List?)>[];
  final tokenTimeouts = <Duration?>[];

  @override
  var streamActive = true;

  @override
  void setCallActive(bool active) => callActive.add(active);

  @override
  Future<(APICallStatus, Uint8List?)> unaryEncodedWithResponse(
    MessageType type,
    Uint8List payload, {
    Duration? timeout,
    models.Session? session,
  }) async {
    if (type != MessageType.CALL_TOKEN) return super.unaryEncodedWithResponse(type, payload, timeout: timeout);
    unaryCalls.add(FakeApiCall(type, payload));
    tokenTimeouts.add(timeout);
    await gateToken?.future;
    if (tokenResults.isNotEmpty) return tokenResults.removeAt(0);
    return (_serverError, null);
  }
}

final class FakeUtils implements Utils {
  var network = false;

  @override
  Future<bool> hasNetwork() async => network;

  @override
  String bytesToHex(Uint8List bytes) => bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeAuth implements Auth {
  @override
  final models.Session session;

  const FakeAuth(this.session);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeSettings implements Settings {
  @override
  int get callRingTimeoutSeconds => 45;

  @override
  bool screenShareEnabled = false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeCrypto implements Crypto {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Экран или окно для демонстрации — как их отдаёт `desktopCapturer.getSources`.
final class FakeScreenSource implements DesktopCapturerSource {
  FakeScreenSource(this.id, {this.type = SourceType.Screen});

  @override
  final String id;

  @override
  final SourceType type;

  @override
  String get name => id;

  @override
  Uint8List? get thumbnail => null;

  @override
  ThumbnailSize get thumbnailSize => ThumbnailSize(0, 0);

  @override
  StreamController<String> get onNameChanged => throw UnimplementedError();

  @override
  StreamController<Uint8List> get onThumbnailChanged => throw UnimplementedError();
}

final class FakeRepositories implements Repositories {
  @override
  final FakeCallLogs callLogs;

  @override
  late final SettingsDevice settingsDevice = FakeSettingsDevice();

  FakeRepositories(this.callLogs);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeSettingsDevice implements SettingsDevice {
  @override
  Future<models.SettingsDeviceModel> getAll() async => models.SettingsDeviceModel(callsE2ee: false);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class FakeCallLogs implements CallLogs {
  final logs = <models.CallLog>[];

  @override
  Future<void> insert({required List<int> ownerID, required models.CallLog log, List<int>? chatID}) async {
    logs.add(log);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
