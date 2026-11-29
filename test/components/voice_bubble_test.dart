import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/voice_player.dart';
import 'package:messenger/components/chats/message_bubble.dart';
import 'package:messenger/components/chats/message_text.dart';
import 'package:messenger/components/chats/voice_rate.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/models.dart' as models;

// Бейдж скорости в пузыре голосового (docs/plans/08-voice-playback-speed.md):
// видимость как в Telegram (на текущем всегда, на остальных при ≠ 1×), тап —
// следующая скорость, подпись — с разделителем локали.
void main() {
  const colors = MessageTextColors(
    text: Color(0xFF000000),
    link: Color(0xFF007AFF),
    codeBackground: Color(0x11000000),
    spoiler: Color(0x33000000),
    quote: Color(0x99000000),
  );
  const style = MessageBubbleStyle(
    incoming: Color(0xFFFFFFFF),
    outgoing: Color(0xFF007AFF),
    incomingText: colors,
    outgoingText: colors,
    incomingMeta: Color(0x99000000),
    outgoingMeta: Color(0xCCFFFFFF),
    pill: Color(0x22000000),
    pillText: Color(0xFF000000),
    textStyle: TextStyle(fontSize: 16),
  );

  models.Message voice(String id) =>
      models.Message(id: id, chatID: 'c1', kind: models.MessageKind.voice, date: DateTime(2026, 11, 29, 12), duration: 60);

  /// Кнопки «play» в пузырях (у FaIcon — `IconData` внутри `FaIconData`).
  Finder playButtons() => find.byWidgetPredicate((w) => w is FaIcon && w.icon == FontAwesomeIcons.play.data);

  setUpAll(() async {
    await AppLocale.en.build();
  });

  setUp(() {
    // Подмена singleton: без записи в БД и без реального движка (файла у
    // голосового нет — прогресс ведёт таймер).
    VoicePlayer.instance = VoicePlayer(persistRate: (_) async {}, reportError: (e, s, c) {});
  });

  tearDown(() async {
    // Останавливаем демо-таймер: тест не должен оставлять таймеров.
    await VoicePlayer.instance.stop();
  });

  Future<void> pumpBubbles(WidgetTester tester) => tester.pumpWidget(
    TranslationProvider(
      child: CupertinoApp(
        home: CupertinoPageScaffold(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MessageBubble(message: voice('m1'), style: style, tail: true, showSender: false, onLongPress: () {}),
                MessageBubble(message: voice('m2'), style: style, tail: true, showSender: false, onLongPress: () {}),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('при 1× бейджа нет ни на текущем, ни на остальных', (tester) async {
    await pumpBubbles(tester);
    expect(find.text('1×'), findsNothing);
  });

  testWidgets('текущее голосовое — бейдж всегда, остальные без бейджа при 1×', (tester) async {
    await pumpBubbles(tester);
    await tester.tap(playButtons().first);
    await tester.pump();
    expect(find.text('1×'), findsOneWidget);
    // Останавливаем демо-таймер до конца теста: teardown не гарантирует
    // завершение асинхронной остановки до проверки «таймеров не осталось».
    await VoicePlayer.instance.stop();
  });

  testWidgets('тап по бейджу — следующая скорость; при ≠ 1× бейдж на всех голосовых', (tester) async {
    await pumpBubbles(tester);
    await tester.tap(playButtons().first);
    await tester.pump();
    await tester.tap(find.text('1×'));
    await tester.pump();
    expect(VoicePlayer.instance.rate, 1.25);
    // На текущем и на втором голосовом.
    expect(find.text('1.25×'), findsNWidgets(2));
    await VoicePlayer.instance.stop();
  });

  test('подпись скорости — разделитель дробной части по локали', () {
    expect(voiceRateLabel(1, locale: 'en'), '1×');
    expect(voiceRateLabel(1.25, locale: 'ru'), '1,25×');
    expect(voiceRateLabel(2.5, locale: 'ru'), '2,5×');
    expect(voiceRateLabel(3, locale: 'ru'), '3×');
  });
}
