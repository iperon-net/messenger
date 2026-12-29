import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../split_layout.dart';
import '../../chats/edit_media.dart';
import '../../components/chats/emoji_panel.dart';
import '../../components/chats/reaction_emoji_picker.dart';
import '../../chats/reactions.dart';
import '../../chats/read_receipts.dart';
import '../../chats/video_message_player.dart';
import '../../chats/voice_dictation.dart';
import '../../chats/voice_player.dart';
import '../../constants.dart';
import '../../components.dart';
import '../../cubit.dart';
import '../../i18n/translations.g.dart';
import '../../models.dart' as models;
import '../../platform.dart';
import '../../themes.dart';
import 'chat_actions_cupertino.dart';
import 'chat_common.dart';
import 'edit_media_common.dart';
import 'reactions_list_common.dart';
import 'chat_info_common.dart';
import 'comments_limit.dart';
import 'compose_controller.dart';
import 'compose_format_menu.dart';
import 'forward_picker.dart';
import 'chat_info_cupertino.dart';
import 'chat_no_forwards.dart';
import 'message_context_menu_cupertino.dart';
import 'pinned_messages_cupertino.dart';
import 'pin_scope_cupertino.dart';
import 'scheduled_messages_cupertino.dart';
import 'system_notice_common.dart';
import 'video_message_recorder.dart';
import 'video_record_surface.dart';
import 'voice_recorder.dart';
import '../report/report_common.dart';
import '../report/report_cupertino.dart';

/// Меню сообщения в ленте — «место» ([RowMenu.place]) для диагностики.
const _messageMenu = 'chat message menu';

/// Окно чата (iOS): шапка с аватаром и «печатает…», лента пузырей, поле ввода
/// с markdown-ярлыками и скрепкой; в канале вместо поля — «Выключить звук».
/// Действия над сообщением — по long-press. Пока только UX-демо, см.
/// docs/plans/chats-groups-channels.md, «Этап 0».
class ChatCupertino extends StatefulWidget {
  const ChatCupertino({super.key});

  /// Оформление пузырей — и для окна чата, и для превью «Тем для чатов».
  static MessageBubbleStyle bubbleStyle(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final label = CupertinoColors.label.resolveFrom(context);
    final onOutgoing = ThemesCupertino.chatOnOutgoing(context);
    // В тёмной теме — тона Android: ссылки и мета мягкие (см. chatAccent),
    // исходящие — `primaryContainer` со светлым текстом (см. chatOutgoing);
    // входящие — нейтраль, тонированная тоном темы (см. chatIncoming).
    return MessageBubbleStyle(
      incoming: ThemesCupertino.chatIncoming(context),
      outgoing: ThemesCupertino.chatOutgoing(context),
      incomingText: MessageTextColors(
        text: label,
        link: ThemesCupertino.chatAccent(context),
        codeBackground: CupertinoColors.systemGrey5.resolveFrom(context),
        spoiler: CupertinoColors.systemGrey3.resolveFrom(context),
        quote: CupertinoColors.secondaryLabel.resolveFrom(context),
      ),
      outgoingText: MessageTextColors(
        text: onOutgoing,
        link: ThemesCupertino.chatOutgoingLink(context),
        codeBackground: onOutgoing.withValues(alpha: 0.2),
        spoiler: onOutgoing.withValues(alpha: 0.4),
        quote: onOutgoing.withValues(alpha: 0.9),
      ),
      incomingMeta: ThemesCupertino.chatMeta(context),
      outgoingMeta: onOutgoing.withValues(alpha: 0.8),
      incomingOnLink: ThemesCupertino.onAccent(context),
      pill: dark ? const Color(0x66000000) : const Color(0x22000000),
      pillText: dark ? const Color(0xFFFFFFFF) : const Color(0xFF3C3C43),
      textStyle: TextStyle(fontSize: 16, height: 1.25, color: label, fontFamily: CupertinoTheme.of(context).textTheme.textStyle.fontFamily),
    );
  }

  @override
  State<ChatCupertino> createState() => _ChatCupertinoState();
}

class _ChatCupertinoState extends State<ChatCupertino> with UnreadBackCount {
  @override
  String get unreadChatID => context.read<ChatCubit>().chatID;

  final _input = ComposeController();
  late final _mentions = ComposeMentions(_input);
  late final _formatMenu = ComposeFormatMenu(
    _input,
    members: () => _mentions.enabled ? _mentions.members : const [],
    onPasteMedia: (context) => pasteClipboardMedia(context, input: _input),
    focus: _focus,
  );

  /// Диктовка при записи голосового (план 28): цель «Текст» над панелью записи.
  late final VoiceDictation? _dictation = newVoiceDictation();

  late final _recorder = VoiceRecorder(
    onSend: (path, seconds, waveform) => _cubit.sendVoice(localPath: path, duration: seconds, waveform: waveform),
    canStart: () => checkNewcomer(context, media: true),
    onDenied: _micDenied,
    dictation: _dictation,
    // Диктовка в настройках устройства и серверный флаг (план 31) — читается на нажатии.
    dictationEnabled: () => voiceDictationOn(context.read<CommonCubit>().state),
    onDictation: _dictated,
    onDictationFailed: _dictationFailed,
    onRecordFailed: _recordFailed,
    onSendFailed: _sendFailed,
    // Запись уходит либо голосом, либо текстом: голосовое отправлено — его текст
    // уходит из поля.
    onPreviewSent: _recordingText.sent,
    dictationLanguage: LocaleSettings.currentLocale.languageCode,
    // Превью голосового отправляется по тем же правилам, что текст: slow mode,
    // флуд-лимит, закрытые комментарии, ограничение новичка — кубит молча не
    // ставит сообщение в очередь, запись потерялась бы.
    canSend: () =>
        _cubit.state.slowModeLeft <= 0 && _cubit.state.floodLeft <= 0 && !_cubit.state.commentsBlocked && !_cubit.state.newcomerRestricted,
    // Видео-сообщения (план 32): тап переключает микрофон ↔ камера, удержание в
    // видеорежиме пишет сюда. Флаг и секретный чат — на каждом нажатии.
    video: _video,
    videoAvailable: () => videoMessageModeAvailable(secret: _cubit.state.chat?.isSecret ?? false),
  );

  /// Запись видео-сообщений (план 32): только на телефоне — macOS без записи.
  /// Права и запрет новичку спрашивает кнопка микрофона до записи.
  late final VideoMessageRecorder? _video = AppPlatform.isMobile
      ? VideoMessageRecorder(
          onSend: (preview) => _cubit.sendVideoMessage(video: preview.video, shape: preview.shape),
          onDenied: ({required permanently, required camera}) => _micDenied(permanently, camera: camera),
          // Форма — на устройстве; запоминается, как только её сменили.
          initialShape: () => context.read<CommonCubit>().state.settingsDevice.videoMessageShape,
          saveShape: (shape) => context.read<CommonCubit>().setVideoMessageShape(shape),
          // Превью видео отправляется по тем же правилам, что голосовое.
          canSend: () =>
              _cubit.state.slowModeLeft <= 0 &&
              _cubit.state.floodLeft <= 0 &&
              !_cubit.state.commentsBlocked &&
              !_cubit.state.newcomerRestricted,
          onRecordFailed: _videoRecordFailed,
          onSendFailed: _videoSendFailed,
        )
      : null;

  /// Экран записи видео-сообщения открыт (пишется или готовится файл).
  bool get _videoOnScreen => _video?.onScreen ?? false;

  /// Строка поля ввода: её верх — граница размытия под записью видео-сообщения.
  final _composeKey = GlobalKey();

  double? _composeTop() {
    final box = _composeKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero).dy;
  }

  final _focus = FocusNode();

  /// Текст поля при записи с текстом (план 29).
  late final _recordingText = RecordingText(_input);
  final _recordingFocus = FocusNode(canRequestFocus: false, skipTraversal: true);
  late final _emoji = EmojiPanelController(focus: _focus);
  final _scroll = ScrollController();
  final _searchInput = TextEditingController();

  /// Рекордер изменился: «записывает аудио…» собеседнику; текст записи с
  /// текстом — живой в копии поля, финальный — в поле, при отмене — как было.
  void _recorderChanged() {
    _cubit.setRecording(_recorder.active);
    // Видео-сообщение пишется или готовится — «записывает видео…».
    _cubit.setRecordingVideo(_videoOnScreen);
    // Пока пишем — видео-сообщения в ленте не запускаются (план 32).
    VideoMessagePlayer.instance.suspended = _recorder.active || _videoOnScreen;
    _recordingText.sync(_recorder);
  }

  /// Надиктованный текст: вставить у курсора и вернуть клавиатуру — поле
  /// ввода только что вернулось на место панели записи.
  void _dictated(String text) {
    if (!mounted) return;
    insertDictatedText(_input, text);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _focus.canRequestFocus) _focus.requestFocus();
    });
  }

  /// Голосовое не записалось — говорим, иначе нажатие микрофона просто
  /// «ничего не сделало».
  void _recordFailed() {
    if (!mounted) return;
    showChatToast(context, context.t.screenChat.voiceRecordFailed);
  }

  /// Записанное голосовое не встало в очередь отправки.
  void _sendFailed() {
    if (!mounted) return;
    showChatToast(context, context.t.screenChat.voiceSendFailed);
  }

  /// Видео-сообщение не записалось (камера, запись, подготовка файла).
  void _videoRecordFailed() {
    if (!mounted) return;
    showChatToast(context, context.t.screenChat.videoRecordFailed);
  }

  /// Записанное видео-сообщение не встало в очередь отправки.
  void _videoSendFailed() {
    if (!mounted) return;
    showChatToast(context, context.t.screenChat.videoSendFailed);
  }

  /// Диктовка сорвалась — объясняем почему (вместо молчаливого «ничего не
  /// произошло»).
  void _dictationFailed(DictationFailure failure) {
    if (!mounted) return;
    final t = context.t.screenChat;
    showChatToast(context, failure == DictationFailure.unsupported ? t.voiceDictateUnsupported : t.voiceDictateFailed);
  }

  /// Ключи строк ленты — для прокрутки к найденному (поиск по чату).
  final _messageKeys = <String, GlobalKey>{};
  late final ChatCubit _cubit;
  StreamSubscription<List<String>>? _dustSubscription;
  late final _tracker = ChatScrollTracker(
    _scroll,
    _keyFor,
    reveal: _cubit.reveal,
    toLatest: _cubit.showLatest,
    loadNewer: _cubit.loadNewer,
  );
  String? _flashID;

  /// Какое закреплённое показано в плашке (по кругу от новых к старым).
  int _pinIndex = 0;

  /// Черновик, подставленный в поле (из списка / с другого устройства).
  /// Пока поле с ним совпадает (не трогали), новый черновик с другого
  /// устройства подставляется сам, а при уходе ничего не сохраняем — иначе
  /// нетронутое поле затёрло бы черновик, пришедший позже.
  String _shownDraft = '';
  String? _editingID;

  @override
  void initState() {
    super.initState();
    // Ссылки iperon.net в сообщениях — открываются в приложении.
    MessageText.linkHandler = openIperonLink;
    MessageText.mentionNameHandler = openMentionName;
    _cubit = context.read<ChatCubit>();
    // Удалили не здесь (собеседник, другое устройство) — тоже пылью.
    _dustSubscription = _cubit.dustRequests.listen((ids) {
      if (mounted) dissolveRemoved(context, _cubit, ids, _keyFor);
    });
    // Прокрутили к началу ленты (список перевёрнут — это конец прокрутки) —
    // подгрузить более старые сообщения.
    _scroll.addListener(_maybeLoadOlder);
    // Участники — для подсказки «@» (у личного чата список пустой).
    _cubit.loadMembers();
    // Подсветка после перехода по цитате — перестроить ленту.
    _tracker.addListener(() {
      if (_flashID != _tracker.flashID && mounted) setState(() => _flashID = _tracker.flashID);
    });
    // Сообщения могли прийти до подписки слушателя.
    _tracker.update(_cubit.state.messages, _cubit.state.unreadFromID, detached: _cubit.state.hasNewer);
    // Чат (с черновиком) — тоже: переход «нет чата → есть» слушатель не увидит.
    _applyDraft(_cubit.state.chat?.draft ?? '');
    // «Печатает…» / «записывает аудио…» собеседнику.
    _typedText = _input.text;
    _input.addListener(_onInputChanged);
    _recorder.addListener(_recorderChanged);
    // Диктовка готова к первому нажатию: с открытием чата, а не со второго раза.
    _recorder.prepareDictation();
    // Просмотры постов канала — какие посты на экране.
    _viewsSampler = ChannelViewsSampler(
      cubit: _cubit,
      scroll: _scroll,
      keyFor: _keyFor,
      active: () => mounted && (ModalRoute.of(context)?.isCurrent ?? true),
    );
    // Открыли «к сообщению» (пост из «Переслано из канала»).
    unawaited(_focusOnOpen());
  }

  /// Прокрутка к сообщению, с которым открыли окно, — когда придёт лента.
  Future<void> _focusOnOpen() async {
    final id = _cubit.takeFocusMessageID();
    if (id.isEmpty) return;
    if (_cubit.state.messages.isEmpty) {
      try {
        await _cubit.stream.firstWhere((s) => s.messages.isNotEmpty).timeout(const Duration(seconds: 10));
      } on TimeoutException {
        return;
      } on StateError {
        return;
      }
    }
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) await _jumpTo(id);
  }

  /// Последний текст поля — отличить ввод от смены выделения.
  String _typedText = '';

  void _onInputChanged() {
    final text = _input.text;
    if (text == _typedText) return;
    _typedText = text;
    // Подставленный черновик — не набор.
    if (text.isNotEmpty && _input.markdown == _shownDraft) return;
    _cubit.composeChanged(text);
  }

  /// Подставить черновик [draft], если поле не трогали и не правим сообщение.
  void _applyDraft(String draft) {
    if (_cubit.state.editing != null || _input.markdown != _shownDraft || draft == _shownDraft) return;
    _input.markdown = draft;
    // Разобранный и записанный обратно (ярлыки могли лечь иначе).
    _shownDraft = _input.markdown;
  }

  @override
  void dispose() {
    _dustSubscription?.cancel();
    // Поле не трогали — черновик прежний (или пришёл с другого устройства).
    if (_input.markdown != _shownDraft) _cubit.saveDraft(_input.markdown);
    _formatMenu.dispose();
    _recorder.dispose();
    _video?.dispose();
    _recordingText.dispose();
    _recordingFocus.dispose();
    _dictation?.dispose();
    VoicePlayer.instance.stop();
    VideoMessagePlayer.instance.suspended = false;
    VideoMessagePlayer.instance.stop();
    _mentions.dispose();
    _input.dispose();
    _emoji.dispose();
    _focus.dispose();
    _tracker.dispose();
    _viewsSampler.dispose();
    _scroll.dispose();
    _searchInput.dispose();
    super.dispose();
  }

  /// Тап по шапке — профиль чата; оттуда «Поиск» или переход к сообщению.
  /// «N комментариев» под постом — ветка обсуждения (тот же экран чата).
  Future<void> _openComments(models.Message post) async {
    _focus.unfocus();
    final threadID = await _cubit.openComments(post);
    if (threadID.isNotEmpty && mounted) await context.push('/chats/chat/$threadID');
  }

  Future<void> _openInfo(BuildContext context) async {
    // У комментариев к посту своего профиля нет.
    if (_cubit.state.chat?.isThread ?? false) return;
    _focus.unfocus();
    final result = await showChatInfoCupertino(context, _cubit);
    if (result == null || !mounted) return;
    if (result.search) {
      _startSearch();
    } else if (result.messageID case final id?) {
      await _tracker.jumpTo(id);
    }
  }

  /// Удержание шапки — поиск по чату (как в Telegram).
  void _startSearch() {
    HapticFeedback.mediumImpact();
    _focus.unfocus();
    _searchInput.clear();
    _cubit.startSearch();
  }

  /// Свайп сообщения влево — ответить.
  void _swipeReply(models.Message message) {
    _cubit.startReply(message);
    _focus.requestFocus();
  }

  /// «Переслать»: выбор чата → в этот же чат — плашка над полем ввода, в
  /// другой — переход в него (как в Telegram), там плашка и «Отправить».
  /// [single] — из меню одного сообщения: отмена выбора чата снимает и
  /// выделение.
  Future<void> _forward(BuildContext context, {bool single = false}) async {
    final targets = await _cubit.forwardTargets();
    if (!context.mounted) return;
    final target = await showForwardPicker(context, targets);
    if (!context.mounted) return;
    if (target == null) {
      if (single) _cubit.clearSelection();
      return;
    }
    // «Избранное» из другого чата — сразу туда, остаёмся здесь (как в Telegram).
    if (target.isSelf && target.id != _cubit.state.chat?.id) {
      final saved = await _cubit.saveSelected(target.id);
      if (saved > 0 && context.mounted) showChatToast(context, context.t.screenChat.savedToFavorites(n: saved));
      return;
    }
    _cubit.forwardSelected(target.id);
    if (target.id == _cubit.state.chat?.id) {
      _focus.requestFocus();
    } else {
      context.pushReplacement('/chats/chat/${target.id}');
    }
  }

  /// Текст отмеченных — по порядку, через пустую строку.
  void _copySelected() {
    final text = _cubit.state.selectedMessages.map((m) => m.text).where((t) => t.isNotEmpty).join('\n\n');
    if (text.isNotEmpty) Clipboard.setData(ClipboardData(text: text));
    _cubit.clearSelection();
  }

  /// Отмеченные — с «пылью» (см. [deleteWithDust]).
  Future<void> _deleteSelectedScoped(BuildContext context, bool forEveryone) => deleteWithDust(
    context,
    _cubit,
    [
      for (final m in _cubit.state.selectedMessages)
        if (_cubit.canDelete(m)) m.id,
    ],
    _keyFor,
    () => _cubit.deleteSelected(forEveryone: forEveryone),
  );

  Future<void> _deleteSelected(BuildContext context) async {
    final chat = _cubit.state.chat;
    if (chat == null) return;
    final forEveryone = await askDeleteMessageCupertino(context, chat, _cubit.state.selectedIDs.length);
    if (forEveryone != null && context.mounted) await _deleteSelectedScoped(context, forEveryone);
  }

  /// Плашка закреплённого над лентой (если есть закреплённые).
  Widget _pinnedBar(BuildContext context, models.Chat chat, ChatState state) {
    final pinned = state.pinnedMessages;
    if (pinned.isEmpty) return const SizedBox.shrink();
    final index = _pinIndex % pinned.length;
    return PinnedMessageBar(
      pinned: pinned,
      index: index,
      style: PinnedBarStyle(
        background: ThemesCupertino.appBackground.resolveFrom(context).withValues(alpha: 0.92),
        accent: CupertinoTheme.of(context).primaryColor,
        text: CupertinoColors.label.resolveFrom(context),
        secondary: CupertinoColors.secondaryLabel.resolveFrom(context),
        separator: CupertinoColors.separator.resolveFrom(context),
      ),
      // Тап — к показанному, затем плашка показывает следующее (старее).
      onTap: () {
        unawaited(_jumpTo(pinned[index].id));
        setState(() => _pinIndex = (index + 1) % pinned.length);
      },
      onUnpin: chat.type == models.ChatType.channel || !_cubit.canTogglePin(pinned[index]) ? null : () => _pin(chat, pinned[index]),
      onList: () => _openPinned(context),
    );
  }

  /// «Закреплённые сообщения» — оттуда тап по сообщению ведёт к нему в ленте.
  Future<void> _openPinned(BuildContext context) async {
    final id = await showPinnedMessagesCupertino(context, _cubit);
    if (id != null && mounted) await _jumpTo(id);
  }

  /// Закрепить можно отправленное (не ⏱ / «!») и не звонок.
  bool _pinnable(models.Message message) =>
      message.kind != models.MessageKind.call &&
      message.status != models.MessageStatus.pending &&
      message.status != models.MessageStatus.failed;

  /// К сообщению [id]: старое, за окном ленты, — сначала подгрузить до него.
  Future<void> _jumpTo(String id) async {
    // Без сети до старого не дотянуться — «Нет соединения» уже показан.
    if (await _cubit.reveal(id) && mounted) await _tracker.jumpTo(id);
  }

  /// Кнопка ❤️ — к самому старому нашему сообщению с непрочитанными реакциями.
  Future<void> _nextReaction() async {
    final id = await _cubit.nextUnreadReaction();
    if (id != null && mounted) await _tracker.jumpTo(id);
  }

  /// Кнопка «@» — к самому старому непрочитанному упоминанию нас.
  Future<void> _nextMention() async {
    final id = await _cubit.nextUnreadMention();
    if (id != null && mounted) await _tracker.jumpTo(id);
  }

  /// «Кто за что» — сервер отдаёт по запросу (без сети — «Нет соединения»).
  Future<void> _pollVoters(models.Message message) async {
    final poll = await _cubit.pollVoters(message);
    if (poll != null && mounted) await showPollVoters(context, poll);
  }

  /// «Закрепить» / «Открепить»: в личном чате — у меня и у собеседника или
  /// только у меня (см. [askPinScopeCupertino]).
  Future<void> _pin(models.Chat chat, models.Message message) async {
    final pinned = !message.pinned;
    final forEveryone = await askPinScopeCupertino(
      context,
      chat,
      pin: pinned,
      shared: !message.pinnedOnlyMe,
      canForAll: _cubit.canPinForEveryone,
    );
    if (forEveryone != null) await _cubit.setPinned(message, pinned, forEveryone: forEveryone);
  }

  /// Нет доступа к микрофону (запись голосового) или камере ([camera],
  /// видео-сообщение): тот же диалог — «Отмена» / «Настройки».
  Future<void> _micDenied(bool permanently, {bool camera = false}) async {
    final t = context.t;
    final open = await showCupertinoDialog<bool>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(camera ? t.screenChat.cameraDeniedTitle : t.screenChat.micDeniedTitle),
        content: Text(camera ? t.screenChat.cameraDeniedMessage : t.screenChat.micDeniedMessage),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(t.common.cancel)),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(t.screenChat.openSettings),
          ),
        ],
      ),
    );
    if (open ?? false) await openAppSettings();
  }

  void _maybeLoadOlder() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 800) _cubit.loadOlder();
  }

  late final ChannelViewsSampler _viewsSampler;

  GlobalKey _keyFor(String messageID) => _messageKeys.putIfAbsent(messageID, GlobalKey.new);

  void _send({bool silent = false, DateTime? scheduleDate}) {
    final text = _input.markdown;
    final editing = _cubit.state.editing;
    // Пересылка уходит и без текста, подпись вложений при правке — пустой.
    if (text.trim().isEmpty && _cubit.state.forwarding.isEmpty && !editCaptionMayBeEmpty(_cubit.state)) return;
    // Медленный режим: правка — можно; иначе текст и пересылаемые — отдельные
    // сообщения, а разрешено одно.
    if (_cubit.state.editing == null && !checkSlowMode(context, count: (text.trim().isEmpty ? 0 : 1) + _cubit.state.forwarding.length)) {
      return;
    }
    // Новичку — только текст без ссылок (и пересылать — тоже).
    if (!checkNewcomer(context, raw: text, forwarding: _cubit.state.forwarding)) return;
    // Правка с вложениями: текст остаётся в поле, пока она не сохранится (без
    // сети / отказ — остаётся как был).
    // Превью — второй вариант текста: отправили текст — уходит и превью, какое
    // бы текст ни было (правка и пересылка без текста — не отправка текста,
    // см. RecordingText.goesWithSend).
    final preview = _recordingText.goesWithSend(editing: editing != null, hasText: text.trim().isNotEmpty) ? _recorder.preview : null;
    if (editing != null && _cubit.state.editMedia != null) {
      unawaited(
        _cubit.send(text, mentions: _mentions.take()).then((saved) {
          if (saved && mounted && _cubit.state.editing == null) {
            _input.clear();
            _discardPreview(preview);
          }
        }),
      );
      return;
    }
    _input.clear();
    unawaited(
      _cubit.send(text, silent: silent, scheduleDate: scheduleDate, mentions: _mentions.take()).then((sent) {
        if (sent) _discardPreview(preview);
      }),
    );
  }

  /// Отправка встала в очередь — убрать превью голосового. Не встал — остаётся;
  /// за время отправки превью могла сменить новая запись — чужое не трогаем.
  void _discardPreview(VoicePreview? preview) {
    if (preview != null && mounted && identical(_recorder.preview, preview)) unawaited(_recorder.discardPreview());
  }

  /// «Отправить позже»: время → текст уходит в отложенные.
  Future<void> _sendLater(BuildContext context) async {
    // Выбор даты убирает клавиатуру; передумали — возвращаем её.
    final hadFocus = _focus.hasFocus;
    final date = await showScheduleDateCupertino(context);
    if (!mounted) return;
    if (date != null) {
      _send(scheduleDate: date);
    } else if (hadFocus) {
      _focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    // Защита содержимого — экран не попадает на скриншоты и запись.
    return BlocListener<CommonCubit, CommonState>(
      // Диктовку включили в настройках, пока чат открыт (план 31): движок готовим
      // сразу — первое нажатие будет уже с текстом.
      listenWhen: dictationTurnedOn,
      listener: (context, state) => _recorder.prepareDictation(),
      child: BlocSelector<ChatCubit, ChatState, bool>(
        selector: (state) => state.chat?.noForwards ?? false,
        builder: (context, noForwards) => ChatScreenProtector(enabled: noForwards, child: _body(context, t)),
      ),
    );
  }

  Widget _body(BuildContext context, Translations t) {
    return ChatsOfflineListener<ChatCubit, ChatState>(
      notice: (state) => state.offlineNotice,
      child: ChatsGroupNoticeListener<ChatCubit, ChatState>(
        restricted: (state) => state.restrictedNotice,
        count: (state) => state.restrictedCount,
        failed: (state) => state.failNotice,
        error: (state) => state.failError,
        child: BlocListener<ChatCubit, ChatState>(
          // Новые сообщения / разделитель непрочитанных — в навигацию по ленте.
          listenWhen: (previous, current) =>
              previous.messages != current.messages ||
              previous.unreadFromID != current.unreadFromID ||
              previous.hasNewer != current.hasNewer,
          listener: (context, state) => _tracker.update(state.messages, state.unreadFromID, detached: state.hasNewer),
          child: BlocConsumer<ChatCubit, ChatState>(
            listenWhen: (previous, current) =>
                previous.editing != current.editing ||
                previous.chat?.draft != current.chat?.draft ||
                previous.searchCurrentID != current.searchCurrentID,
            listener: (context, state) {
              if (state.editing == null) _editingID = null;
              // Поиск: к текущему найденному.
              final found = state.searchCurrentID;
              if (found != null) scrollToMessage(_scroll, _keyFor(found));
              // Черновик из списка / с другого устройства — в поле, если его не трогали.
              _applyDraft(state.chat?.draft ?? '');
              final editing = state.editing;
              // Только при смене редактируемого (слушатель срабатывает и на поиск).
              if (editing != null && editing.id != _editingID) {
                _editingID = editing.id;
                _input.setFormatted(editing.text, editing.entities);
                _focus.requestFocus();
              }
            },
            builder: (context, state) {
              final chat = state.chat;
              // Подсказка «@» — в группах, сообществах и комментариях.
              _mentions
                ..enabled =
                    chat != null &&
                    (chat.type == models.ChatType.group || chat.type == models.ChatType.community) &&
                    // Упоминания в группах на сервере — подэтап 3.4.
                    _cubit.features.groupExtras
                ..members = state.members;
              final background = CupertinoTheme.brightnessOf(context) == Brightness.dark
                  ? const Color(0xFF000000)
                  : CupertinoColors.systemGroupedBackground.resolveFrom(context);
              final barColor = ThemesCupertino.appBackground.resolveFrom(context).withValues(alpha: 0.92);
              return PopScope(
                // «Назад» в режиме поиска закрывает поиск, а не чат.
                canPop: !state.searching && !state.selecting,
                onPopInvokedWithResult: (didPop, _) {
                  if (didPop) return;
                  if (state.selecting) {
                    _cubit.clearSelection();
                  } else {
                    _cubit.closeSearch();
                  }
                },
                child: CupertinoPageScaffold(
                  backgroundColor: background,
                  navigationBar: state.selecting
                      ? AppCupertinoNavigationBar(
                          child: CupertinoNavigationBar(
                            automaticallyImplyLeading: false,
                            automaticBackgroundVisibility: false,
                            backgroundColor: barColor,
                            middle: Text(t.screenChat.selected(n: state.selectedIDs.length)),
                            trailing: NavBarButtonCupertino(
                              NavBarAction.cancel,
                              alignment: AlignmentDirectional.centerEnd,
                              onPressed: _cubit.clearSelection,
                            ),
                          ),
                        )
                      : state.searching
                      ? AppCupertinoNavigationBar(
                          child: CupertinoNavigationBar(
                            automaticallyImplyLeading: false,
                            automaticBackgroundVisibility: false,
                            backgroundColor: barColor,
                            middle: CupertinoSearchTextField(
                              controller: _searchInput,
                              autofocus: true,
                              placeholder: t.screenChat.search,
                              onChanged: _cubit.setSearchQuery,
                            ),
                            trailing: NavBarButtonCupertino(
                              NavBarAction.cancel,
                              alignment: AlignmentDirectional.centerEnd,
                              onPressed: _cubit.closeSearch,
                            ),
                          ),
                        )
                      : AppCupertinoNavigationBar(
                          child: CupertinoNavigationBar(
                            // iPad: корень правой панели — без «назад», список слева.
                            automaticallyImplyLeading: !context.isSplitPaneRoot,
                            // Непрочитанные в других чатах — «‹ 3» (как в Telegram).
                            previousPageTitle: unreadBack > 0 ? ChatTileContent.badge(unreadBack) : '',
                            // Фон панели всегда (без автоскрытия у края ленты): иначе у верха
                            // истории панель становилась прозрачной и под ней была чёрная полоса.
                            automaticBackgroundVisibility: false,
                            backgroundColor: barColor,
                            middle: chat == null
                                ? null
                                : GestureDetector(
                                    onTap: () => _openInfo(context),
                                    onLongPress: _startSearch,
                                    child: _Header(chat: chat),
                                  ),
                            trailing: chat == null
                                ? null
                                : GestureDetector(
                                    onTap: () => _openInfo(context),
                                    onLongPress: _startSearch,
                                    child: ChatAvatar(
                                      chat: chat,
                                      size: 36,
                                      accentColor: CupertinoTheme.of(context).primaryColor,
                                      accentForeground: ThemesCupertino.onAccent(context),
                                      // Автоудаление — значок таймера (как в Telegram).
                                      ttlBadgeColor: CupertinoColors.systemGrey.resolveFrom(context),
                                    ),
                                  ),
                          ),
                        ),
                  // Обои из «Тем для чатов» (Настройки → Оформление) — на весь экран,
                  // в том числе под полупрозрачной панелью навигации (как в Telegram).
                  // «Чат не найден» — на тех же обоях (иначе в тёмной теме чёрный фон).
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: BlocBuilder<CommonCubit, CommonState>(
                          buildWhen: (previous, current) =>
                              previous.settingsDevice.chatWallpaper != current.settingsDevice.chatWallpaper ||
                              previous.settingsDevice.chatWallpaperColor != current.settingsDevice.chatWallpaperColor ||
                              previous.settingsDevice.chatWallpaperIntensity != current.settingsDevice.chatWallpaperIntensity,
                          builder: (context, common) => ChatWallpaper(
                            pattern: common.settingsDevice.chatWallpaper,
                            colorIndex: common.settingsDevice.chatWallpaperColor,
                            intensity: common.settingsDevice.chatWallpaperIntensity,
                            dark: CupertinoTheme.brightnessOf(context) == Brightness.dark,
                          ),
                        ),
                      ),
                      SafeArea(
                        bottom: false,
                        child: chat == null
                            ? Center(
                                child: Text(
                                  state.status == Status.success ? t.screenChat.notFound : '',
                                  style: TextStyle(color: CupertinoColors.secondaryLabel.resolveFrom(context)),
                                ),
                              )
                            : Column(
                                children: [
                                  Expanded(
                                    child: Stack(
                                      children: [
                                        chat.moderationBlocked
                                            ? ChatModerationBlockedView(
                                                chat: chat,
                                                color: CupertinoColors.secondaryLabel.resolveFrom(context),
                                              )
                                            : state.messages.isEmpty
                                            ? Center(
                                                child: Text(
                                                  t.screenChat.empty,
                                                  style: TextStyle(color: CupertinoColors.secondaryLabel.resolveFrom(context)),
                                                ),
                                              )
                                            : ChatMessagesView(
                                                messages: state.messages,
                                                chatType: chat.type,
                                                onChannelAvatarTap: () => _openInfo(context),
                                                // Комментарии к постам — только в канале, где они включены.
                                                onCommentsTap:
                                                    chat.type == models.ChatType.channel &&
                                                        chat.commentsEnabled &&
                                                        _cubit.features.channelComments
                                                    ? _openComments
                                                    : null,
                                                commentsClosedIDs: state.commentsClosedIDs,
                                                // Опрос: голосовать — участникам (не подписавшимся — нет).
                                                onPollVote: chat.isMember ? (message, options) => _cubit.votePoll(message, options) : null,
                                                onPollVoters: chat.type == models.ChatType.channel ? null : _pollVoters,
                                                onReactionLongPress: (message, emoji) {
                                                  if (_cubit.canListReactions(message)) {
                                                    showReactionsList(context, _cubit, message, emoji: emoji);
                                                  }
                                                },
                                                senderBadges: chatSenderBadges(t, chat, state.members),
                                                // Звонок в ленте — перезвонить тем же видом.
                                                onCallTap: chat.type == models.ChatType.private && !chat.isSelf
                                                    ? (message) => chatInfoCall(chat, video: message.phoneCall?.video ?? false)
                                                    : null,
                                                // Уведомление «Iperon» — «Устройства» / «Это не я».
                                                actionsFor: chat.isSystem ? (message) => systemNoticeActions(context, message) : null,
                                                style: ChatCupertino.bubbleStyle(context),
                                                padding: EdgeInsets.only(
                                                  top: 8 + (state.pinnedMessages.isEmpty ? 0 : PinnedMessageBar.height),
                                                  bottom: 8,
                                                ),
                                                // Удержание — CupertinoContextMenu (menuWrapper), не action sheet.
                                                // Служебные плашки тоже заворачиваются — их меню только с
                                                // «Удалить» (см. ветку сервиса в `_menuActions`).
                                                onLongPress: (_) {},
                                                menuWrapper: (message, bubble, preview) => _menu(context, chat, message, bubble, preview),
                                                controller: _scroll,
                                                onDrag: _emoji.close,
                                                keyFor: _keyFor,
                                                onCancelUpload: _cubit.cancelUpload,
                                                onReaction: _cubit.features.reactions ? _cubit.toggleReaction : null,
                                                onDoubleTap: _cubit.features.reactions
                                                    ? (message) => _cubit.quickReact(
                                                        message,
                                                        preferred: context.read<CommonCubit>().state.settingsDevice.quickReaction,
                                                      )
                                                    : null,
                                                onReplyTap: _tracker.jumpToReply,
                                                onForwardTap: (message) => openForwardAuthor(context, message),
                                                onPinnedServiceTap: _jumpTo,
                                                onReactionsShown: _cubit.unreadShown,
                                                pinned: state.pinnedMessages,
                                                unreadFromID: state.unreadFromID,
                                                flashID: _flashID,
                                                flashRange: _tracker.flashRange,
                                                onReply:
                                                    chat.type == models.ChatType.channel ||
                                                        chat.isSystem ||
                                                        state.commentsBlocked ||
                                                        state.searching ||
                                                        state.selecting
                                                    ? null
                                                    : _swipeReply,
                                                selecting: state.selecting,
                                                selectedIDs: state.selectedIDs,
                                                vanishingIDs: state.vanishingIDs,
                                                onSelect: _cubit.toggleSelected,
                                                selectionColor: CupertinoTheme.of(context).primaryColor,
                                                selectionCheckColor: ThemesCupertino.onAccent(context),
                                                highlight: state.searching ? state.searchQuery : '',
                                                focusedID: state.searchCurrentID,
                                                // Защита содержимого: файл не открыть в другом приложении,
                                                // в просмотре — без сохранения.
                                                onMediaTap: (message, index) => message.kind == models.MessageKind.file
                                                    ? (chat.noForwards
                                                          ? showChatNoForwardsRestricted(context)
                                                          : openChatFile(context, message))
                                                    : showChatMediaViewer(
                                                        context,
                                                        messages: state.messages,
                                                        message: message,
                                                        index: index,
                                                        chatTitle: chat.title,
                                                        noForwards: chat.noForwards,
                                                      ),
                                                onNoForwardsAnswer: (request, accept) =>
                                                    setChatNoForwards(context, _cubit, !accept, requestID: request.id),
                                              ),
                                        Positioned(top: 0, left: 0, right: 0, child: _pinnedBar(context, chat, state)),
                                        ChatReactionsButton(
                                          tracker: _tracker,
                                          count: chat.unreadReactions,
                                          onTap: _nextReaction,
                                          background: ThemesCupertino.appBackground.resolveFrom(context).withValues(alpha: 0.92),
                                          iconColor: CupertinoColors.secondaryLabel.resolveFrom(context),
                                          badgeColor: CupertinoTheme.of(context).primaryColor,
                                          badgeTextColor: ThemesCupertino.onAccent(context),
                                        ),
                                        // «@» — над ❤️ (как в Telegram).
                                        ChatReactionsButton(
                                          tracker: _tracker,
                                          icon: FontAwesomeIcons.at,
                                          above: chat.unreadReactions > 0 ? 1 : 0,
                                          count: chat.unreadMentions,
                                          onTap: _nextMention,
                                          background: ThemesCupertino.appBackground.resolveFrom(context).withValues(alpha: 0.92),
                                          iconColor: CupertinoColors.secondaryLabel.resolveFrom(context),
                                          badgeColor: CupertinoTheme.of(context).primaryColor,
                                          badgeTextColor: ThemesCupertino.onAccent(context),
                                        ),
                                        Positioned(
                                          right: 10,
                                          bottom: 10,
                                          child: ChatScrollDownButton(
                                            tracker: _tracker,
                                            background: ThemesCupertino.appBackground.resolveFrom(context).withValues(alpha: 0.92),
                                            iconColor: CupertinoColors.secondaryLabel.resolveFrom(context),
                                            badgeColor: CupertinoTheme.of(context).primaryColor,
                                            badgeTextColor: ThemesCupertino.onAccent(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (state.selecting)
                                    _SelectionBar(
                                      state: state,
                                      onDelete: () => _deleteSelected(context),
                                      onDeleteScoped: (forEveryone) => _deleteSelectedScoped(context, forEveryone),
                                      onCopy: _copySelected,
                                      onForward: () => _forward(context),
                                    )
                                  else if (state.searching)
                                    _SearchBar(state: state)
                                  // Не подписаны — «Подписаться»; подписчик канала — «Звук»;
                                  // админ канала публикует посты обычным полем ввода.
                                  else if (!chat.canPost)
                                    _ChannelBar(chat: chat)
                                  // Комментарии закрыты / только подписчикам / мало подписаны.
                                  else if (state.commentsBlocked)
                                    _CommentsBlockedBar(state: state)
                                  else ...[
                                    // Подсказка «@» — над полем ввода.
                                    MentionSuggestions(
                                      mentions: _mentions,
                                      background: ThemesCupertino.appBackground.resolveFrom(context),
                                      text: CupertinoColors.label.resolveFrom(context),
                                      secondary: CupertinoColors.secondaryLabel.resolveFrom(context),
                                      separator: CupertinoColors.separator.resolveFrom(context),
                                    ),
                                    // ⌘B / ⌘I / ⌘U / ⌘K — форматирование с клавиатуры.
                                    _formatMenu.shortcuts(
                                      context,
                                      child: _ComposeBar(
                                        input: _input,
                                        formatMenu: _formatMenu,
                                        recorder: _recorder,
                                        focus: _focus,
                                        video: _video,
                                        composeKey: _composeKey,
                                        panelTop: _composeTop,
                                        recordingText: _recordingText,
                                        recordingFocus: _recordingFocus,
                                        emoji: _emoji,
                                        state: state,
                                        onSend: _send,
                                        onSendSilent: () => _send(silent: true),
                                        onSendLater: () => _sendLater(context),
                                        onScheduled: () => showScheduledMessagesCupertino(context, _cubit),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Пузырь в нативном контекстном меню iOS (удержание): пузырь
  /// «приподнимается», фон размывается, под ним — полоса реакций и действия.
  ///
  /// Текст в приподнятом пузыре можно выделить: «Копировать | Цитировать»
  /// (ответ на фрагмент, как в Telegram).
  /// Служебная плашка: контекстное меню iOS — реплика плашки на месте
  /// строки, фон с размытием, «Удалить» (с правом). Позиция реплики — из
  /// `GlobalKey` строки в момент нажатия: decoy `CupertinoContextMenu` на
  /// устройстве брал её после сдвига рядов (шаги 5 и 7 плана
  /// 02-delete-service-messages).

  Widget _menu(BuildContext context, models.Chat chat, models.Message message, Widget bubble, MessageBubblePreview preview) {
    // Служебная плашка без права удаления — без меню вовсе: иначе decoy
    // поднимает пустой маршрут без пунктов (шаг 8 плана
    // 02-delete-service-messages).
    if (message.service && !_cubit.canDelete(message)) return bubble;
    final quoteText = GlobalKey<QuotableTextState>();
    // «Цитировать» закрывает то же меню-маршрут: экран мог уйти, пока выделяли
    // (см. [RowMenu]).
    final closeMenu = RowMenu(context, place: _messageMenu, details: () => _messageGone(message));
    Widget quotable(Widget text) => QuotableText(
      key: quoteText,
      text: message.text,
      entities: message.entities,
      selectionControls: cupertinoTextSelectionHandleControls,
      // Overlay выделения строится вне дерева темы сообщения: возвращаем ему
      // текущую яркость, иначе в тёмной теме кнопки и фон получаются тёмными.
      toolbarBuilder: (selectionContext, anchors, items) => CupertinoTheme(
        data: CupertinoTheme.of(context),
        child: CupertinoAdaptiveTextSelectionToolbar.buttonItems(anchors: anchors, buttonItems: items),
      ),
      onQuote: (quote) {
        if (!closeMenu.close('quote')) return;
        _cubit.startReply(message, quote: quote);
        _focus.requestFocus();
      },
      child: text,
    );
    // Выбор «У меня» / «У меня и собеседника» (удалить, закрепить) — отдельное
    // меню у пузыря после закрытия контекстного.
    return ScopeMenuAnchorCupertino(
      builder: (context, ask) => MessageContextMenuCupertino(
        actions: _menuActions(context, chat, message, ask),
        bubble: bubble,
        selectionKey: quoteText,
        // Защита содержимого — текст не выделить (копирование через «Цитировать»).
        preview: (maxWidth) =>
            preview(maxWidth, selectableText: chat.canPost && !_cubit.state.commentsBlocked && !chat.noForwards ? quotable : null),
      ),
    );
  }

  /// Любая реакция: «+» в меню сообщения → лист эмодзи (мои подсвечены); тап —
  /// поставить / снять, лист закрывается.
  Future<void> _pickReaction(models.Message message) async {
    final emoji = await showReactionEmojiPicker(context, selected: {...message.myReactions});
    if (emoji != null && mounted) await _cubit.toggleReaction(message, emoji);
  }

  /// Диагностика для меню сообщения (см. [RowMenu]): жив ли экран и осталось
  /// ли сообщение в ленте — по отчётам видно, что убирает строку под открытым
  /// меню.
  String _messageGone(models.Message message) =>
      'screenMounted=$mounted; messageInState=${_cubit.state.messages.any((m) => m.id == message.id)}';

  List<Widget> _menuActions(BuildContext context, models.Chat chat, models.Message message, ScopeAsk ask) {
    final t = context.t.screenChat;
    final canWrite = chat.canPost && !_cubit.state.commentsBlocked;
    final commentsClosed = _cubit.state.commentsClosedIDs.contains(message.id);
    final features = _cubit.features;
    final reactions = features.reactions ? availableReactions(chat, message: message) : const <String>[];
    // Любая реакция — «+» (лист эмодзи), кроме поста канала с набранным лимитом.
    final more = features.reactions && canPickMore(chat, message: message);

    // Меню — маршрут корневого навигатора: сначала закрываем его, потом
    // действие (иначе превью «мигнёт» уже изменённым пузырём). Меню переживает
    // строку (сообщение удалили с другого устройства) — навигатор берётся,
    // пока контекст строки жив, см. [RowMenu].
    final menu = RowMenu(context, place: _messageMenu, details: () => _messageGone(message));

    final mediaCopyable = chatMediaActionable(message) && message.kind != models.MessageKind.file;

    // Служебная плашка: только «Удалить» (с правом) — закреп, ответы,
    // пересылка и реакции к ней неприменимы (сервер их не принимает).
    if (message.service) {
      return [
        if (_cubit.canDelete(message))
          menu.action(t.delete, CupertinoIcons.delete, () async {
            if (!chatDeleteScoped(chat)) return _confirmDelete(context, chat, message);
            final forEveryone = await ask(afterContextMenu: true);
            if (forEveryone != null && context.mounted) {
              await deleteWithDust(context, _cubit, [message.id], _keyFor, () => _cubit.delete(message, forEveryone: forEveryone));
            }
          }, destructive: true),
      ];
    }
    return [
      if (reactions.isNotEmpty)
        ReactionPicker(
          emojis: reactions,
          selected: message.myReactions,
          selectedBackground: CupertinoColors.systemGrey4.resolveFrom(context),
          onSelected: (emoji) {
            if (!menu.close('reaction')) return;
            _cubit.toggleReaction(message, emoji);
          },
          onMore: more
              ? () {
                  if (!menu.close('more reactions')) return;
                  _pickReaction(message);
                }
              : null,
          moreLabel: t.reactionMore,
        ),
      // Кто / когда прочитал (как в Telegram): в группе — тап открывает список.
      if (readReceiptsApply(chat, message))
        MessageReadInfoBuilder(
          load: () => _cubit.readInfo(message),
          builder: (menuContext, info) => CupertinoContextMenuAction(
            trailingIcon: chat.type == models.ChatType.private ? CupertinoIcons.checkmark_alt : CupertinoIcons.eye,
            onPressed: info != null && info.readers.isNotEmpty
                ? () {
                    if (!menu.close('read info')) return;
                    showMessageReaders(context, info.readers);
                  }
                : null,
            child: Text(readInfoLabel(menuContext.t, chat, info)),
          ),
        ),
      // Кто поставил реакции (группа).
      if (_cubit.canListReactions(message))
        menu.action(t.reactionsList, CupertinoIcons.heart, () => showReactionsList(context, _cubit, message)),
      if (message.status == models.MessageStatus.failed)
        menu.action(t.retrySend, CupertinoIcons.arrow_clockwise, () => _cubit.retrySend(message)),
      if (canWrite)
        menu.action(t.reply, CupertinoIcons.reply, () {
          _cubit.startReply(message);
          _focus.requestFocus();
        }),
      // Фото / видео — копируются сами (вставить в другой мессенджер), подпись — отдельно.
      // Защита содержимого — ни копирования, ни сохранения, ни пересылки.
      if (mediaCopyable && !chat.noForwards)
        menu.action(t.copy, CupertinoIcons.doc_on_doc, () => copyChatMedia(context, message))
      else if (message.text.isNotEmpty && !chat.noForwards)
        menu.action(t.copy, CupertinoIcons.doc_on_doc, () => Clipboard.setData(ClipboardData(text: message.text))),
      if (mediaCopyable && message.text.isNotEmpty && !chat.noForwards)
        menu.action(t.copyText, CupertinoIcons.text_quote, () => Clipboard.setData(ClipboardData(text: message.text))),
      if (chatMediaActionable(message) && !chat.noForwards) ...[
        menu.action(chatMediaSaveLabel(context.t, message), CupertinoIcons.arrow_down_to_line, () => saveChatMedia(context, message)),
        menu.action(t.shareMedia, CupertinoIcons.share, () => shareChatMedia(context, message)),
      ],
      if (canWrite && features.pinnedMessages && _pinnable(message) && _cubit.canTogglePin(message))
        menu.action(message.pinned ? t.unpin : t.pin, message.pinned ? CupertinoIcons.pin_slash : CupertinoIcons.pin, () async {
          // Личный — меню «У меня» / «У меня и собеседника»; в остальных и у
          // закреплённого только у меня выбора нет (см. [askPinScopeCupertino]).
          if (!chatDeleteScoped(chat) || message.pinnedOnlyMe) return _pin(chat, message);
          final pinned = !message.pinned;
          final forEveryone = await ask(destructive: !pinned, afterContextMenu: true);
          if (forEveryone != null) await _cubit.setPinned(message, pinned, forEveryone: forEveryone);
        }),
      if (features.forward && _cubit.canForward(message) && !chat.noForwards)
        menu.action(t.forward, CupertinoIcons.arrowshape_turn_up_right, () {
          _cubit.startSelection(message);
          _forward(context, single: true);
        }),
      // Пересланное не правится (как в Telegram).
      if (_cubit.canEditMessage(message)) menu.action(t.edit, CupertinoIcons.pencil, () => _cubit.startEdit(message)),
      // В группе чужие — с правом удалять сообщения (у всех).
      if (_cubit.canDelete(message)) ...[
        menu.action(t.delete, CupertinoIcons.delete, () async {
          // Личный — меню «У меня» / «У меня и собеседника»; остальные — алерт.
          if (!chatDeleteScoped(chat)) return _confirmDelete(context, chat, message);
          final forEveryone = await ask(afterContextMenu: true);
          if (forEveryone != null && context.mounted) {
            await deleteWithDust(context, _cubit, [message.id], _keyFor, () => _cubit.delete(message, forEveryone: forEveryone));
          }
        }, destructive: true),
      ],
      // Ветка комментариев: автора — в «Заблокированные» канала.
      if (_cubit.canBanCommenter(message))
        menu.action(t.banCommenter, CupertinoIcons.nosign, () async {
          if (await confirmBanCommenter(context, message.senderName)) await _cubit.banCommenter(message);
        }, destructive: true),
      if (canRetractVote(message)) menu.action(t.retractVote, CupertinoIcons.arrow_uturn_left, () => _cubit.votePoll(message, const [])),
      if (canClosePoll(chat, message, members: _cubit.state.members))
        menu.action(t.closePoll, CupertinoIcons.stop_circle, () async {
          if (await confirmClosePoll(context)) await _cubit.closePoll(message);
        }, destructive: true),
      if (canToggleComments(chat, message))
        commentsClosed
            ? menu.action(t.openComments, CupertinoIcons.chat_bubble, () => _cubit.setCommentsClosed(message, false))
            : menu.action(t.closeComments, CupertinoIcons.lock, () async {
                if (await confirmCloseComments(context)) await _cubit.setCommentsClosed(message, true);
              }, destructive: true),
      if (!message.outgoing && !message.service)
        if (ReportTarget.fromChat(chat, messages: [message]) case final report?)
          menu.action(context.t.report.title, CupertinoIcons.flag, () => showReportCupertino(context, report), destructive: true),
      menu.action(t.select, CupertinoIcons.checkmark_circle, () => _cubit.startSelection(message)),
    ];
  }

  Future<void> _confirmDelete(BuildContext context, models.Chat chat, models.Message message) async {
    final forEveryone = await askDeleteMessageCupertino(context, chat, 1);
    if (forEveryone != null && context.mounted) {
      await deleteWithDust(context, _cubit, [message.id], _keyFor, () => _cubit.delete(message, forEveryone: forEveryone));
    }
  }
}

class _Header extends StatelessWidget {
  final models.Chat chat;

  const _Header({required this.chat});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final subtitle = chatSubtitle(t, chat);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(ChatTileContent.title(t, chat), maxLines: 1, overflow: TextOverflow.ellipsis)),
            if (chat.verified) VerifiedBadge(color: CupertinoTheme.of(context).primaryColor),
          ],
        ),
        if (subtitle.text.isNotEmpty)
          Builder(
            builder: (context) {
              final style = TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: subtitle.active ? CupertinoTheme.of(context).primaryColor : CupertinoColors.secondaryLabel.resolveFrom(context),
              );
              // «печатает…» — с бегущими точками.
              if (chat.typing.isNotEmpty) return TypingText(subtitle.text, style: style);
              return Text(subtitle.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
            },
          ),
      ],
    );
  }
}

class _ComposeBar extends StatelessWidget {
  final ComposeController input;
  final ComposeFormatMenu formatMenu;
  final VoiceRecorder recorder;
  final FocusNode focus;

  /// Запись видео-сообщений (план 32): панель и заготовка над полем.
  final VideoMessageRecorder? video;

  /// Строка поля ввода: ключ и её верх — граница размытия экрана записи видео.
  final GlobalKey composeKey;
  final double? Function() panelTop;

  /// Текст поля при записи с текстом (план 29): живой — в копии поля.
  final RecordingText recordingText;

  /// Копия поля не берёт фокус: клавиатура не открывается поверх записи.
  final FocusNode recordingFocus;

  /// Панель эмодзи вместо клавиатуры.
  final EmojiPanelController emoji;
  final ChatState state;
  final VoidCallback onSend;

  /// Удержание «Отправить» (как в Telegram) — выпадающее меню: без звука /
  /// позже (позже — только текст, без пересылаемых).
  final VoidCallback onSendSilent;
  final VoidCallback onSendLater;

  /// Значок календаря (есть отложенные) — экран «Отложенные сообщения».
  final VoidCallback onScheduled;

  const _ComposeBar({
    required this.input,
    required this.formatMenu,
    required this.recorder,
    required this.focus,
    required this.video,
    required this.composeKey,
    required this.panelTop,
    required this.recordingText,
    required this.recordingFocus,
    required this.emoji,
    required this.state,
    required this.onSend,
    required this.onSendSilent,
    required this.onSendLater,
    required this.onScheduled,
  });

  /// Экран записи видео-сообщения открыт (пишется или готовится файл).
  bool get _videoOnScreen => video?.onScreen ?? false;

  /// Поле ввода; [recording] — его копия на время записи с текстом (план 29):
  /// живой распознанный текст, только чтение, фокус и клавиатуру не забирает.
  Widget _field(BuildContext context, {bool recording = false}) {
    final t = context.t;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return CupertinoTextField(
      controller: recording ? recordingText.live : input,
      focusNode: recording ? recordingFocus : focus,
      readOnly: recording,
      showCursor: !recording,
      enableInteractiveSelection: !recording,
      contextMenuBuilder: recording ? null : formatMenu.builder,
      placeholder: recording ? t.screenChat.voiceDictateSpeak : t.screenChat.message,
      minLines: 1,
      maxLines: DuoCompose.maxLines(context),
      keyboardType: TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      padding: DuoCompose.fieldPaddingCupertino(context),
      // Эмодзи ↔ клавиатура (как в Telegram); в копии поля — тот же значок,
      // но без действия.
      prefix: recording
          ? Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 0, 4),
              child: Icon(
                emoji.open ? CupertinoIcons.keyboard : CupertinoIcons.smiley,
                size: 24,
                color: secondary,
                semanticLabel: emoji.open ? t.screenChat.keyboard : t.screenChat.emoji,
              ),
            )
          : ListenableBuilder(
              listenable: emoji,
              builder: (context, _) => CupertinoButton(
                padding: const EdgeInsets.fromLTRB(8, 4, 0, 4),
                minimumSize: Size.zero,
                onPressed: emoji.toggle,
                child: Icon(
                  emoji.open ? CupertinoIcons.keyboard : CupertinoIcons.smiley,
                  size: 24,
                  color: secondary,
                  semanticLabel: emoji.open ? t.screenChat.keyboard : t.screenChat.emoji,
                ),
              ),
            ),
      prefixMode: OverlayVisibilityMode.always,
      style: TextStyle(fontSize: 16, color: CupertinoColors.label.resolveFrom(context)),
      decoration: BoxDecoration(
        color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
        borderRadius: BorderRadius.circular(DuoCompose.radiusCupertino(context)),
      ),
    );
  }

  /// Пересылка: тап по плашке — превью и настройки ([_showForwardOptions]).
  Widget _forwardMenu(BuildContext context, Widget child) {
    if (state.forwarding.isEmpty || state.editing != null) return child;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _showForwardOptions(context), child: child);
  }

  /// Как в Telegram: поверх размытого чата — пересылаемые так, как их увидит
  /// получатель (меняются сразу), под ними — показать / скрыть имя
  /// отправителя, подписи (если есть у медиа) и «Изменить получателя».
  Future<void> _showForwardOptions(BuildContext context) async {
    final cubit = context.read<ChatCubit>();
    final changeRecipient = await showGeneralDialog<bool>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: const Color(0x00000000),
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (context, animation, _, child) => FadeTransition(opacity: animation, child: child),
      pageBuilder: (dialogContext, _, _) => BlocProvider.value(value: cubit, child: const _ForwardOptionsCupertino()),
    );
    if (changeRecipient == true && context.mounted) await changeForwardRecipient(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final primary = CupertinoTheme.of(context).primaryColor;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final banner = composeBanner(t, state);
    final editing = state.editing != null;
    final voiceStyle = VoiceRecorderStyle(
      primary: primary,
      onPrimary: const Color(0xFFFFFFFF),
      text: CupertinoColors.label.resolveFrom(context),
      secondary: secondary,
      danger: CupertinoColors.systemRed.resolveFrom(context),
      surface: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: ThemesCupertino.appBackground.resolveFrom(context),
        border: Border(top: BorderSide(color: CupertinoColors.separator.resolveFrom(context), width: 0.5)),
      ),
      // Панель эмодзи открыта — она сама доходит до низа экрана.
      child: ListenableBuilder(
        listenable: emoji,
        builder: (context, child) => SafeArea(top: false, bottom: emoji.reserved == 0, child: child!),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ссылка в тексте — превью уйдёт с сообщением; × — без превью.
            if (!editing && !state.linkPreviewDisabled)
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: input,
                builder: (context, value, _) {
                  final url = composeLinkUrl(value.text);
                  if (url == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
                    child: Row(
                      children: [
                        FaIcon(FontAwesomeIcons.link, size: 16, color: primary),
                        const SizedBox(width: 10),
                        Container(width: 2, height: 32, color: primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.screenChat.linkPreview,
                                maxLines: 1,
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary),
                              ),
                              Text(
                                url,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 14, color: secondary),
                              ),
                            ],
                          ),
                        ),
                        CupertinoButton(
                          padding: const EdgeInsets.all(8),
                          minimumSize: Size.zero,
                          onPressed: context.read<ChatCubit>().disableLinkPreview,
                          child: Icon(CupertinoIcons.xmark_circle_fill, color: secondary, size: 22),
                        ),
                      ],
                    ),
                  );
                },
              ),
            if (banner != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
                child: Row(
                  children: [
                    // Пересылка: вместо стрелки — кнопка настроек (тап по
                    // плашке открывает их же, но это не очевидно).
                    if (state.forwarding.isNotEmpty && !editing)
                      Semantics(
                        label: t.screenChat.forwardOptions,
                        button: true,
                        child: CupertinoButton(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(20, 32),
                          onPressed: () => _showForwardOptions(context),
                          child: Icon(CupertinoIcons.slider_horizontal_3, size: 20, color: primary),
                        ),
                      )
                    else
                      FaIcon(
                        editing
                            ? FontAwesomeIcons.pen
                            : banner.quote
                            ? FontAwesomeIcons.quoteLeft
                            : FontAwesomeIcons.reply,
                        size: 16,
                        color: primary,
                      ),
                    const SizedBox(width: 10),
                    Container(width: 2, height: 32, color: primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _forwardMenu(
                        context,
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              banner.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary),
                            ),
                            composeBannerText(banner, const TextStyle(fontSize: 14), secondary, primary),
                          ],
                        ),
                      ),
                    ),
                    CupertinoButton(
                      padding: const EdgeInsets.all(8),
                      minimumSize: Size.zero,
                      onPressed: () {
                        if (editing) input.clear();
                        context.read<ChatCubit>().cancelCompose();
                      },
                      child: Icon(CupertinoIcons.xmark_circle_fill, color: secondary, size: 22),
                    ),
                  ],
                ),
              ),
            // Правка: вложения сообщения — тап заменяет, новое — с ×.
            if (editing)
              EditMediaStrip(
                state: state,
                style: EditMediaStripStyle(
                  accent: primary,
                  secondary: secondary,
                  placeholder: CupertinoColors.tertiarySystemFill.resolveFrom(context),
                ),
              ),
            Padding(
              // Ключ: плашка ответа / правки / пересылки над полем — тоже Padding;
              // без ключа при её появлении Column отдаёт её элементу строку поля,
              // а поле создаёт заново — фокус остаётся на узле, но клавиатура
              // не открывается (и закрывается после отправки ответа). Глобальный:
              // по нему экран записи видео-сообщения находит верх строки.
              key: composeKey,
              // Компактный ввод на внешнем экране складного iPhone (DuoCompose).
              padding: DuoCompose.rowPaddingCupertino(context),
              // Пока пишется голосовое — вместо скрепки и поля панель записи.
              child: ListenableBuilder(
                listenable: recorder,
                builder: (context, _) => Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (!recorder.active && !_videoOnScreen)
                      CupertinoButton(
                        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                        minimumSize: Size.zero,
                        onPressed: !editing
                            ? () => pickAndSendAttachments(context, input: input)
                            : context.read<ChatCubit>().canEditMedia
                            ? () => pickEditAttachments(context, index: editMediaMode(state.editing!) == EditMediaMode.album ? -1 : 0)
                            : null,
                        child: FaIcon(FontAwesomeIcons.paperclip, size: 22, color: secondary),
                      ),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Записанное и не отправленное голосовое — над полем
                          // (запись с текстом, план 29).
                          if (!recorder.active && recorder.preview != null) ...[
                            VoicePreviewRow(recorder: recorder, style: voiceStyle, cupertino: true),
                            const SizedBox(height: 6),
                          ],
                          // Записанное и не отправленное видео-сообщение (план 32).
                          if (!recorder.active && !_videoOnScreen && video?.preview != null) ...[
                            VideoMessagePreviewRow(recorder: video!, style: voiceStyle, cupertino: true),
                            const SizedBox(height: 6),
                          ],
                          if (recorder.active) ...[
                            VoiceRecordingPanel(recorder: recorder, style: voiceStyle),
                            // Запись с текстом: под панелью — поле с живым текстом.
                            if (recorder.transcribing) ...[const SizedBox(height: 6), _field(context, recording: true)],
                          ] else if (_videoOnScreen)
                            // Пишется видео-сообщение или готовится его файл: панель записи
                            // на месте поля, сам экран — в оверлее кнопки.
                            VideoRecordingPanel(recorder: video!, style: voiceStyle)
                          else
                            _field(context),
                        ],
                      ),
                    ),
                    if (!recorder.active && !_videoOnScreen && !editing && state.scheduled.isNotEmpty)
                      CupertinoButton(
                        padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
                        minimumSize: Size.zero,
                        onPressed: onScheduled,
                        child: FaIcon(FontAwesomeIcons.calendarDays, size: 21, color: primary),
                      ),
                    // Ключ: кнопка не пересоздаётся, когда скрепка исчезает
                    // (иначе палец, держащий микрофон, «потеряется»).
                    KeyedSubtree(
                      key: const ValueKey('compose-action'),
                      child: ValueListenableBuilder<TextEditingValue>(
                        valueListenable: input,
                        builder: (context, value, _) {
                          final canSend =
                              (value.text.trim().isNotEmpty || state.forwarding.isNotEmpty || editCaptionMayBeEmpty(state)) &&
                              state.editUploadProgress == null;
                          // Пусто — микрофон (голосовое), как в Telegram.
                          // Слот фиксированный: поле ввода не дёргается при смене кнопки.
                          return ComposeActionSlot(
                            size: const Size(44, 34),
                            child: (state.slowModeLeft > 0 || state.floodLeft > 0) && !editing
                                ? SlowModeCountdown(
                                    key: const ValueKey('slow'),
                                    seconds: math.max(state.slowModeLeft, state.floodLeft),
                                    color: secondary,
                                  )
                                : !canSend && !editing
                                ? VoiceRecordButton(
                                    key: const ValueKey('mic'),
                                    recorder: recorder,
                                    style: voiceStyle,
                                    cupertino: true,
                                    panelTop: panelTop,
                                  )
                                : CupertinoMenuAnchor(
                                    consumeOutsideTaps: true,
                                    key: ValueKey(editing ? 'edit' : 'send'),
                                    menuChildren: [
                                      CupertinoMenuItem(
                                        trailing: const Icon(CupertinoIcons.bell_slash),
                                        onPressed: onSendSilent,
                                        child: Text(t.screenChat.sendSilent),
                                      ),
                                      if (value.text.trim().isNotEmpty &&
                                          state.forwarding.isEmpty &&
                                          context.read<ChatCubit>().features.scheduled)
                                        CupertinoMenuItem(
                                          trailing: const Icon(CupertinoIcons.calendar),
                                          onPressed: onSendLater,
                                          child: Text(t.screenChat.sendLater),
                                        ),
                                    ],
                                    builder: (context, controller, _) => GestureDetector(
                                      onLongPress: canSend && !editing
                                          ? () {
                                              HapticFeedback.mediumImpact();
                                              controller.open();
                                            }
                                          : null,
                                      child: CupertinoButton(
                                        padding: EdgeInsets.zero,
                                        minimumSize: Size.zero,
                                        onPressed: canSend ? onSend : null,
                                        child: Icon(
                                          editing ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.arrow_up_circle_fill,
                                          size: 32,
                                          color: canSend ? primary : CupertinoColors.systemGrey3.resolveFrom(context),
                                        ),
                                      ),
                                    ),
                                  ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            EmojiPanel(
              controller: emoji,
              input: input,
              style: EmojiPanelStyle(
                background: CupertinoColors.secondarySystemBackground.resolveFrom(context),
                icon: secondary,
                accent: primary,
                text: CupertinoColors.label.resolveFrom(context),
                cupertino: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Режим выделения — вместо поля ввода: «Удалить» (если все отмеченные можно
/// удалить), «Копировать» (если есть текст), «Переслать».
class _SelectionBar extends StatelessWidget {
  final ChatState state;

  /// Без выбора (группа, «Избранное») — с подтверждением алертом.
  final VoidCallback onDelete;

  /// Личный чат — выбор «у обоих» / «только у меня» выпадающим меню от корзины.
  final void Function(bool forEveryone) onDeleteScoped;
  final VoidCallback onCopy;
  final VoidCallback onForward;

  const _SelectionBar({
    required this.state,
    required this.onDelete,
    required this.onDeleteScoped,
    required this.onCopy,
    required this.onForward,
  });

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ChatCubit>();
    final selected = state.selectedMessages;
    final canDelete = selected.isNotEmpty && selected.every(cubit.canDelete);
    // Защита содержимого — ни копирования, ни пересылки.
    final noForwards = state.chat?.noForwards ?? false;
    final canCopy = !noForwards && selected.any((m) => m.text.isNotEmpty);
    Widget button(IconData icon, VoidCallback? onPressed, {bool destructive = false}) => CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      onPressed: onPressed,
      child: Icon(
        icon,
        size: 26,
        color: onPressed == null
            ? CupertinoColors.systemGrey3.resolveFrom(context)
            : destructive
            ? CupertinoColors.systemRed.resolveFrom(context)
            : CupertinoTheme.of(context).primaryColor,
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ThemesCupertino.appBackground.resolveFrom(context),
        border: Border(top: BorderSide(color: CupertinoColors.separator.resolveFrom(context), width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (canDelete && state.chat != null && chatDeleteScoped(state.chat!))
              CupertinoMenuAnchor(
                consumeOutsideTaps: true,
                menuChildren: scopeMenuCupertino(context, onDeleteScoped),
                builder: (context, controller, child) =>
                    button(CupertinoIcons.delete, () => controller.isOpen ? controller.close() : controller.open(), destructive: true),
              )
            else
              button(CupertinoIcons.delete, canDelete ? onDelete : null, destructive: true),
            button(CupertinoIcons.doc_on_doc, canCopy ? onCopy : null),
            if (cubit.features.forward) button(CupertinoIcons.arrowshape_turn_up_right, selected.isEmpty || noForwards ? null : onForward),
          ],
        ),
      ),
    );
  }
}

/// Писать нельзя: не подписаны — «Подписаться» / «Вступить» / «Подать заявку»
/// («Заявка отправлена» — неактивна); подписчик канала — только звук.
class _ChannelBar extends StatelessWidget {
  final models.Chat chat;

  const _ChannelBar({required this.chat});

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenChat;
    final (label, action) = channelBarAction(context, chat);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ThemesCupertino.appBackground.resolveFrom(context),
        border: Border(top: BorderSide(color: CupertinoColors.separator.resolveFrom(context), width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: CupertinoButton(onPressed: action, child: Text(label ?? (chat.muted ? t.unmute : t.mute))),
        ),
      ),
    );
  }
}

/// Писать нельзя — вместо поля ввода: «Комментарии закрыты» (срок вышел /
/// админ закрыл), «Подписаться, чтобы комментировать» (канал «только
/// подписчики»), «Комментировать можно с …» (подписаны меньше «Подписки не
/// менее») или в личном чате «… ограничивает, кто может писать».
class _CommentsBlockedBar extends StatelessWidget {
  final ChatState state;

  const _CommentsBlockedBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    Widget note(IconData icon, String text) => Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 17, color: secondary),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 15, color: secondary),
          ),
        ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ThemesCupertino.appBackground.resolveFrom(context),
        border: Border(top: BorderSide(color: CupertinoColors.separator.resolveFrom(context), width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: switch (state.commentsBlock) {
            ChatCommentsBlock.subscribe => CupertinoButton(
              onPressed: context.read<ChatCubit>().subscribeToChannel,
              child: Text(t.screenChat.commentsSubscribe),
            ),
            ChatCommentsBlock.wait when state.commentsWaitUntil != null => note(
              CupertinoIcons.clock,
              commentsWaitLabel(t, state.commentsWaitUntil!),
            ),
            // Собеседник у меня в «Заблокированных» — писать нельзя, пока не разблокирую.
            ChatCommentsBlock.blocked => CupertinoButton(
              onPressed: context.read<ChatCubit>().unblockPeer,
              child: Text(t.screenChat.unblock),
            ),
            ChatCommentsBlock.privacy => note(CupertinoIcons.lock, t.screenChat.privacyRestricted),
            // Группа, роль «Чтение».
            ChatCommentsBlock.readOnly => note(CupertinoIcons.eye, t.screenChat.readOnly),
            _ => note(CupertinoIcons.lock, t.screenChat.commentsClosed),
          },
        ),
      ),
    );
  }
}

/// Низ экрана в режиме поиска: «3 из 12» / «Нет результатов» и стрелки
/// «к старым» / «к новым».
class _SearchBar extends StatelessWidget {
  final ChatState state;

  const _SearchBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenChat;
    final cubit = context.read<ChatCubit>();
    final total = state.searchResults.length;
    final label = total > 0
        ? t.mediaCounter(current: state.searchIndex + 1, total: total)
        : (state.searchQuery.trim().isEmpty ? '' : (state.searchLoading ? t.searchLoading : t.searchNoResults));
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ThemesCupertino.appBackground.resolveFrom(context),
        border: Border(top: BorderSide(color: CupertinoColors.separator.resolveFrom(context), width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 48,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(label, style: TextStyle(fontSize: 15, color: secondary)),
                        ),
                        // Сервер ещё ищет (или лента дотягивается до найденного).
                        if (state.searchLoading && total > 0) ...[const SizedBox(width: 8), const CupertinoActivityIndicator(radius: 7)],
                      ],
                    ),
                    // Без сети — нашли только то, что есть на устройстве.
                    if (state.searchOffline)
                      Text(
                        t.searchOffline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: secondary),
                      ),
                  ],
                ),
              ),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                // На последнем найденном — «ещё раньше» с сервера.
                onPressed: state.searchIndex + 1 < total || state.searchHasMore ? cubit.searchOlder : null,
                child: const Icon(CupertinoIcons.chevron_up, size: 22),
              ),
              CupertinoButton(
                padding: const EdgeInsets.fromLTRB(12, 0, 16, 0),
                onPressed: state.searchIndex > 0 ? cubit.searchNewer : null,
                child: const Icon(CupertinoIcons.chevron_down, size: 22),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Экран настроек пересылки (iOS): размытый фон, превью, список пунктов.
/// Закрывается тапом мимо; `true` — выбрали «Изменить получателя».
class _ForwardOptionsCupertino extends StatelessWidget {
  const _ForwardOptionsCupertino();

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenChat;
    final cubit = context.read<ChatCubit>();
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final primary = CupertinoTheme.of(context).primaryColor;
    final size = MediaQuery.sizeOf(context);
    // Место под галочку есть всегда: иначе текст невыбранного пункта
    // съезжает влево относительно выбранного.
    Widget option(String label, {required bool selected, required VoidCallback onTap}) => CupertinoListTile(
      leading: Icon(CupertinoIcons.check_mark, color: selected ? primary : const Color(0x00000000), size: 20),
      title: Text(label),
      onTap: onTap,
    );
    BoxDecoration card() =>
        BoxDecoration(color: ThemesCupertino.groupedCard.resolveFrom(context), borderRadius: const BorderRadius.all(Radius.circular(13)));
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).pop(),
        child: ColoredBox(
          color: dark ? const Color(0x66000000) : const Color(0x33000000),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  // Тапы по превью и пунктам не закрывают экран.
                  child: GestureDetector(
                    onTap: () {},
                    child: BlocBuilder<ChatCubit, ChatState>(
                      buildWhen: (previous, current) =>
                          previous.forwarding != current.forwarding ||
                          previous.forwardDropAuthor != current.forwardDropAuthor ||
                          previous.forwardDropCaptions != current.forwardDropCaptions,
                      builder: (context, state) {
                        // Пересылку сняли (не должно, но) — закрываемся.
                        if (state.forwarding.isEmpty) return const SizedBox.shrink();
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ForwardPreview(
                              messages: forwardPreviewMessages(state),
                              style: ChatCupertino.bubbleStyle(context),
                              dark: dark,
                              maxHeight: size.height * 0.5,
                            ),
                            const SizedBox(height: 12),
                            CupertinoListSection(
                              margin: EdgeInsets.zero,
                              topMargin: 0,
                              hasLeading: true,
                              backgroundColor: const Color(0x00000000),
                              decoration: card(),
                              clipBehavior: Clip.antiAlias,
                              children: [
                                option(
                                  t.forwardShowSender,
                                  selected: !state.forwardDropAuthor,
                                  onTap: () => cubit.setForwardDropAuthor(false),
                                ),
                                option(
                                  t.forwardHideSender,
                                  selected: state.forwardDropAuthor,
                                  onTap: () => cubit.setForwardDropAuthor(true),
                                ),
                                if (state.forwardHasCaptions) ...[
                                  option(
                                    t.forwardShowCaptions,
                                    selected: !state.forwardDropCaptions,
                                    onTap: () => cubit.setForwardDropCaptions(false),
                                  ),
                                  option(
                                    t.forwardHideCaptions,
                                    selected: state.forwardDropCaptions,
                                    onTap: () => cubit.setForwardDropCaptions(true),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 8),
                            CupertinoListSection(
                              margin: EdgeInsets.zero,
                              topMargin: 0,
                              backgroundColor: const Color(0x00000000),
                              decoration: card(),
                              clipBehavior: Clip.antiAlias,
                              children: [
                                CupertinoListTile(
                                  title: Text(t.forwardChangeRecipient),
                                  trailing: const Icon(CupertinoIcons.arrowshape_turn_up_right),
                                  onTap: () => Navigator.of(context).pop(true),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
