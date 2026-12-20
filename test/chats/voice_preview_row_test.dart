import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:messenger/chats/voice_dictation.dart';
import 'package:messenger/chats/voice_player.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/screens/chats/voice_recorder.dart';

import '../support/fake_audio_player.dart';
import 'fake_capture.dart';

const _style = VoiceRecorderStyle(
  primary: Color(0xFF2C64F6),
  onPrimary: m.Colors.white,
  text: m.Colors.black,
  secondary: m.Colors.grey,
  danger: m.Colors.red,
  surface: m.Colors.white,
);

/// Файл превью в тестах: такого нет — проигрывание имитируется таймером.
const _path = '/tmp/iperon-preview-row-test.m4a';

/// Столбик волны: контейнер 2,5 px со скруглёнными углами.
final _bar = find.byWidgetPredicate(
  (w) =>
      w is Container &&
      w.constraints?.maxWidth == 2.5 &&
      w.decoration is BoxDecoration &&
      (w.decoration! as BoxDecoration).borderRadius == BorderRadius.circular(2),
);

/// Строка без превью ничего не занимает по высоте.
void _expectEmpty(WidgetTester tester) => expect(tester.getSize(find.byType(VoicePreviewRow)).height, 0);

/// Действие строки превью по подписи: iOS — подпись для скринридера, Android —
/// всплывающая подсказка.
Finder _action(String label, {required bool cupertino}) => cupertino ? find.bySemanticsLabel(label) : find.byTooltip(label);

/// Запись с текстом до превью: нажали, распознаватель стартовал, отпустили.
/// Запись — настоящие асинхронные операции (захват, распознаватель со своими
/// таймаутами): в тесте экрана они идут в настоящем времени, не в фейковом.
Future<void> _recordToPreview(WidgetTester tester, VoiceRecorder recorder) => tester.runAsync(() async {
  await recorder.press();
  await Future<void>.delayed(const Duration(milliseconds: 60));
  await recorder.release();
});

/// Строка превью шириной [width]; [textScale] — крупный системный шрифт.
Future<void> _pumpRow(
  WidgetTester tester,
  VoiceRecorder recorder, {
  required bool cupertino,
  double width = 360,
  double textScale = 1,
}) async {
  final row = SizedBox(
    width: width,
    child: ListenableBuilder(
      listenable: recorder,
      builder: (context, _) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: VoicePreviewRow(recorder: recorder, style: _style, cupertino: cupertino),
      ),
    ),
  );
  await tester.pumpWidget(
    TranslationProvider(
      child: cupertino
          ? c.CupertinoApp(
              home: c.CupertinoPageScaffold(child: Center(child: row)),
            )
          : m.MaterialApp(
              home: m.Scaffold(body: Center(child: row)),
            ),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final errors = <String>[];

  setUpAll(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  setUp(() {
    fakeVoiceRecorderNative();
    errors.clear();
    // Плеер с фейковым движком: файла превью нет, звука нет.
    VoicePlayer.instance = VoicePlayer(createPlayer: FakePlayer.new, reportError: (e, s, context) => errors.add(context));
  });

  tearDown(() async {
    // Проигрывание превью — таймер: до конца теста его гасим.
    await VoicePlayer.instance.stop();
    VoiceDictation.debugResetOwner();
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  for (final cupertino in [true, false]) {
    final platform = cupertino ? 'Cupertino' : 'Material';

    /// Рекордер с превью законченной записи с текстом.
    Future<VoiceRecorder> previewed(
      WidgetTester tester, {
      Future<void> Function(String path, int seconds, List<int> waveform)? onSend,
      bool Function()? canSend,
    }) async {
      final (recorder, capture, _, _) = await transcribingRig(onSend: onSend, canSend: canSend);
      capture.stopPath = _path;
      addTearDown(recorder.dispose);
      await _recordToPreview(tester, recorder);
      expect(recorder.state, VoiceRecordState.preview);
      return recorder;
    }

    testWidgets('$platform: без превью строка пуста', (tester) async {
      final (recorder, _, _, _) = await transcribingRig();
      addTearDown(recorder.dispose);
      await _pumpRow(tester, recorder, cupertino: cupertino);

      _expectEmpty(tester);
      expect(_bar, findsNothing);
    });

    testWidgets('$platform: превью — время, волна и три действия с подписями', (tester) async {
      final handle = tester.ensureSemantics();
      final recorder = await previewed(tester);
      await _pumpRow(tester, recorder, cupertino: cupertino);

      expect(find.text('0:01'), findsOneWidget);
      expect(_bar, findsNWidgets(models.Message.voiceWaveformBars));
      expect(_action('Удалить запись', cupertino: cupertino), findsOneWidget);
      expect(_action('Прослушать', cupertino: cupertino), findsOneWidget);
      expect(_action('Отправить голосовое', cupertino: cupertino), findsOneWidget);
      // Всплывающие подсказки — только на Android; iOS обходимся подписью.
      expect(find.byType(m.Tooltip), cupertino ? findsNothing : findsNWidgets(3));
      expect(errors, isEmpty);
      handle.dispose();
    });

    testWidgets('$platform: удалить — превью исчезает, воспроизведение останавливается', (tester) async {
      final handle = tester.ensureSemantics();
      final recorder = await previewed(tester);
      await _pumpRow(tester, recorder, cupertino: cupertino);

      await tester.tap(_action('Прослушать', cupertino: cupertino));
      await tester.pump();
      expect(VoicePlayer.instance.currentID, recorder.preview!.id);
      expect(_action('Пауза', cupertino: cupertino), findsOneWidget);
      expect(_action('Прослушать', cupertino: cupertino), findsNothing);

      await tester.tap(_action('Удалить запись', cupertino: cupertino));
      await tester.pump();
      expect(recorder.preview, isNull);
      expect(VoicePlayer.instance.currentID, isNull);
      _expectEmpty(tester);
      expect(errors, isEmpty);
      handle.dispose();
    });

    testWidgets('$platform: отправить — голосовое уходит с длительностью и волной, превью исчезает', (tester) async {
      final handle = tester.ensureSemantics();
      String? sent;
      var sentSeconds = 0;
      List<int> sentWaveform = const [];
      final recorder = await previewed(
        tester,
        onSend: (path, seconds, waveform) async {
          sent = path;
          sentSeconds = seconds;
          sentWaveform = waveform;
        },
      );
      final preview = recorder.preview!;
      await _pumpRow(tester, recorder, cupertino: cupertino);

      await tester.tap(_action('Отправить голосовое', cupertino: cupertino));
      await tester.pump();
      expect(sent, _path);
      expect(sentSeconds, preview.seconds);
      expect(sentWaveform, preview.waveform);
      expect(recorder.preview, isNull);
      expect(recorder.state, VoiceRecordState.idle);
      _expectEmpty(tester);
      expect(errors, isEmpty);
      handle.dispose();
    });

    testWidgets('$platform: отправка недоступна (slow mode) — тап молчит, превью остаётся', (tester) async {
      final handle = tester.ensureSemantics();
      var attempts = 0;
      final recorder = await previewed(tester, onSend: (_, _, _) async => attempts++, canSend: () => false);
      await _pumpRow(tester, recorder, cupertino: cupertino);

      await tester.tap(_action('Отправить голосовое', cupertino: cupertino));
      await tester.pump();
      expect(attempts, 0);
      expect(recorder.preview, isNotNull);
      // Удалить и прослушать можно.
      await tester.tap(_action('Удалить запись', cupertino: cupertino));
      await tester.pump();
      expect(recorder.preview, isNull);
      handle.dispose();
    });

    testWidgets('$platform: узкая строка и крупный шрифт — без переполнения', (tester) async {
      final handle = tester.ensureSemantics();
      final recorder = await previewed(tester);
      await _pumpRow(tester, recorder, cupertino: cupertino, width: 300, textScale: 1.8);

      expect(tester.takeException(), isNull);
      final row = tester.getRect(find.byType(VoicePreviewRow));
      for (final label in ['Удалить запись', 'Прослушать', 'Отправить голосовое']) {
        final action = tester.getRect(_action(label, cupertino: cupertino));
        expect(action.left, greaterThanOrEqualTo(row.left), reason: label);
        expect(action.right, lessThanOrEqualTo(row.right), reason: label);
      }
      final time = tester.getRect(find.text('0:01'));
      expect(time.left, greaterThanOrEqualTo(row.left));
      expect(time.right, lessThanOrEqualTo(row.right));
      handle.dispose();
    });
  }
}
