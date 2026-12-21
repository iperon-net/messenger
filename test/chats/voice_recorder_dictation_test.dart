import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/screens/chats/voice_recorder.dart';

import 'fake_speech_api.dart';

/// Вызовы в нативный плагин записи (`record`), по порядку.
final _recordCalls = <String>[];

/// Сколько раз создан `AudioRecorder` (конструктор открывает канал).
int _creates = 0;

/// Рекордер с диктовкой, готовой к работе: настоящий [VoiceDictation] на
/// фейковом [SpeechApi]. Состояние «палец держит, голос пишется» ставится
/// руками — как будто `press()` прошёл.
Future<VoiceRecorder> _recorder(
  FakeSpeechApi api, {
  void Function(String text)? onDictation,
  void Function(DictationFailure failure)? onDictationFailed,
  void Function()? onRecordFailed,
  Future<void> Function(String path, int seconds, List<int> waveform)? onSend,
  bool Function()? dictationEnabled,
}) async {
  final dictation = VoiceDictation(api: api, fed: false, startTimeout: const Duration(milliseconds: 40));
  final recorder = VoiceRecorder(
    onSend: onSend ?? (_, _, _) async {},
    onDenied: (_) async {},
    dictation: dictation,
    dictationEnabled: dictationEnabled,
    onDictation: onDictation,
    onDictationFailed: onDictationFailed,
    onRecordFailed: onRecordFailed,
    dictationLanguage: 'ru',
  );
  await dictation.prepare(languageCode: 'ru');
  recorder
    ..debugMarkVoiceRunning()
    ..state = VoiceRecordState.recording;
  return recorder;
}

VoiceDictation dictationOf(VoiceRecorder recorder) => recorder.dictation!;

/// Пауза переключения (стирание записи → старт распознавания) короче теста.
Future<void> _switched() => Future<void>.delayed(const Duration(milliseconds: 20));

/// Отвечать плагину записи: запоминает вызовы (кроме `create` — конструктор
/// AudioRecorder, к сценарию не относится). Тест может подменить обработчик.
void _answerRecord() {
  const record = MethodChannel('com.llfbandit.record/messages');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(record, (call) async {
    if (call.method != 'create') _recordCalls.add(call.method);
    return null;
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    VoiceRecorder.dictationSwitchDelay = Duration.zero;
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  setUp(_answerRecord); // конструктор AudioRecorder сам открывает канал плагина записи

  tearDown(() async {
    _recordCalls.clear();
    _creates = 0;
    // Диктовки тестов никто не dispose-ит: плагин остался бы за прошлой.
    VoiceDictation.debugResetOwner();
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  group('переключатель в настройках (план 31)', () {
    test('выключена — при открытии чата движок не готовится', () async {
      final api = FakeSpeechApi();
      final dictation = VoiceDictation(api: api, fed: false);
      final recorder = VoiceRecorder(
        onSend: (_, _, _) async {},
        onDenied: (_) async {},
        dictation: dictation,
        dictationEnabled: () => false,
        dictationLanguage: 'ru',
      );
      recorder.prepareDictation();
      await Future<void>.delayed(Duration.zero);
      expect(api.permissionCalls, 0);
      expect(api.initializeCalls, 0);
      expect(dictation.ready, isFalse);
    });

    test('выключена — жест «Текст» не работает, запись голосового не трогается', () async {
      final api = FakeSpeechApi();
      api.onStart = (_) => _recordCalls.add('speech.start');
      var enabled = false;
      final recorder = await _recorder(api, dictationEnabled: () => enabled);
      _recordCalls.add('record.start');

      recorder.move(const Offset(-70, -95)); // палец там, где была цель «Текст»
      await _switched();
      expect(recorder.dictating, isFalse);
      expect(api.startedLocaleIds, isEmpty);
      // Зоны как без диктовки: диагональ — это замок.
      expect(recorder.state, VoiceRecordState.locked);

      // Включили, не выходя из приложения: следующая запись уже с жестом.
      enabled = true;
      final again = await _recorder(api, dictationEnabled: () => enabled);
      again.move(const Offset(-70, -95));
      expect(again.dictating, isTrue);
      await again.release();
    });
  });

  group('зоны жеста от точки нажатия', () {
    test('без диктовки: старые условия — влево отмена, вверх замок', () {
      // Отмена — вбок, как раньше, даже с подъёмом.
      expect(VoiceRecorder.cancelZone(const Offset(-120, -40), canDictate: false), isTrue);
      expect(VoiceRecorder.cancelZone(const Offset(-120, -70), canDictate: false), isTrue);
      // Замок — вертикально вверх при любом dx ≤ 0, как раньше.
      expect(VoiceRecorder.lockZone(const Offset(-30, -80), canDictate: false), isTrue);
      expect(VoiceRecorder.lockZone(const Offset(-80, -80), canDictate: false), isTrue);
    });

    test('с диктовкой: веер из трёх зон без пересечений', () {
      // Отмена — только вбок (подъём меньше cancelFloor).
      expect(VoiceRecorder.cancelZone(const Offset(-120, -20), canDictate: true), isTrue);
      expect(VoiceRecorder.cancelZone(const Offset(-120, -70), canDictate: true), isFalse);
      // Замок — только близко к вертикали.
      expect(VoiceRecorder.lockZone(const Offset(-20, -80), canDictate: true), isTrue);
      expect(VoiceRecorder.lockZone(const Offset(-34, -120), canDictate: true), isTrue);
      expect(VoiceRecorder.lockZone(const Offset(-50, -80), canDictate: true), isFalse);
      // Диктовка — диагональ между ними, жест короткий: 100 px от точки нажатия.
      expect(VoiceRecorder.dictationZone(const Offset(-40, -70)), isTrue);
      expect(VoiceRecorder.dictationZone(const Offset(-60, -90)), isTrue);
      expect(VoiceRecorder.dictationZone(const Offset(-37, -120)), isFalse); // мимо: почти вертикаль
      expect(VoiceRecorder.lockZone(const Offset(-37, -120), canDictate: true), isTrue); // …но это замок
      expect(VoiceRecorder.dictationZone(const Offset(-120, -40)), isFalse); // мимо: почти вбок
    });

    test('коридор замка примыкает к зоне диктовки: мёртвой полосы между ними нет', () {
      // Общий край: на пиксель правее — замок, на пиксель левее — диктовка.
      expect(VoiceRecorder.lockZone(const Offset(-39, -70), canDictate: true), isTrue);
      expect(VoiceRecorder.dictationZone(const Offset(-39, -70)), isFalse);
      expect(VoiceRecorder.lockZone(const Offset(-40, -70), canDictate: true), isFalse);
      expect(VoiceRecorder.dictationZone(const Offset(-40, -70)), isTrue);
      // На любой высоте замка жест попадает ровно в одну из двух зон: раньше
      // полоса 36–40 px влево не давала ни той, ни другой.
      for (final dy in [-70.0, -120.0, -260.0]) {
        for (var dx = 0; dx <= 300; dx++) {
          final drag = Offset(-dx.toDouble(), dy);
          expect(VoiceRecorder.lockZone(drag, canDictate: true), !VoiceRecorder.dictationZone(drag), reason: '$drag');
        }
      }
    });
    test('диагональ к «Тексту» не задевает замок по пути', () {
      // Наклон цели (~1.3 вверх-влево) и ровно 45°: замок не срабатывает,
      // зона диктовки достигается.
      expect(VoiceRecorder.lockZone(const Offset(-50, -70), canDictate: true), isFalse);
      expect(VoiceRecorder.dictationZone(const Offset(-66, -93)), isTrue);
      expect(VoiceRecorder.lockZone(const Offset(-70, -70), canDictate: true), isFalse);
      expect(VoiceRecorder.dictationZone(const Offset(-70, -70)), isTrue);
    });
  });

  group('диктовка: один владелец микрофона', () {
    test('вход в зону стирает запись голосового, затем стартует распознавание', () async {
      final api = FakeSpeechApi();
      api.onStart = (_) => _recordCalls.add('speech.start');
      final recorder = await _recorder(api);
      _recordCalls.add('record.start');

      recorder.move(const Offset(-70, -95)); // палец в зоне «Текст»
      expect(recorder.dictating, isTrue);
      await _switched();

      // Плагины не пишут и не распознают одновременно: запись стёрта раньше.
      expect(_recordCalls, ['record.start', 'cancel', 'speech.start']);
      expect(api.startedLocaleIds, ['ru-RU']);
      expect(dictationOf(recorder).listening, isTrue);
      // Панель записи на месте: таймер тикает.
      expect(recorder.active, isTrue);
    });

    test('текст непустой: голосовое не отправляется, текст в колбэке', () async {
      final api = FakeSpeechApi();
      String? dictated;
      final recorder = await _recorder(api, onDictation: (text) => dictated = text);

      recorder.move(const Offset(-70, -95));
      await _switched();
      api.deliver('Привет');

      await recorder.release();

      expect(dictated, 'Привет');
      expect(api.cancelCalls, greaterThan(0)); // распознавание погашено
      expect(recorder.active, isFalse);
      expect(recorder.dictating, isFalse);
      expect(_recordCalls, ['cancel']); // и никто не пытался отправить голосовое
    });

    test('текст пустой: ничего не отправлено, колбэка нет', () async {
      final api = FakeSpeechApi();
      String? dictated;
      final recorder = await _recorder(api, onDictation: (text) => dictated = text);

      recorder.move(const Offset(-70, -95));
      await _switched();

      await recorder.release();

      expect(dictated, isNull);
      expect(recorder.active, isFalse);
    });

    test('отпущен в момент переключения: распознавание не стартует, ничего не отправлено', () async {
      final api = FakeSpeechApi();
      String? dictated;
      final recorder = await _recorder(api, onDictation: (text) => dictated = text);
      VoiceRecorder.dictationSwitchDelay = const Duration(milliseconds: 60);

      recorder.move(const Offset(-70, -95));
      await recorder.release(); // палец сорван почти сразу
      await _switched();
      VoiceRecorder.dictationSwitchDelay = Duration.zero;

      expect(api.startedLocaleIds, isEmpty);
      expect(dictated, isNull);
      expect(recorder.active, isFalse);
      expect(_recordCalls, ['cancel']);
    });

    test('в диктовке нельзя вернуться к голосовому: отпускание мимо зоны — тоже текст', () async {
      final api = FakeSpeechApi();
      var sent = 0;
      String? dictated;
      final recorder = await _recorder(api, onDictation: (text) => dictated = text, onSend: (_, _, _) async => sent++);

      recorder.move(const Offset(-70, -95));
      await _switched();
      recorder.move(const Offset(50, 100)); // палец ушёл из зоны обратно
      api.deliver('Сказано');
      await recorder.release();

      expect(dictated, 'Сказано');
      expect(sent, 0);
    });

    test('влево мимо диктовки (вбок) — обычная отмена, диктовка не стартует', () async {
      final api = FakeSpeechApi();
      final recorder = await _recorder(api);

      recorder.move(const Offset(-120, -20));
      await _switched();

      expect(recorder.dictating, isFalse);
      expect(api.startedLocaleIds, isEmpty);
      expect(recorder.active, isFalse);
    });

    test('освобождения микрофона сцеплены: за стиранием голосового — гашение диктовки, и только потом следующее', () async {
      final nativeGate = Completer<void>(); // стирание голосового перед диктовкой висит
      final speechGate = Completer<void>(); // гашение распознавателя висит
      const record = MethodChannel('com.llfbandit.record/messages');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(record, (call) async {
        if (call.method == 'create') return null;
        _recordCalls.add(call.method);
        if (call.method == 'cancel' && _recordCalls.where((c) => c == 'cancel').length == 1) await nativeGate.future;
        return null;
      });
      final api = FakeSpeechApi()..cancelGate = speechGate;
      final recorder = await _recorder(api);

      recorder.move(const Offset(-70, -95)); // зона «Текст»: голосовое стирается…
      await Future<void>.delayed(Duration.zero);
      final cancelling = recorder.cancel(); // …и сразу свайп влево: диктовку гасим
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(_recordCalls, ['cancel']);

      nativeGate.complete(); // голосовое стёрлось — гашение распознавателя ещё висит
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(api.cancelCalls, 1);

      // Следующее освобождение (снова зона «Текст» в новой записи) ждёт его:
      // кончившееся стирание не сняло гашение с ожидания.
      recorder
        ..debugMarkVoiceRunning()
        ..state = VoiceRecordState.recording;
      recorder.move(const Offset(-70, -95));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(_recordCalls, ['cancel']);

      speechGate.complete();
      await cancelling;
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(_recordCalls, ['cancel', 'cancel']);
      expect(recorder.dictating, isTrue);
    });

    test('обычное отпускание в записи — голосовое, диктовка не трогается', () async {
      final api = FakeSpeechApi();
      String? dictated;
      final recorder = await _recorder(api, onDictation: (text) => dictated = text);

      await recorder.release();

      expect(dictated, isNull);
      expect(api.cancelCalls, 0);
      expect(api.startedLocaleIds, isEmpty);
    });
  });

  group('диктовка: сбои', () {
    test('распознавание не стартовало — всё отменено и объяснено, зона остаётся', () async {
      final api = FakeSpeechApi()..confirmStart = false;
      final failures = <DictationFailure>[];
      String? dictated;
      final recorder = await _recorder(api, onDictation: (text) => dictated = text, onDictationFailed: failures.add);

      recorder.move(const Offset(-70, -95));
      // Старт истёк по таймауту движка (40 мс).
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(failures, [DictationFailure.notStarted]);
      expect(recorder.active, isFalse);
      expect(recorder.dictating, isFalse);
      expect(dictationOf(recorder).ready, isTrue);
      await recorder.release();
      expect(dictated, isNull);
    });

    test('устройство не умеет (нет on-device для языка) — объяснено, зона скрыта', () async {
      final api = FakeSpeechApi()..startError = Exception('on device recognition is not supported');
      final failures = <DictationFailure>[];
      final recorder = await _recorder(api, onDictationFailed: failures.add);

      recorder.move(const Offset(-70, -95));
      await _switched();

      expect(failures, [DictationFailure.unsupported]);
      expect(recorder.active, isFalse);
      expect(dictationOf(recorder).ready, isFalse);
    });

    test('сбой после того, как что-то распозналось — текст остаётся до отпускания, об остановке сказано', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      String? dictated;
      final recorder = await _recorder(api, onDictation: (text) => dictated = text, onDictationFailed: failures.add);

      recorder.move(const Offset(-70, -95));
      await _switched();
      api.deliver('Успел');
      api.fail(message: 'error_assets_not_installed');

      expect(failures, [DictationFailure.unsupported]); // иначе говорят впустую
      expect(recorder.dictating, isTrue); // палец ещё держат — пилюля с текстом
      await recorder.release();
      expect(dictated, 'Успел');
      expect(recorder.active, isFalse);
    });

    test('новый жест в зоне «Текст»: переключение прошлого жеста не стартует распознаватель повторно', () async {
      final api = FakeSpeechApi();
      final recorder = await _recorder(api);
      VoiceRecorder.dictationSwitchDelay = const Duration(milliseconds: 60);

      recorder.move(const Offset(-70, -95));
      await recorder.release(); // первый жест сорван до старта распознавания
      // Второй жест: палец снова на микрофоне и ушёл в зону.
      recorder
        ..debugMarkVoiceRunning()
        ..state = VoiceRecordState.recording;
      recorder.move(const Offset(-70, -95));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      VoiceRecorder.dictationSwitchDelay = Duration.zero;

      expect(api.startedLocaleIds, hasLength(1));
      expect(dictationOf(recorder).listening, isTrue);
      await recorder.release();
    });

    test('голосовое не стёрлось (плагин записи не отменился) — распознаватель не стартует, объяснено', () async {
      const record = MethodChannel('com.llfbandit.record/messages');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(record, (call) async {
        if (call.method == 'create') return null;
        if (call.method != 'create') _recordCalls.add(call.method);
        if (call.method == 'cancel') throw PlatformException(code: 'cancel_failed');
        return null;
      });
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final recorder = await _recorder(api, onDictationFailed: failures.add);

      recorder.move(const Offset(-70, -95));
      await _switched();

      expect(api.startedLocaleIds, isEmpty);
      expect(failures, [DictationFailure.notStarted]);
      expect(recorder.active, isFalse);
      expect(recorder.dictating, isFalse);
      expect(dictationOf(recorder).listening, isFalse);
    });

    test('запись не отменилась и не остановилась — зависший рекордер освобождается сразу и заменяется', () async {
      const record = MethodChannel('com.llfbandit.record/messages');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(record, (call) async {
        if (call.method == 'create') return _creates++;
        _recordCalls.add(call.method);
        if (call.method == 'isRecording') return false;
        if (call.method == 'cancel' || call.method == 'stop') throw PlatformException(code: '${call.method}_failed');
        return null;
      });
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final recorder = await _recorder(api, onDictationFailed: failures.add);

      recorder.move(const Offset(-70, -95));
      await _switched();

      // Панель закрыта — микрофон не ждёт закрытия чата; следующие записи — на новом рекордере.
      expect(_recordCalls.take(4), ['cancel', 'stop', 'isRecording', 'dispose']);
      expect(_creates, 2);
      expect(api.startedLocaleIds, isEmpty);
      expect(failures, [DictationFailure.notStarted]);

      recorder.dispose();
      await _switched();
      expect(_recordCalls.where((call) => call == 'cancel'), hasLength(1)); // повторять нечего
      expect(_recordCalls.last, 'dispose'); // новый рекордер освобождён вместе с чатом
    });

    test('чат закрыли, пока запись не поддавалась, — новый рекордер не заводится', () async {
      final stopGate = Completer<void>();
      const record = MethodChannel('com.llfbandit.record/messages');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(record, (call) async {
        if (call.method == 'create') return _creates++;
        _recordCalls.add(call.method);
        if (call.method == 'isRecording') return false;
        if (call.method == 'stop') {
          await stopGate.future; // остановка висит, когда чат закрыли
          throw PlatformException(code: 'stop_failed');
        }
        throw PlatformException(code: '${call.method}_failed');
      });
      final api = FakeSpeechApi();
      final recorder = await _recorder(api);

      recorder.move(const Offset(-70, -95));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(_recordCalls, ['cancel', 'stop']);

      recorder.dispose();
      stopGate.complete();
      await _switched();

      expect(_creates, 1); // новый экземпляр было бы некому освободить
      expect(api.startedLocaleIds, isEmpty);
    });

    test('натив записи не отвечает — переключение не висит, распознаватель не стартует, записи дальше возможны', () async {
      const record = MethodChannel('com.llfbandit.record/messages');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(record, (call) async {
        if (call.method == 'create') return _creates++;
        if (call.method == 'isRecording') return false;
        _recordCalls.add(call.method);
        return Completer<Object?>().future; // ни cancel, ни stop не возвращаются
      });
      VoiceRecorder.nativeTimeout = const Duration(milliseconds: 20);
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final recorder = await _recorder(api, onDictationFailed: failures.add);

      recorder.move(const Offset(-70, -95));
      await Future<void>.delayed(const Duration(milliseconds: 120));
      VoiceRecorder.nativeTimeout = const Duration(seconds: 3);

      // Семафор зависшего экземпляра занят: запасной stop до платформы не дошёл — рекордер заменён.
      expect(_recordCalls, ['cancel']);
      expect(_creates, 2);
      expect(api.startedLocaleIds, isEmpty);
      expect(failures, [DictationFailure.notStarted]);
      expect(recorder.active, isFalse);
    });

    test('движок уничтожен за время переключения — молчаливый отказ start объясняем сами', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final recorder = await _recorder(api, onDictationFailed: failures.add);
      VoiceRecorder.dictationSwitchDelay = const Duration(milliseconds: 60);

      recorder.move(const Offset(-70, -95));
      dictationOf(recorder).dispose(); // без onFailure — просто неготов
      await Future<void>.delayed(const Duration(milliseconds: 100));
      VoiceRecorder.dictationSwitchDelay = Duration.zero;

      expect(api.startedLocaleIds, isEmpty);
      expect(failures, [DictationFailure.notStarted]);
      expect(recorder.active, isFalse);
      expect(recorder.dictating, isFalse);
    });

    test('dispose при активной диктовке гасит распознавание и нативную запись', () async {
      final api = FakeSpeechApi();
      final recorder = await _recorder(api);

      recorder.move(const Offset(-70, -95));
      await _switched();
      expect(recorder.dictating, isTrue);

      recorder.dispose(); // notifyListeners после dispose — assertion
      await _switched();

      expect(api.cancelCalls, greaterThan(0));
    });

    test('запись не остановилась при отправке — голосовое не отправлено, пользователь уведомлён', () async {
      const record = MethodChannel('com.llfbandit.record/messages');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(record, (call) async {
        if (call.method == 'create') return null;
        _recordCalls.add(call.method);
        if (call.method == 'isRecording') return false;
        if (call.method == 'stop' || call.method == 'cancel') throw PlatformException(code: '${call.method}_failed');
        return null;
      });
      final api = FakeSpeechApi();
      var sent = 0;
      var failed = 0;
      final recorder = await _recorder(api, onRecordFailed: () => failed++, onSend: (_, _, _) async => sent++);

      await recorder.release();

      expect(_recordCalls.take(2), ['stop', 'cancel']); // сохранить не вышло — хотя бы микрофон
      expect(sent, 0);
      expect(failed, 1);
      expect(recorder.active, isFalse);
    });

    test('dispose при записи голосового без диктовки гасит нативную запись', () async {
      final recorder = await _recorder(FakeSpeechApi());
      _recordCalls.clear();

      recorder.dispose();
      await _switched();

      expect(_recordCalls, contains('cancel'));
    });

    test('поздний сбой start после dispose — без нотификаций мёртвому', () async {
      final api = FakeSpeechApi()..startError = Exception('late');
      final failures = <DictationFailure>[];
      final recorder = await _recorder(api, onDictationFailed: failures.add);
      VoiceRecorder.dictationSwitchDelay = const Duration(milliseconds: 40);

      recorder.move(const Offset(-70, -95)); // переключение ещё идёт
      await Future<void>.delayed(const Duration(milliseconds: 10));
      recorder.dispose(); // dispose раньше, чем старт дошёл до плагина
      await _switched();
      VoiceRecorder.dictationSwitchDelay = Duration.zero;

      expect(failures, isEmpty);
      expect(api.startedLocaleIds, isEmpty);
    });
  });
}
