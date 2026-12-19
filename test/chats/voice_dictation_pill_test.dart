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

Future<void> _pumpButton(WidgetTester tester, VoiceRecorder recorder) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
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
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
  });

  testWidgets('диктовка готова: цель «→A» рядом с подсказкой замка', (tester) async {
    final api = FakeSpeechApi();
    final recorder = VoiceRecorder(
      onSend: (_, _, _) async {},
      onDenied: (_) async {},
      dictation: VoiceDictation(api: api),
      dictationLanguage: 'ru',
    );
    await recorder.dictation!.prepare(languageCode: 'ru');
    recorder.state = VoiceRecordState.recording;

    await _pumpButton(tester, recorder);

    // Обе подсказки рядом: замок — вертикаль, «→A» — диагональ влево-вверх.
    expect(find.text('A'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is FaIcon && w.icon == FontAwesomeIcons.lockOpen.data), findsOneWidget);
  });

  testWidgets('идёт диктовка: в пилюле плейсхолдер, затем живой текст', (tester) async {
    final api = FakeSpeechApi();
    final recorder = VoiceRecorder(
      onSend: (_, _, _) async {},
      onDenied: (_) async {},
      dictation: VoiceDictation(api: api),
      dictationLanguage: 'ru',
    );
    await recorder.dictation!.prepare(languageCode: 'ru');
    recorder.state = VoiceRecordState.recording;

    await _pumpButton(tester, recorder);
    recorder.move(const Offset(-70, -95));
    await tester.pumpAndSettle();

    expect(find.text('Говорите…'), findsOneWidget);
    // В диктовке подсказка замка спрятана: вверх-влево занято «→A».
    expect(find.byWidgetPredicate((w) => w is FaIcon && w.icon == FontAwesomeIcons.lockOpen.data), findsNothing);

    api.deliver('Привет, как дела');
    await tester.pump();

    expect(find.text('Привет, как дела'), findsOneWidget);
    expect(find.text('Говорите…'), findsNothing);
  });

  testWidgets('диктовки нет: ни цели «→A», ни пилюли, замок на месте', (tester) async {
    final recorder = VoiceRecorder(onSend: (_, _, _) async {}, onDenied: (_) async {});
    recorder.state = VoiceRecordState.recording;

    await _pumpButton(tester, recorder);

    expect(find.text('A'), findsNothing);
    expect(find.text('Говорите…'), findsNothing);
    expect(find.byWidgetPredicate((w) => w is FaIcon && w.icon == FontAwesomeIcons.lockOpen.data), findsOneWidget);
  });
}
