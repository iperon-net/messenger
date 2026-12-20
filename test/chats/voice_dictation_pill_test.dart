import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/screens/chats/voice_recorder.dart';

import 'fake_speech_api.dart';

const _style = VoiceRecorderStyle(
  primary: Color(0xFF2C64F6),
  onPrimary: Colors.white,
  text: Colors.black,
  secondary: Colors.grey,
  danger: Colors.red,
  surface: Colors.white,
);

/// Плашка с [child]: ближайший Container над ним (`_Bubble`).
Finder _bubbleOf(Finder child) => find.ancestor(of: child, matching: find.byType(Container)).first;

/// Микрофон в круге под пальцем (в слоте кнопки второй, 22).
Finder _fingerMic() => find.byWidgetPredicate((w) => w is FaIcon && w.icon == FontAwesomeIcons.microphone.data && w.size == 28);

/// Верх круга под пальцем (радиус 39).
double _circleTop(WidgetTester tester) => tester.getCenter(_fingerMic()).dy - 39;

/// [textScale] — крупный системный шрифт, как в системе: выше overlay.
Future<void> _pumpButton(WidgetTester tester, VoiceRecorder recorder, {double textScale = 1}) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (_) => Align(
                  alignment: Alignment.bottomRight,
                  child: SizedBox(
                    width: 44,
                    height: 34,
                    child: VoiceRecordButton(recorder: recorder, style: _style),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  // Кадр + post-frame, в котором OverlayPortal.show().
  await tester.pump();
  await tester.pump();
}

/// Панель записи в строке поля ввода шириной [width]; [textScale] — крупный
/// системный шрифт. Экран чата пересобирает панель по изменениям рекордера.
Future<void> _pumpPanel(WidgetTester tester, VoiceRecorder recorder, {double width = 430, double textScale = 1}) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: width,
              child: ListenableBuilder(
                listenable: recorder,
                builder: (context, _) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
                  child: VoiceRecordingPanel(recorder: recorder, style: _style),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Прямоугольник текста целиком внутри панели (не перенесён и не срезан
/// высотой панели).
void _expectInside(WidgetTester tester, String text) {
  final line = tester.getRect(find.text(text));
  final panel = tester.getRect(find.byType(VoiceRecordingPanel));
  expect(line.top, greaterThanOrEqualTo(panel.top));
  expect(line.bottom, lessThanOrEqualTo(panel.bottom));
  expect(line.left, greaterThanOrEqualTo(panel.left));
  expect(line.right, lessThanOrEqualTo(panel.right));
}

/// Подсказка отстоит от таймера: на узком экране при крупном шрифте она
/// ужимается до места и без зазора прилипала бы к нему.
void _expectAfterTimer(WidgetTester tester, String text) {
  final timer = find.byWidgetPredicate((w) => w is Text && RegExp(r'^\d:\d\d[.,]\d$').hasMatch(w.data ?? ''));
  expect(tester.getRect(find.text(text)).left, greaterThanOrEqualTo(tester.getRect(timer).right + 7.5));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    await AppLocale.ru.build();
    VoiceRecorder.dictationSwitchDelay = Duration.zero;
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  tearDown(() async {
    // Диктовки тестов никто не отпускает: плагин остался бы за прошлой.
    VoiceDictation.debugResetOwner();
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  testWidgets('диктовка готова: цель «Текст» с клавиатурой рядом с подсказкой замка', (tester) async {
    final api = FakeSpeechApi();
    final recorder = VoiceRecorder(
      onSend: (_, _, _) async {},
      onDenied: (_) async {},
      dictation: VoiceDictation(api: api, fed: false),
      dictationLanguage: 'ru',
    );
    await recorder.dictation!.prepare(languageCode: 'ru');
    recorder.state = VoiceRecordState.recording;

    await _pumpButton(tester, recorder);

    // Обе подсказки рядом и подписаны: замок — вертикаль, «Текст» — диагональ влево-вверх.
    expect(find.text('Текст'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is FaIcon && w.icon == FontAwesomeIcons.solidKeyboard.data), findsOneWidget);
    expect(find.text('A'), findsNothing); // значок без подписи никто не понимал
    expect(find.byWidgetPredicate((w) => w is FaIcon && w.icon == FontAwesomeIcons.lockOpen.data), findsOneWidget);
  });

  testWidgets('палец идёт по диагонали — цель «Текст» подъезжает под палец, вбок — стоит на месте', (tester) async {
    final api = FakeSpeechApi();
    final recorder = VoiceRecorder(
      onSend: (_, _, _) async {},
      onDenied: (_) async {},
      dictation: VoiceDictation(api: api, fed: false),
      dictationLanguage: 'ru',
    );
    await recorder.dictation!.prepare(languageCode: 'ru');
    recorder.state = VoiceRecordState.recording;
    await _pumpButton(tester, recorder);
    final rest = tester.getCenter(find.text('Текст'));

    // Палец ушёл вбок, к отмене: цель не манит.
    recorder.drag = const Offset(-60, 0);
    await _pumpButton(tester, recorder);
    expect(tester.getCenter(find.text('Текст')), rest);

    // Палец пошёл по диагонали, почти у зоны: цель наперерез, под кругом.
    recorder.drag = const Offset(-38, -68);
    await _pumpButton(tester, recorder);
    final near = tester.getCenter(find.text('Текст'));
    expect(near.dx - rest.dx, greaterThan(30));
    expect(near.dy - rest.dy, greaterThan(30));
  });

  testWidgets('в диктовке панель говорит, что сделает отпускание', (tester) async {
    final api = FakeSpeechApi();
    final recorder = VoiceRecorder(
      onSend: (_, _, _) async {},
      onDenied: (_) async {},
      dictation: VoiceDictation(api: api, fed: false),
      dictationLanguage: 'ru',
    );
    await recorder.dictation!.prepare(languageCode: 'ru');
    recorder.state = VoiceRecordState.recording;
    await _pumpPanel(tester, recorder);
    expect(find.text('Влево — отмена'), findsOneWidget);

    recorder.move(const Offset(-70, -95));
    await tester.pump();

    // Подсказка меняется сразу, не ждёт старта распознавателя.
    expect(find.text('Отпустите — текст'), findsOneWidget);
    expect(find.text('Влево — отмена'), findsNothing);

    await recorder.release();
    // Задержка переключения дотикает уже после отпускания.
    await tester.pump(Duration.zero);

    expect(find.text('Отпустите — текст'), findsNothing);
  });

  testWidgets('идёт диктовка: в пилюле плейсхолдер, затем живой текст', (tester) async {
    final api = FakeSpeechApi();
    final recorder = VoiceRecorder(
      onSend: (_, _, _) async {},
      onDenied: (_) async {},
      dictation: VoiceDictation(api: api, fed: false),
      dictationLanguage: 'ru',
    );
    await recorder.dictation!.prepare(languageCode: 'ru');
    recorder.state = VoiceRecordState.recording;

    await _pumpButton(tester, recorder);
    recorder.move(const Offset(-70, -95));
    await tester.pumpAndSettle();

    expect(find.text('Говорите…'), findsOneWidget);
    // В диктовке подсказка замка спрятана: вверх-влево занято диктовкой, цели «Текст» уже нет.
    expect(find.byWidgetPredicate((w) => w is FaIcon && w.icon == FontAwesomeIcons.lockOpen.data), findsNothing);

    api.deliver('Привет, как дела');
    await tester.pump();

    expect(find.text('Привет, как дела'), findsOneWidget);
    expect(find.text('Говорите…'), findsNothing);
    expect(find.text('Текст'), findsNothing);
  });

  testWidgets('пилюля диктовки всегда выше круга под пальцем', (tester) async {
    final api = FakeSpeechApi();
    final recorder = VoiceRecorder(
      onSend: (_, _, _) async {},
      onDenied: (_) async {},
      dictation: VoiceDictation(api: api, fed: false),
      dictationLanguage: 'ru',
    );
    await recorder.dictation!.prepare(languageCode: 'ru');
    recorder.state = VoiceRecordState.recording;
    await _pumpButton(tester, recorder);

    // От низа пилюли до верха круга (радиус 39) под пальцем.
    double gap() => _circleTop(tester) - tester.getRect(_bubbleOf(find.text('Говорите…'))).bottom;

    recorder.move(const Offset(-40, -70)); // край зоны
    await tester.pumpAndSettle();
    expect(gap(), closeTo(8, 0.5));

    recorder.move(const Offset(-60, -80)); // палец ушёл глубже: текст не прятать под круг
    await tester.pumpAndSettle();
    expect(gap(), closeTo(8, 0.5));
    expect(find.text('Говорите…'), findsOneWidget);
  });

  testWidgets('глубокий жест: пилюля не уезжает за верх экрана', (tester) async {
    final api = FakeSpeechApi();
    final recorder = VoiceRecorder(
      onSend: (_, _, _) async {},
      onDenied: (_) async {},
      dictation: VoiceDictation(api: api, fed: false),
      dictationLanguage: 'ru',
    );
    await recorder.dictation!.prepare(languageCode: 'ru');
    recorder.state = VoiceRecordState.recording;
    await _pumpButton(tester, recorder);

    // Палец ушёл далеко за экран: круг останавливается там, где над ним ещё
    // помещается пилюля, и остаётся в 8 px под ней.
    recorder.move(const Offset(-100, -700));
    await tester.pumpAndSettle();

    final rect = tester.getRect(_bubbleOf(find.text('Говорите…')));
    expect(rect.top, greaterThanOrEqualTo(8)); // запас над пилюлей в три строки
    expect(_circleTop(tester) - rect.bottom, closeTo(8, 0.5));
    expect(rect.bottom, lessThanOrEqualTo(tester.getRect(find.byType(VoiceRecordButton)).top));
  });

  testWidgets('крупный системный шрифт: цель «Текст» не наезжает на замок, пилюля в три строки помещается', (tester) async {
    final api = FakeSpeechApi();
    final recorder = VoiceRecorder(
      onSend: (_, _, _) async {},
      onDenied: (_) async {},
      dictation: VoiceDictation(api: api, fed: false),
      dictationLanguage: 'ru',
    );
    await recorder.dictation!.prepare(languageCode: 'ru');
    recorder.state = VoiceRecordState.recording;
    await _pumpButton(tester, recorder, textScale: 2);

    final target = tester.getRect(_bubbleOf(find.text('Текст')));
    final lock = tester.getRect(_bubbleOf(find.byWidgetPredicate((w) => w is FaIcon && w.icon == FontAwesomeIcons.lockOpen.data)));
    expect(target.right, lessThanOrEqualTo(lock.left));

    recorder.move(const Offset(-100, -700)); // предельный подъём
    await tester.pumpAndSettle();
    api.deliver('Привет, это длинный текст, чтобы в пилюле вышло три строки при крупном шрифте');
    await tester.pump();

    final pill = tester.getRect(_bubbleOf(find.textContaining('Привет, это длинный')));
    expect(pill.top, greaterThanOrEqualTo(8));
    expect(find.text('Текст'), findsNothing);
  });

  testWidgets('подсказки панели в одну строку: узкий экран и крупный шрифт', (tester) async {
    for (final scale in [1.0, 2.0]) {
      final api = FakeSpeechApi();
      final recorder = VoiceRecorder(
        onSend: (_, _, _) async {},
        onDenied: (_) async {},
        dictation: VoiceDictation(api: api, fed: false),
        dictationLanguage: 'ru',
      );
      await recorder.dictation!.prepare(languageCode: 'ru');
      recorder.state = VoiceRecordState.recording;
      await _pumpPanel(tester, recorder, width: 320, textScale: scale);
      _expectInside(tester, 'Влево — отмена');
      _expectAfterTimer(tester, 'Влево — отмена');

      recorder.move(const Offset(-70, -95));
      await tester.pump();
      _expectInside(tester, 'Отпустите — текст');
      _expectAfterTimer(tester, 'Отпустите — текст');

      await recorder.release();
      // Задержка переключения дотикает уже после отпускания.
      await tester.pump(Duration.zero);
      VoiceDictation.debugResetOwner();
    }
  });

  testWidgets('запись ведёт только начавший её палец: второй не двигает жест, не отправляет и не отменяет', (tester) async {
    var cancelled = 0;
    final recorder = VoiceRecorder(onSend: (_, _, _) async {}, onDenied: (_) async {}, onRecordFailed: () => cancelled++);
    addTearDown(recorder.dispose);
    await _pumpButton(tester, recorder);
    final at = tester.getCenter(find.byType(VoiceRecordButton));

    final first = await tester.startGesture(at);
    // Запись идёт (натив в тесте не пишет — состояние как после press()).
    recorder.state = VoiceRecordState.recording;

    final second = await tester.startGesture(at); // второй палец на кнопку…
    await second.moveBy(const Offset(-150, 0)); // …повёл влево — к отмене…
    await tester.pump();
    expect(recorder.state, VoiceRecordState.recording);
    expect(recorder.drag, Offset.zero);
    await second.up(); // …и отпустил
    await tester.pump();
    expect(recorder.state, VoiceRecordState.recording); // запись первого на месте

    await first.moveBy(const Offset(0, -90)); // жест первого пальца работает
    await tester.pump();
    expect(recorder.state, VoiceRecordState.locked);
    await first.up();
    expect(cancelled, 0);
  });

  testWidgets('диктовки нет: ни цели «Текст», ни пилюли, замок на месте', (tester) async {
    final recorder = VoiceRecorder(onSend: (_, _, _) async {}, onDenied: (_) async {});
    recorder.state = VoiceRecordState.recording;

    await _pumpButton(tester, recorder);

    expect(find.text('Текст'), findsNothing);
    expect(find.text('Говорите…'), findsNothing);
    expect(find.text('Отпустите — текст'), findsNothing);
    expect(find.byWidgetPredicate((w) => w is FaIcon && w.icon == FontAwesomeIcons.lockOpen.data), findsOneWidget);
  });
}
