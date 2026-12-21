import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/account_scope.dart';
import 'package:messenger/chats/edit_media.dart' show canEditMessageMedia;
import 'package:messenger/chats/video_prepare.dart';
import 'package:messenger/cubit/chat/chat_cubit.dart';
import 'package:messenger/demo/chats_demo_data_source.dart';
import 'package:messenger/di.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AccountScope scope;
  var scopeID = 0;

  setUp(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    scope = AccountScope('chat-cubit-${scopeID++}');
    AccountScope.activate(scope);
  });

  tearDown(() async {
    await scope.dispose();
    AccountScope.activate(AccountScope(''));
    await getIt.reset();
  });

  Future<ChatCubit> openChat() async {
    final cubit = ChatCubit()..initialization(chatID: 'saved', demo: true, markRead: false);
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((state) => state.messages.isNotEmpty);
    return cubit;
  }

  test('отправка добавляет сообщение и очищает режим ответа', () async {
    final cubit = await openChat();
    cubit.startReply(cubit.state.messages.last);

    expect(await cubit.send('  **Новое** сообщение  '), isTrue);
    await cubit.stream.firstWhere((state) => state.messages.any((message) => message.text == 'Новое сообщение'));

    expect(cubit.state.reply, isNull);
    expect(cubit.state.messages.last.text, 'Новое сообщение');
    expect(cubit.state.messages.last.outgoing, isTrue);
  });

  test('правка сохраняет текст и выходит из режима редактирования', () async {
    final cubit = await openChat();
    final message = cubit.state.messages.last;

    cubit.startEdit(message);
    expect(cubit.state.editing?.id, message.id);
    expect(await cubit.send('исправлено'), isTrue);
    await cubit.stream.firstWhere((state) => state.messages.any((item) => item.id == message.id && item.text == 'исправлено'));

    expect(cubit.state.editing, isNull);
  });

  test('выделение удаляет только выбранные сообщения', () async {
    final cubit = await openChat();
    final removed = cubit.state.messages.last;
    final kept = cubit.state.messages.first;

    cubit.startSelection(removed);
    cubit.toggleSelected(kept);
    cubit.toggleSelected(kept);
    expect(cubit.state.selectedIDs, [removed.id]);

    expect(await cubit.deleteSelected(), isTrue);
    expect(cubit.state.messages.every((message) => message.id != removed.id), isTrue);
    expect(cubit.state.messages.any((message) => message.id == kept.id), isTrue);
    expect(cubit.state.selecting, isFalse);
  });

  test('локальный поиск находит сообщение и очищается', () async {
    final cubit = await openChat();
    final expected = cubit.state.messages.first;

    cubit.startSearch();
    cubit.setSearchQuery(expected.text);
    await cubit.stream.firstWhere((state) => state.searchResults.isNotEmpty);

    expect(cubit.state.searchResults, contains(expected.id));
    cubit.closeSearch();
    expect(cubit.state.searching, isFalse);
    expect(cubit.state.searchResults, isEmpty);
  });

  test('реакция переключается на актуальном сообщении, а не на снимке', () async {
    final cubit = await openChat();
    // Снимок на момент открытия меню / листа эмодзи: моих реакций ещё нет.
    final snapshot = cubit.state.messages.firstWhere((message) => !message.service && message.phoneCall == null);
    bool chosen(String emoji) => cubit.state.messages.any((message) => message.id == snapshot.id && message.myReactions.contains(emoji));
    // Демо обновляет ленту сразу — подписываемся до действия.
    Future<void> until(bool Function() done) => cubit.stream.firstWhere((_) => done()).timeout(const Duration(seconds: 5));

    final set = until(() => chosen('🐳'));
    await cubit.toggleReaction(snapshot, '🐳');
    await set;

    // Тот же снимок (реакций «нет»), тот же эмодзи: по снимку — поставить,
    // по актуальному сообщению — снять.
    final removed = until(() => !chosen('🐳'));
    await cubit.toggleReaction(snapshot, '🐳');
    await removed;
  });

  group('отправка после закрытия кубита', () {
    // Ушли с экрана, когда черновики вложений ещё сжимались: отправка стартует
    // уже закрытым кубитом (docs/plans/16-crashlytics-fixes.md). Сообщение
    // уходит, emit после close не бросает.
    Future<ChatCubit> closedChat() async {
      final cubit = await openChat();
      await cubit.close();
      return cubit;
    }

    Future<List<models.Message>> history() => ChatsDemoDataSource.instance.watchMessages('saved').first;

    test('send: текст уходит', () async {
      final cubit = await closedChat();
      expect(await cubit.send('после закрытия'), isTrue);
      expect((await history()).any((m) => m.outgoing && m.text == 'после закрытия'), isTrue);
    });

    test('sendMedia, sendVoice, sendPoll: сообщения уходят', () async {
      final cubit = await closedChat();
      await cubit.sendMedia(kind: models.MessageKind.photo, localPath: 'photo.jpg', caption: 'фото');
      await cubit.sendVoice(localPath: 'voice.m4a', duration: 1, waveform: const [1, 2]);
      await cubit.sendPoll(
        const models.MessagePoll(
          question: 'Да?',
          options: [
            models.PollOption(text: 'Да'),
            models.PollOption(text: 'Нет'),
          ],
        ),
      );

      final messages = await history();
      expect(messages.any((m) => m.outgoing && m.kind == models.MessageKind.photo && m.text == 'фото'), isTrue);
      expect(messages.any((m) => m.outgoing && m.kind == models.MessageKind.voice && m.duration == 1), isTrue);
      expect(messages.any((m) => m.outgoing && m.kind == models.MessageKind.poll && m.text == 'Да?'), isTrue);
    });

    test('sendVideoMessage: видео-сообщение уходит с формой записи', () async {
      final cubit = await openChat();
      await cubit.sendVideoMessage(
        video: const PreparedVideo(
          path: 'video.mp4',
          width: 480,
          height: 480,
          duration: 7,
          size: 1234,
          thumbPath: 'thumb.jpg',
          thumbhash: 'abc',
        ),
        shape: models.VideoMessageShape.star,
      );
      final message = cubit.state.messages.last;
      expect(message.outgoing, isTrue);
      expect(message.kind, models.MessageKind.videoMessage);
      expect(message.localPath, 'video.mp4');
      final media = message.media.single;
      // Вид вложения — видео, как у пришедшего с сервера; видео-сообщение
      // отличается видом сообщения и формой.
      expect(media.kind, models.MessageKind.video);
      expect(media.shape, models.VideoMessageShape.star);
      expect(media.duration, 7);
      expect(media.width, 480);
      expect(media.height, 480);
      expect(media.size, 1234);
      expect(media.thumbhash, 'abc');
    });

    test('правка с новым вложением не начинается', () async {
      // Поле в режиме «Изменить», в правке новый файл: первый же emit правки —
      // прогресс загрузки — должен так же молчать после close.
      final cubit = await openChat();
      // Сообщение, к которому скрепка и применима (текст или фото, принято
      // сервером).
      cubit.startEdit(cubit.state.messages.lastWhere((message) => cubit.canEditMessage(message) && canEditMessageMedia(message)));
      expect(
        cubit.addEditMedia(const [models.MessageMedia(kind: models.MessageKind.photo, localPath: 'new.jpg', width: 10, height: 20)]),
        isNotNull,
      );
      expect(cubit.state.editMedia, isNotNull);
      await cubit.close();

      expect(await cubit.send('с вложением'), isFalse);
    });
  });
}
