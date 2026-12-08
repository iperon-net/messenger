import 'chats_data_source.dart';
import 'secret/secret_chats_list.dart';
import 'secret/secret_chats_media.dart';
import 'voice_player.dart';

/// Файл голосового вне очереди автозагрузки — для [VoicePlayer.loadFile],
/// ставит cubit открытого чата. Секретный чат (id строки — `secret:<hex>`) —
/// [SecretChatsMedia]; обычный — источник чатов [source] (в демо файла нет —
/// `null`: плеер ведёт прогресс без звука).
VoiceFileLoader voiceFileLoader(ChatsDataSource? source) =>
    (message) async =>
        message.chatID.startsWith(secretChatIDPrefix) ? SecretChatsMedia.instance.voiceFile(message) : source?.voiceFile(message);
