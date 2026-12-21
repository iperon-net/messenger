import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:messenger/chats/video_message_player.dart';
import 'package:messenger/chats/video_message_shape.dart';
import 'package:messenger/components/chats/media_viewer.dart' show ChatVideoPlayBadge;
import 'package:messenger/components/chats/message_bubble.dart';
import 'package:messenger/components/chats/message_text.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/models.dart' as models;
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

// План 32 (видео-сообщения), шаг 9: пузырь — квадрат 160×160 в форме
// сообщения без пузыря вокруг, время внутри формы; в ленте беззвучно играет
// ближайшее к центру, нажатие — звук и пауза; прокрутка меняет играющее;
// закрытие чата останавливает; узкий экран с крупным шрифтом.

/// Фейк движка: кадры — квадратный файл с ключом по пути.
class FakeEngine implements VideoEngine {
  FakeEngine(this.path);

  final String path;
  bool playing = false;
  bool disposed = false;
  double volume = -1;

  @override
  VoidCallback? onEnded;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> play() async => playing = true;

  @override
  Future<void> pause() async => playing = false;

  @override
  Future<void> seek(Duration value) async {}

  @override
  Future<void> setVolume(double value) async => volume = value;

  @override
  Future<void> dispose() async => disposed = true;

  @override
  Widget get view => SizedBox(key: ValueKey('frames:$path'), width: 480, height: 480);
}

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

final timeText = find.textContaining(RegExp(r'^(\S+ )?\d{1,2}:\d{2}'));

/// Окрашенный фон пузыря (как у текста и фото).
final bubbleBackground = find.byWidgetPredicate(
  (w) => w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).color == style.outgoing,
);

models.Message video(
  String id, {
  models.VideoMessageShape shape = models.VideoMessageShape.circle,
  String path = '',
  String text = '',
  bool out = true,
}) => models.Message(
  id: id,
  chatID: 'chat',
  kind: models.MessageKind.videoMessage,
  date: DateTime(2026, 12, 21, 12),
  duration: 4,
  localPath: path,
  text: text,
  outgoing: out,
  media: [models.MessageMedia(kind: models.MessageKind.video, shape: shape, duration: 4)],
);

void main() {
  setUpAll(() async {
    await AppLocale.ru.build();
  });

  late Directory dir;
  late VideoMessagePlayer player;
  late VideoMessagePlayer old;
  final engines = <FakeEngine>[];

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('video_message_bubble_test');
    engines.clear();
    VideoEngine create(String path) {
      final engine = FakeEngine(path);
      engines.add(engine);
      return engine;
    }

    player = VideoMessagePlayer(createEngine: create, reportError: (e, s, c) {});
    old = VideoMessagePlayer.instance;
    VideoMessagePlayer.instance = player;
  });

  tearDown(() async {
    await player.stop();
    player.dispose();
    VideoMessagePlayer.instance = old;
    await dir.delete(recursive: true);
  });

  String file(String id) {
    final path = '${dir.path}/$id.mp4';
    File(path).writeAsBytesSync(List<int>.filled(16, 1));
    return path;
  }

  Widget app(Widget child) => TranslationProvider(child: MaterialApp(home: child));

  Widget bubble(models.Message m, {Widget Function(Widget, MessageBubblePreview)? menuWrapper}) => Scaffold(
    body: Center(
      child: MessageBubble(message: m, style: style, tail: true, showSender: false, onLongPress: () {}, menuWrapper: menuWrapper),
    ),
  );

  Widget list(List<models.Message> messages, {ScrollController? controller}) => Scaffold(
    body: ChatMessagesView(
      messages: messages,
      chatType: models.ChatType.private,
      style: style,
      onLongPress: (_) {},
      controller: controller,
    ),
  );

  /// Прогнать кадр и запуск движка.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  for (final shape in models.VideoMessageShape.values) {
    testWidgets('пузырь видео-сообщения ($shape): время внутри, без пузыря вокруг', (tester) async {
      await tester.pumpWidget(app(bubble(video('a', shape: shape, path: file('a')))));
      await settle(tester);

      final clip = find.byType(VideoMessageShapeClip);
      expect(clip, findsOneWidget);
      final size = tester.getSize(clip);
      expect(size.width, size.height);
      expect(size.width, greaterThan(160)); // крупнее, чем в 0.0.722
      expect(bubbleBackground, findsNothing);
      expect(timeText, findsOneWidget);
      // Время целиком внутри формы.
      final origin = tester.getTopLeft(clip);
      final pill = tester.getRect(timeText);
      final path = videoMessageShapeClip(shape, size);
      for (final corner in [pill.topLeft, pill.topRight, pill.bottomLeft, pill.bottomRight]) {
        expect(path.contains(corner - origin), isTrue, reason: '$corner вне формы');
      }
    });
  }

  testWidgets('с подписью — пузырь как у фото, время одно и внутри формы', (tester) async {
    await tester.pumpWidget(app(bubble(video('a', text: 'Смотри', path: file('a')))));
    await settle(tester);

    expect(bubbleBackground, findsOneWidget);
    expect(find.text('Смотри'), findsOneWidget);
    expect(timeText, findsOneWidget);
    expect(tester.getRect(find.byType(VideoMessageShapeClip)).contains(tester.getRect(timeText).center), isTrue);
  });

  testWidgets('с реакцией — фигура остаётся голой, чипы строкой под ней по её ширине', (tester) async {
    await tester.pumpWidget(app(bubble(video('a', path: file('a')).copyWith(reactions: const [models.MessageReaction(emoji: '👍')]))));
    await settle(tester);

    // Подложки пузыря нет — реакция не заворачивает фигуру (0.0.723).
    expect(bubbleBackground, findsNothing);
    final shape = tester.getRect(find.byType(VideoMessageShapeClip));
    final chip = tester.getRect(find.text('👍'));
    expect(chip.top, greaterThanOrEqualTo(shape.bottom));
    expect(chip.left, greaterThanOrEqualTo(shape.left - 0.01));
    expect(chip.right, lessThanOrEqualTo(shape.right + 0.01));
  });

  testWidgets('демо без файла: заглушка и «play», нажатие ничего не делает', (tester) async {
    await tester.pumpWidget(app(list([video('a')])));
    await settle(tester);

    expect(find.byType(ChatVideoPlayBadge), findsOneWidget);
    expect(engines, isEmpty);
    await tester.tap(find.byType(VideoMessageShapeClip));
    await settle(tester);
    expect(player.currentID, isNull);
    expect(engines, isEmpty);
  });

  testWidgets('беззвучно играет ближайшее к центру; нажатие — звук, повторное — пауза', (tester) async {
    final a = video('a', path: file('a'));
    final b = video('b', shape: models.VideoMessageShape.roundedSquare, path: file('b'));
    final c = video('c', shape: models.VideoMessageShape.star, path: file('c'));
    await tester.pumpWidget(app(list([a, b, c])));
    await settle(tester);

    // Список перевёрнут (снизу новые): c, b, a — к центру экрана ближе всех
    // среднее, b.
    expect(player.currentID, 'b');
    expect(engines, hasLength(1));
    expect(engines.single.volume, 0);
    expect(engines.single.playing, isTrue);
    expect(find.byKey(ValueKey('frames:${b.localPath}')), findsOneWidget);
    expect(find.byType(ChatVideoPlayBadge), findsNWidgets(2));
    // Значок «звук выключен» — у играющего.
    final muted = find.byWidgetPredicate((w) => w is FaIcon && w.icon == FontAwesomeIcons.volumeXmark.data);
    expect(muted, findsOneWidget);

    // Тап — по форме играющего пузыря (сам фейк-кадр не ловит нажатия).
    final shapeB = find.ancestor(of: find.byKey(ValueKey('frames:${b.localPath}')), matching: find.byType(VideoMessageShapeClip));
    await tester.tap(shapeB);
    await settle(tester);
    expect(player.sound, isTrue);
    expect(engines.single.volume, 1);
    expect(muted, findsNothing);

    await tester.tap(shapeB);
    await settle(tester);
    expect(player.paused, isTrue);
    expect(engines.single.playing, isFalse);
    expect(find.byType(ChatVideoPlayBadge), findsNWidgets(3));
  });

  testWidgets('прокрутка: играет ближайшее к центру из видимых, по одному за раз', (tester) async {
    final messages = [for (var i = 0; i < 14; i++) video('m$i', path: file('m$i'))];
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(app(list(messages, controller: scroll)));
    await settle(tester);
    expect(player.currentID, isNotNull);

    scroll.jumpTo(900);
    await settle(tester);

    // Ближайший к центру экрана из видимых пузырей.
    final center = tester.getCenter(find.byType(ListView)).dy;
    final clips = find.byType(VideoMessageShapeClip);
    String? nearest;
    var best = double.infinity;
    for (var i = 0; i < clips.evaluate().length; i++) {
      final row = clips.at(i);
      final message = tester.widget<MessageBubble>(find.ancestor(of: row, matching: find.byType(MessageBubble)));
      final distance = (tester.getCenter(row).dy - center).abs();
      if (distance < best) {
        best = distance;
        nearest = message.message.id;
      }
    }
    expect(player.currentID, nearest);
    expect(engines.where((e) => !e.disposed), hasLength(1));
  });

  testWidgets('закрыли чат — остановка', (tester) async {
    await tester.pumpWidget(app(list([video('a', path: file('a'))])));
    await settle(tester);
    expect(player.currentID, 'a');
    final engine = engines.single;

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(player.currentID, isNull);
    expect(engine.disposed, isTrue);
  });

  testWidgets('320 px и шрифт 1,5: время внутри формы каждой формы, без переполнения', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Крупный шрифт — как в настройках системы. Пузыри по одному: в узком
    // списке дальние формы ленивый список не строит.
    for (final shape in models.VideoMessageShape.values) {
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: bubble(video(shape.name, shape: shape)),
          ),
        ),
      );
      await settle(tester);
      expect(tester.takeException(), isNull);

      final clip = find.byType(VideoMessageShapeClip);
      expect(clip, findsOneWidget);
      final origin = tester.getTopLeft(clip);
      final path = videoMessageShapeClip(shape, tester.getSize(clip));
      // Плашка времени — ближайший к тексту полупрозрачный тёмный фон.
      final pill = tester.getRect(
        find
            .ancestor(
              of: timeText,
              matching: find.byWidgetPredicate(
                (w) =>
                    w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).color == const Color(0x99000000),
              ),
            )
            .first,
      );
      for (final corner in [pill.topLeft, pill.topRight, pill.bottomLeft, pill.bottomRight]) {
        expect(path.contains(corner - origin), isTrue, reason: '${shape.name}: $corner вне формы');
      }
    }
  });

  testWidgets('копия для превью контекстного меню — обложка, без регистрации в плеере', (tester) async {
    await tester.pumpWidget(
      app(
        bubble(
          video('a', path: file('a')),
          menuWrapper: (bubble, preview) => Column(mainAxisSize: MainAxisSize.min, children: [bubble, preview(300)]),
        ),
      ),
    );
    await settle(tester);

    // Два пузыря (лента и превью), оба с «play»; плеер ничего не играет —
    // без списка видимости нет, а превью и не регистрируется.
    expect(find.byType(VideoMessageShapeClip), findsNWidgets(2));
    expect(find.byType(ChatVideoPlayBadge), findsNWidgets(2));
    expect(player.currentID, isNull);
    expect(engines, isEmpty);
  });
}
