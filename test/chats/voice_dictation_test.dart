import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

class _FakeSpeechApi implements SpeechApi {
  _FakeSpeechApi();

  bool initializeResult = true;
  Object? initializeError;
  List<LocaleName> localesResult = [LocaleName('ru-RU', 'Russian'), LocaleName('en-US', 'English'), LocaleName('en-GB', 'English (UK)')];
  Object? localesError;
  bool startResult = true; // false — сбой старта (ListenFailedException из плагина)
  Object? startError;

  final List<String> startedLocaleIds = [];
  bool cancelled = false;
  void Function(SpeechRecognitionResult)? onResult;
  void Function(SpeechRecognitionError)? onError;

  @override
  Future<bool> initialize({void Function(SpeechRecognitionError error)? onError, void Function(String status)? onStatus}) async {
    if (initializeError != null) throw initializeError!;
    this.onError = onError;
    return initializeResult;
  }

  @override
  Future<List<LocaleName>> locales() async {
    if (localesError != null) throw localesError!;
    return localesResult;
  }

  @override
  Future<void> start({required String localeId, required void Function(SpeechRecognitionResult result) onResult}) async {
    if (startError != null) throw startError!;
    if (!startResult) throw Exception('listen failed');
    startedLocaleIds.add(localeId);
    this.onResult = onResult;
  }

  @override
  Future<void> cancel() async {
    cancelled = true;
  }

  void deliver(String text) => onResult?.call(SpeechRecognitionResult([SpeechRecognitionWords(text, null, 0.9)], ResultType.partial.value));
}

SpeechRecognitionError _error() => SpeechRecognitionError('error_recognizer', true);

void main() {
  setUpAll(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  tearDown(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  group('dictationLocaleId', () {
    const locales = ['en-GB', 'ru-RU', 'en-US', 'de-DE'];

    test('ru → ru-RU', () {
      expect(dictationLocaleId('ru', locales), 'ru-RU');
    });

    test('en → en-US (регион по умолчанию), даже если en-GB раньше в списке', () {
      expect(dictationLocaleId('en', locales), 'en-US');
    });

    test('язык, которого нет в поддерживаемых, — null', () {
      expect(dictationLocaleId('fr', locales), isNull);
    });

    test('без региона по умолчанию — первая подходящая', () {
      expect(dictationLocaleId('de', locales), 'de-DE');
    });

    test('регистр языка не важен', () {
      expect(dictationLocaleId('RU', locales), 'ru-RU');
    });
  });

  group('VoiceDictation', () {
    test('готово: initialize и локаль нашлись', () async {
      final api = _FakeSpeechApi();
      final dictation = VoiceDictation(api: api);

      expect(dictation.ready, isFalse);
      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isTrue);
      expect(dictation.listening, isFalse);
    });

    test('язык приложения не поддерживается — не готово', () async {
      final dictation = VoiceDictation(api: _FakeSpeechApi());

      await dictation.prepare(languageCode: 'fr');
      expect(dictation.ready, isFalse);
    });

    test('отказ в разрешении (initialize false) — не готово', () async {
      final api = _FakeSpeechApi()..initializeResult = false;
      final dictation = VoiceDictation(api: api);

      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isFalse);
    });

    test('сбой initialize не бросает и помечает движок сломанным', () async {
      final api = _FakeSpeechApi()..initializeError = Exception('permission crash');
      final dictation = VoiceDictation(api: api);

      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isFalse);

      // Сломанный движок больше не пытается инициализироваться.
      api.initializeError = null;
      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isFalse);
    });

    test('сбой locales не бросает и помечает движок сломанным', () async {
      final api = _FakeSpeechApi()..localesError = Exception('no locales');
      final dictation = VoiceDictation(api: api);

      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isFalse);
    });

    test('dictate: частичные результаты копятся, стартуют с локалью языка', () async {
      final api = _FakeSpeechApi();
      final dictation = VoiceDictation(api: api);
      await dictation.prepare(languageCode: 'ru');

      expect(await dictation.start(), isTrue);
      expect(api.startedLocaleIds, ['ru-RU']);

      api.deliver('Привет');
      expect(dictation.text, 'Привет');
      api.deliver('Привет, как дела');
      expect(dictation.text, 'Привет, как дела');
    });

    test('dictate без готовности — false и без старта', () async {
      final api = _FakeSpeechApi();
      final dictation = VoiceDictation(api: api);

      expect(await dictation.start(), isFalse);
      expect(api.startedLocaleIds, isEmpty);
    });

    test('сбой старта возвращает false и скрывает зону до конца запуска', () async {
      final api = _FakeSpeechApi()..startResult = false;
      final dictation = VoiceDictation(api: api);
      await dictation.prepare(languageCode: 'ru');

      expect(await dictation.start(), isFalse);
      expect(dictation.ready, isFalse);
      expect(api.startedLocaleIds, isEmpty);
    });

    test('finish возвращает накопленный текст, гасит слушание и отменяет плагин', () async {
      final api = _FakeSpeechApi();
      final dictation = VoiceDictation(api: api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Привет, как дела ');

      expect(await dictation.finish(), 'Привет, как дела');
      expect(dictation.text, isEmpty);
      expect(dictation.listening, isFalse);
      expect(api.cancelled, isTrue);
    });

    test('finish без старта — пустой текст', () async {
      final dictation = VoiceDictation(api: _FakeSpeechApi());

      expect(await dictation.finish(), isEmpty);
    });

    test('постоянная ошибка распознавания скрывает зону', () async {
      final api = _FakeSpeechApi();
      final dictation = VoiceDictation(api: api);
      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isTrue);
      await dictation.start();

      // Ошибка приходит из колбэка, зарегистрированного в initialize.
      api.onError?.call(_error());
      expect(dictation.ready, isFalse);
      expect(dictation.text, isEmpty);
    });
  });
}
