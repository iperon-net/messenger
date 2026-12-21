import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/screens/chats/voice_recorder.dart';

import 'fake_capture.dart';
import 'fake_speech_api.dart';

/// Как экран чата: [RecordingText] слушает рекордер и синхронизируется с ним
/// по каждому уведомлению.
RecordingText _bind(VoiceRecorder recorder, TextEditingController input) {
  final text = RecordingText(input);
  recorder.addListener(() => text.sync(recorder));
  addTearDown(() {
    recorder.dispose();
    text.dispose();
  });
  return text;
}

/// Как экран чата: рекордер при создании получает `RecordingText.sent` —
/// отправка голосового убирает его текст из поля.
Future<(VoiceRecorder, FakeCapture, FakeSpeechApi, RecordingText)> _rigWithText(TextEditingController input) async {
  final text = RecordingText(input);
  addTearDown(text.dispose);
  final (recorder, capture, api, _) = await transcribingRig(onPreviewSent: text.sent);
  recorder.addListener(() => text.sync(recorder));
  return (recorder, capture, api, text);
}

TextEditingController _input(String text, {int cursor = -1}) {
  final controller = TextEditingController.fromValue(
    TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor),
    ),
  );
  addTearDown(controller.dispose);
  return controller;
}

/// Результат распознавателя дошёл до рекордера.
Future<void> _delivered() => Future<void>.delayed(Duration.zero);

/// Распознаватель стартует вслед за захватом — дождаться подтверждения.
Future<void> _started() => Future<void>.delayed(const Duration(milliseconds: 60));

/// Асинхронная отмена завершилась.
Future<void> _settled() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  setUp(fakeVoiceRecorderNative);

  tearDown(() async {
    VoiceDictation.debugResetOwner();
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  group('текст поля с надиктованным', () {
    test('в конец, через пробел; ничего не расслышали — поле как было', () {
      expect(RecordingText.compose('', 'Привет'), 'Привет');
      expect(RecordingText.compose('Черновик', 'Привет'), 'Черновик Привет');
      // Пробел (или перенос строки) уже есть — второй не нужен.
      expect(RecordingText.compose('Черновик ', 'Привет'), 'Черновик Привет');
      expect(RecordingText.compose('Строка\n', 'Привет'), 'Строка\nПривет');
      expect(RecordingText.compose('Черновик', ''), 'Черновик');
    });
  });

  group('поле ввода при записи с текстом', () {
    test('пока пишется — живой текст в копии поля; черновик и его контроллер не тронуты', () async {
      final input = _input('Черновик');
      var touched = 0;
      input.addListener(() => touched++);
      final (recorder, _, api, _) = await transcribingRig();
      final text = _bind(recorder, input);

      await recorder.press();
      await _started();
      expect(text.live.text, 'Черновик'); // распознаватель слушает, слов ещё нет

      api.deliver('При');
      await _delivered();
      expect(text.live.text, 'Черновик При');
      api.deliver('Привет', finalResult: true);
      await _delivered();
      expect(text.live.text, 'Черновик Привет');
      expect(input.text, 'Черновик');
      expect(touched, 0); // частичные обрывки не дёргают «печатает…» и черновик

      // Отпущено — превью: текст один раз попал в само поле, курсор в конце.
      await recorder.release();
      expect(recorder.state, VoiceRecordState.preview);
      expect(input.text, 'Черновик Привет');
      expect(input.selection, const TextSelection.collapsed(offset: 15));
      expect(touched, 1);

      // Отправка голосового (или удаление превью) текста не касается.
      await recorder.sendPreview();
      expect(input.text, 'Черновик Привет');
      expect(touched, 1);
    });

    test('отмена влево — поле и курсор как до нажатия', () async {
      final input = _input('Черновик', cursor: 3);
      var touched = 0;
      input.addListener(() => touched++);
      final (recorder, _, api, _) = await transcribingRig();
      final text = _bind(recorder, input);

      await recorder.press();
      await _started();
      api.deliver('Секрет');
      await _delivered();
      expect(text.live.text, 'Черновик Секрет');

      recorder.move(const Offset(-120, 0));
      await _settled();
      expect(recorder.state, VoiceRecordState.idle);
      expect(input.text, 'Черновик');
      expect(input.selection, const TextSelection.collapsed(offset: 3));
      expect(touched, 0);
    });

    test('слишком короткая запись — поле как было', () async {
      final input = _input('Черновик');
      final (recorder, _, _, _) = await transcribingRig();
      _bind(recorder, input);
      VoiceRecorder.minDuration = const Duration(hours: 1);

      await recorder.press();
      await _started();
      await recorder.release();

      expect(recorder.state, VoiceRecordState.idle);
      expect(input.text, 'Черновик');
    });

    test('молчали — превью без текста, поле как было', () async {
      final input = _input('Черновик');
      final (recorder, _, _, _) = await transcribingRig();
      final text = _bind(recorder, input);

      await recorder.press();
      await _started();
      await recorder.release();

      expect(recorder.state, VoiceRecordState.preview);
      expect(recorder.transcript, '');
      expect(text.live.text, 'Черновик');
      expect(input.text, 'Черновик');
    });

    test('после вставки правки в поле не затираются — ни удалением превью, ни закрытием рекордера', () async {
      final input = _input('');
      final (recorder, _, api, _) = await transcribingRig();
      _bind(recorder, input);

      await recorder.press();
      await _started();
      api.deliver('Привет', finalResult: true);
      await _delivered();
      await recorder.release();
      expect(input.text, 'Привет');

      // Пользователь дописал — превью ещё висит.
      input.value = const TextEditingValue(text: 'Привет!', selection: TextSelection.collapsed(offset: 7));
      await recorder.discardPreview();
      expect(input.text, 'Привет!');
      expect(input.selection, const TextSelection.collapsed(offset: 7));
    });

    test('голосовое отправлено — надиктованный текст уходит из поля, черновик и курсор как были', () async {
      final input = _input('Черновик', cursor: 3);
      final (recorder, _, api, _) = await _rigWithText(input);
      await recorder.press();
      await _started();
      api.deliver('Привет', finalResult: true);
      await _delivered();
      await recorder.release();
      expect(input.text, 'Черновик Привет');

      await recorder.sendPreview();
      expect(input.text, 'Черновик');
      expect(input.selection, const TextSelection.collapsed(offset: 3));
    });

    test('поле было пустым, голосовое отправлено — поле пустое', () async {
      final input = _input('');
      final (recorder, _, api, _) = await _rigWithText(input);
      await recorder.press();
      await _started();
      api.deliver('Привет', finalResult: true);
      await _delivered();
      await recorder.release();
      expect(input.text, 'Привет');

      await recorder.sendPreview();
      expect(input.text, '');
      expect(input.selection, const TextSelection.collapsed(offset: 0));
    });

    test('текст после вставки правили — отправка голосового поле не трогает', () async {
      final input = _input('');
      final (recorder, _, api, _) = await _rigWithText(input);
      await recorder.press();
      await _started();
      api.deliver('Привет', finalResult: true);
      await _delivered();
      await recorder.release();
      input.value = const TextEditingValue(text: 'Привет!', selection: TextSelection.collapsed(offset: 7));

      await recorder.sendPreview();
      expect(input.text, 'Привет!');
    });

    test('текст уже отправили, поле пустое — голосовое отправлено, поле так и осталось пустым', () async {
      final input = _input('');
      final (recorder, _, api, _) = await _rigWithText(input);
      await recorder.press();
      await _started();
      api.deliver('Привет', finalResult: true);
      await _delivered();
      await recorder.release();
      input.clear(); // отправили текст кнопкой отправки

      await recorder.sendPreview();
      expect(input.text, '');
    });

    test('корзина — голосовое выбросили, текст остаётся: его ещё можно отправить', () async {
      final input = _input('');
      final (recorder, _, api, _) = await _rigWithText(input);
      await recorder.press();
      await _started();
      api.deliver('Привет', finalResult: true);
      await _delivered();
      await recorder.release();

      await recorder.discardPreview();
      expect(input.text, 'Привет');
    });

    test('вторая запись дописывает к уже вставленному тексту', () async {
      final input = _input('');
      final (recorder, _, api, _) = await transcribingRig();
      _bind(recorder, input);

      await recorder.press();
      await _started();
      api.deliver('Привет', finalResult: true);
      await _delivered();
      await recorder.release();
      expect(input.text, 'Привет');

      await recorder.press(); // старое превью сменяется новой записью
      await _started();
      api.deliver('Как дела', finalResult: true);
      await _delivered();
      expect(input.text, 'Привет'); // пока пишется — поле не трогают
      await recorder.release();

      expect(input.text, 'Привет Как дела');
    });

    test('текст поля за запись поменяли извне — надиктованное в конец новому', () async {
      final input = _input('');
      final (recorder, _, api, _) = await transcribingRig();
      _bind(recorder, input);

      await recorder.press();
      await _started();
      // Например, пришёл черновик с другого устройства.
      input.text = 'Черновик';
      api.deliver('Привет', finalResult: true);
      await _delivered();
      await recorder.release();

      expect(input.text, 'Черновик Привет');
    });

    test('обычная запись (без отдачи звука) поле не трогает', () async {
      final input = _input('Черновик');
      final (recorder, _, _, _) = await transcribingRig(fed: false);
      final text = _bind(recorder, input);
      expect(recorder.transcribing, isFalse);

      // Обычная запись идёт (панель на месте), но звук распознавателю не
      // отдаётся — живого текста нет.
      recorder.state = VoiceRecordState.recording;
      recorder.notifyListeners();
      expect(text.live.text, '');
      recorder.state = VoiceRecordState.idle;
      recorder.notifyListeners();

      expect(input.text, 'Черновик');
    });

    test('уведомления рекордера вне записи с текстом — без последствий', () async {
      final input = _input('Черновик');
      final (recorder, _, _, _) = await transcribingRig();
      final text = _bind(recorder, input);

      recorder.holdHint = true; // подсказка «Удерживайте» после короткой записи
      recorder.notifyListeners();
      expect(input.text, 'Черновик');
      expect(text.live.text, '');
    });
  });

  group('превью уходит вместе с отправкой (RecordingText.goesWithSend)', () {
    // Текст отправлен новым сообщением — превью уходит всегда (решение
    // пользователя 2026-12-21 после 0.0.720); правка сообщения и пересылка без
    // текста — только вместе с надиктованным этой записью.
    bool send(RecordingText text, {bool hasText = true}) => text.goesWithSend(editing: false, hasText: hasText);
    bool edit(RecordingText text) => text.goesWithSend(editing: true, hasText: true);

    /// Запись с [words] осталась превью; надиктованное — в поле.
    Future<(VoiceRecorder, RecordingText)> previewed(TextEditingController input, {String words = 'Привет'}) async {
      final (recorder, _, api, _) = await transcribingRig();
      final text = _bind(recorder, input);
      await recorder.press();
      await _started();
      api.deliver(words, finalResult: true);
      await _delivered();
      await recorder.release();
      expect(recorder.state, VoiceRecordState.preview);
      return (recorder, text);
    }

    test('надиктованный в поле — один, с черновиком до него или с дописанным после', () async {
      final input = _input('Черновик');
      final (_, text) = await previewed(input);
      expect(input.text, 'Черновик Привет');
      expect(text.dictated, isTrue);

      input.text = 'Черновик Привет, как дела';
      expect(text.dictated, isTrue);
      expect(send(text), isTrue);
      expect(edit(text), isTrue);
    });

    test('надиктованное стёрли и отправили другое — превью всё равно уходит', () async {
      final input = _input('');
      final (_, text) = await previewed(input);

      input.text = 'Другое';
      expect(text.dictated, isFalse);
      expect(send(text), isTrue, reason: 'отправили текст — голосовое убирается, какое бы текст ни был');
      expect(edit(text), isFalse, reason: 'правка чужого сообщения — не отправка текста');
    });

    test('в надиктованном правили — превью уходит с любым отправленным текстом', () async {
      final input = _input('');
      final (_, text) = await previewed(input, words: 'Првет'); // распознаватель ошибся
      expect(text.dictated, isTrue);

      input.text = 'Привет'; // поправили
      expect(text.dictated, isFalse);
      expect(send(text), isTrue);
      expect(edit(text), isFalse);
    });

    test(
      'записи не было текста (молчали, распознаватель сорвался): текст отправлен — превью уходит, правка и пересылка без текста — нет',
      () async {
        final input = _input('Черновик');
        final (_, text) = await previewed(input, words: '');
        expect(input.text, 'Черновик');
        expect(text.dictated, isFalse);
        expect(send(text), isTrue);
        expect(edit(text), isFalse);
        expect(send(text, hasText: false), isFalse, reason: 'пересылка без текста — голосовое не теряем');
      },
    );

    test('превью ушло — следующая запись считается заново', () async {
      final input = _input('Привет');
      final (recorder, text) = await previewed(input, words: 'Как дела');
      expect(text.dictated, isTrue);

      await recorder.discardPreview();
      expect(recorder.state, VoiceRecordState.idle);
      expect(text.dictated, isFalse);
    });
  });
}
