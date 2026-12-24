import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/calls.dart';

// Решения аудио-активации iOS (план 34-call-mic-journal, IPR-7Q82Q1).
// Сценарии — из таблиц Codex-ревью плана: гонка раннего didActivate с
// конфигурацией и решением watchdog по фактическому вводу сессии
// (синтетический cold-start restore движок включает, но сессию не
// активирует — решаем по вводу, а не по флагам событий).
void main() {
  group('гейт движка при конфигурации CallKit-звонка', () {
    test('активации ещё не было — движок глушится до didActivate', () {
      expect(Calls.shouldGateEngineForCallKit(callKitActivated: false), isTrue);
    });

    test('didActivate обогнал конфигурацию — движок не глушим (повторный none убил бы рабочий микрофон)', () {
      expect(Calls.shouldGateEngineForCallKit(callKitActivated: true), isFalse);
    });
  });

  group('watchdog активации CallKit', () {
    test('звонок жив, комната наша, ввода нет — активируем вручную', () {
      expect(Calls.watchdogShouldActivate(callAlive: true, isOurRoom: true, onHold: false, inputPresent: false), isTrue);
    });

    test('ввод сессии уже есть (didActivate пришёл или был синтетический restore со вводом) — не трогаем', () {
      expect(Calls.watchdogShouldActivate(callAlive: true, isOurRoom: true, onHold: false, inputPresent: true), isFalse);
    });

    test('hold (и didDeactivate при чужом звонке) — не активируем самовольно', () {
      expect(Calls.watchdogShouldActivate(callAlive: true, isOurRoom: true, onHold: true, inputPresent: false), isFalse);
    });

    test('комната не наша (звонок сменился) — не активируем', () {
      expect(Calls.watchdogShouldActivate(callAlive: true, isOurRoom: false, onHold: false, inputPresent: false), isFalse);
    });

    test('звонок завершён — не активируем', () {
      expect(Calls.watchdogShouldActivate(callAlive: false, isOurRoom: true, onHold: false, inputPresent: false), isFalse);
    });
  });
}
