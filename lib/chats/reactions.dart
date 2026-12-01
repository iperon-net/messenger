import '../models.dart' as models;

/// Реакции на сообщения (см. docs/plans/chats-groups-channels.md, «Реакции»;
/// любой эмодзи — docs/plans/14-reactions-any-emoji.md).

/// Полоса быстрых реакций личного чата: любая другая — «+» и лист эмодзи.
const privateChatReactions = ['👍', '❤️', '🔥', '😂', '😮', '😢', '🙏', '👎'];

/// Полоса быстрых реакций группы/канала в «Все реакции»; с набора личных
/// чатов админ начинает выбирать «некоторые».
const allChatReactions = [
  ...privateChatReactions,
  '🎉',
  '🤔',
  '🤯',
  '😍',
  '👏',
  '💯',
  '🤝',
  '😁',
  '🥰',
  '😱',
  '🤩',
  '👀',
  '🏆',
  '💔',
  '🤣',
  '⚡',
];

/// «Некоторые»: сколько разных реакций админ может разрешить (лимит сервера).
const maxSomeReactions = 24;

/// Быстрая реакция (двойной тап по сообщению) по умолчанию; своя — любой
/// эмодзи — в «Настройки → Оформление → Быстрая реакция»
/// (`settingsDevice.quickReaction`).
const defaultQuickReaction = '❤️';

/// Канал: сколько разных реакций может быть под постом (настраивает админ,
/// `Chat.maxReactions`, 1–[maxReactionsPerPost]).
const maxReactionsPerPost = 11;

/// Реакции полосы в меню сообщения: быстрые (личный чат, «Все реакции») или
/// набор админа («Некоторые»); с [message] — ещё и с учётом лимита разных
/// реакций под постом канала: набран — только уже стоящие.
List<String> availableReactions(models.Chat chat, {models.Message? message}) {
  // Уведомления «Iperon» — служебные: реакций на них нет (сервер отклонит).
  if (chat.isSystem) return const [];
  if (chat.type == models.ChatType.private) return privateChatReactions;
  final allowed = switch (chat.reactionsMode) {
    models.ChatReactionsMode.all => allChatReactions,
    models.ChatReactionsMode.some => chat.reactions,
    models.ChatReactionsMode.none => const <String>[],
  };
  if (!postLimitReached(chat, message)) return allowed;
  final present = {for (final r in message!.reactions) r.emoji};
  return [
    for (final e in allowed)
      if (present.contains(e)) e,
  ];
}

/// Можно ли поставить [emoji] в [chat] (с [message] — с учётом лимита разных
/// реакций под постом канала): в личном чате и в «Все реакции» — любой эмодзи,
/// в «Некоторых» — только выбранные админом, в служебном чате и при «Нет
/// реакций» — никаких.
bool reactionAllowed(models.Chat chat, String emoji, {models.Message? message}) {
  // Уведомления «Iperon» — служебные: реакций на них нет (сервер отклонит).
  if (chat.isSystem) return false;
  final allowed = _anyEmoji(chat) || chat.reactionsMode == models.ChatReactionsMode.some && chat.reactions.contains(emoji);
  if (!allowed) return false;
  return !postLimitReached(chat, message) || message!.reactions.any((r) => r.emoji == emoji);
}

/// Есть ли что выбрать сверх полосы («+» открывает лист эмодзи): где реакция —
/// любой эмодзи, кроме поста канала с набранным лимитом разных реакций.
bool canPickMore(models.Chat chat, {models.Message? message}) => !chat.isSystem && _anyEmoji(chat) && !postLimitReached(chat, message);

/// Любой эмодзи разрешён: личный чат и «Все реакции».
bool _anyEmoji(models.Chat chat) => chat.type == models.ChatType.private || chat.reactionsMode == models.ChatReactionsMode.all;

/// Канал: под [message] уже [models.Chat.maxReactions] разных реакций —
/// ставить можно только уже стоящие.
bool postLimitReached(models.Chat chat, models.Message? message) =>
    message != null && chat.type == models.ChatType.channel && message.reactions.length >= chat.maxReactions;

/// Двойной тап: быстрая реакция [preferred] (любой эмодзи), если её можно
/// поставить в чате (и под [message]), иначе первая из полосы; полосы нет —
/// ничего.
String? quickReaction(models.Chat chat, {models.Message? message, String preferred = defaultQuickReaction}) {
  if (reactionAllowed(chat, preferred, message: message)) return preferred;
  final available = availableReactions(chat, message: message);
  return available.isEmpty ? null : available.first;
}

/// «Некоторые»: набор админа после тапа по [emoji] (лист или плашка) —
/// выбранная снимается, новая идёт в конец (порядок полосы); сверх
/// [maxSomeReactions] — без изменений.
List<String> toggleSomeReaction(List<String> selected, String emoji) {
  if (selected.contains(emoji)) {
    return [
      for (final e in selected)
        if (e != emoji) e,
    ];
  }
  if (selected.length >= maxSomeReactions) return List.of(selected);
  return [...selected, emoji];
}

/// Сколько разных реакций один человек может поставить на одно сообщение.
const maxReactionsPerUser = 3;

/// Наш новый набор реакций после тапа по [emoji]: своя — снимается, новая —
/// добавляется; сверх [maxReactionsPerUser] вытесняется самая первая наша.
List<String> toggleMyReaction(List<String> mine, String emoji) {
  if (mine.contains(emoji)) return mine.where((e) => e != emoji).toList();
  final result = [...mine, emoji];
  return result.length > maxReactionsPerUser ? result.sublist(result.length - maxReactionsPerUser) : result;
}

/// Применить наш набор реакций [mine] (в порядке постановки) к сообщению:
/// снять наши, которых в наборе больше нет, и добавить новые.
List<models.MessageReaction> applyMyReactions(List<models.MessageReaction> reactions, List<String> mine) {
  final result = <models.MessageReaction>[];
  for (final r in reactions) {
    if (!r.chosen || mine.contains(r.emoji)) {
      result.add(r);
    } else if (r.count > 1) {
      result.add(r.copyWith(count: r.count - 1, chosen: false, chosenOrder: 0));
    }
  }
  for (final (order, emoji) in mine.indexed) {
    final i = result.indexWhere((r) => r.emoji == emoji);
    if (i < 0) {
      result.add(models.MessageReaction(emoji: emoji, chosen: true, chosenOrder: order + 1));
    } else {
      final r = result[i];
      result[i] = r.copyWith(count: r.chosen ? r.count : r.count + 1, chosen: true, chosenOrder: order + 1);
    }
  }
  return result;
}

/// Реакция другого участника (демо: собеседник отреагировал на наше сообщение).
List<models.MessageReaction> addOtherReaction(List<models.MessageReaction> reactions, String emoji) {
  final i = reactions.indexWhere((r) => r.emoji == emoji);
  if (i < 0) return [...reactions, models.MessageReaction(emoji: emoji)];
  return [for (final (j, r) in reactions.indexed) j == i ? r.copyWith(count: r.count + 1) : r];
}
