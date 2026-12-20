import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'fake_speech_api.dart';

/// Диктовка на фейковом плагине с короткими таймаутами (тесты не ждут секунд).
/// [android] — поведение Android-плагина (без него — как на хосте, т. е. iOS).
/// `fed: false` — распознаватель слушает микрофон сам (жест плана 28); запись
/// с текстом (план 29) — см. voice_capture_bridge_test.dart.
VoiceDictation _engine(FakeSpeechApi api, {void Function(DictationFailure)? onFailure, int maxEmptyRestarts = 3, bool android = false}) =>
    VoiceDictation(
      api: api,
      android: android,
      fed: false,
      localesTimeout: const Duration(milliseconds: 40),
      startTimeout: const Duration(milliseconds: 40),
      startGrace: const Duration(milliseconds: 40),
      restartDelay: const Duration(milliseconds: 5),
      restartBackoff: const Duration(milliseconds: 20),
      finalDelay: const Duration(milliseconds: 5),
      maxEmptyRestarts: maxEmptyRestarts,
    )..onFailure = onFailure;

/// Прокрутить очередь микрозадач.
Future<void> _settle() async {
  await Future<void>.delayed(Duration.zero);
}

/// Дать перезапуску после конца фразы состояться (restartDelay 5 мс).
Future<void> _restarted() => Future<void>.delayed(const Duration(milliseconds: 40));

/// Время, за которое ложный конец запроса успел бы и перезапустить слушание
/// (restartDelay 5 мс), и сделать это с длинной паузой (restartBackoff 20 мс).
Future<void> _noRestart() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  setUpAll(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  tearDown(() async {
    // Диктовки тестов никто не dispose-ит: плагин остался бы за прошлой.
    VoiceDictation.debugResetOwner();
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

    test('локаль по умолчанию без списка: язык с известным регионом', () {
      expect(defaultDictationLocale('ru'), 'ru-RU');
      expect(defaultDictationLocale('EN'), 'en-US');
      expect(defaultDictationLocale('fr'), isNull); // регион не знаем — список нужен
    });
  });

  group('VoiceDictation: подготовка', () {
    test('готово: initialize и локаль нашлись', () async {
      final api = FakeSpeechApi();
      final dictation = _engine(api);

      expect(dictation.ready, isFalse);
      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isTrue);
      expect(dictation.listening, isFalse);
    });

    test('язык приложения не поддерживается — не готово', () async {
      final dictation = _engine(FakeSpeechApi());

      await dictation.prepare(languageCode: 'fr');
      expect(dictation.ready, isFalse);
    });

    test('отказ в разрешении (initialize false) — не готово, зона молчит', () async {
      final api = FakeSpeechApi()..initializeResult = false;
      final dictation = _engine(api);

      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isFalse);
    });

    test('initialize падает (Android без <queries>: recognizerNotAvailable) — не готово, больше не пытается', () async {
      final api = FakeSpeechApi()..initializeError = Exception('recognizerNotAvailable');
      final dictation = _engine(api);

      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isFalse);

      // Больше не пытается: инициализация дорогая и уже отказала.
      api.initializeError = null;
      await dictation.prepare(languageCode: 'ru');
      expect(api.initializeCalls, 1);
      expect(dictation.ready, isFalse);
    });

    test('списка языков нет — локаль по умолчанию: готово, поддержку языка подтвердит сам старт', () async {
      final api = FakeSpeechApi()..localesError = Exception('no locales');
      final dictation = _engine(api);

      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isTrue);

      // Не просили список повторно: локаль по умолчанию уже выбрана...
      expect(api.localesCalls, 1);
      await dictation.start();
      expect(api.startedLocaleIds, ['ru-RU']);
      await dictation.finish();
    });

    test('списка нет и регион языка по умолчанию неизвестен — не готово, при следующем нажатии пробует снова', () async {
      final api = FakeSpeechApi()
        ..localesError = Exception('no locales')
        ..localesResult = [LocaleName('de-DE', 'German')];
      final dictation = _engine(api);

      await dictation.prepare(languageCode: 'de');
      expect(dictation.ready, isFalse);

      api.localesError = null;
      await dictation.prepare(languageCode: 'de');
      expect(api.localesCalls, 2);
      expect(dictation.ready, isTrue); // в списке есть de-DE
    });

    test('Android без моста, сбой locales — не готово, при следующем нажатии пробует снова', () async {
      // Плагин слушает сам: списка языков не заменить — поздний ответ на наш
      // запрос (временный распознаватель плагина) может убить уже идущую сессию.
      final api = FakeSpeechApi()..localesError = Exception('no locales');
      final dictation = _engine(api, android: true);

      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isFalse);

      api.localesError = null;
      await dictation.prepare(languageCode: 'ru');
      expect(api.localesCalls, 2);
      expect(dictation.ready, isTrue);
    });

    test(
      'Android без моста: locales не отвечает (плагин глотает сбой checkRecognitionSupport) — не готово по таймауту, повтор на следующем нажатии',
      () async {
        final api = FakeSpeechApi()..localesGate = Completer<void>();
        final dictation = _engine(api, android: true);

        await dictation.prepare(languageCode: 'ru');
        expect(dictation.ready, isFalse);
        expect(api.initializeCalls, 1);

        api.localesGate!.complete();
        await dictation.prepare(languageCode: 'ru');
        expect(api.localesCalls, 2);
        expect(dictation.ready, isTrue);
      },
    );

    test('Android с мостом — список языков не спрашиваем: локаль по умолчанию', () async {
      // Мост есть (fed) — список плагина не нужен и опасен (см. _skipLocales).
      final api = FakeSpeechApi();
      final dictation = VoiceDictation(
        api: api,
        android: true,
        fed: true,
        segmented: true,
        localesTimeout: const Duration(milliseconds: 40),
      );

      await dictation.prepare(languageCode: 'ru');
      expect(api.localesCalls, 0);
      expect(dictation.ready, isTrue);
      await dictation.start();
      expect(api.startedLocaleIds, ['ru-RU']);
      await dictation.finish();
    });

    test('параллельные prepare не гоняют общий плагин дважды', () async {
      final api = FakeSpeechApi()..initializeGate = Completer<bool>();
      final dictation = _engine(api);

      final first = dictation.prepare(languageCode: 'ru');
      final second = dictation.prepare(languageCode: 'ru'); // нажали быстро два раза
      await _settle();
      expect(api.initializeCalls, 1);

      api.initializeGate!.complete(true);
      await Future.wait([first, second]);

      expect(api.initializeCalls, 1);
      expect(api.localesCalls, 1);
      expect(dictation.ready, isTrue);
    });

    test('чат закрыли, пока готовился — дальше ничего не спрашивает: список языков на Android вредит открытым чатам', () async {
      final api = FakeSpeechApi()..initializeGate = Completer<bool>();
      final dictation = _engine(api, android: true);

      final preparing = dictation.prepare(languageCode: 'ru');
      await _settle();
      dictation.dispose();
      api.initializeGate!.complete(true);
      await preparing;

      expect(api.localesCalls, 0);
      expect(dictation.ready, isFalse);
    });

    test('подготовка заранее: разрешения даны — готовит, как нажатие', () async {
      final api = FakeSpeechApi();
      final dictation = _engine(api);

      await dictation.prepareIfPermitted(languageCode: 'ru');
      expect(api.permissionCalls, 1);
      expect(api.initializeCalls, 1);
      expect(api.localesCalls, 1);
      expect(dictation.ready, isTrue);
    });

    test('подготовка заранее: список языков уже не ответил — открытие чата его не переспрашивает, нажатие — да', () async {
      // Каждый запрос без ответа остаётся висеть в системе (Android без моста).
      final api = FakeSpeechApi()
        ..localesError = Exception('no locales')
        ..permission = false;
      final first = _engine(api, android: true);
      await first.prepare(languageCode: 'ru'); // нажатие
      expect(api.localesCalls, 1);

      final second = _engine(api, android: true);
      api.permission = true;
      await second.prepareIfPermitted(languageCode: 'ru'); // открыли другой чат
      expect(api.localesCalls, 1);

      await second.prepare(languageCode: 'ru'); // нажатие — повтор
      expect(api.localesCalls, 2);
    });

    test('подготовка заранее: разрешений нет — ничего не спрашивает и не готовит', () async {
      final api = FakeSpeechApi()..permission = false;
      final dictation = _engine(api);

      await dictation.prepareIfPermitted(languageCode: 'ru');
      expect(api.initializeCalls, 0);
      expect(api.localesCalls, 0);
      expect(dictation.ready, isFalse);

      // Их спросит нажатие — обычной подготовкой.
      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isTrue);
    });

    test('подготовка заранее: проверка разрешения сорвалась — молча, нажатие попробует само', () async {
      final api = FakeSpeechApi()..permissionError = PlatformException(code: 'gone');
      final dictation = _engine(api);

      await dictation.prepareIfPermitted(languageCode: 'ru');
      expect(api.initializeCalls, 0);
      expect(dictation.ready, isFalse);

      await dictation.prepare(languageCode: 'ru');
      expect(dictation.ready, isTrue);
    });

    test('подготовка заранее: уже инициализирована — разрешение не проверяет, язык пересчитывает', () async {
      final api = FakeSpeechApi()..permission = false;
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      expect(api.permissionCalls, 0);

      await dictation.prepareIfPermitted(languageCode: 'en');
      expect(api.permissionCalls, 0);
      await dictation.start();
      expect(api.startedLocaleIds, ['en-US']);
      await dictation.finish();
    });

    test('устройство не умеет (инициализация сорвалась) — заранее не пытается', () async {
      final api = FakeSpeechApi()
        ..initializeError = Exception('recognizerNotAvailable')
        ..permission = false;
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');

      await dictation.prepareIfPermitted(languageCode: 'ru');
      expect(api.permissionCalls, 0);
      expect(api.initializeCalls, 1);
      expect(dictation.ready, isFalse);
    });

    test('чужая подготовка не отбирает плагин у слушающего и не ре-инициализирует', () async {
      final api = FakeSpeechApi();
      final first = _engine(api);
      await first.prepare(languageCode: 'ru');
      await first.start();
      expect(api.initializeCalls, 1);

      // Во втором чате нажали микрофон, пока в первом говорят.
      final second = _engine(api);
      await second.prepare(languageCode: 'ru');
      await second.prepare(languageCode: 'ru'); // повторно — без новой инициализации
      expect(api.initializeCalls, 2); // по одной на экземпляр
      expect(api.startedLocaleIds, ['ru-RU']);

      api.fail(message: 'error_language_not_supported');
      expect(first.ready, isFalse); // ошибка досталась слушающему
      expect(second.ready, isTrue);
    });

    test('старт, пока слушает другой чат, — отказ без отмены чужого слушания', () async {
      final api = FakeSpeechApi();
      final first = _engine(api);
      await first.prepare(languageCode: 'ru');
      await first.start();
      final failures = <DictationFailure>[];
      final second = _engine(api, onFailure: failures.add);
      await second.prepare(languageCode: 'ru');

      expect(await second.start(), isFalse);

      expect(failures, [DictationFailure.notStarted]);
      expect(first.listening, isTrue);
      expect(api.startedLocaleIds, hasLength(1));
      expect(api.cancelCalls, 0);
    });

    test('dispose фоновой диктовки не обрывает слушание владельца', () async {
      final api = FakeSpeechApi();
      final owner = _engine(api);
      await owner.prepare(languageCode: 'ru');
      await owner.start();

      // Панель второго чата закрылась, пока в первом говорят.
      final background = _engine(api);
      await background.prepare(languageCode: 'ru');
      background.dispose();
      await _settle();

      expect(api.cancelCalls, 0);
      expect(owner.listening, isTrue);
      expect(await owner.finish(), isEmpty);
      expect(api.cancelCalls, 1);
    });

    test('поздний старт отпущенной сессии не обрывает слушающего владельца', () async {
      final api = FakeSpeechApi();
      final stale = _engine(api);
      await stale.prepare(languageCode: 'ru');
      final gate = api.startGate = Completer<void>();
      final starting = stale.start(); // ждёт ответа плагина
      await _settle();
      expect(await stale.finish(), isEmpty); // палец отпущен до ответа
      expect(api.cancelCalls, 1);

      // Другой чат начал диктовку и уже слушает.
      final owner = _engine(api);
      await owner.prepare(languageCode: 'ru');
      api.startGate = null;
      expect(await owner.start(), isTrue);

      gate.complete(); // запрос первой сессии дошёл до плагина только сейчас
      expect(await starting, isFalse);
      await _settle();

      expect(api.cancelCalls, 1); // чужой поздний старт не гасит владельца
      expect(owner.listening, isTrue);
    });
  });

  group('VoiceDictation: старт', () {
    test('слушает с локалью языка, частичные результаты копятся', () async {
      final api = FakeSpeechApi();
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');

      expect(await dictation.start(), isTrue);
      expect(api.startedLocaleIds, ['ru-RU']);
      expect(dictation.listening, isTrue);

      api.deliver('Привет');
      expect(dictation.text, 'Привет');
      api.deliver('Привет, как дела');
      expect(dictation.text, 'Привет, как дела');
    });

    test('без готовности — false и без старта', () async {
      final api = FakeSpeechApi();
      final dictation = _engine(api);

      expect(await dictation.start(), isFalse);
      expect(api.startedLocaleIds, isEmpty);
    });

    test('iOS onDeviceError: нет on-device для языка — unsupported, зона скрыта', () async {
      final api = FakeSpeechApi()..startError = Exception('on device recognition is not supported');
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');

      expect(await dictation.start(), isFalse);
      expect(failures, [DictationFailure.unsupported]);
      expect(dictation.ready, isFalse);
      expect(api.cancelCalls, 1); // iOS после этой ошибки всё равно слушает
    });

    test('iOS noRecognizerError: распознавателя для локали нет — unsupported', () async {
      final api = FakeSpeechApi()..startError = Exception('Failed to create speech recognizer');
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');

      expect(await dictation.start(), isFalse);
      expect(failures, [DictationFailure.unsupported]);
      expect(dictation.ready, isFalse);
    });

    test('иная ошибка старта (несколько запросов подряд) — notStarted, зона остаётся', () async {
      final api = FakeSpeechApi()..startError = Exception('multiple_requests');
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');

      expect(await dictation.start(), isFalse);
      expect(failures, [DictationFailure.notStarted]);
      expect(dictation.ready, isTrue);
    });

    test('плагин умер на старте (error_listen_failed без «listening») — notStarted, зона остаётся', () async {
      final api = FakeSpeechApi()..confirmStart = false;
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');

      final starting = dictation.start();
      await _settle();
      api.fail(message: 'error_listen_failed');
      expect(await starting, isFalse);
      expect(failures, [DictationFailure.notStarted]);
      expect(dictation.ready, isTrue);
    });

    test('ошибка языка на старте — unsupported (не notStarted, и один раз)', () async {
      final api = FakeSpeechApi()..confirmStart = false;
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');

      final starting = dictation.start();
      await _settle();
      api.fail(message: 'error_language_not_supported');
      expect(await starting, isFalse);
      expect(failures, [DictationFailure.unsupported]);
      expect(dictation.ready, isFalse);
    });

    test('плагин молчит о старте — notStarted по таймауту, натив погашен', () async {
      final api = FakeSpeechApi()..confirmStart = false;
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');

      expect(await dictation.start(), isFalse);
      expect(failures, [DictationFailure.notStarted]);
      expect(api.cancelCalls, greaterThan(0));
      expect(dictation.ready, isTrue);
    });

    test('натив не вернул из start — notStarted по таймауту, поздний старт гасится', () async {
      final api = FakeSpeechApi()..startGate = Completer<void>();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');

      expect(await dictation.start(), isFalse);
      expect(failures, [DictationFailure.notStarted]);

      // Натив принял запрос уже после отмены и начал слушать.
      api.startGate!.complete();
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(api.startedLocaleIds, ['ru-RU']);
      expect(dictation.listening, isFalse);
      expect(api.cancelCalls, greaterThanOrEqualTo(2)); // и повторно после позднего старта
    });

    test('поздняя отмена после таймаута старта не трогает диктовку другого чата', () async {
      final api = FakeSpeechApi()..startGate = Completer<void>();
      final stale = _engine(api);
      await stale.prepare(languageCode: 'ru');
      expect(await stale.start(), isFalse); // натив не вернул — отмена
      final cancelled = api.cancelCalls;

      // В другом чате уже диктуют, когда срабатывает отложенная отмена.
      final owner = _engine(api);
      await owner.prepare(languageCode: 'ru');
      api.startGate = null;
      expect(await owner.start(), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(api.cancelCalls, cancelled);
      expect(owner.listening, isTrue);
      await owner.finish();
    });

    test('поздняя отмена после таймаута старта не трогает новую сессию того же чата', () async {
      final api = FakeSpeechApi()..startGate = Completer<void>();
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      expect(await dictation.start(), isFalse); // натив не вернул — отмена
      final cancelled = api.cancelCalls;

      // Палец тут же нажал снова — новая сессия уже слушает.
      api.startGate = null;
      expect(await dictation.start(), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 60)); // сработал отложенный cancel

      expect(api.cancelCalls, cancelled);
      expect(dictation.listening, isTrue);
      await dictation.finish();
    });

    test('finish раньше завершения start: поздний старт гасится, слушания нет', () async {
      final api = FakeSpeechApi()..startGate = Completer<void>();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');

      final starting = dictation.start();
      await _settle();
      expect(await dictation.finish(), isEmpty); // палец тут же отпустили

      api.startGate!.complete(); // натив наконец принял запрос
      expect(await starting, isFalse);
      expect(failures, isEmpty);
      expect(dictation.listening, isFalse);
      await _settle();
      expect(api.cancelCalls, greaterThanOrEqualTo(2)); // и повторно после позднего старта
    });

    test('поздний старт после dispose — без onFailure и без повторного старта', () async {
      final api = FakeSpeechApi()..startGate = Completer<void>();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');

      final starting = dictation.start();
      await _settle();
      dictation.dispose();
      api.startGate!.complete();
      expect(await starting, isFalse);

      expect(failures, isEmpty);
      expect(api.cancelCalls, greaterThanOrEqualTo(1)); // микрофон всё равно погашен
    });
  });

  group('VoiceDictation: конец фразы и ошибки', () {
    test('finish возвращает накопленный текст, гасит слушание и отменяет плагин', () async {
      final api = FakeSpeechApi();
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Привет, как дела ');

      expect(await dictation.finish(), 'Привет, как дела');
      expect(dictation.text, isEmpty);
      expect(dictation.listening, isFalse);
      expect(api.cancelCalls, 1);
    });

    test('finish без старта — пустой текст', () async {
      final dictation = _engine(FakeSpeechApi());

      expect(await dictation.finish(), isEmpty);
    });

    test('Android: тишина (статусы конца, затем ошибка speech_timeout) — фраза сохраняется, слушание продолжается', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add, android: true);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Привет');

      // Как на устройстве: плагин гасит свой флаг и шлёт статусы, ошибка — следом.
      api.wentSilent();
      api.ended();
      api.fail(message: 'error_speech_timeout');
      await _restarted();

      expect(failures, isEmpty);
      expect(dictation.ready, isTrue);
      expect(dictation.listening, isTrue); // новый запрос
      expect(api.startedLocaleIds, hasLength(2));
      expect(dictation.text, 'Привет');

      api.deliver('как дела');
      expect(dictation.text, 'Привет как дела');
      expect(await dictation.finish(), 'Привет как дела');
    });

    test('Android: ложный конец запроса (статус без ошибки и результата) — распознаватель жив, повтора нет', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add, android: true);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Привет');

      // Таймер-сирота плагина: секунда после конца речи прошлого запроса.
      api.wentSilent();
      api.ended();
      await _noRestart();

      expect(api.startedLocaleIds, hasLength(1));
      expect(dictation.listening, isTrue);
      expect(dictation.text, 'Привет');
      expect(failures, isEmpty);

      // Сессия жива: результаты идут...
      api.deliver('Привет, как дела');
      expect(dictation.text, 'Привет, как дела');
      // ...и кончается сама — как тишина на устройстве.
      api.wentSilent();
      api.ended();
      api.fail(message: 'error_speech_timeout');
      await _restarted();

      expect(api.startedLocaleIds, hasLength(2));
      expect(dictation.text, 'Привет, как дела');
      expect(failures, isEmpty);
      expect(await dictation.finish(), 'Привет, как дела');
    });

    test('Android: как на устройстве — тишина, ложный конец следующего запроса, снова тишина: без сбоя', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add, android: true, maxEmptyRestarts: 30);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      for (var i = 0; i < 3; i++) {
        api.wentSilent();
        api.ended();
        api.fail(message: 'error_speech_timeout');
        await _restarted();
        expect(api.startedLocaleIds, hasLength(i + 2));

        // Таймер-сирота прошлого запроса: повтор на живой сессии получил бы error_client.
        api.wentSilent();
        api.ended();
        await _noRestart();
        expect(api.startedLocaleIds, hasLength(i + 2));
        expect(dictation.listening, isTrue);
      }

      expect(failures, isEmpty);
      await dictation.finish();
    });

    test('Android: финальный результат, затем ложный конец нового запроса — речь не теряется', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add, android: true);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Первая фраза', finalResult: true);
      await _restarted();
      expect(api.startedLocaleIds, hasLength(2));

      api.wentSilent();
      api.ended();
      await _noRestart();
      expect(api.startedLocaleIds, hasLength(2));
      expect(dictation.listening, isTrue);

      api.deliver('Вторая');
      expect(dictation.text, 'Первая фраза Вторая');
      expect(failures, isEmpty);
      expect(await dictation.finish(), 'Первая фраза Вторая');
    });

    test('iOS: конец фразы статусом done + error_no_match — продолжаем слушать', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Первая фраза');

      api.ended();
      api.fail(message: 'error_no_match');
      await _restarted();

      expect(failures, isEmpty);
      expect(api.startedLocaleIds, hasLength(2));
      expect(dictation.text, 'Первая фраза');
    });

    test('iOS: обычный конец фразы (финальный результат, затем done) — продолжаем слушать', () async {
      final api = FakeSpeechApi();
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Первая');
      api.deliver('Первая фраза', finalResult: true);
      api.ended();
      await _restarted();

      expect(api.startedLocaleIds, hasLength(2));
      expect(dictation.text, 'Первая фраза'); // финал заменил частичный
      api.deliver('Вторая');
      expect(dictation.text, 'Первая фраза Вторая');
    });

    test('финальный результат — новый запрос сразу, прошлый гасим сами, статус конца вслед не удваивает повтор', () async {
      final api = FakeSpeechApi();
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      // Android: плагин держит распознаватель занятым ещё секунду — не ждём.
      api.deliver('Первая фраза', finalResult: true);
      await _settle();
      expect(api.cancelCalls, 1);

      // Статусы конца гашеного запроса приходят до нового «listening» и
      // уже ничего не значат.
      api.wentSilent();
      api.ended();
      await _restarted();

      expect(api.startedLocaleIds, hasLength(2));
      expect(dictation.listening, isTrue);
      expect(dictation.text, 'Первая фраза');

      api.deliver('Вторая');
      expect(dictation.text, 'Первая фраза Вторая');
      expect(await dictation.finish(), 'Первая фраза Вторая');
    });

    test('пустой «финальный» результат подряд — тоже ограничен лимитом пустых повторов', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add, maxEmptyRestarts: 3);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      for (var i = 0; i < 4; i++) {
        api.deliver('  ', finalResult: true);
        await _restarted();
      }

      expect(failures, [DictationFailure.notStarted]);
      expect(dictation.listening, isFalse);
      expect(api.startedLocaleIds, hasLength(4)); // старт + три повтора
    });

    test('повтор ждёт отмену прошлого запроса: медленный cancel не оставляет «занято»', () async {
      final api = FakeSpeechApi()
        ..cancelGate = Completer<void>()
        ..cancelTimeout = const Duration(milliseconds: 40);
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      api.deliver('Первая фраза', finalResult: true);
      await Future<void>.delayed(const Duration(milliseconds: 20)); // отмена всё ещё идёт (лимит её — 40 мс)
      expect(api.cancelCalls, 1);
      expect(api.startedLocaleIds, hasLength(1)); // новый запрос не стартует поверх отмены

      api.cancelGate!.complete();
      await _restarted();
      expect(api.startedLocaleIds, hasLength(2));
      await dictation.finish();
    });

    test('cancel завис — finish всё равно возвращает текст и отпускает палец', () async {
      final api = FakeSpeechApi()
        ..cancelGate = Completer<void>()
        ..cancelTimeout = const Duration(milliseconds: 40);
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Успел');

      expect(await dictation.finish(), 'Успел'); // таймаут отмены — 40 мс в тестах
      expect(dictation.listening, isFalse);
    });

    test('палец отпущен до таймаута старта — отложенная отмена всё равно гасит поздний старт', () async {
      final api = FakeSpeechApi()..startGate = Completer<void>();
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      final starting = dictation.start();
      await _settle();
      expect(await dictation.finish(), isEmpty); // палец отпущен, пока натив стартовал
      expect(api.cancelCalls, 1);

      expect(await starting, isFalse); // таймаут старта догнал уже отпущенную сессию
      await Future<void>.delayed(const Duration(milliseconds: 60)); // сработал отложенный cancel

      expect(api.cancelCalls, 2); // поздний нативный старт не оставит микрофон
    });

    test('повтор ждал отмену, а палец уже отпустили и нажали снова — в новой сессии один запрос', () async {
      final api = FakeSpeechApi()
        ..cancelGate = Completer<void>()
        ..cancelTimeout = const Duration(milliseconds: 20);
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Первая фраза', finalResult: true); // отмена зависла на шлюзе
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(await dictation.finish(), 'Первая фраза');
      expect(await dictation.start(), isTrue); // новый жест — новая сессия
      api.cancelGate!.complete();
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(api.startedLocaleIds, hasLength(2)); // отложенный повтор чужой сессии не стартовал
      expect(dictation.listening, isTrue);
      await dictation.finish();
    });

    test('отложенная отмена после зависшего старта освобождает микрофон и после finish', () async {
      final api = FakeSpeechApi()..startGate = Completer<void>();
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      expect(await dictation.start(), isFalse);
      expect(await dictation.finish(), isEmpty); // рекордер гасит сессию при сбое
      final cancelled = api.cancelCalls;

      await Future<void>.delayed(const Duration(milliseconds: 60)); // сработал отложенный cancel

      expect(api.cancelCalls, cancelled + 1); // поздний нативный старт не оставит микрофон
    });

    test('пока перезапуск ждёт отмену, второе событие конца фразы не планирует ещё один запуск', () async {
      final api = FakeSpeechApi()
        ..cancelGate = Completer<void>()
        ..cancelTimeout = const Duration(milliseconds: 40);
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Фраза', finalResult: true); // перезапуск ждёт подвисшую отмену
      await Future<void>.delayed(const Duration(milliseconds: 10));
      api.fail(message: 'error_no_match'); // дубль конца фразы (iOS: done + ошибка)
      api.cancelGate!.complete();
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(api.startedLocaleIds, hasLength(2)); // старт + один перезапуск
      expect(dictation.listening, isTrue);
      await dictation.finish();
    });

    test('результат до «listening» нового запроса — чужой хвост, не подменяет текст', () async {
      final api = FakeSpeechApi()..confirmStart = false;
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      final starting = dictation.start();
      await _settle();
      api.deliver('Чужой хвост'); // прошлой сессии: свой запрос ещё не начал слушать
      api.listening();
      expect(await starting, isTrue);

      expect(dictation.text, isEmpty);
      api.deliver('Своё');
      expect(dictation.text, 'Своё');
      await dictation.finish();
    });

    test('старт другой диктовки не обгоняет идущую отмену плагина', () async {
      final api = FakeSpeechApi()..cancelGate = Completer<void>();
      final first = _engine(api);
      await first.prepare(languageCode: 'ru');
      await first.start();
      unawaited(first.finish()); // палец отпущен, отмена ещё идёт
      await _settle();
      expect(api.cancelCalls, 1);

      final second = _engine(api);
      await second.prepare(languageCode: 'ru');
      final starting = second.start();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(api.startedLocaleIds, hasLength(1)); // чужая отмена не должна сорвать старт

      api.cancelGate!.complete();
      expect(await starting, isTrue);
      expect(api.startedLocaleIds, hasLength(2));
      await second.finish();
    });

    test('finish после финального результата, до повтора — текст на месте, повтора нет', () async {
      final api = FakeSpeechApi();
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Готово', finalResult: true);

      expect(await dictation.finish(), 'Готово');
      await _restarted();

      expect(api.startedLocaleIds, hasLength(1));
    });

    test('конец фразы сразу после старта — повтор с длинной паузой, чтобы не крутить запросы', () async {
      final api = FakeSpeechApi();
      final dictation = VoiceDictation(
        api: api,
        fed: false,
        localesTimeout: const Duration(milliseconds: 40),
        startTimeout: const Duration(milliseconds: 40),
        restartDelay: const Duration(milliseconds: 5),
        restartBackoff: const Duration(milliseconds: 300),
      );
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      // Слушали меньше секунды, распознаватель тут же отдал «тишина».
      api.fail(message: 'error_speech_timeout');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(api.startedLocaleIds, hasLength(1));

      await Future<void>.delayed(const Duration(milliseconds: 350));
      expect(api.startedLocaleIds, hasLength(2));
      await dictation.finish();
    });

    test('finish во время паузы перед повторным запросом — повторного запроса нет', () async {
      final api = FakeSpeechApi();
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Текст');

      api.ended();
      expect(await dictation.finish(), 'Текст');
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(api.startedLocaleIds, hasLength(1));
    });

    test('iOS: сбой после статуса конца (сеть) — отложенный повтор отменён, слушание прекращено, текст остаётся', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Успел');

      api.ended();
      api.fail(message: 'error_speech_recognizer_connection_invalidated');
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(failures, [DictationFailure.notStarted]);
      expect(dictation.listening, isFalse);
      expect(dictation.ready, isTrue);
      expect(await dictation.finish(), 'Успел');
      expect(api.startedLocaleIds, hasLength(1)); // повторов нет
    });

    test('Android: устойчивая ошибка (сеть) — не перезапускаем, объясняем один раз', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add, android: true);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      // Как на устройстве: статусы конца, затем ошибка.
      api.wentSilent();
      api.ended();
      api.fail(message: 'error_network');
      api.fail(message: 'error_network'); // дубль
      await _restarted();

      expect(failures, [DictationFailure.notStarted]);
      expect(dictation.listening, isFalse);
      expect(api.startedLocaleIds, hasLength(1));
    });

    test('Android: «занято» на старте — гасим принудительно и пробуем ещё раз, без объяснения', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add, android: true);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      // Плагин подтвердил старт, а распознаватель ответил: прошлой сессии его не отдали.
      api.fail(message: 'error_client');
      await _restarted();

      expect(failures, isEmpty);
      expect(api.cancelCalls, 1);
      expect(api.startedLocaleIds, hasLength(2));
      expect(dictation.listening, isTrue);
      await dictation.finish();
    });

    test('Android: «занято» снова на старте — слушание прекращается, один notStarted', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add, android: true);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      api.fail(message: 'error_client');
      await _restarted();
      api.fail(message: 'error_busy');
      await _restarted();

      expect(failures, [DictationFailure.notStarted]);
      expect(api.startedLocaleIds, hasLength(2));
      expect(dictation.listening, isFalse);
    });

    test('Android: «занято» позже старта — это сбой слушания, без повтора', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add, android: true);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      await _noRestart(); // запрос пережил startGrace (40 мс)

      api.fail(message: 'error_client');
      await _restarted();

      expect(failures, [DictationFailure.notStarted]);
      expect(api.startedLocaleIds, hasLength(1));
    });

    test('iOS: «занято» на старте — не лечится повтором', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      api.fail(message: 'error_client');
      await _restarted();

      expect(failures, [DictationFailure.notStarted]);
      expect(api.startedLocaleIds, hasLength(1));
    });

    test('тишина подряд: после лимита пустых повторов слушание прекращается с notStarted', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add, maxEmptyRestarts: 3);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      // Распознаватель четыре раза подряд не услышал ни слова.
      for (var i = 0; i < 4; i++) {
        api.fail(message: 'error_speech_timeout');
        await _restarted();
      }

      expect(failures, [DictationFailure.notStarted]);
      expect(dictation.listening, isFalse);
      expect(api.startedLocaleIds, hasLength(4)); // старт + три повтора
    });

    test('фатальная ошибка посреди фразы (iOS 102: модель не скачана) — unsupported, зона скрыта', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      api.deliver('Успел');

      api.fail(message: 'error_assets_not_installed');
      await _settle();

      expect(failures, [DictationFailure.unsupported]);
      expect(dictation.ready, isFalse);
      expect(dictation.listening, isFalse);
      expect(await dictation.finish(), 'Успел'); // сказанное не теряется
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(api.startedLocaleIds, hasLength(1)); // и повторов нет
    });

    test('фатальная ошибка без сессии (хвост прошлой) прячет зону, но никого не прерывает', () async {
      final api = FakeSpeechApi();
      final failures = <DictationFailure>[];
      final dictation = _engine(api, onFailure: failures.add);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      await dictation.finish(); // палец отпущен, распознавание погашено

      api.fail(message: 'error_assets_not_installed'); // iOS доложил уже после отмены
      await _settle();

      expect(failures, isEmpty);
      expect(dictation.ready, isFalse); // устройство не умеет — зону не показываем
    });

    test('dispose владельца отвязывает обработчиков общего плагина', () async {
      final api = FakeSpeechApi();
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();
      expect(api.onStatus, isNotNull);

      dictation.dispose();
      await _settle();

      expect(api.onError, isNull); // плагин не держит уничтоженную диктовку
      expect(api.onStatus, isNull);
      expect(api.onResult, isNull);
    });

    test('dispose при слушании гасит распознавание и больше не нотифицирует', () async {
      final api = FakeSpeechApi();
      final dictation = _engine(api);
      await dictation.prepare(languageCode: 'ru');
      await dictation.start();

      dictation.dispose();
      await _settle();

      expect(api.cancelCalls, 1);
      expect(dictation.ready, isFalse);
      api.deliver('Поздно'); // поздние колбэки мимо
      api.fail();
    });
  });
}
