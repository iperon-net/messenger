import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:messenger/chats/voice_player.dart';
import 'package:messenger/components/chats/message_bubble.dart';
import 'package:messenger/components/chats/message_text.dart';
import 'package:messenger/components/chats/voice_rate.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/models.dart' as models;

import '../support/fake_audio_player.dart';

// Бейдж скорости в пузыре голосового (docs/plans/08-voice-playback-speed.md):
// видимость как в Telegram (на текущем всегда, на остальных при ≠ 1×), тап —
// следующая скорость, подпись — с разделителем локали. Тап по ещё не
// скачанному голосовому ждёт файл (индикатор вместо кнопки), а не ведёт
// прогресс без звука.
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

  Finder pauseButtons() => find.byWidgetPredicate((w) => w is FaIcon && w.icon == FontAwesomeIcons.pause.data);

  /// Индикатор загрузки в кружке кнопки: вертушка Cupertino или кольцо Material.
  Finder spinner() => find.byWidgetPredicate((w) => w is m.CircularProgressIndicator || w is CupertinoActivityIndicator);

  late Directory dir;
  late File file;

  setUpAll(() async {
    await AppLocale.en.build();
  });

  setUp(() async {
    // Подмена singleton: без записи в БД и без реального движка (файла у
    // голосового нет — прогресс ведёт таймер).
    VoicePlayer.instance = VoicePlayer(reportError: (e, s, c) {});
    dir = await Directory.systemTemp.createTemp('voice_bubble_test');
    file = File('${dir.path}/voice.m4a');
    await file.writeAsBytes(List<int>.filled(16, 1));
  });

  tearDown(() async {
    // Останавливаем демо-таймер: тест не должен оставлять таймеров.
    await VoicePlayer.instance.stop();
    await dir.delete(recursive: true);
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

  testWidgets('бейдж — только на текущем голосовом', (tester) async {
    await pumpBubbles(tester);
    await tester.tap(playButtons().first);
    await tester.pump();
    await tester.tap(find.text('1×'));
    await tester.pump();
    expect(VoicePlayer.instance.rate, 1.25);
    // На текущем есть, на втором голосовом — нет.
    expect(find.text('1.25×'), findsOneWidget);
    await VoicePlayer.instance.stop();
  });

  testWidgets('тап по ещё не скачанному: индикатор вместо кнопки, заиграет, когда файл готов', (tester) async {
    final engine = FakePlayer();
    VoicePlayer.instance = VoicePlayer(createPlayer: () => engine, reportError: (e, s, c) {});
    final ready = Completer<String?>();
    VoicePlayer.instance.loadFile = (_) => ready.future;
    await pumpBubbles(tester);
    await tester.tap(playButtons().first);
    await tester.pump();
    // У первого — индикатор и полная длина (не «0:00»), второй не тронут.
    expect(spinner(), findsOneWidget);
    expect(playButtons(), findsOneWidget);
    expect(pauseButtons(), findsNothing);
    expect(find.text('0:00'), findsNothing);
    expect(engine.calls, isEmpty);
    ready.complete(file.path);
    await tester.pump();
    expect(spinner(), findsNothing);
    expect(pauseButtons(), findsOneWidget);
    expect(engine.calls, ['rate:1.0', 'play']);
    await VoicePlayer.instance.stop();
    await tester.pump();
    expect(playButtons(), findsNWidgets(2));
  });

  testWidgets('файл не скачался: индикатор исчезает, кнопка возвращается, прогресс без звука не идёт', (tester) async {
    final ready = Completer<String?>();
    VoicePlayer.instance.loadFile = (_) => ready.future;
    await pumpBubbles(tester);
    await tester.tap(playButtons().first);
    await tester.pump();
    expect(spinner(), findsOneWidget);
    ready.complete('');
    await tester.pump();
    expect(spinner(), findsNothing);
    expect(playButtons(), findsNWidgets(2));
    // Раньше такое «воспроизведение» молча вело прогресс таймером.
    await tester.pump(const Duration(seconds: 5));
    expect(VoicePlayer.instance.currentID, isNull);
    expect(VoicePlayer.instance.playing, isFalse);
    expect(find.text('1×'), findsNothing);
    expect(find.text('1:00'), findsNWidgets(2));
  });

  test('подпись скорости — разделитель дробной части по локали', () {
    expect(voiceRateLabel(1, locale: 'en'), '1×');
    expect(voiceRateLabel(1.25, locale: 'ru'), '1,25×');
    expect(voiceRateLabel(2.5, locale: 'ru'), '2,5×');
    expect(voiceRateLabel(3, locale: 'ru'), '3×');
  });
}
