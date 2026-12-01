import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/reactions.dart';
import 'package:messenger/models.dart' as models;

// Любой эмодзи как реакция (план 14-reactions-any-emoji): что разрешено в
// каждом чате, когда в меню есть «+», двойной тап с любой быстрой реакцией и
// набор «Некоторых».
void main() {
  const privateChat = models.Chat(id: 'p', type: models.ChatType.private, title: 'Анна');
  const systemChat = models.Chat(id: 'sys', type: models.ChatType.private, title: 'Iperon', peerUserID: models.systemUserID);
  const groupChat = models.Chat(id: 'g', type: models.ChatType.group, title: 'Чат');
  const someChat = models.Chat(
    id: 's',
    type: models.ChatType.group,
    title: 'Чат',
    reactionsMode: models.ChatReactionsMode.some,
    reactions: ['🍕', '🐳'],
  );
  const noneChat = models.Chat(id: 'n', type: models.ChatType.group, title: 'Чат', reactionsMode: models.ChatReactionsMode.none);
  const channel = models.Chat(id: 'c', type: models.ChatType.channel, title: 'Канал', maxReactions: 2);
  final full = models.Message(
    id: 'm',
    chatID: 'c',
    date: DateTime(2026),
    reactions: const [
      models.MessageReaction(emoji: '👍'),
      models.MessageReaction(emoji: '🍕'),
    ],
  );

  group('reactionAllowed', () {
    test('личный чат и «Все реакции» — любой эмодзи, не только из полосы', () {
      expect(reactionAllowed(privateChat, '🐳'), isTrue);
      expect(reactionAllowed(privateChat, '🧑🏻‍🚀'), isTrue);
      expect(reactionAllowed(groupChat, '🐳'), isTrue);
      expect(reactionAllowed(channel, '🐳'), isTrue);
    });

    test('«Некоторые» — только выбранные админом, в его порядке полосы', () {
      expect(availableReactions(someChat), ['🍕', '🐳']);
      expect(reactionAllowed(someChat, '🐳'), isTrue);
      expect(reactionAllowed(someChat, '👍'), isFalse);
    });

    test('«Нет реакций» и служебный чат — никаких', () {
      expect(availableReactions(noneChat), isEmpty);
      expect(reactionAllowed(noneChat, '👍'), isFalse);
      expect(availableReactions(systemChat), isEmpty);
      expect(reactionAllowed(systemChat, '👍'), isFalse);
    });

    test('лимит разных реакций под постом канала набран — только уже стоящие', () {
      expect(reactionAllowed(channel, '👍', message: full), isTrue);
      expect(reactionAllowed(channel, '🍕', message: full), isTrue, reason: 'под постом стоит, хотя в полосе её нет');
      expect(reactionAllowed(channel, '❤️', message: full), isFalse, reason: 'в полосе, но под постом не стоит');
      expect(reactionAllowed(channel, '🦄', message: full), isFalse);
      expect(reactionAllowed(channel.copyWith(maxReactions: 3), '❤️', message: full), isTrue);
      // В группе лимита нет.
      expect(reactionAllowed(channel.copyWith(type: models.ChatType.group), '❤️', message: full), isTrue);
    });
  });

  group('canPickMore', () {
    test('«+» есть, где реакция — любой эмодзи', () {
      expect(canPickMore(privateChat), isTrue);
      expect(canPickMore(groupChat), isTrue);
      expect(canPickMore(channel), isTrue);
    });

    test('«+» нет: набор админа, «Нет реакций», служебный чат, лимит поста набран', () {
      expect(canPickMore(someChat), isFalse);
      expect(canPickMore(noneChat), isFalse);
      expect(canPickMore(systemChat), isFalse);
      expect(canPickMore(channel, message: full), isFalse);
      expect(canPickMore(channel.copyWith(maxReactions: 3), message: full), isTrue);
      // Полоса под постом с набранным лимитом — только уже стоящие.
      expect(availableReactions(channel, message: full), ['👍']);
    });
  });

  group('quickReaction', () {
    test('любая быстрая реакция, если её можно поставить', () {
      expect(quickReaction(privateChat, preferred: '🐳'), '🐳');
      expect(quickReaction(someChat, preferred: '🐳'), '🐳');
      // В «Некоторых» её нет — первая из набора админа.
      expect(quickReaction(someChat, preferred: '🦄'), '🍕');
      // Под постом с набранным лимитом — уже стоящая.
      expect(quickReaction(channel, message: full, preferred: '🦄'), '👍');
      expect(quickReaction(channel, message: full, preferred: '🍕'), '🍕');
      expect(quickReaction(noneChat, preferred: '🐳'), isNull);
    });
  });

  group('toggleSomeReaction', () {
    test('новая — в конец, выбранная — снимается, порядок остальных сохраняется', () {
      expect(toggleSomeReaction(['🍕', '🐳'], '🦄'), ['🍕', '🐳', '🦄']);
      expect(toggleSomeReaction(['🍕', '🐳', '🦄'], '🐳'), ['🍕', '🦄']);
      expect(toggleSomeReaction(['🦄', '👍'], '👍'), ['🦄']);
    });

    test('сверх maxSomeReactions — без изменений', () {
      final selected = [for (var i = 0; i < maxSomeReactions; i++) '$i'];
      expect(toggleSomeReaction(selected, '🦄'), selected);
      expect(toggleSomeReaction(selected, selected.first), selected.skip(1).toList());
    });
  });
}
