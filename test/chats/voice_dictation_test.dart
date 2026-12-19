import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';

import 'fake_speech_api.dart';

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

    test('подчёркивание в идентификаторе устройства и локаль без региона', () {
      expect(dictationLocaleId('ru', ['ru_RU']), 'ru_RU');
      expect(dictationLocaleId('ru', ['ru']), 'ru');
    });
  });

  group('VoiceDictation', () {
    test('готово: initialize и локаль нашлись', () async {
      final api = FakeSpeechApi();
      final dictation = VoiceDictation(api: api);

      expect(dictation.ready, isFalse);
      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isTrue);
      expect(dictation.listening, isFalse);
    });

    test('язык приложения не поддерживается — не готово', () async {
      final dictation = VoiceDictation(api: FakeSpeechApi());

      await dictation.prepare(languageCode: 'fr');
      expect(dictation.ready, isFalse);
    });

    test('отказ в разрешении (initialize false) — не готово', () async {
      final api = FakeSpeechApi()..initializeResult = false;
      final dictation = VoiceDictation(api: api);

      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isFalse);
    });

    test('сбой initialize не бросает и помечает движок сломанным', () async {
      final api = FakeSpeechApi()..initializeError = Exception('permission crash');
      final dictation = VoiceDictation(api: api);

      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isFalse);

      // Сломанный движок больше не пытается инициализироваться.
      api.initializeError = null;
      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isFalse);
    });

    test('сбой locales не бросает и помечает движок сломанным', () async {
      final api = FakeSpeechApi()..localesError = Exception('no locales');
      final dictation = VoiceDictation(api: api);

      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isFalse);
    });

    test('dictate: частичные результаты копятся, стартуют с локалью языка', () async {
      final api = FakeSpeechApi();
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
      final api = FakeSpeechApi();
      final dictation = VoiceDictation(api: api);

      expect(await dictation.start(), isFalse);
      expect(api.startedLocaleIds, isEmpty);
    });

    test('сбой старта возвращает false и скрывает зону до конца запуска', () async {
      final api = FakeSpeechApi()..startResult = false;
      final dictation = VoiceDictation(api: api);
      await dictation.prepare(languageCode: 'ru');

      expect(await dictation.start(), isFalse);
      expect(dictation.ready, isFalse);
      expect(api.startedLocaleIds, isEmpty);
    });

    test('finish возвращает накопленный текст, гасит слушание и отменяет плагин', () async {
      final api = FakeSpeechApi();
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
      final dictation = VoiceDictation(api: FakeSpeechApi());

      expect(await dictation.finish(), isEmpty);
    });

    test('постоянная ошибка распознавания скрывает зону', () async {
      final api = FakeSpeechApi();
      final dictation = VoiceDictation(api: api);
      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isTrue);
      await dictation.start();

      // Ошибка приходит из колбэка, зарегистрированного в initialize.
      api.fail();
      expect(dictation.ready, isFalse);
      expect(dictation.text, isEmpty);
    });

    test('временная ошибка (тишина) не убивает фичу', () async {
      final api = FakeSpeechApi();
      final dictation = VoiceDictation(api: api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      api.fail(permanent: false);
      expect(dictation.ready, isTrue);
    });

    test('повторный prepare переподключает обработчики общего плагина', () async {
      final api = FakeSpeechApi();
      final dictation = VoiceDictation(api: api);
      await dictation.prepare(languageCode: 'ru');
      expect(api.initializeCalls, 1);

      // Возврат в чат после другого чата: инициализация плагина idempotent-
      // на, но обработчики ошибок должны снова указывать на эту диктовку.
      await dictation.prepare(languageCode: 'ru');
      expect(api.initializeCalls, 2);
      expect(dictation.ready, isTrue);
    });

    test('сбой устаревшего start не ломает новую сессию', () async {
      final api = FakeSpeechApi()
        ..startGate = Completer<void>()
        ..startResult = false;
      final dictation = VoiceDictation(api: api);
      await dictation.prepare(languageCode: 'ru');

      unawaited(dictation.start()); // первая сессия висит в гейте
      await Future<void>.delayed(Duration.zero);
      await dictation.finish(); // палец отпущен — началась новая сессия
      expect(dictation.ready, isTrue);

      // Гейт открыт: первый start выбрасывает уже устаревшим.
      api.startGate!.complete();
      await Future<void>.delayed(Duration.zero);

      expect(dictation.ready, isTrue); // новая сессия не пострадала

      // Новая попытка (уже без сбоя плагина) работает.
      api.startResult = true;
      expect(await dictation.start(), isTrue);
    });

    test('finish раньше завершения start: поздний старт и результаты мимо', () async {
      final api = FakeSpeechApi();
      final dictation = VoiceDictation(api: api);
      await dictation.prepare(languageCode: 'ru');

      unawaited(dictation.start()); // палец дошёл до «→A»…
      final text = await dictation.finish(); // …и тут же отпустил
      expect(text, isEmpty);

      await Future<void>.delayed(Duration.zero); // start завершился
      expect(dictation.listening, isFalse);
      api.deliver('Поздно'); // запоздалый результат прошлой сессии
      expect(dictation.text, isEmpty);
    });

    test('dispose во время prepare не бросает нотификации после смерти', () async {
      final api = FakeSpeechApi()..initializeGate = Completer<bool>();
      final dictation = VoiceDictation(api: api);
      final preparing = dictation.prepare(languageCode: 'ru');

      dictation.dispose();
      api.initializeGate!.complete(true);
      await preparing; // notifyListeners после dispose — assertion

      expect(dictation.ready, isFalse);
      await dictation.finish(); // тоже не бросает
    });
  });
}
