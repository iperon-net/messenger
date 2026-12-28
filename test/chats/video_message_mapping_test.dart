import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/chats_mapping.dart';
import 'package:messenger/components/chats/chat_tile.dart';
import 'package:messenger/components/chats/media_actions.dart';
import 'package:messenger/components/chats/media_viewer.dart';
import 'package:messenger/components/chats/message_bubble.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/protobuf/protos/chats_v1.pb.dart' as pb;

// План 32 (видео-сообщения), шаг 3: в модели видео-сообщение — отдельный вид
// сообщения, выводимый из «вид VIDEO + форма показа» (в прото новый вид не
// заводили, чтобы старые клиенты показывали его обычным видео).
void main() {
  final me = List<int>.filled(12, 1);
  late Translations t;

  setUpAll(() async => t = await AppLocale.ru.build());

  pb.MessageMedia video({pb.VideoMessageShape? shape, pb.MessageKind kind = pb.MessageKind.MESSAGE_KIND_VIDEO}) =>
      pb.MessageMedia(kind: kind, width: 480, height: 480, size: Int64(4096), duration: 9, thumbCdnID: [1, 2, 3], videoMessageShape: shape);

  models.Message parse(pb.MessageMedia media) => messageFromPb(
    pb.ChatMessage(
      chatID: List<int>.filled(12, 2),
      messageID: Int64(7),
      fromUserID: me,
      date: Int64(1000),
      content: pb.MessageContent(media: [media]),
    ),
    chatID: '02',
    myUserID: me,
    readOutboxMaxID: 0,
    isSelf: false,
  );

  const shapes = [
    (pb.VideoMessageShape.VIDEO_MESSAGE_SHAPE_CIRCLE, models.VideoMessageShape.circle),
    (pb.VideoMessageShape.VIDEO_MESSAGE_SHAPE_ROUNDED_SQUARE, models.VideoMessageShape.roundedSquare),
    (pb.VideoMessageShape.VIDEO_MESSAGE_SHAPE_STAR, models.VideoMessageShape.star),
    (pb.VideoMessageShape.VIDEO_MESSAGE_SHAPE_POOP, models.VideoMessageShape.poop),
    (pb.VideoMessageShape.VIDEO_MESSAGE_SHAPE_HEART, models.VideoMessageShape.heart),
  ];

  group('разбор видео-сообщения', () {
    for (final (proto, shape) in shapes) {
      test('видео с формой ${proto.name} — видео-сообщение $shape', () {
        final message = parse(video(shape: proto));
        expect(message.kind, models.MessageKind.videoMessage);
        final item = message.media.single;
        expect(item.shape, shape);
        // Само вложение остаётся видео: миниатюры и сохранение — как у видео.
        expect(item.kind, models.MessageKind.video);
        expect(item.width, 480);
        expect(message.duration, 9);
      });
    }

    test('видео без формы — обычное видео', () {
      final message = parse(video());
      expect(message.kind, models.MessageKind.video);
      expect(message.media.single.shape, isNull);
    });

    test('неизвестная форма — круг: новые формы не ломают старые версии', () {
      // kind = VIDEO (поле 1), videoMessageShape = 99 (поле 15) — значения, которого
      // эта версия не знает.
      final message = parse(pb.MessageMedia.fromBuffer([0x08, 0x02, 0x78, 0x63]));
      expect(message.kind, models.MessageKind.videoMessage);
      expect(message.media.single.shape, models.VideoMessageShape.circle);
    });

    test('форма у другого вида вложения игнорируется', () {
      final message = parse(video(shape: pb.VideoMessageShape.VIDEO_MESSAGE_SHAPE_CIRCLE, kind: pb.MessageKind.MESSAGE_KIND_PHOTO));
      expect(message.kind, models.MessageKind.photo);
      expect(message.media.single.shape, isNull);
    });

    test('форма проходит круг proto → модель → proto', () {
      for (final (proto, shape) in shapes) {
        expect(videoMessageShapeToPb(shape), proto);
        expect(videoMessageShapeFromPb(pb.MessageMedia(kind: pb.MessageKind.MESSAGE_KIND_VIDEO, videoMessageShape: proto)), shape);
      }
    });

    test('пересылка и ответ: вид и обложка — как у видео', () {
      final content = pb.MessageContent(media: [video(shape: pb.VideoMessageShape.VIDEO_MESSAGE_SHAPE_STAR)]);
      final reply = replyFromPb(
        pb.MessageReplyTo(messageID: Int64(7)),
        replied: pb.ChatMessage(content: content),
        myUserID: me,
      );
      expect(reply.kind, models.MessageKind.videoMessage);
    });
  });

  test('подписи — «Видеосообщение»', () {
    expect(messageKindLabel(t, models.MessageKind.videoMessage), 'Видеосообщение');
    final chat = models.Chat(
      id: '02',
      type: models.ChatType.private,
      title: 'Анна',
      lastMessage: models.ChatLastMessage(kind: models.MessageKind.videoMessage, date: DateTime(2026)),
    );
    expect(ChatTileContent.preview(t, chat).text, 'Видеосообщение');
  });

  test('«записывает видео…» — индикатор записи видео-сообщения', () {
    const typing = models.ChatTyping(userID: 'a', name: 'Анна', activity: models.ChatActivity.recordVideo);
    expect(
      ChatTileContent.typing(t, models.Chat(id: '02', type: models.ChatType.private, title: 'Анна', typing: [typing])),
      'записывает видео…',
    );
    expect(
      ChatTileContent.typing(t, models.Chat(id: '02', type: models.ChatType.group, title: 'Команда', typing: [typing])),
      'Анна записывает видео…',
    );
  });

  test('сохранение и сетка «Медиа» — как у видео', () {
    final message = parse(video(shape: pb.VideoMessageShape.VIDEO_MESSAGE_SHAPE_STAR));
    expect(chatMediaActionable(message), isTrue);
    final item = ChatMediaItem.of([message]).single;
    expect(item.isVideo, isTrue);
  });
}
