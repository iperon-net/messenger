import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/screens/chats/voice_recorder.dart';

import 'fake_speech_api.dart';

/// Рекордер с диктовкой, готовой к работе: настоящий [VoiceDictation] на
/// фейковом [SpeechApi]. Конструктор рекордера платформу не трогает, состояние
/// записи ставится руками — как будто `press()` прошёл.
Future<VoiceRecorder> _recorder(FakeSpeechApi api, {void Function(String text)? onDictation}) async {
  final recorder = VoiceRecorder(
    onSend: (_, _, _) async {},
    onDenied: (_) async {},
    dictation: VoiceDictation(api: api),
    onDictation: onDictation,
    dictationLanguage: 'ru',
  );
  await dictationOf(recorder).prepare(languageCode: 'ru');
  recorder.state = VoiceRecordState.recording;
  return recorder;
}

VoiceDictation dictationOf(VoiceRecorder recorder) => recorder.dictation!;

/// Дать асинхронному `start()` из `move()` зарегистрировать колбэк результатов.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Конструктор AudioRecorder сам открывает канал плагина записи —
    // отвечаем пустым обработчиком, чтобы тесты не падали.
    const record = MethodChannel('com.llfbandit.record/messages');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(record, (call) async => null);
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  tearDown(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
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
      expect(VoiceRecorder.lockZone(const Offset(-50, -80), canDictate: true), isFalse);
      // Диктовка — диагональ между ними.
      expect(VoiceRecorder.dictationZone(const Offset(-60, -90)), isTrue);
      expect(VoiceRecorder.dictationZone(const Offset(-40, -120)), isFalse);
      expect(VoiceRecorder.dictationZone(const Offset(-120, -40)), isFalse);
    });

    test('диагональ к «→A» не задевает замок по пути', () {
      // Траектория к «→A» (наклон ~1.4 вниз-влево): замок не срабатывает,
      // зона диктовки достигается.
      expect(VoiceRecorder.lockZone(const Offset(-50, -70), canDictate: true), isFalse);
      expect(VoiceRecorder.dictationZone(const Offset(-66, -93)), isTrue);
    });
  });

  group('отпускание при диктовке', () {
    test('текст непустой: голосовое отброшено, текст в колбэке', () async {
      final api = FakeSpeechApi();
      String? dictated;
      final recorder = await _recorder(api, onDictation: (text) => dictated = text);

      recorder.move(const Offset(-70, -95));
      expect(recorder.dictating, isTrue);
      await _settle();
      api.deliver('Привет');

      await recorder.release();

      expect(dictated, 'Привет');
      expect(api.cancelled, isTrue);
      expect(recorder.active, isFalse);
      expect(recorder.dictating, isFalse);
    });

    test('текст пустой: ничего не отправлено, колбэка нет', () async {
      final api = FakeSpeechApi();
      String? dictated;
      final recorder = await _recorder(api, onDictation: (text) => dictated = text);

      recorder.move(const Offset(-70, -95));
      await _settle();

      await recorder.release();

      expect(dictated, isNull);
      expect(api.cancelled, isTrue);
      expect(recorder.active, isFalse);
    });

    test('обычное отпускание в записи — голосовое, диктовка не трогается', () async {
      final api = FakeSpeechApi();
      String? dictated;
      final recorder = await _recorder(api, onDictation: (text) => dictated = text);

      await recorder.release();

      expect(dictated, isNull);
      expect(api.cancelled, isFalse);
      expect(api.startedLocaleIds, isEmpty);
    });

    test('влево мимо диктовки (вбок) — обычная отмена, диктовка не стартует', () async {
      final api = FakeSpeechApi();
      final recorder = await _recorder(api);

      recorder.move(const Offset(-120, -20));
      await _settle();

      expect(recorder.dictating, isFalse);
      expect(api.startedLocaleIds, isEmpty);
      expect(recorder.active, isFalse);
    });

    test('старт диктовки сорвался — палец продолжает запись голосового', () async {
      final api = FakeSpeechApi()..startResult = false;
      final recorder = await _recorder(api);

      recorder.move(const Offset(-70, -95));
      await _settle();

      expect(recorder.dictating, isFalse);
      expect(recorder.active, isTrue); // запись не прервалась
      expect(dictationOf(recorder).ready, isFalse); // зона до конца запуска скрыта
    });

    test('dispose при активной диктовке не бросает нотификации после смерти', () async {
      final api = FakeSpeechApi();
      final recorder = await _recorder(api);

      recorder.move(const Offset(-70, -95));
      await _settle();
      expect(recorder.dictating, isTrue);

      recorder.dispose(); // notifyListeners после dispose — assertion
      await _settle();
      // Распознавание погашено: микрофон не остаётся активным.
      expect(api.cancelled, isTrue);
    });

    test('поздний сбой start после dispose — без нотификаций мёртвому', () async {
      final api = FakeSpeechApi()..startResult = false;
      final recorder = await _recorder(api);

      recorder.move(const Offset(-70, -95)); // start ещё в полёте
      recorder.dispose(); // dispose раньше его завершения
      await _settle(); // .then после dispose — assertion, если без гварда
    });
  });
}
