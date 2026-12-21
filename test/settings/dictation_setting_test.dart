import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:messenger/cubit.dart';
import 'package:messenger/device_performance.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/screens/chats/chat_common.dart';
import 'package:messenger/screens/settings/settings_data_common.dart';
import 'package:messenger/screens/settings/settings_data_cupertino.dart';
import 'package:messenger/screens/settings/settings_data_material.dart';
import 'package:messenger/settings.dart';

// Переключатель «Диктовка в голосовых сообщениях» (план 31): условие показа,
// подписи, логика включения (на iOS — через разрешение на распознавание речи),
// обе строки — Cupertino и Material — и чтение настройки чатом.

/// Наблюдатель без журналирования (см. setUpAll).
class _SilentObserver extends BlocObserver {}

/// Доступ к распознаванию речи: значения и счётчики запросов.
class _Permission implements DictationSpeechPermission {
  bool grantedNow = true;
  bool permanent = false;
  bool restrictedNow = false;
  int requests = 0;
  int settingsOpens = 0;

  /// Открыть системные настройки не вышло.
  bool settingsFail = false;

  /// Не null — ответ системы на запрос ждёт его (диалог открыт).
  Completer<bool>? gate;

  /// Не null — проверка `granted()` ждёт его: началась раньше запроса права.
  Completer<bool>? checkGate;

  /// Что ответит следующий запрос, когда нет [gate]; `null` — как сейчас.
  bool? grantOnRequest;

  @override
  Future<bool> granted() async => checkGate == null ? grantedNow : await checkGate!.future;

  @override
  Future<bool> request() async {
    requests++;
    final waiting = gate;
    if (waiting != null) return grantedNow = await waiting.future;
    grantedNow = grantOnRequest ?? grantedNow;
    return grantedNow;
  }

  @override
  Future<bool> permanentlyDenied() async => permanent;

  @override
  Future<bool> restricted() async => restrictedNow;

  @override
  Future<bool> openSettings() async {
    settingsOpens++;
    return !settingsFail;
  }
}

/// Проверка и запрос права бросают (плагин права не ответил).
class _BrokenPermission implements DictationSpeechPermission {
  _BrokenPermission({this.breakCheck = true, this.breakRequest = false});

  final bool breakCheck;
  final bool breakRequest;
  int requests = 0;

  @override
  Future<bool> granted() async {
    if (breakCheck) throw StateError('permission channel is gone');
    return false;
  }

  @override
  Future<bool> permanentlyDenied() async {
    if (breakCheck) throw StateError('permission channel is gone');
    return false;
  }

  @override
  Future<bool> restricted() async {
    if (breakCheck) throw StateError('permission channel is gone');
    return false;
  }

  @override
  Future<bool> openSettings() async => true;

  @override
  Future<bool> request() async {
    requests++;
    if (breakRequest) throw StateError('permission channel is gone');
    return true;
  }
}

/// Повторная проверка права отстаёт от ответа на запрос (всегда «не дано»).
class _LaggingPermission implements DictationSpeechPermission {
  @override
  Future<bool> granted() async => false;

  @override
  Future<bool> permanentlyDenied() async => false;

  @override
  Future<bool> restricted() async => false;

  @override
  Future<bool> openSettings() async => true;

  @override
  Future<bool> request() async => true;
}

/// Кубит с настройкой устройства: переключатель пишет сюда.
class _Cubit extends Cubit<CommonState> implements CommonCubit {
  _Cubit({bool dictation = false}) : super(CommonState(settingsDevice: models.SettingsDeviceModel(voiceDictation: dictation)));

  final changes = <bool>[];

  @override
  Future<void> setVoiceDictation(bool value) async {
    changes.add(value);
    emit(state.copyWith(settingsDevice: state.settingsDevice.copyWith(voiceDictation: value)));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Настройки приложения: серверный флаг диктовки и уведомление об изменении
/// (конструктор настоящего `Settings` закрытый).
class _Settings extends ChangeNotifier implements Settings {
  @override
  bool voiceDictationEnabled = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CommonState _state({bool dictation = false}) => CommonState(settingsDevice: models.SettingsDeviceModel(voiceDictation: dictation));

void main() {
  late Translations t;

  setUpAll(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    // Глобальный наблюдатель пишет переходы кубита в файловый лог, а тот ставит
    // таймер сброса — в testWidgets это «остался таймер», когда таймер от строки
    // инициализации логгера уже сработал (так бывает под нагрузкой полного
    // прогона). Переходы кубита эти тесты не журналируют.
    Bloc.observer = _SilentObserver();
    t = await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  group('условие показа и подписи', () {
    const present = (recognizer: true, sdk: 36);
    const absent = (recognizer: false, sdk: 36);

    test('показывать: телефон, флаг включён; iOS — всегда, Android — с сервисом распознавания', () {
      expect(dictationSettingAvailable(mobile: true, serverFlag: true, android: false, capability: present), isTrue);
      expect(dictationSettingAvailable(mobile: true, serverFlag: true, android: true, capability: present), isTrue);
      expect(dictationSettingAvailable(mobile: true, serverFlag: true, android: true, capability: absent), isFalse);
    });

    test('не показывать: десктоп или флаг выключен — он главный выключатель', () {
      expect(dictationSettingAvailable(mobile: false, serverFlag: true, android: false, capability: present), isFalse);
      expect(dictationSettingAvailable(mobile: true, serverFlag: false, android: false, capability: present), isFalse);
      expect(dictationSettingAvailable(mobile: true, serverFlag: false, android: true, capability: present), isFalse);
    });

    test('подпись: iOS — про право, Android 13+ — про офлайн-язык, старше — про жест', () {
      expect(dictationNote(t, android: false, sdk: 0), t.screenSettingsData.dictationNoteSpeech);
      expect(dictationNote(t, android: true, sdk: 33), t.screenSettingsData.dictationNoteBridge);
      expect(dictationNote(t, android: true, sdk: 36), t.screenSettingsData.dictationNoteBridge);
      expect(dictationNote(t, android: true, sdk: 32), t.screenSettingsData.dictationNoteGesture);
      // SDK неизвестен (натив не ответил) — считаем старым: жест есть на любой версии.
      expect(dictationNote(t, android: true, sdk: 0), t.screenSettingsData.dictationNoteGesture);
    });

    testWidgets('условия показа: перестраивается, когда Settings или DevicePerformance объявили об изменении', (tester) async {
      final settings = _Settings();
      getIt.registerSingleton<Settings>(settings);
      addTearDown(() => getIt.unregister<Settings>());
      var builds = 0;
      await tester.pumpWidget(
        DictationConditionsBuilder(
          builder: (context) {
            builds++;
            return const SizedBox();
          },
        ),
      );
      expect(builds, 1);

      settings.notifyListeners(); // сервер обновил ClientConfig
      await tester.pump();
      expect(builds, 2);

      DevicePerformance.instance.notifyListeners();
      await tester.pump();
      expect(builds, 3);
    });
  });

  group('логика переключателя', () {
    late _Permission permission;
    late List<bool> changes;

    DictationSetting ios() => DictationSetting(permission: permission, setEnabled: (value) async => changes.add(value), android: false);

    setUp(() {
      permission = _Permission();
      changes = [];
    });

    test('Android: права не спрашивает, пишет значение как есть', () async {
      final setting = DictationSetting(permission: permission, setEnabled: (value) async => changes.add(value), android: true);
      await setting.loadAccess();
      expect(setting.access, SpeechAccess.granted);
      expect(permission.requests, 0);

      await setting.turn(true);
      await setting.turn(false);
      expect(changes, [true, false]);
      expect(permission.requests, 0);
    });

    test('iOS: право дано — включает без запроса', () async {
      final setting = ios();
      await setting.loadAccess();
      expect(setting.access, SpeechAccess.granted);
      expect(setting.blocked, isFalse);

      await setting.turn(true);
      expect(changes, [true]);
      expect(permission.requests, 0);
    });

    test('iOS: выключение права не касается, доступа не спрашивает', () async {
      permission
        ..grantedNow = false
        ..permanent = true;
      final setting = ios();
      await setting.loadAccess();
      await setting.turn(false);
      expect(changes, [false]);
      expect(permission.requests, 0);
    });

    test('iOS: доступа не было — включение спрашивает систему; дали — включается', () async {
      permission
        ..grantedNow = false
        ..permanent = false
        ..grantOnRequest = true;
      final setting = ios();
      await setting.loadAccess();
      expect(setting.access, SpeechAccess.denied);

      await setting.turn(true);
      expect(permission.requests, 1);
      expect(setting.access, SpeechAccess.granted);
      expect(changes, [true]);
    });

    test('iOS: отказали — остаётся выключенной, настройка не меняется', () async {
      permission
        ..grantedNow = false
        ..permanent = false
        ..grantOnRequest = false;
      final setting = ios();
      await setting.loadAccess();
      await setting.turn(true);
      expect(permission.requests, 1);
      expect(changes, isEmpty);
      expect(setting.blocked, isTrue);
    });

    test('iOS: доступ ещё не узнали — включение всё равно спрашивает систему', () async {
      permission.grantOnRequest = true;
      final setting = ios(); // access == checking
      await setting.turn(true);
      expect(permission.requests, 1);
      expect(changes, [true]);
    });

    test('iOS: повторный запрос во время открытого диалога не дублируется', () async {
      permission
        ..grantedNow = false
        ..gate = Completer<bool>();
      final setting = ios();
      await setting.loadAccess();
      final first = setting.turn(true);
      await setting.turn(true); // второй тап по переключателю
      expect(permission.requests, 1);

      permission.gate!.complete(true);
      await first;
      expect(changes, [true]);
    });

    test('iOS: возврат из системы во время запроса права не мешает ему', () async {
      permission
        ..grantedNow = false
        ..gate = Completer<bool>();
      final setting = ios();
      await setting.loadAccess();
      final turning = setting.turn(true);
      await setting.loadAccess(); // resumed при закрытии диалога: читает ещё старое
      expect(setting.access, SpeechAccess.denied);

      permission.gate!.complete(true);
      await turning;
      expect(setting.access, SpeechAccess.granted);
      expect(setting.blocked, isFalse);
      expect(changes, [true]);
    });

    test('iOS: проверка, начатая до запроса права, не перезаписывает его результат', () async {
      permission
        ..grantedNow = false
        ..checkGate = Completer<bool>()
        ..grantOnRequest = true;
      final setting = ios();
      final checking = setting.loadAccess(); // открытие экрана: читает ещё старое «не дано»
      await setting.turn(true);
      expect(setting.access, SpeechAccess.granted);

      permission.checkGate!.complete(false);
      await checking;
      expect(setting.access, SpeechAccess.granted);
      expect(setting.blocked, isFalse);
      expect(changes, [true]);
    });

    test('iOS: система дала право — включается, даже если повторная проверка отстаёт', () async {
      final setting = DictationSetting(permission: _LaggingPermission(), setEnabled: (value) async => changes.add(value), android: false);
      await setting.loadAccess();
      expect(setting.access, SpeechAccess.denied);

      await setting.turn(true);
      expect(changes, [true]);
      expect(setting.access, SpeechAccess.granted);
    });

    test('«Разрешить»: отказано — спрашивает ещё раз, дали — включает', () async {
      permission
        ..grantedNow = false
        ..grantOnRequest = true;
      final setting = ios();
      await setting.loadAccess();
      await setting.allow();
      expect(permission.requests, 1);
      expect(permission.settingsOpens, 0);
      expect(setting.access, SpeechAccess.granted);
      expect(changes, [true]);
    });

    test('«Разрешить»: отказали окончательно — только системные настройки', () async {
      permission
        ..grantedNow = false
        ..permanent = true;
      final setting = ios();
      await setting.loadAccess();
      expect(setting.access, SpeechAccess.permanentlyDenied);
      await setting.allow();
      expect(permission.requests, 0);
      expect(permission.settingsOpens, 1);
      expect(changes, isEmpty);
    });

    test('«Открыть настройки» не вышло — не бросает', () async {
      permission
        ..grantedNow = false
        ..permanent = true
        ..settingsFail = true;
      final setting = ios();
      await setting.loadAccess();
      await setting.allow();
      expect(permission.settingsOpens, 1);
      expect(changes, isEmpty);
    });

    test('iOS: ограничено системой — включение ничего не спрашивает, остаётся выключенной', () async {
      permission
        ..grantedNow = false
        ..restrictedNow = true;
      final setting = ios();
      await setting.loadAccess();
      expect(setting.access, SpeechAccess.restricted);
      expect(setting.restricted, isTrue);
      expect(setting.blocked, isFalse);

      await setting.turn(true);
      await setting.allow();
      expect(permission.requests, 0);
      expect(permission.settingsOpens, 0);
      expect(changes, isEmpty);
    });

    test('сбой проверки доступа: доступ остаётся неизвестным, включение спрашивает систему само', () async {
      final broken = _BrokenPermission();
      final setting = DictationSetting(permission: broken, setEnabled: (value) async => changes.add(value), android: false);
      await setting.loadAccess();
      expect(setting.access, SpeechAccess.checking);
      expect(setting.blocked, isFalse);
      expect(setting.restricted, isFalse);

      await setting.turn(true);
      expect(broken.requests, 1);
      expect(setting.access, SpeechAccess.granted);
      expect(changes, [true]);
    });

    test('iOS: запрос права сорвался — остаётся выключенной и не запирается', () async {
      final broken = _BrokenPermission(breakCheck: false, breakRequest: true);
      final setting = DictationSetting(permission: broken, setEnabled: (value) async => changes.add(value), android: false);
      await setting.loadAccess(); // доступ проверяется, отказа нет
      await expectLater(setting.turn(true), throwsStateError); // запрос сорвался
      expect(changes, isEmpty);

      await setting.turn(false);
      expect(changes, [false]);
    });
  });

  group('читают ли чаты настройку', () {
    test('нужны и настройка устройства, и серверный флаг: сервер выключил — диктовки нет со следующего нажатия', () {
      final settings = _Settings();
      getIt.registerSingleton<Settings>(settings);
      addTearDown(() => getIt.unregister<Settings>());
      expect(voiceDictationOn(_state(dictation: true)), isTrue);
      expect(voiceDictationOn(_state()), isFalse);

      settings.voiceDictationEnabled = false;
      expect(voiceDictationOn(_state(dictation: true)), isFalse);
    });

    test('диктовку только что включили — только переход с выключено на включено', () {
      expect(dictationTurnedOn(_state(), _state(dictation: true)), isTrue);
      expect(dictationTurnedOn(_state(dictation: true), _state(dictation: true)), isFalse);
      expect(dictationTurnedOn(_state(dictation: true), _state()), isFalse);
      expect(dictationTurnedOn(_state(), _state()), isFalse);
    });
  });

  group('строки', () {
    Future<void> pump(WidgetTester tester, Widget tile, _Cubit cubit, {required bool material}) => tester.pumpWidget(
      TranslationProvider(
        child: BlocProvider<CommonCubit>.value(
          value: cubit,
          child: material ? m.MaterialApp(home: m.Scaffold(body: tile)) : c.CupertinoApp(home: tile),
        ),
      ),
    );

    bool truncated(WidgetTester tester, String text) =>
        tester.renderObject<RenderParagraph>(find.descendant(of: find.text(text), matching: find.byType(RichText))).didExceedMaxLines;

    testWidgets('Cupertino, Android 13: подпись про офлайн-язык, включение — без права', (tester) async {
      final permission = _Permission();
      final cubit = _Cubit();
      await pump(
        tester,
        c.CupertinoListSection(children: [DictationTileCupertino(android: true, sdk: 36, permission: permission)]),
        cubit,
        material: false,
      );
      await tester.pump();
      expect(find.text(t.screenSettingsData.dictation), findsOneWidget);
      expect(find.text(t.screenSettingsData.dictationNoteBridge), findsOneWidget);
      expect(find.text(t.screenSettingsData.speechNoAccessTitle), findsNothing);

      await tester.tap(find.byType(c.CupertinoSwitch));
      await tester.pump();
      expect(cubit.changes, [true]);
      expect(permission.requests, 0);
      expect(tester.widget<c.CupertinoSwitch>(find.byType(c.CupertinoSwitch)).value, isTrue);
    });

    testWidgets('Cupertino: узкий экран и крупный шрифт — название и подпись не обрезаются', (tester) async {
      tester.view.physicalSize = const Size(320, 1200);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, DictationTileCupertino(android: true, sdk: 36), _Cubit(), material: false);
      await tester.pump();
      expect(truncated(tester, t.screenSettingsData.dictation), isFalse);
      expect(truncated(tester, t.screenSettingsData.dictationNoteBridge), isFalse);
    });

    testWidgets('Cupertino: текст — вровень с иконкой строки выше (10 от края) и с отступом от её линии', (tester) async {
      await pump(tester, DictationTileCupertino(android: true, sdk: 36), _Cubit(), material: false);
      await tester.pump();
      final tile = tester.getRect(find.byType(c.CupertinoListTile));
      final title = tester.getRect(find.text(t.screenSettingsData.dictation));
      final note = tester.getRect(find.text(t.screenSettingsData.dictationNoteBridge));
      final control = tester.getRect(find.byType(c.CupertinoSwitch));
      // Как у CupertinoListTileIcon (padding 10): иконка строки выше — на тех же 10.
      expect(title.left - tile.left, 10);
      expect(note.left - tile.left, 10);
      expect(title.top - tile.top, 10);
      expect(tile.right - control.right, 10);
    });

    testWidgets('Cupertino, iOS: отказали — «Нет доступа» и «Разрешить»; дали — включается', (tester) async {
      final permission = _Permission()
        ..grantedNow = false
        ..grantOnRequest = false;
      final cubit = _Cubit();
      await pump(tester, DictationTileCupertino(android: false, sdk: 0, permission: permission), cubit, material: false);
      await tester.pump();
      expect(find.text(t.screenSettingsData.speechNoAccessTitle), findsOneWidget);
      expect(find.text(t.screenSettingsGeneral.allow), findsOneWidget);

      await tester.tap(find.byType(c.CupertinoSwitch));
      await tester.pump();
      expect(permission.requests, 1);
      expect(cubit.changes, isEmpty);
      expect(tester.widget<c.CupertinoSwitch>(find.byType(c.CupertinoSwitch)).value, isFalse);

      // «Разрешить» → система дала право → включилось.
      permission.grantOnRequest = true;
      await tester.tap(find.text(t.screenSettingsGeneral.allow));
      await tester.pump();
      expect(cubit.changes, [true]);
      expect(find.text(t.screenSettingsData.speechNoAccessTitle), findsNothing);
      expect(find.text(t.screenSettingsData.dictationNoteSpeech), findsOneWidget);
    });

    testWidgets('Cupertino, iOS: отказано окончательно — «Открыть настройки» ведёт в систему', (tester) async {
      final permission = _Permission()
        ..grantedNow = false
        ..permanent = true;
      final cubit = _Cubit();
      await pump(tester, DictationTileCupertino(android: false, sdk: 0, permission: permission), cubit, material: false);
      await tester.pump();
      expect(find.text(t.screenSettingsGeneral.openSettings), findsOneWidget);

      await tester.tap(find.text(t.screenSettingsGeneral.openSettings));
      await tester.pump();
      expect(permission.settingsOpens, 1);
      expect(permission.requests, 0);
    });

    testWidgets('Cupertino, iOS: ограничено системой — сообщение без кнопок', (tester) async {
      final permission = _Permission()
        ..grantedNow = false
        ..restrictedNow = true;
      final cubit = _Cubit();
      await pump(tester, DictationTileCupertino(android: false, sdk: 0, permission: permission), cubit, material: false);
      await tester.pump();
      expect(find.text(t.screenSettingsData.speechRestrictedTitle), findsOneWidget);
      expect(find.text(t.screenSettingsGeneral.allow), findsNothing);
      expect(find.text(t.screenSettingsGeneral.openSettings), findsNothing);

      await tester.tap(find.byType(c.CupertinoSwitch));
      await tester.pump();
      expect(permission.requests, 0);
      expect(cubit.changes, isEmpty);
    });

    testWidgets('Material, Android 12: подпись про жест, выключение пишет сразу', (tester) async {
      final permission = _Permission();
      final cubit = _Cubit(dictation: true);
      await pump(tester, DictationTileMaterial(android: true, sdk: 31, permission: permission), cubit, material: true);
      await tester.pump();
      expect(find.text(t.screenSettingsData.dictationNoteGesture), findsOneWidget);
      expect(find.text(t.screenSettingsData.speechNoAccessTitle), findsNothing);
      expect(tester.widget<m.Switch>(find.byType(m.Switch)).value, isTrue);

      await tester.tap(find.byType(m.Switch));
      await tester.pump();
      expect(cubit.changes, [false]);
      expect(permission.requests, 0);
    });

    testWidgets('Material, iOS: включение при данном праве — без запроса', (tester) async {
      final permission = _Permission();
      final cubit = _Cubit();
      await pump(tester, DictationTileMaterial(android: false, sdk: 0, permission: permission), cubit, material: true);
      await tester.pump();
      expect(find.text(t.screenSettingsData.dictationNoteSpeech), findsOneWidget);

      await tester.tap(find.byType(m.Switch));
      await tester.pump();
      expect(cubit.changes, [true]);
      expect(permission.requests, 0);
    });

    testWidgets('Material, iOS: ограничено системой — сообщение без кнопок', (tester) async {
      final permission = _Permission()
        ..grantedNow = false
        ..restrictedNow = true;
      final cubit = _Cubit();
      await pump(tester, DictationTileMaterial(android: false, sdk: 0, permission: permission), cubit, material: true);
      await tester.pump();
      expect(find.text(t.screenSettingsData.speechRestrictedTitle), findsOneWidget);
      expect(find.text(t.screenSettingsGeneral.allow), findsNothing);

      await tester.tap(find.byType(m.Switch));
      await tester.pump();
      expect(permission.requests, 0);
      expect(cubit.changes, isEmpty);
    });
  });
}
