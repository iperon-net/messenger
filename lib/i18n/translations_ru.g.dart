///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'translations.g.dart';

// Path: <root>
class TranslationsRu extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsRu({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.ru,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ru>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsRu _root = this; // ignore: unused_field

	@override 
	TranslationsRu $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsRu(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$common$ru common = _Translations$common$ru._(_root);
	@override late final _Translations$componentsConnectionTitle$ru componentsConnectionTitle = _Translations$componentsConnectionTitle$ru._(_root);
	@override late final _Translations$componentsCamera$ru componentsCamera = _Translations$componentsCamera$ru._(_root);
	@override late final _Translations$screenHome$ru screenHome = _Translations$screenHome$ru._(_root);
	@override late final _Translations$split$ru split = _Translations$split$ru._(_root);
	@override late final _Translations$screenChats$ru screenChats = _Translations$screenChats$ru._(_root);
	@override late final _Translations$screenChatFolders$ru screenChatFolders = _Translations$screenChatFolders$ru._(_root);
	@override late final _Translations$screenNewChat$ru screenNewChat = _Translations$screenNewChat$ru._(_root);
	@override late final _Translations$screenChatInvites$ru screenChatInvites = _Translations$screenChatInvites$ru._(_root);
	@override late final _Translations$screenChatAdmins$ru screenChatAdmins = _Translations$screenChatAdmins$ru._(_root);
	@override late final _Translations$screenPoll$ru screenPoll = _Translations$screenPoll$ru._(_root);
	@override late final _Translations$screenChat$ru screenChat = _Translations$screenChat$ru._(_root);
	@override late final _Translations$screenSettings$ru screenSettings = _Translations$screenSettings$ru._(_root);
	@override late final _Translations$screenSettingsGeneral$ru screenSettingsGeneral = _Translations$screenSettingsGeneral$ru._(_root);
	@override late final _Translations$screenSettingsNotifications$ru screenSettingsNotifications = _Translations$screenSettingsNotifications$ru._(_root);
	@override late final _Translations$screenSettingsData$ru screenSettingsData = _Translations$screenSettingsData$ru._(_root);
	@override late final _Translations$screenDeveloper$ru screenDeveloper = _Translations$screenDeveloper$ru._(_root);
	@override late final _Translations$screenSettingsAppearance$ru screenSettingsAppearance = _Translations$screenSettingsAppearance$ru._(_root);
	@override late final _Translations$screenChatInfo$ru screenChatInfo = _Translations$screenChatInfo$ru._(_root);
	@override late final _Translations$screenChatThemes$ru screenChatThemes = _Translations$screenChatThemes$ru._(_root);
	@override late final _Translations$screenSettingsDevices$ru screenSettingsDevices = _Translations$screenSettingsDevices$ru._(_root);
	@override late final _Translations$screenTickets$ru screenTickets = _Translations$screenTickets$ru._(_root);
	@override late final _Translations$screenSettingsAboutApplication$ru screenSettingsAboutApplication = _Translations$screenSettingsAboutApplication$ru._(_root);
	@override late final _Translations$screenSettingsLanguage$ru screenSettingsLanguage = _Translations$screenSettingsLanguage$ru._(_root);
	@override late final _Translations$screenSettingsPasscode$ru screenSettingsPasscode = _Translations$screenSettingsPasscode$ru._(_root);
	@override late final _Translations$settingsPasscodeCreate$ru settingsPasscodeCreate = _Translations$settingsPasscodeCreate$ru._(_root);
	@override late final _Translations$sessionsPrivacyAndSecurity$ru sessionsPrivacyAndSecurity = _Translations$sessionsPrivacyAndSecurity$ru._(_root);
	@override late final _Translations$cloudPassword$ru cloudPassword = _Translations$cloudPassword$ru._(_root);
	@override late final _Translations$screenMyProfile$ru screenMyProfile = _Translations$screenMyProfile$ru._(_root);
	@override late final _Translations$screenProfile$ru screenProfile = _Translations$screenProfile$ru._(_root);
	@override late final _Translations$screenHideProfile$ru screenHideProfile = _Translations$screenHideProfile$ru._(_root);
	@override late final _Translations$screenContacts$ru screenContacts = _Translations$screenContacts$ru._(_root);
	@override late final _Translations$screenCalls$ru screenCalls = _Translations$screenCalls$ru._(_root);
	@override late final _Translations$screenAuth$ru screenAuth = _Translations$screenAuth$ru._(_root);
	@override late final _Translations$screenAuthModerationApplicationStore$ru screenAuthModerationApplicationStore = _Translations$screenAuthModerationApplicationStore$ru._(_root);
	@override late final _Translations$screenAuthCallpasswordConfirmation$ru screenAuthCallpasswordConfirmation = _Translations$screenAuthCallpasswordConfirmation$ru._(_root);
	@override late final _Translations$inAppNotice$ru inAppNotice = _Translations$inAppNotice$ru._(_root);
	@override late final _Translations$grpcError$ru grpcError = _Translations$grpcError$ru._(_root);
	@override late final _Translations$dateTime$ru dateTime = _Translations$dateTime$ru._(_root);
	@override late final _Translations$screenCall$ru screenCall = _Translations$screenCall$ru._(_root);
	@override late final _Translations$passkey$ru passkey = _Translations$passkey$ru._(_root);
	@override late final _Translations$yandex$ru yandex = _Translations$yandex$ru._(_root);
	@override late final _Translations$vk$ru vk = _Translations$vk$ru._(_root);
	@override late final _Translations$chatAction$ru chatAction = _Translations$chatAction$ru._(_root);
	@override late final _Translations$chatTtl$ru chatTtl = _Translations$chatTtl$ru._(_root);
	@override late final _Translations$chatNoForwards$ru chatNoForwards = _Translations$chatNoForwards$ru._(_root);
	@override late final _Translations$secretChat$ru secretChat = _Translations$secretChat$ru._(_root);
	@override late final _Translations$systemNotice$ru systemNotice = _Translations$systemNotice$ru._(_root);
	@override late final _Translations$authQr$ru authQr = _Translations$authQr$ru._(_root);
	@override late final _Translations$deviceLink$ru deviceLink = _Translations$deviceLink$ru._(_root);
	@override late final _Translations$qrLogin$ru qrLogin = _Translations$qrLogin$ru._(_root);
	@override late final _Translations$auth$ru auth = _Translations$auth$ru._(_root);
	@override late final _Translations$appUpdate$ru appUpdate = _Translations$appUpdate$ru._(_root);
	@override late final _Translations$screenAuthBlocked$ru screenAuthBlocked = _Translations$screenAuthBlocked$ru._(_root);
	@override late final _Translations$report$ru report = _Translations$report$ru._(_root);
	@override late final _Translations$accountDeletion$ru accountDeletion = _Translations$accountDeletion$ru._(_root);
}

// Path: common
class _Translations$common$ru extends Translations$common$en {
	_Translations$common$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get mobilePhone => 'Номер мобильного телефона';
	@override String get kContinue => 'Продолжить';
	@override String get ok => 'ОК';
	@override String get cancel => 'Отмена';
	@override String get notNow => 'Не сейчас';
	@override String get back => 'Назад';
	@override String get save => 'Сохранить';
	@override String get online => 'В сети';
	@override String get done => 'Готово';
	@override String get close => 'Закрыть';
	@override String get error => 'Ошибка';
	@override String get noConnectionTitle => 'Нет соединения с интернетом';
	@override String get noConnectionMessage => 'Проверьте подключение и попробуйте снова.';
	@override String get biometricAuthenticateReason => 'Пройдите аутентификацию для разблокировки';
	@override String get biometricPleaseEnterPasscode => 'Введите код-пароль';
	@override String get edit => 'Изменить';
	@override String get retry => 'Повторить';
}

// Path: componentsConnectionTitle
class _Translations$componentsConnectionTitle$ru extends Translations$componentsConnectionTitle$en {
	_Translations$componentsConnectionTitle$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get waitingForNetwork => 'Ожидание сети';
	@override String get connecting => 'Подключение';
	@override String get updating => 'Обновление';
}

// Path: componentsCamera
class _Translations$componentsCamera$ru extends Translations$componentsCamera$en {
	_Translations$componentsCamera$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get unavailable => 'Камера недоступна';
	@override String get accessDenied => 'Нет доступа к камере';
	@override String get openSettings => 'Открыть настройки';
	@override String get photo => 'Фото';
	@override String get video => 'Видео';
}

// Path: screenHome
class _Translations$screenHome$ru extends Translations$screenHome$en {
	_Translations$screenHome$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get contacts => 'Контакты';
	@override String get calls => 'Звонки';
	@override String get chats => _root.screenChats.chats;
	@override String get settings => _root.screenSettings.settings;
}

// Path: split
class _Translations$split$ru extends Translations$split$en {
	_Translations$split$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get selectChat => 'Выберите чат, чтобы начать общение';
	@override String get selectContact => 'Выберите контакт';
	@override String get selectCall => 'Выберите звонок';
	@override String get selectSection => 'Выберите раздел настроек';
}

// Path: screenChats
class _Translations$screenChats$ru extends Translations$screenChats$en {
	_Translations$screenChats$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get chats => 'Чаты';
	@override String get notificationPermissionTitle => 'Включите уведомления';
	@override String get notificationPermissionMessage => 'Разрешите уведомления, чтобы узнавать о новых сообщениях и контактах, даже когда Iperon свёрнут.';
	@override String get allowAccess => 'Разрешить';
	@override String get allFolder => 'Все чаты';
	@override String get search => 'Поиск';
	@override String get empty => 'Чатов пока нет';
	@override String get emptyFolder => 'В этой папке пока нет чатов';
	@override String get emptyArchive => 'Архив пуст';
	@override String get archive => 'Архив';
	@override String get savedMessages => 'Избранное';
	@override String get savedMessagesEmpty => 'Ваши избранные сообщения';
	@override String get draft => 'Черновик:';
	@override String get typing => 'печатает…';
	@override String typingName({required Object name}) => '${name} печатает…';
	@override String get recordingVoice => 'записывает аудио…';
	@override String recordingVoiceName({required Object name}) => '${name} записывает аудио…';
	@override String get recordingVideo => 'записывает видео…';
	@override String recordingVideoName({required Object name}) => '${name} записывает видео…';
	@override String get sendingPhoto => 'отправляет фото…';
	@override String sendingPhotoName({required Object name}) => '${name} отправляет фото…';
	@override String get sendingVideo => 'отправляет видео…';
	@override String sendingVideoName({required Object name}) => '${name} отправляет видео…';
	@override String get sendingFile => 'отправляет файл…';
	@override String sendingFileName({required Object name}) => '${name} отправляет файл…';
	@override String typingTwo({required Object first, required Object second}) => '${first} и ${second} печатают…';
	@override String typingMany({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} человек печатает…',
		few: '${n} человека печатают…',
		many: '${n} человек печатают…',
		other: '${n} человека печатают…',
	);
	@override String get photo => 'Фото';
	@override String get video => 'Видео';
	@override String get file => 'Файл';
	@override String get voice => 'Голосовое сообщение';
	@override String get videoMessage => 'Видеосообщение';
	@override late final _Translations$screenChats$videoMessageShape$ru videoMessageShape = _Translations$screenChats$videoMessageShape$ru._(_root);
	@override String get pin => 'Закрепить';
	@override String get unpin => 'Открепить';
	@override String get pinnedLimitTitle => 'Закреплено слишком много чатов';
	@override String pinnedLimitMessage({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: 'Можно закрепить не больше ${n} чата. Открепите один из закреплённых, чтобы закрепить этот.',
		other: 'Можно закрепить не больше ${n} чатов. Открепите один из закреплённых, чтобы закрепить этот.',
	);
	@override String get markRead => 'Прочитано';
	@override String get markUnread => 'Непрочитано';
	@override String get mute => 'Выключить уведомления';
	@override String get unmute => 'Включить уведомления';
	@override String get muteTitle => 'Выключить уведомления';
	@override String get muteHour => 'На 1 час';
	@override String get mute8Hours => 'На 8 часов';
	@override String get mute2Days => 'На 2 дня';
	@override String get muteForever => 'Навсегда';
	@override String mutedUntil({required Object time}) => 'до ${time}';
	@override String get toArchive => 'В архив';
	@override String get fromArchive => 'Из архива';
	@override String get delete => 'Удалить';
	@override String get swipeRead => 'Прочитано';
	@override String get swipeUnread => 'Непрочитано';
	@override String get swipeMute => 'Выкл. звук';
	@override String get swipeUnmute => 'Вкл. звук';
	@override String get swipeArchive => 'Архив';
	@override String get swipeUnarchive => 'Вернуть';
	@override String get deleteChatTitle => 'Удалить чат?';
	@override String deleteChatMessage({required Object title}) => 'Чат «${title}» будет удалён из списка.';
	@override String get deleteChat => 'Удалить чат';
	@override String get scopeMe => 'У меня';
	@override String get scopeBoth => 'У меня и собеседника';
	@override String get readAll => 'Прочитать все';
	@override String get readReactions => 'Прочитать реакции';
	@override String get deleteFolder => 'Удалить папку';
	@override String deleteFolderTitle({required Object title}) => 'Удалить папку «${title}»?';
	@override String get deleteFolderMessage => 'Чаты из папки не удаляются.';
	@override String get editFolder => 'Изменить папку';
	@override String get editFolders => 'Изменить папки';
	@override String get reorderFolders => 'Изменить порядок';
	@override String get replies => 'Ответы';
	@override String get repliesEmpty => 'Здесь появятся ответы на ваши комментарии и упоминания вас в комментариях к постам каналов.';
	@override String repliesInComments({required Object title}) => 'в комментариях к ${title}';
	@override String get repliesInCommentsUnknown => 'в комментариях';
}

// Path: screenChatFolders
class _Translations$screenChatFolders$ru extends Translations$screenChatFolders$en {
	_Translations$screenChatFolders$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get folders => 'Папки';
	@override String get intro => 'Создавайте папки для разных групп чатов и быстро переключайтесь между ними свайпом по списку.';
	@override String get myFolders => 'Мои папки';
	@override String get createFolder => 'Создать папку';
	@override String get allChatsSubtitle => 'Все ваши чаты';
	@override String reorderFooter({required Object n}) => 'Чтобы изменить порядок, перетащите папку за ≡. Можно создать до ${n} папок вместе с «Все чаты».';
	@override String limitReached({required Object n}) => 'Создано максимальное число папок — ${n}, вместе с «Все чаты». Удалите ненужную, чтобы добавить новую.';
	@override String get recommended => 'Рекомендованные папки';
	@override String get add => 'Добавить';
	@override String chatsCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} чат',
		few: '${n} чата',
		many: '${n} чатов',
		other: '${n} чата',
	);
	@override String get noChats => 'Нет чатов';
	@override String get presetUnread => 'Непрочитанные';
	@override String get presetUnreadAbout => 'Новые сообщения из всех чатов';
	@override String get presetPersonal => 'Личные';
	@override String get presetPersonalAbout => 'Сообщения только из личных чатов';
	@override String get presetGroups => 'Группы';
	@override String get presetGroupsAbout => 'Сообщения только из групп';
	@override String get presetChannels => 'Каналы';
	@override String get presetChannelsAbout => 'Сообщения только из каналов';
	@override String get newFolder => 'Новая папка';
	@override String get editFolder => 'Изменить папку';
	@override String get create => 'Создать';
	@override String get name => 'Название папки';
	@override String get included => 'Включённые чаты';
	@override String get includedFooter => 'Выберите чаты и типы чатов, которые будут в этой папке.';
	@override String get addChats => 'Добавить чаты';
	@override String get excluded => 'Исключённые чаты';
	@override String get excludedFooter => 'Выберите чаты и типы чатов, которые никогда не попадут в эту папку.';
	@override String get excludeChats => 'Исключить чаты';
	@override String get deleteFolder => 'Удалить папку';
	@override String get chatTypes => 'Типы чатов';
	@override String get chats => 'Чаты';
	@override String get contacts => 'Контакты';
	@override String get nonContacts => 'Не контакты';
	@override String get groups => 'Группы';
	@override String get channels => 'Каналы';
	@override String get communities => 'Сообщества';
	@override String get muted => 'Без уведомлений';
	@override String get read => 'Прочитанные';
	@override String get search => 'Поиск';
	@override String get nothingFound => 'Чатов не найдено';
	@override String selected({required Object n}) => 'Выбрано: ${n}';
	@override String get nameRequired => 'Введите название папки.';
	@override String get chatsRequired => 'Добавьте в папку хотя бы один чат или тип чатов.';
	@override String get discardTitle => 'Не сохранять изменения?';
	@override String get discardMessage => 'Изменения папки будут потеряны.';
	@override String get discard => 'Не сохранять';
}

// Path: screenNewChat
class _Translations$screenNewChat$ru extends Translations$screenNewChat$en {
	_Translations$screenNewChat$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Новое сообщение';
	@override String get search => 'Поиск';
	@override String get newGroup => 'Новая группа';
	@override String get newChannel => 'Новый канал';
	@override String get newCommunity => 'Новое сообщество';
	@override String get contacts => 'Контакты';
	@override String get noContacts => 'Контакты не найдены';
	@override String get globalSearch => 'Глобальный поиск';
	@override String get globalSearchEmpty => 'Никого не найдено';
	@override String get globalSearchOffline => 'Нет соединения — искать по @username и номеру телефона сейчас нельзя.';
	@override String get globalSearchFlood => 'Слишком много запросов. Попробуйте позже.';
	@override String get globalSearchGroups => 'Группы';
	@override String get addMembers => 'Добавить участников';
	@override String get next => 'Далее';
	@override String selected({required Object n}) => 'Выбрано: ${n}';
	@override String get noMembersHint => 'Группу можно создать без участников и пригласить их позже.';
	@override String get addSubscribers => 'Добавить подписчиков';
	@override String get noSubscribersHint => 'Канал можно создать без подписчиков и пригласить их позже по ссылке.';
	@override String get groupTitle => 'Новая группа';
	@override String get channelTitle => 'Новый канал';
	@override String get communityTitle => 'Новое сообщество';
	@override String get create => 'Создать';
	@override String get groupName => 'Название группы';
	@override String get channelName => 'Название канала';
	@override String get communityName => 'Название сообщества';
	@override String get description => 'Описание';
	@override String get descriptionHint => 'Необязательно';
	@override String get channelDescriptionFooter => 'Расскажите подписчикам, о чём канал.';
	@override String get groupDescriptionFooter => 'Расскажите участникам, о чём группа.';
	@override String get communityDescriptionFooter => 'Расскажите об организации: чем занимаетесь, адрес, часы работы. Внутри сообщества будут канал объявлений и группы по темам.';
	@override String get members => 'Участники';
	@override String get setPhoto => 'Выбрать фото';
	@override String get changePhoto => 'Изменить фото';
	@override String get removePhoto => 'Удалить фото';
	@override String get cover => 'Обложка';
	@override String get setCover => 'Выбрать обложку';
	@override String get changeCover => 'Изменить обложку';
	@override String get removeCover => 'Удалить обложку';
	@override String get coverFooter => 'Фон шапки страницы сообщества — например, фото зала или витрины.';
	@override String get contactsHeader => 'Контакты';
	@override String get phone => 'Телефон';
	@override String get address => 'Адрес';
	@override String get latitude => 'Широта';
	@override String get latitudeHint => '55.650088';
	@override String get longitude => 'Долгота';
	@override String get longitudeHint => '37.606609';
	@override String get coordinatesFooter => 'По широте и долготе строится маршрут в Яндекс Картах и 2ГИС. В картах их можно скопировать, удерживая точку.';
	@override String get coordinatesInvalid => 'Нужны обе координаты числами: широта от −90 до 90, долгота от −180 до 180.';
	@override String get editPhoto => 'Фото';
	@override String get type => 'Тип';
	@override String get typePublic => 'Публичный';
	@override String get typePrivate => 'Частный';
	@override String get channelPublicFooter => 'Публичный канал можно найти в поиске, подписаться на него может любой.';
	@override String get channelPrivateFooter => 'На частный канал можно подписаться только по ссылке-приглашению.';
	@override String get groupPublicFooter => 'Публичную группу можно найти по ссылке, и в неё может вступить любой.';
	@override String get groupPrivateFooter => 'В частную группу можно вступить только по ссылке-приглашению.';
	@override String get communityPublicFooter => 'Публичное сообщество можно найти в поиске, вступить в него может любой.';
	@override String get communityPrivateFooter => 'В частное сообщество можно вступить только по ссылке-приглашению.';
	@override String get link => 'Ссылка';
	@override String get usernameHint => 'имя';
	@override String get usernameChecking => 'Проверка…';
	@override String get usernameAvailable => 'Ссылка свободна.';
	@override String get usernameTaken => 'Эта ссылка уже занята.';
	@override String get usernameCheckFailed => 'Не удалось проверить ссылку — нет соединения.';
	@override String get usernameInvalid => 'От 5 до 24 символов: латинские буквы a–z, цифры и _.';
	@override String get usernameEmpty => 'Придумайте ссылку, по которой его будут находить.';
	@override String get inviteLink => 'Ссылка-приглашение';
	@override String get inviteLinkFooter => 'По этой ссылке можно присоединиться. Нажмите, чтобы скопировать.';
	@override String get inviteLinkLater => 'Ссылка-приглашение появится после сохранения.';
	@override String get copied => 'Ссылка скопирована';
	@override String get commentsSwitch => 'Комментарии';
	@override String get commentsFooter => 'Подписчики смогут обсуждать каждый пост в комментариях.';
	@override String get commentsLimit => 'Срок комментирования';
	@override String get commentsLimitFooter => 'Сколько времени после публикации можно комментировать пост — дальше комментарии только читают. Действует на новые посты.';
	@override String get commentsLimitOff => 'Без ограничения';
	@override String commentsLimitHours({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} час',
		few: '${n} часа',
		many: '${n} часов',
		other: '${n} часа',
	);
	@override String commentsLimitDays({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} день',
		few: '${n} дня',
		many: '${n} дней',
		other: '${n} дня',
	);
	@override String get commentsLimitWeek => '1 неделя';
	@override String get commentsLimitMonth => '1 месяц';
	@override String get commentsLimitYear => '1 год';
	@override String get commentsWho => 'Кто может комментировать';
	@override String get commentsWhoAll => 'Все';
	@override String get commentsWhoSubscribers => 'Подписчики';
	@override String get commentsMinSubscription => 'Подписка не менее';
	@override String get commentsWhoFooter => 'Не подписанные читают комментарии, но не пишут. Срок подписки защищает от спама: только что подписавшийся сможет комментировать, когда пройдёт выбранное время.';
	@override String get newcomerMedia => 'Новичкам — без ссылок и медиа';
	@override String get newcomerMediaOff => 'Выкл.';
	@override String get newcomerMediaFooterGroup => 'Вступившие меньше выбранного срока назад пишут только текст — без ссылок, фото, видео, файлов, голосовых и опросов: так спам-боты не сразу смогут рекламировать. На админов не действует.';
	@override String get newcomerMediaFooterChannel => 'Новички — не подписанные или подписанные меньше выбранного срока назад — пишут в комментариях только текст, без ссылок, фото, видео, файлов, голосовых и опросов.';
	@override String get signSwitch => 'Подписывать сообщения';
	@override String get signFooter => 'С подписями под постом видно имя админа, который его опубликовал.';
	@override String get hideMembers => 'Скрыть участников';
	@override String get hideSubscribers => 'Скрыть подписчиков';
	@override String get hideMembersFooter => 'Список будут видеть только админы.';
	@override String get noForwards => 'Запретить копирование';
	@override String get noForwardsFooterGroup => 'Участники не смогут пересылать сообщения из группы, копировать текст, сохранять медиа и делать скриншоты.';
	@override String get noForwardsFooterChannel => 'Подписчики не смогут пересылать сообщения из канала, копировать текст, сохранять медиа и делать скриншоты.';
	@override String get historyHidden => 'Скрыть историю';
	@override String get historyHiddenFooter => 'Новые участники не увидят сообщения, отправленные до их вступления.';
	@override String get historyShownFooter => 'Новые участники увидят всю историю сообщений.';
	@override String get joinHeader => 'Вступление';
	@override String get joinOpen => 'Открытое';
	@override String get joinLink => 'По ссылке';
	@override String get joinRequest => 'По заявке';
	@override String get joinAdmins => 'Добавляют админы';
	@override String get joinOpenFooter => 'Найти можно в поиске, вступить может любой.';
	@override String get joinLinkFooter => 'Вступить можно только по ссылке-приглашению.';
	@override String get joinRequestFooter => 'По ссылке-приглашению подаётся заявка — вступление после одобрения админом.';
	@override String get joinAdminsFooter => 'Вступить самостоятельно нельзя — админы добавляют участников сами или приглашают ссылками.';
	@override String get defaultRoleHeader => 'Новые участники';
	@override String get roleReader => 'Только чтение';
	@override String get roleWriter => 'Чтение и сообщения';
	@override String get roleReaderFooter => 'Вступившие читают, но не могут писать.';
	@override String get roleWriterFooter => 'Вступившие могут читать и писать сообщения.';
	@override String get topicJoinOpen => 'Одним нажатием';
	@override String get topicJoinRequest => 'По заявке';
	@override String get topicJoinOpenFooter => 'Любой участник сообщества вступает одним нажатием.';
	@override String get topicJoinRequestFooter => 'Закрытая тема: участник сообщества подаёт заявку, вступление — после одобрения админом.';
	@override String get topicJoinHidden => 'Скрытая';
	@override String get topicJoinHiddenFooter => 'Группу видят только её участники и админы сообщества. Вступить самостоятельно нельзя — участников добавляют админы.';
}

// Path: screenChatInvites
class _Translations$screenChatInvites$ru extends Translations$screenChatInvites$en {
	_Translations$screenChatInvites$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get inviteLinks => 'Ссылки-приглашения';
	@override String get joinRequests => 'Заявки на вступление';
	@override String get primaryLink => 'Основная ссылка';
	@override String get publicLink => 'Публичная ссылка';
	@override String get publicLinkFooter => 'Публичная ссылка меняется в «Изменить». Дополнительные ссылки ниже работают как приглашения.';
	@override String get primaryFooter => 'Любой, у кого есть ссылка, может вступить.';
	@override String get primaryFooterChannel => 'Любой, у кого есть ссылка, может подписаться.';
	@override String get primaryFooterRequest => 'По ссылке подаётся заявка на вступление — её одобряет админ.';
	@override String get adminsOnlyNote => 'Сейчас участников добавляют только админы — сами или ссылками ниже; участники не приглашают. Способ вступления меняется в «Изменить».';
	@override String get copy => 'Копировать';
	@override String get share => 'Поделиться';
	@override String get replace => 'Заменить ссылку';
	@override String get replaceTitle => 'Заменить ссылку?';
	@override String get replaceMessage => 'Текущая ссылка перестанет работать, вместо неё появится новая.';
	@override String get copied => 'Ссылка скопирована';
	@override String get createLink => 'Создать ссылку';
	@override String get additionalHeader => 'Дополнительные ссылки';
	@override String get additionalFooter => 'Можно создать ссылки со сроком действия, лимитом вступлений или одобрением заявок.';
	@override String get revokedHeader => 'Отозванные ссылки';
	@override String get deleteAllRevoked => 'Удалить все отозванные';
	@override String joined({required Object n}) => 'Вступили: ${n}';
	@override String left({required Object n}) => 'осталось ${n}';
	@override String until({required Object date}) => 'до ${date}';
	@override String get expired => 'истекла';
	@override String get exhausted => 'лимит исчерпан';
	@override String get approval => 'по заявке';
	@override String get edit => 'Изменить';
	@override String get revoke => 'Отозвать';
	@override String get revokeTitle => 'Отозвать ссылку?';
	@override String get revokeMessage => 'По ней больше нельзя будет вступить.';
	@override String get delete => 'Удалить';
	@override String get newLink => 'Новая ссылка';
	@override String get editLink => 'Изменить ссылку';
	@override String get create => 'Создать';
	@override String get name => 'Название ссылки';
	@override String get nameHint => 'Необязательно';
	@override String get nameFooter => 'Название видно только админам.';
	@override String get approvalTitle => 'Одобрение админом';
	@override String get approvalFooter => 'Перешедшие по ссылке подают заявку, админ её принимает или отклоняет.';
	@override String get expireHeader => 'Срок действия';
	@override String get expireNever => 'Без ограничений';
	@override String get expireHour => '1 час';
	@override String get expireDay => '1 день';
	@override String get expireWeek => '1 неделя';
	@override String expireCurrent({required Object date}) => 'До ${date}';
	@override String get limitHeader => 'Лимит вступлений';
	@override String get limitNone => 'Без ограничений';
	@override String get limitFooter => 'Сколько человек может вступить по этой ссылке.';
	@override String get requestsEmpty => 'Заявок нет';
	@override String get requestsEmptyHint => 'Когда кто-то попросится вступить, заявка появится здесь.';
	@override String get requestsFailed => 'Не удалось загрузить заявки';
	@override String get requestsFailedHint => 'Проверьте соединение и попробуйте ещё раз.';
	@override String get retry => 'Повторить';
	@override String get deleteAllRevokedHint => 'Удаляются все отозванные ссылки сразу.';
	@override String get approve => 'Принять';
	@override String get decline => 'Отклонить';
	@override String get approveAll => 'Принять все';
	@override String get declineAll => 'Отклонить все';
	@override String get all => 'Все';
	@override String viaLink({required Object title}) => 'по ссылке «${title}»';
	@override String get requestsOffHint => 'Заявки приходят, когда вступление «По заявке» или по ссылкам с одобрением админом.';
}

// Path: screenChatAdmins
class _Translations$screenChatAdmins$ru extends Translations$screenChatAdmins$en {
	_Translations$screenChatAdmins$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get admins => 'Администраторы';
	@override String get addAdmin => 'Добавить админа';
	@override String get adminsFooter => 'Админы помогают управлять чатом. Права каждого настраиваются отдельно.';
	@override String get adminsFooterOfCommunity => 'Админы сообщества — админы и во всех его группах и каналах, с теми же правами.';
	@override String get addModerator => 'Добавить модератора';
	@override String get promoteModerator => 'Назначить модератором';
	@override String get moderatorRights => 'Права модератора';
	@override String get newModerator => 'Новый модератор';
	@override String get moderatorRankHint => 'модератор';
	@override String get moderatorRightsFooter => 'Модератор управляет только этим чатом: может ограничить или исключить участника, но блокировать в сообществе и назначать модераторов могут только админы сообщества.';
	@override String get dismissModerator => 'Снять модератора';
	@override String dismissModeratorTitle({required Object name}) => 'Снять ${name} с модераторов?';
	@override String get dismissModeratorMessage => 'Участник останется в чате без прав модератора.';
	@override String get adminsFooterCommunity => 'Владелец и админы сообщества управляют всеми его чатами — их права меняются в сообществе. Здесь можно назначить модераторов только этого чата.';
	@override String get promote => 'Назначить админом';
	@override String get adminRights => 'Права админа';
	@override String get newAdmin => 'Новый админ';
	@override String get rightsHeader => 'Что может этот админ';
	@override String get rightsFooterLimited => 'Можно выдать только те права, которые есть у вас.';
	@override String get changeInfo => 'Изменять профиль и настройки';
	@override String get postMessages => 'Публиковать посты';
	@override String get editMessages => 'Изменять чужие посты';
	@override String get deleteMessages => 'Удалять чужие сообщения';
	@override String get banUsers => 'Блокировать участников';
	@override String get inviteUsers => 'Приглашать по ссылкам';
	@override String get pinMessages => 'Закреплять сообщения';
	@override String get manageCalls => 'Управлять звонками';
	@override String get anonymous => 'Анонимность';
	@override String get addAdmins => 'Назначать админов';
	@override String get anonymousFooter => 'Сообщения анонимного админа подписываются названием группы.';
	@override String get rankHeader => 'Звание';
	@override String get rankHint => 'админ';
	@override String get rankFooter => 'Показывается в списке участников и рядом с именем в сообщениях вместо «админ».';
	@override String get ownRankTitle => 'Ваше звание';
	@override String get ownRankMessage => 'Показывается в списке участников и рядом с вашим именем в сообщениях вместо «владелец». Пусто — «владелец».';
	@override String get ownRankHint => 'владелец';
	@override String get dismiss => 'Снять админа';
	@override String dismissTitle({required Object name}) => 'Снять ${name} с админов?';
	@override String get dismissMessage => 'Участник останется в чате без прав админа.';
	@override String get transfer => 'Передать владение';
	@override String transferTitle({required Object name}) => 'Передать владение ${name}?';
	@override String transferMessage({required Object name}) => '${name} станет владельцем, а вы — админом со всеми правами. Отменить это сможет только новый владелец.';
	@override String get transferPasswordTitle => 'Облачный пароль';
	@override String get transferPasswordMessage => 'Введите облачный пароль, чтобы передать владение.';
	@override String get passwordHint => 'Пароль';
	@override String get cloudPasswordRequiredTitle => 'Нужен облачный пароль';
	@override String get cloudPasswordRequiredMessage => 'Передать владение можно только с облачным паролем. Сначала включите его в настройках конфиденциальности.';
	@override String get cloudPasswordSetup => 'Включить';
	@override String get pickMember => 'Выберите участника';
	@override String get noCandidates => 'Некого назначить — все участники уже админы.';
}

// Path: screenPoll
class _Translations$screenPoll$ru extends Translations$screenPoll$en {
	_Translations$screenPoll$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get newPoll => 'Новый опрос';
	@override String get question => 'Вопрос';
	@override String get questionHint => 'Задайте вопрос';
	@override String get options => 'Варианты ответа';
	@override String get optionHint => 'Вариант';
	@override String get addOption => 'Добавить вариант';
	@override String get optionsFooter => 'Можно добавить до 10 вариантов.';
	@override String get quizOptionsFooter => 'Нажмите на кружок, чтобы отметить верный ответ.';
	@override String get settings => 'Настройки';
	@override String get anonymous => 'Анонимное голосование';
	@override String get multiple => 'Несколько ответов';
	@override String get quiz => 'Режим викторины';
	@override String get quizFooter => 'У викторины один верный ответ. После ответа участник увидит пояснение.';
	@override String get channelFooter => 'В канале голосование всегда анонимное.';
	@override String get explanation => 'Пояснение';
	@override String get explanationHint => 'Покажется после ответа (необязательно)';
	@override String get create => 'Создать';
}

// Path: screenChat
class _Translations$screenChat$ru extends Translations$screenChat$en {
	_Translations$screenChat$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get today => 'Сегодня';
	@override String get yesterday => 'Вчера';
	@override String get online => 'в сети';
	@override String get lastSeenRecently => 'был(а) недавно';
	@override String get accountBlocked => 'Аккаунт заблокирован';
	@override String get moderationBlocked => 'заблокирован за нарушение правил';
	@override String get moderationBlockedGroup => 'Группа заблокирована';
	@override String get moderationBlockedChannel => 'Канал заблокирован';
	@override String get moderationBlockedText => 'Модераторы Iperon заблокировали этот чат за нарушение правил. Читать, писать и вступать в него нельзя.';
	@override String members({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${count} участник',
		few: '${count} участника',
		many: '${count} участников',
		other: '${count} участника',
	);
	@override String subscribers({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${count} подписчик',
		few: '${count} подписчика',
		many: '${count} подписчиков',
		other: '${count} подписчика',
	);
	@override String comments({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${count} комментарий',
		few: '${count} комментария',
		many: '${count} комментариев',
		other: '${count} комментария',
	);
	@override String get leaveComment => 'Прокомментировать';
	@override String get commentsTitle => 'Комментарии';
	@override String get commentsClosed => 'Комментарии закрыты';
	@override String get commentsSubscribe => 'Подписаться, чтобы комментировать';
	@override String commentsWaitUntil({required Object time}) => 'Комментировать можно с ${time}';
	@override String get newcomerTitle => 'Только текст';
	@override String newcomerWaitUntil({required Object time}) => 'Ссылки, медиа, файлы и голосовые новичкам можно отправлять с ${time}.';
	@override String get newcomerSubscribe => 'Ссылки, медиа, файлы и голосовые в комментариях могут отправлять только подписчики.';
	@override String get closeComments => 'Закрыть комментарии';
	@override String get openComments => 'Открыть комментарии';
	@override String get closeCommentsTitle => 'Закрыть комментарии?';
	@override String get closeCommentsMessage => 'Комментировать пост больше будет нельзя, оставленные комментарии останутся.';
	@override String get banCommenter => 'Заблокировать в канале';
	@override String banCommenterTitle({required Object name}) => 'Заблокировать ${name}?';
	@override String get banCommenterMessage => 'Пользователь не сможет комментировать посты и подписаться на канал, пока его не разблокируют.';
	@override String get retry => 'Повторить';
	@override String get subscribe => 'Подписаться';
	@override String get joinGroup => 'Вступить в группу';
	@override String get requestJoin => 'Подать заявку';
	@override String get requestSent => 'Заявка отправлена';
	@override String get linkInvalid => 'Ссылка недействительна или устарела.';
	@override String get userNotFound => 'Пользователь с таким именем не найден.';
	@override String get poll => 'Опрос';
	@override String get callOutgoing => 'Исходящий звонок';
	@override String get callIncoming => 'Входящий звонок';
	@override String get callMissed => 'Пропущенный звонок';
	@override String get callCancelled => 'Отменённый звонок';
	@override String get callDeclined => 'Отклонённый звонок';
	@override String get callBusy => 'Абонент был занят';
	@override String get videoCallOutgoing => 'Исходящий видеозвонок';
	@override String get videoCallIncoming => 'Входящий видеозвонок';
	@override String get videoCallMissed => 'Пропущенный видеозвонок';
	@override String get videoCallCancelled => 'Отменённый видеозвонок';
	@override String get videoCallDeclined => 'Отклонённый видеозвонок';
	@override String get quiz => 'Викторина';
	@override String get anonymousPoll => 'Анонимный опрос';
	@override String get publicPoll => 'Открытый опрос';
	@override String get anonymousQuiz => 'Анонимная викторина';
	@override String get publicQuiz => 'Викторина';
	@override String votes({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${count} голос',
		few: '${count} голоса',
		many: '${count} голосов',
		other: '${count} голоса',
	);
	@override String get noVotes => 'Голосов пока нет';
	@override String get vote => 'Голосовать';
	@override String get pollClosed => 'Итоги';
	@override String get retractVote => 'Отменить голос';
	@override String get closePoll => 'Завершить опрос';
	@override String get closePollTitle => 'Завершить опрос?';
	@override String get closePollMessage => 'Голосовать больше будет нельзя, все увидят итоги.';
	@override String get pollVoters => 'Голоса';
	@override String get reactionsList => 'Реакции';
	@override String get reactionsListAll => 'Все';
	@override String get reactionsListEmpty => 'Реакций нет';
	@override String get reactionsListOffline => 'Нет соединения — список не загрузился.';
	@override String get reactionsListFailed => 'Не удалось загрузить список.';
	@override String get reactionsListRetry => 'Повторить';
	@override String get reactionMore => 'Ещё реакции';
	@override String get read => 'Прочитано';
	@override String readAt({required Object date}) => 'Прочитано ${date}';
	@override String readBy({required Object count}) => 'Прочитали: ${count}';
	@override String get readByTitle => 'Прочитали';
	@override String get message => 'Сообщение';
	@override String get empty => 'Сообщений пока нет';
	@override String get notFound => 'Чат не найден';
	@override String get reply => 'Ответить';
	@override String get quote => 'Цитировать';
	@override String replyQuoteTo({required Object name}) => 'Цитата · ${name}';
	@override String get copy => 'Копировать';
	@override String get copied => 'Скопировано';
	@override String get copyText => 'Копировать текст';
	@override String get shareMedia => 'Поделиться';
	@override String get saveToGallery => 'Сохранить в галерею';
	@override String get saveToFiles => 'Сохранить в Файлы';
	@override String get saveToDownloads => 'Сохранить в Загрузки';
	@override String get savedToGallery => 'Сохранено в галерею';
	@override String get savedToDownloads => 'Сохранено в Загрузки';
	@override String saveToFolder({required Object folder}) => 'Сохранить в «${folder}»';
	@override String savedToFolder({required Object folder}) => 'Сохранено в «${folder}»';
	@override String get mediaNotReady => 'Файл ещё загружается';
	@override String get noAppToOpen => 'Нет приложения, чтобы открыть этот файл';
	@override String get showInFinder => 'Показать в Finder';
	@override String get showInFolder => 'Показать в папке';
	@override String get galleryDenied => 'Нет доступа к галерее — разрешите его в настройках';
	@override String get saveFailed => 'Не удалось сохранить';
	@override String get copyFailed => 'Не удалось скопировать';
	@override String get pasteFailed => 'Не удалось вставить фото, видео или файл';
	@override String get dropFiles => 'Отпустите файлы, чтобы отправить';
	@override String get edit => 'Изменить';
	@override String get editing => 'Редактирование';
	@override String get editMediaReplace => 'Вложение будет заменено';
	@override String editMediaAdd({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: 'Будет добавлено ${n} вложение',
		few: 'Будет добавлено ${n} вложения',
		many: 'Будет добавлено ${n} вложений',
		other: 'Будет добавлено ${n} вложения',
	);
	@override String editMediaUploading({required Object percent}) => 'Загрузка… ${percent}%';
	@override String get editMediaAlbumHint => 'Нажмите на фото или видео над полем ввода, чтобы заменить его';
	@override String editMediaLimit({required Object n}) => 'В одном сообщении — не больше ${n} фото и видео';
	@override String get editMediaAlbumOnlyMedia => 'В альбоме можно заменить только на фото или видео';
	@override String get editMediaReplaceItem => 'Заменить';
	@override String get editMediaUndo => 'Отменить замену';
	@override String get edited => 'изм.';
	@override String get delete => 'Удалить';
	@override String get deleteTitle => 'Удалить сообщение?';
	@override String get deleteMessage => 'Сообщение будет удалено у всех участников чата.';
	@override String get you => 'Вы';
	@override String get mute => 'Выключить звук';
	@override String get unmute => 'Включить звук';
	@override String get photo => _root.screenChats.photo;
	@override String get video => _root.screenChats.video;
	@override String get file => _root.screenChats.file;
	@override String get voice => _root.screenChats.voice;
	@override String get videoMessage => _root.screenChats.videoMessage;
	@override String selected({required Object n}) => 'Выбрано: ${n}';
	@override String get search => 'Поиск';
	@override String get searchNoResults => 'Нет результатов';
	@override String get searchLoading => 'Поиск…';
	@override String get searchOffline => 'Нет соединения — показаны только сообщения на устройстве';
	@override String get unreadMessages => 'Непрочитанные сообщения';
	@override String get select => 'Выбрать';
	@override String get videoCompressing => 'Сжатие видео';
	@override String get pin => 'Закрепить';
	@override String get unpin => 'Открепить';
	@override String get pinnedTitle => 'Закреплённое сообщение';
	@override String pinnedNumber({required Object n}) => 'Закреплённое сообщение #${n}';
	@override String get unpinTitle => 'Открепить сообщение?';
	@override String get pinTitle => 'Закрепить сообщение?';
	@override String get scopeForBoth => 'У меня и у собеседника';
	@override String get scopeForMe => 'Только у меня';
	@override String get emojiSearch => 'Поиск эмодзи';
	@override String get emoji => 'Эмодзи';
	@override String get keyboard => 'Клавиатура';
	@override String pinnedServiceYou({required Object text}) => 'Вы закрепили «${text}»';
	@override String get pinnedServiceYouMessage => 'Вы закрепили сообщение';
	@override String pinnedService({required Object name, required Object text}) => '${name} закрепил(а) «${text}»';
	@override String pinnedServiceMessage({required Object name}) => '${name} закрепил(а) сообщение';
	@override String pinnedList({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} закреплённое сообщение',
		few: '${n} закреплённых сообщения',
		many: '${n} закреплённых сообщений',
		other: '${n} закреплённых сообщения',
	);
	@override String get pinnedAll => 'Все закреплённые';
	@override String get unpinAll => 'Открепить все сообщения';
	@override String get unpinAllTitle => 'Открепить все сообщения?';
	@override String get goToMessage => 'Перейти к сообщению';
	@override String get sendSilent => 'Отправить без звука';
	@override String get sendLater => 'Отправить позже';
	@override String get slowMode => 'Медленный режим';
	@override String slowModeWait({required Object time}) => 'В этом чате включён медленный режим. Следующее сообщение можно отправить через ${time}.';
	@override String get floodTitle => 'Слишком часто';
	@override String floodWait({required Object time}) => 'Вы отправляете сообщения слишком часто. Следующее можно отправить через ${time}.';
	@override String floodNewChats({required Object time}) => 'Вы начинаете новые чаты слишком часто. Попробуйте через ${time}.';
	@override String get privacyRestricted => 'Вы не можете написать в этот чат.';
	@override String get readOnly => 'Только чтение: писать в эту группу нельзя.';
	@override String get blockedNote => 'Вы заблокировали этого пользователя';
	@override String get unblock => 'Разблокировать';
	@override String get retrySend => 'Отправить ещё раз';
	@override String get slowModeOneMessage => 'В медленном режиме можно отправить только одно сообщение за раз.';
	@override String get scheduledTitle => 'Отложенные сообщения';
	@override String get schedule => 'Запланировать';
	@override String get sendNow => 'Отправить сейчас';
	@override String get reschedule => 'Изменить время';
	@override String get deleteScheduledTitle => 'Удалить отложенное сообщение?';
	@override String get scheduledHint => 'Отложенные сообщения';
	@override String get linkPreview => 'Предпросмотр ссылки';
	@override String get forward => 'Переслать';
	@override String get forwardTo => 'Переслать в…';
	@override String forwardedFrom({required Object name}) => 'Переслано от ${name}';
	@override String get forwardHidden => 'Аккаунт скрыт пользователем';
	@override String forwardedFromChannel({required Object name}) => 'Переслано из ${name}';
	@override String get forwardChannelUnavailable => 'Канал недоступен: вы не подписаны на него';
	@override String forwardFrom({required Object names}) => 'От: ${names}';
	@override String get forwardSenderHidden => 'Без имени отправителя';
	@override String get forwardHideSender => 'Скрыть имя отправителя';
	@override String get forwardShowSender => 'Показать имя отправителя';
	@override String get forwardHideCaptions => 'Скрыть подписи';
	@override String get forwardShowCaptions => 'Показать подписи';
	@override String get forwardChangeRecipient => 'Изменить получателя';
	@override String get forwardOptions => 'Настройки пересылки';
	@override String savedToFavorites({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: 'Сообщение сохранено в Избранном',
		few: 'Сообщения сохранены в Избранном',
		many: 'Сообщения сохранены в Избранном',
		other: 'Сообщения сохранены в Избранном',
	);
	@override String forwardMessages({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: 'Переслать ${n} сообщение',
		few: 'Переслать ${n} сообщения',
		many: 'Переслать ${n} сообщений',
		other: 'Переслать ${n} сообщения',
	);
	@override String deleteSelectedTitle({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: 'Удалить ${n} сообщение?',
		few: 'Удалить ${n} сообщения?',
		many: 'Удалить ${n} сообщений?',
		other: 'Удалить ${n} сообщения?',
	);
	@override String get deleteSelectedMessage => 'Сообщения будут удалены у всех участников чата.';
	@override String get deleteMessageSelf => 'Сообщение будет удалено из «Избранного».';
	@override String get deleteSelectedMessageSelf => 'Сообщения будут удалены из «Избранного».';
	@override String get voiceSlideToCancel => 'Влево — отмена';
	@override String get voiceHoldHint => 'Удерживайте, чтобы записать';
	@override String get voiceDictateSpeak => 'Говорите…';
	@override String get voiceDictateTarget => 'Продиктовать текстом вместо голосового';
	@override String get voiceDictateTargetLabel => 'Текст';
	@override String get voiceDictateRelease => 'Отпустите — текст';
	@override String get voiceDictateUnsupported => 'Диктовка недоступна: на устройстве нет офлайн-распознавания для языка приложения.';
	@override String get voiceDictateFailed => 'Не удалось распознать речь';
	@override String get voiceRecordFailed => 'Не удалось записать голосовое сообщение';
	@override String get voiceSendFailed => 'Голосовое сообщение не отправлено';
	@override String get voicePreviewDelete => 'Удалить запись';
	@override String get voicePreviewPlay => 'Прослушать';
	@override String get voicePreviewPause => 'Пауза';
	@override String get voicePreviewSend => 'Отправить голосовое';
	@override String get voiceSpeed => 'Скорость воспроизведения';
	@override String get micDeniedTitle => 'Нет доступа к микрофону';
	@override String get micDeniedMessage => 'Разрешите доступ к микрофону в настройках, чтобы записывать голосовые сообщения.';
	@override String get cameraDeniedTitle => 'Нет доступа к камере';
	@override String get cameraDeniedMessage => 'Разрешите доступ к камере в настройках, чтобы записывать видео-сообщения.';
	@override String get videoEditsLostTitle => 'Видео не отправлено';
	@override String get videoEditsLostMessage => 'Не удалось обработать видео с правками из редактора. Повторите попытку или отправьте видео без правок.';
	@override String get videoSendWithoutEdits => 'Отправить без правок';
	@override String videoUncompressedDecoder({required Object codec}) => 'Видео отправлено без сжатия: на этом устройстве нет декодера \$${codec}.';
	@override String get videoHevcExtension => 'Расширение видео HEVC';
	@override String get videoHevcExtensionHint => 'Видео HEVC (обычно с iPhone) обрабатываются на этом устройстве без сжатия. Декодер HEVC для Windows — платное «Расширение видео HEVC» в Microsoft Store (около 1 \$).';
	@override String get videoHevcOpenFailed => 'Не удалось открыть страницу расширения. Сделайте это вручную: Microsoft Store, «Расширение видео HEVC».';
	@override String get videoUncompressedCompress => 'Видео отправлено без сжатия: обработать его не удалось.';
	@override String get videoHoldHint => 'Удерживайте, чтобы записать видео';
	@override String get videoRecordFailed => 'Не удалось записать видео-сообщение';
	@override String get videoSendFailed => 'Видео-сообщение не отправлено';
	@override String get videoPreparing => 'Обработка видео…';
	@override String get videoShape => 'Форма видео';
	@override String get videoFlipCamera => 'Сменить камеру';
	@override String get videoMute => 'Выключить звук';
	@override String get videoUnmute => 'Включить звук';
	@override String get videoPreviewDelete => 'Удалить видео';
	@override String get videoPreviewSend => 'Отправить видео';
	@override String get openSettings => 'Настройки';
	@override String get hideWithSpoiler => 'Скрыть под спойлер';
	@override String get removeSpoiler => 'Убрать спойлер';
	@override String get videoHdOn => 'Видео в HD: 1080p';
	@override String get videoHdOff => 'Стандартное качество: 720p';
	@override String get videoSound => 'Звук';
	@override String get videoMuted => 'Без звука';
	@override String get videoCover => 'Обложка';
	@override String get videoCoverSet => 'Обложка выбрана';
	@override String get videoReset => 'Сбросить';
	@override String get videoCrop => 'Кадрировать';
	@override String get videoRotate => 'Повернуть';
	@override String get videoAspectFree => 'Свободно';
	@override String get videoAspectOriginal => 'Исходное';
	@override String get videoAspectSquare => 'Квадрат';
	@override String get videoEditFailed => 'Не удалось открыть видео';
	@override String get photoDraw => 'Рисовать';
	@override String get photoUndo => 'Отменить';
	@override String get photoEditFailed => 'Не удалось открыть фото';
	@override String get format => 'Форматирование';
	@override String get formatBold => 'Жирный';
	@override String get formatItalic => 'Курсив';
	@override String get formatStrike => 'Зачёркнутый';
	@override String get formatSpoiler => 'Спойлер';
	@override String get formatCode => 'Моноширинный';
	@override String get formatLink => 'Ссылка';
	@override String get formatQuote => 'Цитата';
	@override String get formatPlain => 'Обычный';
	@override String get formatUnderline => 'Подчёркнутый';
	@override String get formatPre => 'Блок кода';
	@override String get formatMention => 'Упомянуть';
	@override String get formatQuoteExpandable => 'Сворачиваемая цитата';
	@override late final _Translations$screenChat$textMenu$ru textMenu = _Translations$screenChat$textMenu$ru._(_root);
	@override String get mentionPickTitle => 'Кого упомянуть';
	@override String get linkTitle => 'Добавить ссылку';
	@override String get linkAdd => 'Добавить';
	@override String uploadProgress({required Object done, required Object total}) => '${done} из ${total}';
	@override String get kb => 'КБ';
	@override String get mb => 'МБ';
	@override String get gb => 'ГБ';
	@override String mediaCounter({required Object current, required Object total}) => '${current} из ${total}';
	@override String get addCaption => 'Добавить подпись…';
	@override String get send => 'Отправить';
	@override String get attachMedia => 'Фото или видео';
}

// Path: screenSettings
class _Translations$screenSettings$ru extends Translations$screenSettings$en {
	_Translations$screenSettings$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get settings => 'Настройки';
	@override String get myProfile => 'Мой профиль';
	@override String get devices => _root.screenSettingsDevices.devices;
	@override String get language => 'Язык';
	@override String get appearance => _root.screenSettingsAppearance.appearance;
	@override String get folders => _root.screenChatFolders.folders;
	@override String get notifications => _root.screenSettingsNotifications.notifications;
	@override String get dataAndStorage => _root.screenSettingsData.dataAndStorage;
	@override String get privacyAndSecurity => 'Конфиденциальность';
	@override String get aboutApplication => 'О приложении';
	@override String get ticketsMy => 'Служба поддержки';
	@override String get licenses => 'Лицензии';
	@override String get logs => 'Логи';
	@override String get logout => 'Выйти';
	@override String get addAccount => 'Добавить аккаунт';
	@override String accountsLimit({required Object count}) => 'Можно добавить не больше ${count} аккаунтов';
	@override String get general => 'Общие';
	@override String get launchAtLogin => 'Запускать при входе в систему';
	@override String get launchAtLoginApproval => 'Разрешите Iperon в Системных настройках → Основные → Объекты входа';
	@override String launchAtLoginFailed({required Object error}) => 'Не удалось изменить автозапуск: ${error}';
	@override String get trayOpen => 'Открыть Iperon';
	@override String get trayQuit => 'Завершить Iperon';
	@override String get trayUpdates => 'Проверить обновления…';
	@override String get accountSwitchCallActive => 'Во время звонка аккаунт не переключить';
}

// Path: screenSettingsGeneral
class _Translations$screenSettingsGeneral$ru extends Translations$screenSettingsGeneral$en {
	_Translations$screenSettingsGeneral$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get checkUpdates => 'Проверить обновления';
	@override String updateAvailable({required Object version}) => 'Доступна новая версия ${version}';
	@override String get upToDate => 'Установлена последняя версия';
	@override String get updatesOff => 'Обновления в этой сборке выключены';
	@override String get calls => 'Звонки';
	@override String get noCamera => 'Камера не найдена';
	@override String get general => 'Общие';
	@override String get sendMessage => 'Отправка сообщения';
	@override String get newLineShiftEnter => 'Shift + Enter — новая строка';
	@override String get newLineEnter => 'Enter — новая строка';
	@override String get microphone => 'Микрофон';
	@override String get camera => 'Камера';
	@override String get systemDefault => 'Как в системе';
	@override String get microphoneNoAccess => 'Нет доступа к микрофону';
	@override String get cameraNoAccess => 'Нет доступа к камере';
	@override String get allow => 'Разрешить';
	@override String get openSettings => 'Открыть настройки';
	@override String get microphoneHint => 'Для голосовых сообщений и звонков.';
	@override String get cameraHint => 'Для видеозвонков. Камера включена, только пока открыт этот экран или идёт звонок.';
	@override String get speaker => 'Динамик';
	@override String get testSpeaker => 'Проверить звук';
	@override String get speakerHint => 'Звук звонков. Выбранное устройство сразу проиграет короткий звук.';
}

// Path: screenSettingsNotifications
class _Translations$screenSettingsNotifications$ru extends Translations$screenSettingsNotifications$en {
	_Translations$screenSettingsNotifications$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get notifications => 'Уведомления и звуки';
	@override String get messageNotifications => 'Уведомления о сообщениях';
	@override String get privateChats => 'Личные чаты';
	@override String get groups => 'Группы';
	@override String get channels => 'Каналы';
	@override String get on => 'Вкл.';
	@override String get off => 'Выкл.';
	@override String get events => 'События';
	@override String get contactJoined => 'Контакт присоединился к Iperon';
	@override String get missedCalls => 'Пропущенные звонки';
	@override String get reactions => 'Реакции';
	@override String get reactionsPrivate => 'В личных чатах';
	@override String get reactionsGroups => 'В группах';
	@override String get reactionsFrom => 'Уведомлять о реакциях от';
	@override String get reactionsFromShort => 'От кого';
	@override String get reactionsFromAll => 'Всех';
	@override String get reactionsFromContacts => 'Моих контактов';
	@override String get reactionsNote => 'Уведомления о реакциях на ваши сообщения. В каналах реакции анонимные — о них не уведомляем.';
	@override String get showNotifications => 'Показывать уведомления';
	@override String get messagePreview => 'Предпросмотр сообщений';
	@override String get sound => 'Звук';
	@override String get messagePreviewNote => 'Без предпросмотра в уведомлении видно только, от кого сообщение.';
	@override String get settingsSyncNote => 'Настройки действуют на всех ваших устройствах.';
	@override String get permissionMissingTitle => 'Уведомления выключены';
	@override String get permissionMissingMessage => 'Iperon не может показывать уведомления на этом устройстве — настройки ниже не сработают.';
	@override String get enable => 'Включить';
	@override String get loadError => 'Не удалось загрузить настройки';
	@override String get offlineNote => 'Нет соединения. Изменение станет доступно, когда появится сеть.';
	@override String get retry => 'Повторить';
}

// Path: screenSettingsData
class _Translations$screenSettingsData$ru extends Translations$screenSettingsData$en {
	_Translations$screenSettingsData$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get dataAndStorage => 'Данные и память';
	@override String get usage => 'Использование';
	@override String get voiceMessages => 'Голосовые сообщения';
	@override String get voiceSpeed => 'Скорость голосовых';
	@override String get dictation => 'Диктовка в голосовых сообщениях';
	@override String get dictationNoteSpeech => 'При включении система спросит разрешение на распознавание речи. Распознавание — на устройстве';
	@override String get dictationNoteBridge => 'Голосовое записывается вместе с текстом. Для этого в Speech Services by Google нужен офлайн-язык';
	@override String get dictationNoteGesture => 'Удерживайте микрофон и потяните к «Текст», чтобы продиктовать текст вместо голосового';
	@override String get speechNoAccessTitle => 'Нет доступа к распознаванию речи';
	@override String get speechRestrictedTitle => 'Распознавание речи ограничено системой';
	@override String get storageUsage => 'Использование памяти';
	@override String get networkUsage => 'Использование трафика';
	@override String get storageNote => 'Сколько места занимают файлы чатов на этом устройстве и сколько трафика потратил Iperon.';
	@override String get downloads => 'Загрузки';
	@override String get downloadsDir => 'Папка для загрузок';
	@override String get downloadsDefault => 'Загрузки/Iperon';
	@override String get downloadsReset => 'По умолчанию';
	@override String get downloadsNote => 'Сюда сохраняются файлы из чатов, а также файлы, которые вы открываете или показываете в Finder.';
	@override String get downloadsNoteWindows => 'Сюда сохраняются файлы из чатов, а также файлы, которые вы открываете или показываете в Проводнике.';
	@override String get calculating => 'Подсчёт…';
	@override String get onDevice => 'на этом устройстве';
	@override String get photos => 'Фото';
	@override String get videos => 'Видео';
	@override String get files => 'Файлы';
	@override String get audio => 'Музыка и голосовые';
	@override String get other => 'Аватарки и прочее';
	@override String get clearCache => 'Очистить кэш';
	@override String clearCacheSize({required Object size}) => 'Очистить кэш · ${size}';
	@override String get clearCacheTitle => 'Очистить кэш?';
	@override String get clearCacheMessage => 'Файлы удалятся только с этого устройства. Они останутся в облаке Iperon — их можно будет скачать снова.';
	@override String get clear => 'Очистить';
	@override String get cacheNote => 'Аватарки контактов и групп не удаляются.';
	@override String get keepMedia => 'Хранить медиа';
	@override String get keepMediaNote => 'Файлы, которые вы не открывали дольше этого срока, удалятся с устройства, но останутся в облаке.';
	@override String get days3 => '3 дня';
	@override String get week => '1 неделя';
	@override String get month => '1 месяц';
	@override String get forever => 'Всегда';
	@override String get maxCache => 'Максимальный размер кэша';
	@override String get maxCacheNote => 'Когда кэш станет больше, удалятся файлы, которые дольше всего не открывали.';
	@override String get unlimited => '∞';
	@override String get chats => 'Чаты';
	@override String get otherChats => 'Другие чаты';
	@override String clearChatTitle({required Object title}) => 'Очистить файлы «${title}»?';
	@override String get service => 'Прочее';
	@override String get database => 'База данных';
	@override String get databaseNote => 'База — это сообщения, настройки и неотправленные файлы, она не очищается. Анимированные эмодзи и временные файлы скачаются или создадутся снова.';
	@override String get emoji => 'Анимированные эмодзи';
	@override String get temp => 'Временные файлы';
	@override String get empty => 'Нет скачанных файлов';
	@override String get mobile => 'Мобильная сеть';
	@override String get wifi => 'Wi-Fi';
	@override String get messages => 'Сообщения';
	@override String get calls => 'Звонки';
	@override String get total => 'Всего';
	@override String get sent => 'Отправлено';
	@override String get received => 'Получено';
	@override String get resetStatistics => 'Сбросить статистику';
	@override String get resetTitle => 'Сбросить статистику?';
	@override String get resetMessage => 'Счётчики трафика по мобильной сети и Wi-Fi обнулятся.';
	@override String get reset => 'Сбросить';
	@override String since({required Object date}) => 'Статистика с ${date}';
	@override String get noTraffic => 'Трафика пока не было';
	@override String get networkNote => 'Iperon считает трафик сам, без служебных заголовков соединения, поэтому оператор может насчитать немного больше.';
}

// Path: screenDeveloper
class _Translations$screenDeveloper$ru extends Translations$screenDeveloper$en {
	_Translations$screenDeveloper$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get developer => 'Разработчик';
	@override String get logs => _root.screenSettings.logs;
	@override String get exportLogs => 'Экспорт логов';
	@override String get callPreview => 'Превью экрана звонка';
	@override String get accounts => 'Аккаунты (разработка)';
	@override String get accountsNew => 'Добавить аккаунт';
	@override String get accountsActive => 'активный';
	@override String get accountsEmpty => 'без входа';
	@override String get accountsCallActive => 'Во время звонка аккаунт не переключить';
	@override String get chatsDemo => 'Демо чатов';
	@override String get callsRelayOnly => 'Звонки только через TURN';
	@override String get testPush => 'Тестовое уведомление';
	@override String testPushSent({required Object apns, required Object fcm, required Object failed}) => 'Отправлено: APNs — ${apns}, FCM — ${fcm}, ошибок — ${failed}. Сверните приложение или заблокируйте экран, чтобы проверить доставку в фоне.';
	@override String get testPushNoTokens => 'Ни у одного вашего устройства нет push-токена. Проверьте, что уведомления разрешены, и перезапустите приложение.';
	@override String testPushError({required Object error}) => 'Не удалось отправить: ${error}';
	@override String get testPushEncrypted => 'Тестовое уведомление (шифрованное)';
	@override String get testPushQueued => 'Поставлено в очередь сервера. На Android придёт «Шифрованное тестовое уведомление: расшифровка работает», на iPhone пока — «Новое уведомление» (расшифровка на iOS появится позже).';
	@override String get serverConfig => 'Обновить настройки с сервера';
	@override String get serverConfigHint => 'Флаги из админки («Настройки»)';
	@override String get serverConfigUpdated => 'Новые настройки применены.';
	@override String get serverConfigUnchanged => 'Изменений нет — настройки уже актуальные.';
	@override String get serverConfigError => 'Не удалось загрузить настройки с сервера.';
	@override String get bootstrapConfig => 'Обновить адреса серверов';
	@override String bootstrapConfigInfo({required Object serial, required Object environment, required Object address}) => 'config.json №${serial} · ${environment} · ${address}';
	@override String get bootstrapConfigUpdated => 'Новый config.json применён. Адрес сервера сменится при переключении аккаунта или после перезапуска приложения.';
	@override String get bootstrapConfigUnchanged => 'Изменений нет — config.json уже актуальный.';
	@override String get bootstrapConfigError => 'Не удалось загрузить config.json ни с одного адреса.';
}

// Path: screenSettingsAppearance
class _Translations$screenSettingsAppearance$ru extends Translations$screenSettingsAppearance$en {
	_Translations$screenSettingsAppearance$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get appearance => 'Оформление';
	@override String get colorTheme => 'Цветовая тема';
	@override String get colorThemeDefault => 'Синяя';
	@override String get colorThemeGreen => 'Зелёная';
	@override String get colorThemePurple => 'Фиолетовая';
	@override String get colorThemeOrange => 'Оранжевая';
	@override String get darkMode => 'Тёмная тема';
	@override String get darkModeSystem => 'Системная';
	@override String get darkModeAlwaysOn => 'Всегда включена';
	@override String get darkModeDisabled => 'Отключена';
	@override String get darkModeSystemDescription => 'Как в настройках устройства';
	@override String get darkModeAlwaysOnDescription => 'Тёмная тема всегда включена';
	@override String get darkModeDisabledDescription => 'Тёмная тема отключена';
	@override String get blurOnInactive => 'Размытие в неактивном состоянии';
	@override String get blurOnInactiveDescription => 'Приложение отображается размытым в списке открытых приложений';
	@override String get chatThemes => 'Темы для чатов';
	@override String get quickReaction => 'Быстрая реакция';
	@override String get quickReactionDescription => 'Ставится двойным тапом по сообщению';
}

// Path: screenChatInfo
class _Translations$screenChatInfo$ru extends Translations$screenChatInfo$en {
	_Translations$screenChatInfo$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get message => 'Сообщение';
	@override String get call => 'Звонок';
	@override String get video => 'Видео';
	@override String get mute => 'Выкл. звук';
	@override String get unmute => 'Вкл. звук';
	@override String get sound => 'Звук';
	@override String get search => 'Поиск';
	@override String get about => 'О себе';
	@override String get description => 'Описание';
	@override String get username => 'Имя пользователя';
	@override String get link => 'Ссылка';
	@override String get tabMembers => 'Участники';
	@override String get tabSubscribers => 'Подписчики';
	@override String get tabMedia => 'Медиа';
	@override String get tabFiles => 'Файлы';
	@override String get tabLinks => 'Ссылки';
	@override String get tabVoice => 'Голосовые';
	@override String get emptyMedia => 'Здесь будут фото и видео из чата';
	@override String get emptyFiles => 'Здесь будут файлы из чата';
	@override String get emptyLinks => 'Здесь будут ссылки из чата';
	@override String get emptyVoice => 'Здесь будут голосовые сообщения';
	@override String get roleOwner => 'владелец';
	@override String get roleAdmin => 'админ';
	@override String get roleReader => 'только чтение';
	@override String get roleCommunityOwner => 'владелец сообщества';
	@override String get roleCommunityAdmin => 'админ сообщества';
	@override String get roleModerator => 'модератор';
	@override String get membersSearch => 'Имя или @username';
	@override String get membersNotFound => 'Никого не найдено';
	@override String get membersSearchNote => 'По имени ищутся админы, недавно активные и ваши контакты, остальные — по @username.';
	@override String get membersHiddenNote => 'Список участников видят только админы.';
	@override String get communityDefaults => 'Как в сообществе';
	@override String communityDefaultsOwn({required Object list}) => 'Свои: ${list}';
	@override String get communityDefaultsTitle => 'Вернуть настройки сообщества?';
	@override String get communityDefaultsMessage => 'Права новых участников, медленный режим, реакции и ограничения для новичков снова будут как в сообществе и будут меняться вместе с ним.';
	@override String get communityDefaultsReset => 'Вернуть';
	@override String get inheritedDefaultRole => 'права новых участников';
	@override String get inheritedSlowMode => 'медленный режим';
	@override String get inheritedReactions => 'реакции';
	@override String get inheritedNewcomer => 'ограничения для новичков';
	@override String get you => 'Вы';
	@override String get addMembers => 'Добавить участников';
	@override String get add => 'Добавить';
	@override String get sendMessage => 'Написать сообщение';
	@override String get allowWriting => 'Разрешить писать';
	@override String get makeReadOnly => 'Только чтение';
	@override String get removeMember => 'Исключить';
	@override String removeMemberTitle({required Object name}) => 'Исключить ${name}?';
	@override String get removeMemberMessage => 'Вернуться можно будет по ссылке-приглашению.';
	@override String get banMember => 'Заблокировать';
	@override String banMemberTitle({required Object name}) => 'Заблокировать ${name}?';
	@override String get banMemberMessage => 'Участник будет исключён и не сможет вернуться по ссылкам-приглашениям, пока его не разблокируют.';
	@override String get removeInCommunityMessage => 'Участник останется в сообществе и сможет вступить в чат снова.';
	@override String banInCommunityTitle({required Object name}) => 'Заблокировать ${name} в сообществе?';
	@override String get banInCommunityMessage => 'Участник будет исключён из сообщества и всех его чатов и не сможет вернуться, пока его не разблокируют.';
	@override String get banned => 'Заблокированные';
	@override String get bannedEmpty => 'Заблокированных нет';
	@override String get bannedFooter => 'Заблокированные не могут вступить по ссылкам-приглашениям. Если добавить вручную — блокировка снимется.';
	@override String get bannedLoadFailed => 'Не удалось загрузить список: нет соединения.';
	@override String get unban => 'Разблокировать';
	@override String get banUser => 'Заблокировать пользователя';
	@override String get banUserPick => 'Кого заблокировать';
	@override String get banUserEmpty => 'Некого заблокировать: нет контактов и участников, которых можно заблокировать.';
	@override String get banUserMessage => 'Не сможет вступить ни по ссылке, ни заявкой, ни по публичному имени. Если он в группе — будет исключён.';
	@override String get reactions => 'Реакции';
	@override String get reactionsAll => 'Все реакции';
	@override String get reactionsSome => 'Некоторые';
	@override String get reactionsNone => 'Нет реакций';
	@override String get reactionsAllShort => 'Все';
	@override String get reactionsNoneShort => 'Выкл.';
	@override String get reactionsFooter => 'Какие реакции участники могут ставить на сообщения. Уже поставленные реакции останутся.';
	@override String get reactionsPick => 'Разрешённые реакции';
	@override String get reactionsPickAdd => 'Добавить';
	@override String reactionsPickLimit({required Object n}) => 'Можно разрешить не больше ${n} реакций';
	@override String get maxReactions => 'Максимум реакций под постом';
	@override String get maxReactionsFooter => 'Сколько разных реакций может быть под одним постом, в том числе под уже опубликованными. Когда лимит набран, можно ставить только те реакции, что уже есть под постом.';
	@override String get slowMode => 'Медленный режим';
	@override String get slowModeOff => 'Выкл.';
	@override String slowModeSeconds({required Object n}) => '${n} с';
	@override String slowModeMinutes({required Object n}) => '${n} мин';
	@override String slowModeHours({required Object n}) => '${n} ч';
	@override String get slowModeFooter => 'Участники смогут отправлять не больше одного сообщения за выбранный интервал. На админов ограничение не действует.';
	@override String get deleteChat => 'Удалить чат';
	@override String get leaveGroup => 'Покинуть группу';
	@override String get leaveChannel => 'Покинуть канал';
	@override String get leaveCommunity => 'Покинуть сообщество';
	@override String get leaveShort => 'Покинуть';
	@override String deleteChatTitle({required Object name}) => 'Удалить чат с ${name}?';
	@override String leaveGroupTitle({required Object name}) => 'Покинуть «${name}»?';
	@override String get deleteGroup => 'Удалить группу';
	@override String get deleteChannel => 'Удалить канал';
	@override String get deleteCommunity => 'Удалить сообщество';
	@override String get deleteShort => 'Удалить';
	@override String get more => 'Ещё';
	@override String deleteInCommunityTitle({required Object name}) => 'Удалить «${name}»?';
	@override String get deleteInCommunityMessage => 'Чат удалится у всех участников сообщества.';
	@override String get deleteCommunityMessage => 'Сообщество удалится вместе со всеми его группами и каналами.';
	@override String get communityChats => 'Чаты';
	@override String get communityChatsFooter => 'Участники сообщества вступают в группы и каналы одним нажатием, в закрытые темы — по заявке.';
	@override String get announcements => 'Объявления';
	@override String get closedTopic => 'По заявке';
	@override String get hiddenTopic => 'Скрытая';
	@override String get createGroup => 'Создать группу';
	@override String get createChannel => 'Создать канал';
	@override String get join => 'Вступить';
	@override String get requestPending => 'Ждёт';
	@override String get joinCommunity => 'Вступить в сообщество';
	@override String get phone => 'Телефон';
	@override String get address => 'Адрес';
	@override String get route => 'Маршрут';
	@override String get routeYandex => 'Яндекс Карты';
	@override String get route2gis => '2ГИС';
	@override String lastSeenMinutes({required Object n}) => 'был(а) ${n} мин. назад';
	@override String lastSeenAt({required Object time}) => 'был(а) в ${time}';
	@override String lastSeenYesterday({required Object time}) => 'был(а) вчера в ${time}';
	@override String lastSeenDate({required Object date}) => 'был(а) ${date}';
}

// Path: screenChatThemes
class _Translations$screenChatThemes$ru extends Translations$screenChatThemes$en {
	_Translations$screenChatThemes$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => _root.screenSettingsAppearance.chatThemes;
	@override String get pattern => 'Узор';
	@override String get intensity => 'Интенсивность узора';
	@override String get color => 'Цвет';
	@override String get footer => 'Обои показываются во всех чатах и в переписке с поддержкой на этом устройстве и сами подстраиваются под светлую и тёмную тему.';
	@override String get previewName => 'Анна';
	@override String get previewIncoming => 'Привет! Как тебе новые обои? 🎨';
	@override String get previewOutgoing => 'Отлично смотрятся, оставлю эти 😍';
	@override String get patternChat => 'Общение';
	@override String get patternSpace => 'Космос';
	@override String get patternNature => 'Природа';
	@override String get patternMusic => 'Музыка';
	@override String get patternGeometry => 'Геометрия';
	@override String get patternFood => 'Еда';
}

// Path: screenSettingsDevices
class _Translations$screenSettingsDevices$ru extends Translations$screenSettingsDevices$en {
	_Translations$screenSettingsDevices$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get devices => 'Устройства';
	@override String get thisDevice => 'Это устройство';
	@override String deviceSessionListTileSubtitle({required Object location, required Object updateAt}) => '${location} · ${updateAt}';
	@override String get terminateAllOtherDeviceSessions => 'Завершить все другие сеансы';
	@override String get activeDeviceSession => 'Активные сеансы';
	@override String get terminateDeviceSession => 'Завершить сеанс';
	@override String get areYouSureYouLogOutFromThisDevice => 'Вы уверены, что хотите выйти на этом устройстве?';
	@override String get cancel => _root.common.cancel;
	@override String get online => _root.common.online;
	@override String get terminate => 'Завершить';
	@override String get session => 'Сеанс';
	@override String get device => 'Устройство';
	@override String get application => 'Приложение';
	@override String get version => 'Версия';
	@override String get os => 'ОС';
	@override String get connection => 'Подключение';
	@override String get location => 'Геопозиция';
	@override String get firstLoginDate => 'Дата первого входа';
	@override String get lastActivityDate => 'Последняя активность';
	@override String get unknownDate => 'Неизвестна';
	@override String get acceptOnDevice => 'Принимать на этом устройстве';
	@override String get newSecretChats => 'Новые секретные чаты';
	@override String get incomingCalls => 'Входящие звонки';
	@override String get sessionNotFound => 'Сеанс уже завершён';
	@override String get changeNotConfirmed => 'Сервер не подтвердил изменение. Проверьте подключение и попробуйте снова.';
}

// Path: screenTickets
class _Translations$screenTickets$ru extends Translations$screenTickets$en {
	_Translations$screenTickets$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Мои обращения';
	@override String get newTicket => 'Новое обращение';
	@override String get empty => 'Сообщите об ошибке или предложите идею — поддержка ответит здесь.';
	@override String get loadFailed => 'Не удалось загрузить обращения';
	@override String get retry => 'Повторить';
	@override String get stale => 'Не удалось обновить — показаны сохранённые обращения. Нажмите, чтобы повторить.';
	@override String get statusNew => 'Новый';
	@override String get statusInProgress => 'В обработке';
	@override String get statusClosed => 'Закрыт';
	@override String get statusDone => 'Выполнено';
	@override String get categoryBug => 'Ошибка';
	@override String get categoryFeature => 'Предложение';
	@override String get categoryQuestion => 'Вопрос';
	@override String get newAnswer => 'Новый ответ';
	@override String comments({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} комментарий',
		few: '${n} комментария',
		many: '${n} комментариев',
		other: '${n} комментария',
	);
	@override late final _Translations$screenTickets$wait$ru wait = _Translations$screenTickets$wait$ru._(_root);
	@override late final _Translations$screenTickets$create$ru create = _Translations$screenTickets$create$ru._(_root);
	@override late final _Translations$screenTickets$card$ru card = _Translations$screenTickets$card$ru._(_root);
	@override late final _Translations$screenTickets$error$ru error = _Translations$screenTickets$error$ru._(_root);
}

// Path: screenSettingsAboutApplication
class _Translations$screenSettingsAboutApplication$ru extends Translations$screenSettingsAboutApplication$en {
	_Translations$screenSettingsAboutApplication$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get aboutApplication => _root.screenSettings.aboutApplication;
	@override String version({required Object version, required Object build}) => 'Версия ${version} (${build})';
	@override String get licenses => 'Лицензии';
	@override String licensesCount({required Object n}) => 'Лицензий: ${n}';
	@override String get noLicenses => 'Лицензии не найдены';
	@override String get appVersion => 'Версия приложения';
	@override String get flutterVersion => 'Flutter';
	@override String get dartVersion => 'Dart';
}

// Path: screenSettingsLanguage
class _Translations$screenSettingsLanguage$ru extends Translations$screenSettingsLanguage$en {
	_Translations$screenSettingsLanguage$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get language => 'Язык';
}

// Path: screenSettingsPasscode
class _Translations$screenSettingsPasscode$ru extends Translations$screenSettingsPasscode$en {
	_Translations$screenSettingsPasscode$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get passcode => 'Код-пароль';
	@override String get passcodeAndFaceID => 'Код-пароль и Face ID';
	@override String get passcodeAndBiometric => 'Код-пароль и биометрия';
	@override String get passcodeAndHello => 'Код-пароль и Windows Hello';
	@override String get note => 'Примечание: если вы забудете код-пароль, потребуется переустановить приложение';
	@override String get turnOn => 'Включить код-пароль';
	@override String get turnOff => 'Отключить код-пароль';
	@override String get change => 'Изменить код-пароль';
	@override String get autoLock => 'Автоблокировка';
	@override String get faceIDUnlock => 'Разблокировка с Face ID';
	@override String get biometricUnlock => 'Разблокировка по биометрии';
	@override String get helloUnlock => 'Разблокировка по Windows Hello';
	@override String get autoLockOff => 'Выключена';
	@override String autoLockMinutes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: 'Через ${n} минуту',
		other: 'Через ${n} минут',
	);
	@override String autoLockHours({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: 'Через ${n} час',
		other: 'Через ${n} часов',
	);
	@override String get notificationContent => 'Имя и текст в уведомлениях';
	@override String get notificationContentNote => 'С код-паролем уведомления показываются без имени отправителя и текста. Включите, чтобы видеть их, как без кода.';
	@override String get pleaseEnterPasscode => 'Введите код-пароль';
	@override String get cancel => _root.common.cancel;
}

// Path: settingsPasscodeCreate
class _Translations$settingsPasscodeCreate$ru extends Translations$settingsPasscodeCreate$en {
	_Translations$settingsPasscodeCreate$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get pleaseEnterNewPasscode => 'Введите новый код-пароль';
	@override String get pleaseEnterNewPasscodeAgain => 'Введите новый код-пароль ещё раз';
	@override String get cancel => _root.common.cancel;
}

// Path: sessionsPrivacyAndSecurity
class _Translations$sessionsPrivacyAndSecurity$ru extends Translations$sessionsPrivacyAndSecurity$en {
	_Translations$sessionsPrivacyAndSecurity$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get privacyAndSecurity => 'Конфиденциальность';
	@override String get passcodeAndFaceID => 'Код-пароль и Face ID';
	@override String get passcodeAndBiometric => 'Код-пароль и биометрия';
	@override String get passcodeAndHello => 'Код-пароль и Windows Hello';
	@override String get passcode => 'Код-пароль';
	@override String get cloudPassword => 'Облачный пароль';
	@override String get passkeys => 'Ключи доступа';
	@override String get whoCanCall => 'Кто может звонить';
	@override String get calls => 'Звонки';
	@override String get callsEverybody => 'Все';
	@override String get callsContacts => 'Мои контакты';
	@override String get callsNobody => 'Никто';
	@override String get callsLoadError => 'Не удалось загрузить настройку';
	@override String get callsOfflineNote => 'Нет соединения. Изменение станет доступно, когда появится сеть.';
	@override String get retry => 'Повторить';
	@override String get exceptions => 'Исключения';
	@override String get callsAlwaysAllow => 'Всегда разрешать';
	@override String get callsAlwaysDeny => 'Всегда запрещать';
	@override String get callsAllowEmpty => 'Нет контактов, зарегистрированных в Iperon';
	@override String get callsEncryption => 'Сквозное шифрование';
	@override String get callsEncryptionNote => 'Голос и видео шифруются на устройствах собеседников — сервер не может их расшифровать. Работает, если сквозное шифрование включено у обоих; иначе звонок идёт без него.';
	@override String get birthday => 'День рождения';
	@override String get birthdayPreviewHidden => 'День рождения не виден';
	@override String get whoCanSeeBirthday => 'Кто может видеть мой день рождения';
	@override String get hideBirthYear => 'Скрывать год рождения';
	@override String get hideBirthYearNote => 'Контакты увидят только день и месяц — без года рождения и возраста.';
	@override String get hideReadTime => 'Скрывать время прочтения';
	@override String get hideReadTimeNote => 'Те, кому не видно ваше время захода, не узнают, когда вы прочитали их сообщения (галочки останутся). Взаимно: вы тоже не будете видеть время прочтения других.';
	@override String get aboutMe => 'О себе';
	@override String get aboutMePreviewHidden => '«О себе» не видно';
	@override String get aboutMePreviewSample => 'Люблю горы и хороший кофе ☕';
	@override String get whoCanSeeAboutMe => 'Кто может видеть моё «О себе»';
	@override String get lastSeen => 'Время захода';
	@override String get whoCanSeeLastSeen => 'Кто может видеть время моего захода';
	@override String get lastSeenPreviewAll => 'Так вас видят все';
	@override String get lastSeenPreviewContacts => 'Так вас видят контакты';
	@override String get lastSeenPreviewOthers => 'Так вас видят остальные';
	@override String get lastSeenReciprocityNote => 'Если выбрано «Никто», вы тоже не будете видеть время захода и статус других.';
	@override String get messages => 'Сообщения';
	@override String get whoCanMessage => 'Кто может мне писать';
	@override String get messagesReplyNote => 'Тем, кому вы написали сами, ответить можно всегда.';
	@override String get forwards => 'Пересылка сообщений';
	@override String get whoCanLinkForwards => 'Кто может добавлять ссылку на мой аккаунт при пересылке моих сообщений';
	@override String get forwardsNote => 'Остальные увидят в «Переслано от …» только ваше имя — без перехода в ваш профиль.';
	@override String get forwardsPreviewText => 'Напомни, во сколько завтра встречаемся?';
	@override String get groupInvites => 'Группы и каналы';
	@override String get whoCanAddToGroups => 'Кто может добавлять меня в группы и каналы';
	@override String get groupInvitesNote => 'Остальные не смогут добавить вас в группу или канал — вы просто не попадёте в число участников или подписчиков.';
	@override String get phoneNumber => 'Номер телефона';
	@override String get whoCanSeePhoneNumber => 'Кто видит мой номер телефона';
	@override String get phoneNumberNote => 'Тот, у кого ваш номер уже записан в контактах, видит его всегда.';
	@override String get whoCanFindByPhone => 'Кто может найти меня по номеру';
	@override String get phoneNumberFindNote => 'Остальные не найдут вас поиском по номеру телефона.';
	@override String get blocked => 'Заблокированные';
	@override String get blockedEmpty => 'Вы никого не заблокировали';
	@override String get blockedNotFound => 'Никого не найдено';
	@override String get blockedNote => 'Заблокированные не могут писать вам и звонить, не видят ваше время захода, фото, «О себе» и день рождения. Заблокировать можно и в профиле пользователя.';
	@override String get unblock => 'Разблокировать';
	@override String get unknownUser => 'Пользователь';
	@override String get blockUser => 'Заблокировать пользователя';
	@override String get blockUserPick => 'Выберите пользователя';
	@override String get blockUserEmpty => 'Пока некого заблокировать: начните чат или добавьте контакт';
}

// Path: cloudPassword
class _Translations$cloudPassword$ru extends Translations$cloudPassword$en {
	_Translations$cloudPassword$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Облачный пароль';
	@override String get description => 'Дополнительный пароль, будет запрашивается при входе с нового устройства. Укажите email чтобы восстановить доступ, если забудете пароль.';
	@override String get enterPasswordHint => 'Введите облачный пароль';
	@override String get unlockInfo => 'Включена двухэтапная авторизация. Ваш аккаунт защищён дополнительным паролем.';
	@override String get setupEmailHint => 'Укажите email, чтобы восстановить доступ, если забудете облачный пароль.';
	@override String get setupPasswordHint => 'Теперь задайте облачный пароль. Его спросят при входе на новом устройстве.';
	@override String get changePasswordHint => 'Введите новый облачный пароль.';
	@override String get enableButton => 'Включить';
	@override String get passwordPlaceholder => 'Облачный пароль';
	@override String get continueButton => 'Продолжить';
	@override String get next => 'Далее';
	@override String get forgotPassword => 'Забыли пароль?';
	@override String recoveryHint({required Object email}) => 'Мы отправили код восстановления на ${email}';
	@override String get recoveryEmailHint => 'Укажите email, привязанный к аккаунту. Если он совпадёт, мы отправим на него код восстановления.';
	@override String get codePlaceholder => 'Код из письма';
	@override String get newPasswordPlaceholder => 'Новый пароль';
	@override String get repeatPasswordPlaceholder => 'Повторите пароль';
	@override String get currentPasswordPlaceholder => 'Текущий пароль';
	@override String get resetPassword => 'Сбросить пароль';
	@override String get reset => 'Сбросить';
	@override String attemptsLeft({required Object count}) => 'Осталось попыток: ${count}';
	@override String attemptsLeftInline({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: 'осталось ${n} попытка',
		few: 'осталось ${n} попытки',
		many: 'осталось ${n} попыток',
	);
	@override String get setPassword => 'Установить пароль';
	@override String get newPasswordTitle => 'Новый пароль';
	@override String get newPasswordDescription => 'Задайте облачный пароль. Его запросят при входе с нового устройства.';
	@override String get changePassword => 'Изменить пароль';
	@override String get email => 'Email';
	@override String get emailPlaceholder => 'Email';
	@override String get emailNotSet => 'Не задан';
	@override String get emailCodeSent => 'Мы отправили код подтверждения на ваш email.';
	@override String get verifyEmail => 'Подтвердить email';
	@override String get disable => 'Отключить пароль';
	@override String get loadError => 'Не удалось загрузить настройки облачного пароля';
	@override String get retry => 'Повторить';
	@override String get emailRequired => 'Введите email';
	@override String get passwordRequired => 'Введите пароль';
	@override String get passwordTooShort => 'Пароль должен быть не короче 5 символов';
	@override String get codeRequired => 'Введите код';
	@override String get passwordsDoNotMatch => 'Пароли не совпадают';
	@override String get wrongPassword => 'Неверный пароль';
	@override String get tooManyAttempts => 'Слишком много попыток. Начните заново.';
	@override String get codeMismatch => 'Неверный код';
	@override String get notSet => 'Облачный пароль не установлен';
	@override String get invalidEmail => 'Некорректный email';
	@override String get sessionExpired => 'Сессия истекла. Начните заново.';
	@override String get handshakeExpired => 'Проверка пароля прервалась. Попробуйте ещё раз.';
	@override String get unlockRequired => 'Подтвердите облачный пароль ещё раз.';
	@override String get recoveryRequired => 'Сначала подтвердите код из письма.';
	@override String get invalidMessage => 'Не удалось проверить пароль. Попробуйте ещё раз.';
}

// Path: screenMyProfile
class _Translations$screenMyProfile$ru extends Translations$screenMyProfile$en {
	_Translations$screenMyProfile$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get myprofile => 'Мой профиль';
	@override String get firstName => 'Имя';
	@override String get lastName => 'Фамилия';
	@override String get aboutMe => 'О себе';
	@override String get tellUsAboutYourself => 'Расскажите о себе';
	@override String get add => 'Указать';
	@override String get birthDate => 'Дата рождения';
	@override String get username => 'Имя пользователя';
	@override String get validationFirstNameMaxLength => 'Должно содержать не более 25 символов';
	@override String get validationLastNameMaxLength => 'Должно содержать не более 25 символов';
	@override String get validationAboutMeMaxLength => 'Должно содержать не более 140 символов';
	@override String get cancel => _root.common.cancel;
	@override String get done => _root.common.done;
	@override String get edit => _root.common.edit;
	@override String get close => _root.common.close;
	@override String get error => _root.common.error;
	@override String get errorSavingProfile => 'Сохранение профиля';
	@override String get errorSavingAvatar => 'Сохранение аватара';
	@override String birthDayFormat({required Object date}) => '${date}';
	@override String get birthDayRemove => 'Удалить дату рождения';
	@override String get editPhoto => 'Изменить фото';
	@override String get emojiStatus => 'Эмодзи-статус';
	@override String get changeEmojiStatus => 'Сменить эмодзи-статус';
	@override String get setEmojiStatus => 'Установить статус';
	@override String get emojiStatusSearch => 'Поиск эмодзи';
	@override String get emojiStatusNotFound => 'Ничего не найдено';
	@override String get emojiStatusCategoryPopular => 'Популярные';
	@override String get emojiStatusCategorySmileys => 'Смайлы';
	@override String get emojiStatusCategoryPeople => 'Люди';
	@override String get emojiStatusCategoryAnimals => 'Животные и природа';
	@override String get emojiStatusCategoryFood => 'Еда и напитки';
	@override String get emojiStatusCategoryActivities => 'Активность';
	@override String get emojiStatusCategoryTravel => 'Путешествия';
	@override String get emojiStatusCategoryObjects => 'Предметы';
	@override String get emojiStatusCategorySymbols => 'Символы';
	@override String get removeEmojiStatus => 'Удалить статус';
	@override String get emojiStatusDuration => 'Срок действия';
	@override String get emojiStatusUnlimited => 'Без срока';
	@override String get emojiStatusHour => '1 час';
	@override String get emojiStatusFourHours => '4 часа';
	@override String get emojiStatusEightHours => '8 часов';
	@override String get emojiStatusDay => '1 день';
	@override String get doNotDisturb => 'Не беспокоить';
	@override String get doNotDisturbHint => 'До конца срока статуса не будут приходить уведомления и входящие звонки. Без срока действия уведомления не отключаются.';
	@override String emojiStatusUntil({required Object emoji, required Object until}) => '${emoji} (до ${until})';
	@override String get errorSavingStatus => 'Не удалось сохранить эмодзи-статус';
	@override String get emojiStatusInvalid => 'Выберите эмодзи и срок действия для режима «Не беспокоить»';
	@override String get takePhoto => 'Сделать фото';
	@override String get chooseFromGallery => 'Выбрать из галереи';
	@override String get chooseFile => 'Файл';
	@override String get pickDocument => 'Выбрать файл';
	@override String get pickDocumentHint => 'Документы, архивы и любые другие файлы';
	@override String get pickMediaAsFile => 'Фото или видео без сжатия';
	@override String get pickMediaAsFileHint => 'Отправятся файлом, в исходном качестве';
	@override String get chooseEmoji => 'Эмодзи';
	@override String get chooseLink => 'Ссылка';
	@override String get galleryEmpty => 'Нет фотографий';
	@override String get galleryAccessDenied => 'Нет доступа к фото';
	@override String get galleryOpenSettings => 'Открыть настройки';
	@override String get galleryManageAccess => 'Управлять доступом';
	@override String get galleryExportFailed => 'Не удалось получить файл из галереи. Проверьте сеть и попробуйте ещё раз.';
	@override String get mobilePhone => 'Номер телефона';
	@override String get number => 'Номер';
	@override String get copy => 'Скопировать';
	@override String get copied => 'Скопировано';
	@override String get usernameHint => 'имя пользователя';
	@override String get usernameDescription => 'Вы можете выбрать имя пользователя. Используйте 5–24 символа: строчные латинские буквы, цифры и подчёркивания';
	@override String get usernameInvalid => 'Имя пользователя должно содержать 5–24 символа:\nстрочные латинские буквы, цифры и подчёркивания';
	@override String get usernameTaken => 'Это имя пользователя уже занято';
	@override String get errorSavingUsername => 'Сохранение имени пользователя';
}

// Path: screenProfile
class _Translations$screenProfile$ru extends Translations$screenProfile$en {
	_Translations$screenProfile$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get copyLink => 'Скопировать ссылку';
	@override String get callIperon => 'Позвонить через Iperon';
	@override String get callCellular => 'Позвонить по сотовой связи';
	@override String get profile => 'Профиль';
	@override String get firstName => _root.screenMyProfile.firstName;
	@override String get lastName => _root.screenMyProfile.lastName;
	@override String get mobilePhone => _root.screenMyProfile.mobilePhone;
	@override String get username => _root.screenMyProfile.username;
	@override String get aboutMe => _root.screenMyProfile.aboutMe;
	@override String get birthDate => _root.screenMyProfile.birthDate;
	@override String age({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} год',
		few: '${n} года',
		many: '${n} лет',
		other: '${n} года',
	);
	@override String get copy => _root.screenMyProfile.copy;
	@override String get hideProfile => 'Скрыть профиль';
	@override String get block => 'Заблокировать';
	@override String get unblock => 'Разблокировать';
	@override String blockTitle({required Object name}) => 'Заблокировать ${name}?';
	@override String get blockMessage => 'Пользователь не сможет писать вам и звонить, не увидит ваше время захода, фото, «О себе» и день рождения. Сообщать ему об этом мы не будем.';
	@override String get blockedNote => 'Вы заблокировали этого пользователя';
}

// Path: screenHideProfile
class _Translations$screenHideProfile$ru extends Translations$screenHideProfile$en {
	_Translations$screenHideProfile$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Скрыть профиль';
	@override String get description => 'Собеседник исчезнет из ваших Контактов, Звонков и Чатов на этом устройстве. Чтобы снова показать его, введите в поиске «/код-фразу». Код-фраза хранится только в виде хеша и не покидает устройство.';
	@override String get phrasePlaceholder => 'Код-фраза';
	@override String get hideAction => 'Скрыть';
	@override String get resetAction => 'Сбросить код-фразу';
	@override String get errorEmptyPhrase => 'Введите код-фразу, чтобы скрыть профиль.';
}

// Path: screenContacts
class _Translations$screenContacts$ru extends Translations$screenContacts$en {
	_Translations$screenContacts$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Контакты';
	@override String get onIperon => 'В Iperon';
	@override String get onContacts => 'В контактах';
	@override String get cloudContacts => 'Облачные контакты';
	@override String get invite => 'Пригласить';
	@override String get inviteAction => 'Пригласить';
	@override String get search => 'Поиск';
	@override String get permissionTitle => 'Нужен доступ к контактам';
	@override String get permissionMessage => 'Разрешите доступ к контактам, чтобы найти друзей, которые уже в Iperon. Ваши номера сверяются приватно и не раскрываются серверу.';
	@override String get allowAccess => 'Разрешить доступ';
	@override String get openSettings => 'Открыть настройки';
	@override String get empty => 'Контакты не найдены';
	@override String get searchingBook => 'Ищем контакты в телефонной книге…';
	@override String get inviteMessage => 'Давай общаться в Iperon';
	@override String get statusOnline => 'в сети';
	@override String get statusLastSeenRecently => 'был(а) недавно';
	@override String statusLastSeen({required Object date}) => 'был(а) ${date}';
	@override String get addByNumber => 'Добавить по номеру';
	@override String get addContact => 'Добавить контакт';
	@override String get addByNumberHint => 'Номер телефона';
	@override String get addFirstName => 'Имя';
	@override String get addLastName => 'Фамилия';
	@override String get add => 'Добавить';
	@override String get addInvalidNumber => 'Неверный номер телефона';
	@override String get addFailed => 'Не удалось добавить контакт';
	@override String get validationCloudLimitReached => 'Достигнут лимит облачных контактов';
	@override String get addSyncHint => 'Контакт будет доступен на всех ваших устройствах';
	@override String get remove => 'Удалить';
	@override String get removeTitle => 'Удалить контакт?';
	@override String get removeMessage => 'Он больше не сможет вам звонить, если в настройках приватности не разрешены звонки от всех.';
	@override String get editContact => 'Изменить контакт';
	@override String get addToContacts => 'Добавить в контакты';
	@override String get removeContact => 'Удалить контакт';
	@override String get removeFailed => 'Не удалось удалить контакт';
}

// Path: screenCalls
class _Translations$screenCalls$ru extends Translations$screenCalls$en {
	_Translations$screenCalls$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get newCall => 'Новый звонок';
	@override String get clearHistory => 'Очистить историю звонков';
	@override String get groupAudio => 'Групповой аудиозвонок';
	@override String get groupVideo => 'Групповой видеозвонок';
	@override String get pickTitle => 'Кому позвонить';
	@override String pickSelected({required Object n, required Object max}) => 'Выбрано: ${n} из ${max}';
	@override String get pickCall => 'Позвонить';
	@override String get title => 'Звонки';
	@override String get empty => 'Здесь появятся ваши звонки';
	@override String get emptyMissed => 'Нет пропущенных звонков';
	@override String get comingSoon => 'Звонки появятся в следующем обновлении';
	@override String get permissionTitle => 'Нужен доступ к микрофону';
	@override String get permissionMessage => 'Разрешите доступ к микрофону, чтобы совершать и принимать звонки в Iperon.';
	@override String get notificationPermissionTitle => 'Включите уведомления о звонках';
	@override String get notificationPermissionMessage => 'Разрешите уведомления, чтобы видеть входящие звонки, даже когда Iperon свёрнут.';
	@override String get permissionsTitle => 'Настройка звонков';
	@override String get permissionsMessage => 'Разрешите доступ к микрофону и уведомлениям, чтобы совершать звонки и видеть входящие в Iperon.';
	@override String get pipPermissionTitle => 'Мини-окно во время звонка';
	@override String get pipPermissionMessage => 'Разрешите «Картинку в картинке», чтобы видеозвонок продолжался в маленьком окне поверх экрана, когда вы сворачиваете Iperon.';
	@override String get allowAccess => 'Разрешить доступ';
	@override String get openSettings => 'Открыть настройки';
	@override String get search => 'Поиск';
	@override String get filterAll => 'Все';
	@override String get filterMissed => 'Пропущенные';
	@override String get incoming => 'Входящий';
	@override String get outgoing => 'Исходящий';
	@override String get missed => 'Пропущенный';
	@override String get cancelled => 'Отменённый';
	@override String durationSec({required Object s}) => '${s} сек';
	@override String durationMin({required Object m}) => '${m} мин';
	@override String durationHour({required Object h}) => '${h} час';
	@override String durationHourMin({required Object h, required Object m}) => '${h} час ${m} мин';
	@override String get unknown => 'Неизвестный';
	@override String get delete => 'Удалить';
	@override String get clear => 'Очистить';
	@override String get clearTitle => 'Очистить историю звонков?';
	@override String get clearMessage => 'Все записи о звонках будут удалены. Это действие необратимо.';
}

// Path: screenAuth
class _Translations$screenAuth$ru extends Translations$screenAuth$en {
	_Translations$screenAuth$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get enterYourMobilePhoneNumber => 'Введите номер мобильного телефона';
	@override String get currentlyWeOnlySupportPhoneNumbersFromRussianMobileOperators => 'Сейчас мы поддерживаем только номера российских мобильных операторов';
	@override String get insertDebugPhone => 'Вставить тестовый номер';
	@override String get callForFree => 'Позвонить бесплатно';
	@override String weAreExpectingYourCallWithin({required Object duration}) => 'Мы ждём вашего звонка в течение ${duration}';
	@override String get signInWith => 'Войти через';
	@override String get signInWithVk => 'Войти через VK ID';
	@override String get kContinue => _root.common.kContinue;
	@override String get invalidPhoneNumber => 'Неверный номер телефона';
}

// Path: screenAuthModerationApplicationStore
class _Translations$screenAuthModerationApplicationStore$ru extends Translations$screenAuthModerationApplicationStore$en {
	_Translations$screenAuthModerationApplicationStore$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get verificationCodeMismatch => 'Неверный код подтверждения';
	@override String get moderationApplicationStoreSessionNotFound => 'Сессия не найдена';
	@override String get invalidPublicSharedKey => 'Неверный публичный общий ключ';
	@override String get invalidPublicSaltKey => 'Неверный публичный ключ соли';
	@override String get enterTheCode => 'Введите код';
	@override String sentConfirmationCodeToNumber({required Object phoneNumber}) => 'Мы отправили код подтверждения на номер ${phoneNumber}';
	@override String get signatureVerificationFailed => 'Не удалось проверить подпись';
	@override String get serverKeyMismatch => 'Не удалось подтвердить подлинность сервера. Возможно, соединение перехватывается — попробуйте другую сеть.';
}

// Path: screenAuthCallpasswordConfirmation
class _Translations$screenAuthCallpasswordConfirmation$ru extends Translations$screenAuthCallpasswordConfirmation$en {
	_Translations$screenAuthCallpasswordConfirmation$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String weAreExpectingYourCallWithin({required Object duration}) => 'Мы ждём вашего звонка в течение ${duration}';
	@override String confirmYourNumberDetail({required Object confirmationPhoneNumberRu}) => 'Позвоните на номер ${confirmationPhoneNumberRu} с указанного вами номера телефона и дождитесь сброса вызова.';
	@override String get callForFree => 'Позвонить бесплатно';
	@override String get signatureVerificationFailed => 'Не удалось проверить подпись';
	@override String get serverKeyMismatch => 'Не удалось подтвердить подлинность сервера. Возможно, соединение перехватывается — попробуйте другую сеть.';
}

// Path: inAppNotice
class _Translations$inAppNotice$ru extends Translations$inAppNotice$en {
	_Translations$inAppNotice$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get appName => 'Iperon';
	@override String get newMessage => 'Новое сообщение';
}

// Path: grpcError
class _Translations$grpcError$ru extends Translations$grpcError$en {
	_Translations$grpcError$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get errorConnectingServer => 'Ошибка подключения к серверу';
	@override String get unauthenticated => 'Неавторизован';
	@override String get unableConnectServer => 'Не удалось подключиться к серверу';
	@override String get internalServerError => 'Внутренняя ошибка сервера';
	@override String get unknownError => 'Unknown error';
	@override String get accountAlreadyAdded => 'Этот аккаунт уже добавлен на устройство';
}

// Path: dateTime
class _Translations$dateTime$ru extends Translations$dateTime$en {
	_Translations$dateTime$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String relativeDateTimeToday({required Object time}) => 'сегодня в ${time}';
	@override String relativeDateTimeYesterday({required Object time}) => 'вчера в ${time}';
	@override String relativeDateTimeOther({required Object date, required Object time}) => '${date} в ${time}';
}

// Path: screenCall
class _Translations$screenCall$ru extends Translations$screenCall$en {
	_Translations$screenCall$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get addParticipant => 'Добавить участника';
	@override String get addParticipantEmpty => 'Некого добавить';
	@override String inviteDeclined({required Object name}) => '${name}: звонок отклонён';
	@override String inviteBusy({required Object name}) => '${name}: занято';
	@override String inviteNoAnswer({required Object name}) => '${name}: нет ответа';
	@override String get inviteSomeone => 'Приглашённый';
	@override String get groupInvite => 'Групповой звонок';
	@override String groupCallTitle({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} участник',
		few: '${n} участника',
		many: '${n} участников',
		other: '${n} участника',
	);
	@override String get you => 'Вы';
	@override String get inviteRinging => 'звонит…';
	@override String get fullTitle => 'Звонок заполнен';
	@override String get fullMessage => 'В звонке может быть не больше 8 участников.';
	@override String get title => 'Звонок';
	@override String get returnToCall => 'Коснитесь, чтобы вернуться к звонку';
	@override String get collapseCard => 'Свернуть';
	@override String get bannerRinging => 'Вызов';
	@override String get bannerActive => 'Идёт разговор';
	@override String get bannerLocalOnHold => 'Вы на другой линии';
	@override String get bannerOnHold => 'Собеседник на другой линии';
	@override String get bannerReconnecting => 'Переподключение…';
	@override String get incomingAudio => 'Входящий звонок';
	@override String get incomingVideo => 'Входящий видеозвонок';
	@override String get calling => 'Вызов…';
	@override String get connecting => 'Соединение…';
	@override String connectingAttempt({required Object n, required Object total}) => 'Соединение… · попытка ${n}/${total}';
	@override String get talking => 'Идёт разговор';
	@override String get endedRejected => 'Звонок отклонён';
	@override String get endedFailed => 'Не удалось соединиться';
	@override String get endedBusy => 'Занято';
	@override String get endedNotAllowed => 'Нельзя позвонить этому пользователю';
	@override String get notAllowedTitle => 'Звонок недоступен';
	@override String get notAllowedMessage => 'Этот пользователь принимает звонки только от своих контактов. Чтобы вы могли позвонить, он должен добавить вас в контакты.';
	@override String get endedCallsDisabled => 'Пользователь не принимает звонки';
	@override String get callsDisabledTitle => 'Пользователь не принимает звонки';
	@override String get callsDisabledMessage => 'Входящие звонки выключены на всех устройствах этого пользователя.';
	@override String get deviceBusyTitle => 'Вы уже в звонке';
	@override String get deviceBusyMessage => 'Телефон занят другим звонком. Завершите текущий звонок, чтобы позвонить.';
	@override String get endedNoConnection => 'Нет соединения с интернетом';
	@override String get endedUnavailable => 'Абонент недоступен';
	@override String get endedConnectionLost => 'Связь прервалась';
	@override String get endedPeerNotJoined => 'Собеседник не подключился';
	@override String get endedAnsweredElsewhere => 'Принято на другом устройстве';
	@override String get ended => 'Звонок завершён';
	@override String get decline => 'Отклонить';
	@override String get accept => 'Принять';
	@override String get hangup => 'Завершить';
	@override String get micOn => 'Вкл. звук';
	@override String get micOff => 'Выкл. звук';
	@override String get speakerOn => 'Вкл. динамик';
	@override String get speakerOff => 'Выкл. динамик';
	@override String get audioOutput => 'Динамик';
	@override String get audioOutputTitle => 'Вывод звука';
	@override String get routeEarpiece => 'Телефон';
	@override String get routeSpeaker => 'Динамик';
	@override String get routeWiredHeadset => 'Наушники';
	@override String get routeBluetooth => 'Bluetooth';
	@override String get routeHearingAid => 'Слуховой аппарат';
	@override String get routeCar => 'Автомобиль';
	@override String get routeUnknown => 'Другое';
	@override String get routeUnavailable => 'Нет доступных аудиовыходов';
	@override String get cameraOn => 'Вкл. камеру';
	@override String get cameraOff => 'Выкл. камеру';
	@override String get startVideo => 'Видео';
	@override String get switchCamera => 'Сменить камеру';
	@override String get qualityPoor => 'Слабый сигнал';
	@override String get qualityGood => 'Хорошее соединение';
	@override String get qualityExcellent => 'Отличное соединение';
	@override String get localOnHold => 'Вы на другой линии — собеседник вас не слышит';
	@override String get remoteMicMuted => 'Микрофон собеседника выключен';
	@override String get remoteOnHold => 'Собеседник на другой линии';
	@override String get reconnecting => 'Переподключение…';
	@override String get remoteReconnecting => 'Собеседник переподключается…';
	@override String get encrypted => 'Сквозное шифрование';
	@override String get notEncrypted => 'Без сквозного шифрования';
	@override String get verifyEmoji => 'Сверьте эмодзи с собеседником';
	@override String get sharingPickTitle => 'Что показать?';
	@override String get sharingPickScreens => 'Экраны';
	@override String get sharingPickWindows => 'Окна';
	@override String sharingPickShare({required Object name}) => 'Показать «${name}»';
	@override String get sharingPermissionTitle => 'Нет разрешения на запись экрана';
	@override String get sharingPermissionHint => 'Разрешите запись экрана в Системных настройках → Конфиденциальность и защита → Запись экрана. После разрешения macOS попросит перезапустить Iperon.';
	@override String get sharingPermissionSettings => 'Открыть настройки';
	@override String get sharingRestartHint => 'Разрешение на запись экрана получено. Перезапустите Iperon, чтобы показывать экран в звонке.';
	@override String get sharingNoSourcesTitle => 'Не удалось получить список экранов и окон';
	@override String get sharingNoSourcesHint => 'Попробуйте ещё раз. Не поможет — перезапустите Iperon.';
	@override String get sharingFailed => 'Не удалось начать демонстрацию экрана';
	@override String get sharingScreenTitle => 'Демонстрация экрана';
	@override String get more => 'Ещё';
	@override String get shareScreen => 'Поделиться экраном';
	@override String get sharingCancel => 'Отменить';
	@override String get stopSharing => 'Прекратить демонстрацию';
	@override String get sharingScreen => 'Вы демонстрируете экран';
	@override String peerSharingScreen({required Object name}) => '${name} демонстрирует экран';
}

// Path: passkey
class _Translations$passkey$ru extends Translations$passkey$en {
	_Translations$passkey$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ключи доступа';
	@override String get description => 'Ключи доступа надёжно хранятся в вашем менеджере паролей.';
	@override String get add => 'Добавить ключ';
	@override String get genericName => 'Ключ доступа';
	@override String created({required Object date}) => 'Добавлен ${date}';
	@override String lastUsed({required Object date}) => 'Вход ${date}';
	@override String get alreadyOnThisDevice => 'На этом устройстве уже есть ключ доступа для этого аккаунта. Добавьте ключ на другом устройстве или в другом менеджере паролей.';
	@override String get delete => 'Удалить';
	@override String get deleteConfirmTitle => 'Удалить ключ доступа?';
	@override String get deleteConfirmMessage => 'Войти с помощью этого ключа больше не получится.';
	@override String get loadError => 'Не удалось загрузить ключи';
	@override String get retry => 'Повторить';
	@override String get verificationFailed => 'Не удалось проверить ключ. Попробуйте ещё раз.';
	@override String get ceremonyExpired => 'Срок запроса истёк. Попробуйте ещё раз.';
	@override String get unknownCredential => 'Этот ключ не распознан.';
	@override String get alreadyRegistered => 'Этот ключ уже зарегистрирован.';
	@override String get notFound => 'Ключ не найден.';
}

// Path: yandex
class _Translations$yandex$ru extends Translations$yandex$en {
	_Translations$yandex$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get failed => 'Не удалось войти через Яндекс. Попробуйте ещё раз.';
	@override String get invalidToken => 'Не удалось подтвердить вход через Яндекс. Попробуйте ещё раз.';
	@override String get phoneMissing => 'К аккаунту Яндекс ID не привязан номер телефона. Добавьте его в Яндекс ID или войдите по номеру.';
	@override String get invalidPhone => 'Номер телефона в Яндекс ID не подходит для входа. Войдите по номеру.';
	@override String get unavailable => 'Яндекс ID сейчас недоступен. Попробуйте позже.';
}

// Path: vk
class _Translations$vk$ru extends Translations$vk$en {
	_Translations$vk$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get failed => 'Не удалось войти через VK ID. Попробуйте ещё раз.';
	@override String get invalidToken => 'Не удалось подтвердить вход через VK ID. Попробуйте ещё раз.';
	@override String get phoneMissing => 'VK ID не передал номер телефона аккаунта. Войдите по номеру телефона.';
	@override String get invalidPhone => 'Номер телефона в VK ID не подходит для входа. Войдите по номеру.';
	@override String get unavailable => 'VK ID сейчас недоступен. Попробуйте позже.';
}

// Path: chatAction
class _Translations$chatAction$ru extends Translations$chatAction$en {
	_Translations$chatAction$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String createdYou({required Object title}) => 'Вы создали группу «${title}»';
	@override String created({required Object name, required Object title}) => '${name} создал(а) группу «${title}»';
	@override String addedYou({required Object names}) => 'Вы добавили ${names}';
	@override String added({required Object name, required Object names}) => '${name} добавил(а) ${names}';
	@override String get joinedYou => 'Вы вступили в группу';
	@override String joined({required Object name}) => '${name} вступил(а) в группу';
	@override String get leftYou => 'Вы вышли из группы';
	@override String left({required Object name}) => '${name} вышел(а) из группы';
	@override String removedYou({required Object names}) => 'Вы исключили ${names}';
	@override String removed({required Object name, required Object names}) => '${name} исключил(а) ${names}';
	@override String titleYou({required Object title}) => 'Вы изменили название группы на «${title}»';
	@override String title({required Object name, required Object title}) => '${name} изменил(а) название группы на «${title}»';
	@override String get photoYou => 'Вы изменили фото группы';
	@override String photo({required Object name}) => '${name} изменил(а) фото группы';
	@override String get photoRemovedYou => 'Вы удалили фото группы';
	@override String photoRemoved({required Object name}) => '${name} удалил(а) фото группы';
	@override String get youObject => 'вас';
	@override String get restrictedTitle => 'Не все добавлены';
	@override String restricted({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${count} человек не добавлен: его настройки приватности не разрешают добавлять в группы и каналы.',
		few: '${count} человека не добавлены: их настройки приватности не разрешают добавлять в группы и каналы.',
		many: '${count} человек не добавлены: их настройки приватности не разрешают добавлять в группы и каналы.',
		other: '${count} человека не добавлены: их настройки приватности не разрешают добавлять в группы и каналы.',
	);
	@override String get deleteGroupMessage => 'Группа удалится у всех участников.';
	@override String get deleteChannelMessage => 'Канал удалится у всех подписчиков.';
	@override String get failed => 'Не удалось выполнить действие. Попробуйте ещё раз.';
	@override String get titleInvalid => 'Название группы — от 1 до 128 символов.';
	@override String get groupsDisabled => 'Группы сейчас недоступны.';
	@override String get channelsDisabled => 'Каналы сейчас недоступны.';
	@override String channelCreated({required Object title}) => 'Канал «${title}» создан';
	@override String channelTitle({required Object title}) => 'Название канала изменено на «${title}»';
	@override String get channelPhoto => 'Фото канала изменено';
	@override String get channelPhotoRemoved => 'Фото канала удалено';
	@override String ownerYou({required Object names}) => 'Вы передали владение группой: ${names}';
	@override String owner({required Object name, required Object names}) => '${name} передал(а) владение группой: ${names}';
	@override String get rightsTooWide => 'Нельзя выдать права, которых нет у вас.';
	@override String get rankInvalid => 'Звание — не длиннее 16 символов.';
	@override String get membersLimit => 'В группе уже максимальное число участников.';
	@override String get chatWriteForbidden => 'В этой группе вы можете только читать.';
	@override String get chatBlocked => 'Чат заблокирован модерацией за нарушение правил.';
	@override String get passwordInvalid => 'Неверный облачный пароль.';
	@override String get permissionDenied => 'Недостаточно прав для этого действия.';
	@override String get banned => 'Вы заблокированы в этой группе.';
	@override String get groupsLimit => 'Вы уже состоите в максимальном числе групп.';
	@override String get linkInvalid => 'Ссылка недействительна или устарела.';
	@override String get linksLimit => 'Достигнут предел ссылок-приглашений.';
	@override String get usernameTaken => 'Эта ссылка уже занята.';
	@override String get usernameInvalid => 'Ссылка — от 5 до 24 символов: латиница, цифры и «_».';
	@override String get newcomerRestricted => 'Вы недавно вступили в группу: пока можно отправлять только текст без ссылок и медиа.';
	@override String get slowModeWait => 'В группе включён медленный режим — сообщение отправится, когда закончится ожидание.';
	@override String get pollClosed => 'Опрос уже завершён.';
	@override String get pollForward => 'Опрос нельзя переслать.';
	@override String get mediaInvalid => 'Не удалось изменить вложения: такое сочетание или вид вложений в этом сообщении недопустим.';
	@override String get reactionsLimit => 'Под этим постом уже набран максимум разных реакций. Можно поставить только ту, что уже есть.';
	@override String get subscribeRequired => 'Подпишитесь на канал, чтобы ставить реакции и голосовать в опросах.';
	@override String get commentsDisabled => 'Комментарии к этому посту выключены.';
	@override String get commentsClosed => 'Комментарии к этому посту закрыты — их можно только читать.';
	@override String get commentsSubscribersOnly => 'Комментировать могут только подписчики канала.';
	@override String commentsTooNew({required Object time}) => 'Вы недавно подписались на канал — комментировать можно с ${time}.';
}

// Path: chatTtl
class _Translations$chatTtl$ru extends Translations$chatTtl$en {
	_Translations$chatTtl$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Автоудаление';
	@override String get titleLong => 'Автоудаление сообщений';
	@override String get off => 'Выкл';
	@override String get turnOff => 'Выключить';
	@override String get other => 'Другое…';
	@override String get customTitle => 'Удалять через';
	@override String get done => 'Готово';
	@override String days({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} день',
		few: '${n} дня',
		many: '${n} дней',
		other: '${n} дня',
	);
	@override String weeks({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} неделя',
		few: '${n} недели',
		many: '${n} недель',
		other: '${n} недели',
	);
	@override String months({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} месяц',
		few: '${n} месяца',
		many: '${n} месяцев',
		other: '${n} месяца',
	);
	@override String years({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} год',
		few: '${n} года',
		many: '${n} лет',
		other: '${n} года',
	);
	@override String get chatFooter => 'Новые сообщения в этом чате будут удаляться у вас и у собеседника через выбранное время после отправки.';
	@override String get defaultFooter => 'В чатах, которые вы начинаете, новые сообщения будут удаляться через выбранное время после отправки. Существующие чаты не меняются.';
	@override String serviceYou({required Object period}) => 'Вы включили автоудаление сообщений: ${period}';
	@override String get serviceYouOff => 'Вы выключили автоудаление сообщений';
	@override String service({required Object name, required Object period}) => '${name} включил(а) автоудаление сообщений: ${period}';
	@override String serviceOff({required Object name}) => '${name} выключил(а) автоудаление сообщений';
	@override String get restricted => 'Собеседник ограничил, кто может ему писать, — изменить автоудаление нельзя.';
}

// Path: chatNoForwards
class _Translations$chatNoForwards$ru extends Translations$chatNoForwards$en {
	_Translations$chatNoForwards$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get disable => 'Запретить копирование';
	@override String get allow => 'Разрешить копирование';
	@override String get requestAllow => 'Попросить разрешить копирование';
	@override String get serviceYouOn => 'Вы запретили копирование и пересылку в этом чате';
	@override String get serviceYouOff => 'Вы разрешили копирование и пересылку в этом чате';
	@override String serviceOn({required Object name}) => '${name} запретил(а) копирование и пересылку в этом чате';
	@override String serviceOff({required Object name}) => '${name} разрешил(а) копирование и пересылку в этом чате';
	@override String get serviceYouRefused => 'Вы отклонили запрос разрешить копирование';
	@override String serviceRefused({required Object name}) => '${name} отклонил(а) запрос разрешить копирование';
	@override String get requestYou => 'Вы попросили разрешить копирование и пересылку';
	@override String request({required Object name}) => '${name} просит разрешить копирование и пересылку';
	@override String get accept => 'Разрешить';
	@override String get refuse => 'Отклонить';
	@override String get requestExpired => 'Запрос уже неактуален.';
	@override String get restricted => 'Копирование и пересылка в этом чате запрещены.';
}

// Path: secretChat
class _Translations$secretChat$ru extends Translations$secretChat$en {
	_Translations$secretChat$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get start => 'Начать секретный чат';
	@override String get title => 'Секретный чат';
	@override String waitingFor({required Object name}) => 'Ожидание, пока ${name} появится в сети…';
	@override String get waitingShort => 'Ожидание собеседника…';
	@override String get created => 'Секретный чат создан';
	@override String get closed => 'Секретный чат закрыт';
	@override String get closedHint => 'Новые сообщения сюда больше не придут. Переписка осталась только на этом устройстве.';
	@override String get deleteChatShort => 'Удалить чат';
	@override String get deleteClosedConfirm => 'Переписка будет удалена с этого устройства.';
	@override String get intro => 'Сообщения в этом чате защищены сквозным шифрованием: их видите только вы и собеседник, сервер прочитать их не может. Чат есть только на этом устройстве — на других ваших устройствах его нет, и он не сохраняется в облаке.';
	@override String get inputPlaceholder => 'Секретное сообщение';
	@override String get encryptionKey => 'Ключ шифрования';
	@override String keyDescription({required Object name}) => 'Если эти эмодзи совпадают с теми, что видит ${name}, ваш чат защищён сквозным шифрованием на 100%. Сверьте их лично или во время звонка.';
	@override String get keyNotReady => 'Ключ появится, когда собеседник подключится.';
	@override String get delete => 'Удалить секретный чат';
	@override String get deleteConfirm => 'Чат будет закрыт и удалён у вас и у собеседника.';
	@override String get deleteMessage => 'Удалить у обоих';
	@override String get copy => 'Копировать';
	@override String get sendFailed => 'Сообщение не отправлено: чат ещё не готов.';
	@override String get errorPremiumRequired => 'Секретные чаты доступны в Premium.';
	@override String get errorPeerUnsupported => 'У собеседника нет устройства с поддержкой секретных чатов. Попросите его обновить приложение.';
	@override String get errorPeerDeclined => 'Собеседник не принимает новые секретные чаты.';
	@override String get errorDisabled => 'Секретные чаты сейчас недоступны.';
	@override String get errorFrozen => 'Секретные чаты временно приостановлены.';
	@override String get errorPrivacyRestricted => 'Собеседник ограничил, кто может ему писать.';
	@override String get errorFlood => 'Слишком много запросов. Попробуйте позже.';
	@override String get errorGeneric => 'Не удалось начать секретный чат.';
	@override String get ttl => 'Таймер самоуничтожения';
	@override String get ttlOff => 'Выкл';
	@override String ttlShortDays({required Object n}) => '${n} д';
	@override String ttlShortHours({required Object n}) => '${n} ч';
	@override String get ttlFooter => 'Новые сообщения будут удаляться у вас и у собеседника через выбранное время после того, как их прочитают.';
	@override String ttlSeconds({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} секунда',
		few: '${n} секунды',
		many: '${n} секунд',
		other: '${n} секунды',
	);
	@override String ttlMinutes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} минута',
		few: '${n} минуты',
		many: '${n} минут',
		other: '${n} минуты',
	);
	@override String ttlHours({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} час',
		few: '${n} часа',
		many: '${n} часов',
		other: '${n} часа',
	);
	@override String ttlDays({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} день',
		few: '${n} дня',
		many: '${n} дней',
		other: '${n} дня',
	);
	@override String ttlWeeks({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} неделя',
		few: '${n} недели',
		many: '${n} недель',
		other: '${n} недели',
	);
	@override String ttlServiceYou({required Object period}) => 'Вы установили таймер самоуничтожения: ${period}';
	@override String get ttlServiceYouOff => 'Вы выключили таймер самоуничтожения';
	@override String ttlService({required Object name, required Object period}) => '${name} установил(а) таймер самоуничтожения: ${period}';
	@override String ttlServiceOff({required Object name}) => '${name} выключил(а) таймер самоуничтожения';
	@override String get screenshotYou => 'Вы сделали скриншот';
	@override String screenshot({required Object name}) => '${name} сделал(а) скриншот';
}

// Path: systemNotice
class _Translations$systemNotice$ru extends Translations$systemNotice$en {
	_Translations$systemNotice$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get subtitle => 'Служебные уведомления';
	@override String get newLoginTitle => 'Новый вход в аккаунт';
	@override String get newLogin => 'В ваш аккаунт вошли с нового устройства.';
	@override String device({required Object value}) => 'Устройство: ${value}';
	@override String app({required Object value}) => 'Приложение: Iperon ${value}';
	@override String location({required Object value}) => 'Место: ${value}';
	@override String ip({required Object value}) => 'IP-адрес: ${value}';
	@override String method({required Object value}) => 'Способ входа: ${value}';
	@override String get methodCallPassword => 'звонок';
	@override String get methodSms => 'SMS';
	@override String get methodPasskey => 'ключ доступа';
	@override String get methodYandex => 'Яндекс ID';
	@override String get methodVk => 'VK ID';
	@override String get notMeHint => 'Если это были не вы, нажмите «Это не я», чтобы завершить сеанс, и включите облачный пароль.';
	@override String get cloudPasswordSetTitle => 'Облачный пароль включён';
	@override String get cloudPasswordSet => 'Теперь для входа в аккаунт на новом устройстве нужен облачный пароль.';
	@override String get cloudPasswordChangedTitle => 'Облачный пароль изменён';
	@override String get cloudPasswordChanged => 'Облачный пароль вашего аккаунта изменён.';
	@override String get cloudPasswordDisabledTitle => 'Облачный пароль выключен';
	@override String get cloudPasswordDisabled => 'Двухэтапная проверка выключена: для входа облачный пароль больше не нужен.';
	@override String get cloudPasswordResetTitle => 'Облачный пароль сброшен';
	@override String get cloudPasswordReset => 'Облачный пароль сброшен по коду из письма и задан заново.';
	@override String get cloudPasswordWrongTitle => 'Неудачная попытка входа';
	@override String get cloudPasswordWrong => 'Кто-то подтвердил вход в ваш аккаунт, но ввёл неверный облачный пароль. Вход не выполнен.';
	@override String get cloudPasswordWrongHint => 'Если это были не вы, значит, кто-то знает код входа. Не сообщайте его никому и не отключайте облачный пароль.';
	@override String get recoveryEmailSetTitle => 'Почта для восстановления подтверждена';
	@override String recoveryEmailSet({required Object email}) => 'Сбросить облачный пароль теперь можно через ${email}.';
	@override String get recoveryEmailSetNoEmail => 'Сбросить облачный пароль теперь можно через почту.';
	@override String get passkeyAddedTitle => 'Добавлен ключ доступа';
	@override String passkeyAdded({required Object label}) => 'К аккаунту добавлен ключ доступа «${label}»: с ним можно входить без звонка.';
	@override String get passkeyAddedNoLabel => 'К аккаунту добавлен ключ доступа: с ним можно входить без звонка.';
	@override String get passkeyRemovedTitle => 'Ключ доступа удалён';
	@override String get passkeyRemoved => 'Ключ доступа удалён из аккаунта.';
	@override String get unknown => 'Служебное уведомление. Обновите приложение, чтобы его прочитать.';
	@override String get devices => 'Устройства';
	@override String get notMe => 'Это не я';
	@override String get notMeTitle => 'Завершить этот сеанс?';
	@override String notMeMessage({required Object device}) => 'Устройство «${device}» выйдет из вашего аккаунта.';
	@override String get notMeMessageUnknown => 'Это устройство выйдет из вашего аккаунта.';
	@override String get terminate => 'Завершить';
	@override String get terminatedTitle => 'Сеанс завершён';
	@override String get terminatedMessage => 'Включите облачный пароль: с ним никто не войдёт в аккаунт на новом устройстве, даже зная код входа.';
	@override String get enableCloudPassword => 'Включить облачный пароль';
	@override String get later => 'Позже';
	@override String get terminateFailed => 'Не удалось завершить сеанс. Попробуйте ещё раз.';
}

// Path: authQr
class _Translations$authQr$ru extends Translations$authQr$en {
	_Translations$authQr$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Вход в Iperon';
	@override String get step1 => 'Откройте Iperon на телефоне';
	@override String get step2 => 'Перейдите в Настройки → Устройства → Подключить устройство';
	@override String get step3 => 'Наведите камеру телефона на этот QR-код';
	@override String get completing => 'Входим…';
	@override String get retry => 'Повторить';
	@override String get phoneLogin => 'Войти по номеру (debug)';
}

// Path: deviceLink
class _Translations$deviceLink$ru extends Translations$deviceLink$en {
	_Translations$deviceLink$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get linkDevice => 'Подключить устройство';
	@override String get hint => 'Откройте Iperon на компьютере и наведите камеру на QR-код';
	@override String get confirmTitle => 'Войти на этом устройстве?';
	@override String get confirmMessage => 'Подтверждайте, только если это ваш компьютер и вы сами открыли на нём Iperon.';
	@override String get confirm => 'Войти';
	@override String get linked => 'Устройство подключено';
	@override String get invalidCode => 'Это не QR-код входа в Iperon';
	@override String get cameraDenied => 'Нет доступа к камере. Разрешите его в настройках.';
}

// Path: qrLogin
class _Translations$qrLogin$ru extends Translations$qrLogin$en {
	_Translations$qrLogin$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get expired => 'QR-код устарел — отсканируйте новый на компьютере';
}

// Path: auth
class _Translations$auth$ru extends Translations$auth$en {
	_Translations$auth$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get accountBlocked => 'Аккаунт заблокирован';
}

// Path: appUpdate
class _Translations$appUpdate$ru extends Translations$appUpdate$en {
	_Translations$appUpdate$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Обновите приложение';
	@override String get text => 'Эта версия Iperon устарела и больше не поддерживается. Установите новую, чтобы продолжить.';
	@override String get button => 'Обновить';
	@override String version({required Object current, required Object minimal}) => 'Установлена ${current}, нужна ${minimal} или новее.';
	@override String bannerTitle({required Object version}) => 'Доступна версия ${version}';
	@override String get bannerText => 'Установите новую версию Iperon — с исправлениями и новыми возможностями.';
	@override String downloading({required Object percent}) => 'Загрузка обновления… ${percent} %';
	@override String get mobileTitle => 'Загрузить по мобильной сети?';
	@override String mobileText({required Object size}) => 'Обновление весит около ${size} МБ. Можно подождать Wi-Fi.';
	@override String get mobileDownload => 'Загрузить';
	@override String get permissionTitle => 'Разрешите установку обновлений';
	@override String get permissionText => 'Чтобы обновлять Iperon прямо из приложения, Android попросит разрешение. В настройках включите «Разрешить установку из этого источника» и вернитесь назад.';
	@override String get failed => 'Не удалось установить обновление';
	@override String get openInBrowser => 'В браузере';
}

// Path: screenAuthBlocked
class _Translations$screenAuthBlocked$ru extends Translations$screenAuthBlocked$en {
	_Translations$screenAuthBlocked$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Аккаунт заблокирован';
	@override String get text => 'Войти в этот аккаунт сейчас нельзя: он заблокирован за нарушение правил Iperon.';
	@override String reason({required Object reason}) => 'Причина: ${reason}';
	@override String until({required Object date}) => 'Блокировка действует до ${date}.';
	@override String get forever => 'Блокировка бессрочная.';
	@override String get support => 'Если вы считаете, что это ошибка, напишите в поддержку:';
	@override String get back => 'Назад';
	@override late final _Translations$screenAuthBlocked$reasons$ru reasons = _Translations$screenAuthBlocked$reasons$ru._(_root);
}

// Path: report
class _Translations$report$ru extends Translations$report$en {
	_Translations$report$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Пожаловаться';
	@override String get question => 'Что не так? Модераторы увидят причину и комментарий, нарушитель не узнает, кто пожаловался.';
	@override String get comment => 'Комментарий (необязательно)';
	@override String get send => 'Отправить';
	@override String get thanks => 'Спасибо! Модераторы рассмотрят жалобу.';
	@override String get offline => 'Нет соединения — жалоба не отправлена.';
	@override String get flood => 'Слишком много жалоб подряд. Попробуйте позже.';
	@override String get failed => 'Не удалось отправить жалобу. Попробуйте ещё раз.';
	@override late final _Translations$report$reasons$ru reasons = _Translations$report$reasons$ru._(_root);
}

// Path: accountDeletion
class _Translations$accountDeletion$ru extends Translations$accountDeletion$en {
	_Translations$accountDeletion$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Удаление аккаунта';
	@override String get autoDeleteTitle => 'Удалить аккаунт, если я не захожу';
	@override String get autoDeleteShortTitle => 'Удалить аккаунт, через';
	@override String get autoDeleteDescription => 'Если вы не будете заходить в Iperon в течение выбранного периода, аккаунт и его личные данные будут удалены. Сообщения останутся у собеседников.';
	@override String months({required Object count}) => '${count} мес.';
	@override String get warning => 'Аккаунт будет удалён через 7 дней. До начала удаления его можно отменить. Профиль, контакты, настройки, облачный пароль и секретные чаты будут удалены. Сообщения в обычных чатах останутся у собеседников.';
	@override String get phonePlaceholder => 'Полный номер телефона';
	@override String get passwordPlaceholder => 'Облачный пароль (если установлен)';
	@override String get confirm => 'Удалить аккаунт через 7 дней';
	@override String get cancel => 'Отменить удаление аккаунта';
	@override String scheduled({required Object date, required Object remaining}) => 'Удаление аккаунта запланировано на ${date} (${remaining}).';
	@override String remaining({required Object parts}) => 'осталось ${parts}';
	@override String remainingDays({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} день',
		few: '${n} дня',
		many: '${n} дней',
		other: '${n} дня',
	);
	@override String remainingHours({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} час',
		few: '${n} часа',
		many: '${n} часов',
		other: '${n} часа',
	);
	@override String remainingMinutes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} минута',
		few: '${n} минуты',
		many: '${n} минут',
		other: '${n} минуты',
	);
	@override String get requestError => 'Не удалось выполнить операцию. Проверьте сеть и облачный пароль.';
	@override String get keep => 'Оставить аккаунт';
	@override String scheduledNotice({required Object date}) => 'Удаление аккаунта запланировано на ${date}. До начала очистки его можно отменить.';
	@override String get cancelledNotice => 'Удаление аккаунта отменено.';
	@override String autoWarningNotice({required Object date}) => 'Аккаунт будет удалён из-за неактивности ${date}.';
	@override String autoExtendedNotice({required Object date}) => 'Срок автоудаления аккаунта перенесён на ${date}.';
	@override String get deletedAccount => 'Удалённый аккаунт';
}

// Path: screenChats.videoMessageShape
class _Translations$screenChats$videoMessageShape$ru extends Translations$screenChats$videoMessageShape$en {
	_Translations$screenChats$videoMessageShape$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get circle => 'Круг';
	@override String get roundedSquare => 'Квадрат';
	@override String get star => 'Звезда';
	@override String get poop => 'Ёлочка, но это не точно';
	@override String get heart => 'Сердечко';
}

// Path: screenChat.textMenu
class _Translations$screenChat$textMenu$ru extends Translations$screenChat$textMenu$en {
	_Translations$screenChat$textMenu$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String lookUp({required Object text}) => 'Найти «${text}»';
	@override String get searchGoogle => 'Искать в Google';
	@override String get cut => 'Вырезать';
	@override String get copy => 'Скопировать';
	@override String get paste => 'Вставить';
	@override String get share => 'Поделиться';
	@override String get spelling => 'Правописание и грамматика';
	@override String get checkNow => 'Проверить документ сейчас';
	@override String get learnSpelling => 'Запомнить написание';
	@override String get ignoreSpelling => 'Пропустить написание';
	@override String get noGuesses => 'Нет вариантов';
	@override String get transformations => 'Преобразования';
	@override String get upper => 'Сделать заглавными';
	@override String get lower => 'Сделать строчными';
	@override String get capitalize => 'Каждое слово с заглавной';
	@override String get speech => 'Речь';
	@override String get startSpeaking => 'Начать говорить';
	@override String get stopSpeaking => 'Прекратить говорить';
}

// Path: screenTickets.wait
class _Translations$screenTickets$wait$ru extends Translations$screenTickets$wait$en {
	_Translations$screenTickets$wait$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String hours({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} час',
		few: '${n} часа',
		many: '${n} часов',
		other: '${n} часа',
	);
	@override String minutes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} минута',
		few: '${n} минуты',
		many: '${n} минут',
		other: '${n} минуты',
	);
	@override String seconds({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n,
		one: '${n} секунда',
		few: '${n} секунды',
		many: '${n} секунд',
		other: '${n} секунды',
	);
}

// Path: screenTickets.create
class _Translations$screenTickets$create$ru extends Translations$screenTickets$create$en {
	_Translations$screenTickets$create$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Новое обращение';
	@override String get category => 'Категория';
	@override String get subject => 'Тема';
	@override String get subjectPlaceholder => 'Коротко: что случилось';
	@override String get description => 'Описание';
	@override String get descriptionPlaceholder => 'Что вы делали, что ожидали и что получилось';
	@override String get attachments => 'Вложения';
	@override String attachmentsHint({required Object count, required Object size}) => 'До ${count} файлов по ${size} МБ — скриншоты, фото или любой файл.';
	@override String get addAttachment => 'Добавить файл';
	@override String get removeAttachment => 'Убрать файл';
	@override String deviceCaption({required Object device, required Object os, required Object version, required Object build}) => 'Сведения об устройстве будут отправлены автоматически: ${device}, ${os}, Iperon ${version} (${build}).';
	@override String get send => 'Отправить обращение';
	@override String sending({required Object percent}) => 'Отправка… ${percent}%';
}

// Path: screenTickets.card
class _Translations$screenTickets$card$ru extends Translations$screenTickets$card$en {
	_Translations$screenTickets$card$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get number => 'Номер';
	@override String get copyNumber => 'Скопировать номер';
	@override String get numberCopied => 'Номер обращения скопирован';
	@override String created({required Object date}) => 'Создано ${date}';
	@override String get category => 'Категория';
	@override String get description => 'Описание';
	@override String get attachments => 'Вложения';
	@override String get openFile => 'Открыть';
	@override String get downloading => 'Загрузка…';
	@override String get device => 'Сведения об устройстве';
	@override String deviceValue({required Object kind, required Object os, required Object app}) => '${kind}, ${os}, Iperon ${app}';
	@override String get devicePhone => 'Телефон';
	@override String get deviceTablet => 'Планшет';
	@override String get deviceComputer => 'Компьютер';
	@override String get deviceModel => 'Модель';
	@override String get deviceSystem => 'Система';
	@override String get deviceApp => 'Приложение';
	@override String get deviceLocale => 'Язык';
	@override String get deviceEmulator => 'Эмулятор (не физическое устройство)';
	@override String fixedIn({required Object version}) => 'Исправлено в версии ${version}';
	@override String get support => 'Поддержка Iperon';
	@override String get you => 'Вы';
	@override String statusChanged({required Object status}) => 'Статус изменён на «${status}»';
	@override String get inputPlaceholder => 'Сообщение поддержке';
	@override String get send => 'Отправить';
	@override String get finishedNote => 'Обращение закрыто. Поддержка больше не ответит по нему — при необходимости заведите новое.';
	@override String get closeTicket => 'Закрыть обращение';
	@override String get closeTitle => 'Закрыть обращение?';
	@override String get closeMessage => 'Поддержка больше не ответит по этому обращению. Отменить закрытие нельзя.';
}

// Path: screenTickets.error
class _Translations$screenTickets$error$ru extends Translations$screenTickets$error$en {
	_Translations$screenTickets$error$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String subject({required Object count}) => 'Укажите тему — до ${count} символов.';
	@override String description({required Object count}) => 'Укажите описание — до ${count} символов.';
	@override String commentTooLong({required Object count}) => 'Сообщение слишком длинное — до ${count} символов.';
	@override String tooManyFiles({required Object count}) => 'Можно прикрепить не больше ${count} файлов.';
	@override String fileTooLarge({required Object size}) => 'Файл больше ${size} МБ прикрепить нельзя.';
	@override String get upload => 'Файл не загрузился. Проверьте соединение и попробуйте ещё раз.';
	@override String get attachment => 'Сервер не принял файлы обращения. Попробуйте ещё раз.';
	@override String get closed => 'Обращение уже закрыто — написать поддержке по нему нельзя.';
	@override String get limit => 'У вас слишком много открытых обращений. Дождитесь ответа поддержки или закройте лишние.';
	@override String get invalid => 'Сервер отклонил обращение. Проверьте тему, описание и вложения.';
	@override String get notFound => 'Обращение не найдено.';
	@override String get disabled => 'Обращения в поддержку временно отключены.';
	@override String flood({required Object time}) => 'Слишком много действий подряд. Попробуйте через ${time}.';
	@override String get unknown => 'Не получилось. Попробуйте ещё раз.';
	@override String get download => 'Файл не загрузился. Проверьте соединение и попробуйте ещё раз.';
}

// Path: screenAuthBlocked.reasons
class _Translations$screenAuthBlocked$reasons$ru extends Translations$screenAuthBlocked$reasons$en {
	_Translations$screenAuthBlocked$reasons$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get spam => 'спам';
	@override String get fraud => 'мошенничество';
	@override String get abuse => 'оскорбления и угрозы';
	@override String get illegal => 'незаконный контент';
	@override String get rules => 'нарушение правил';
}

// Path: report.reasons
class _Translations$report$reasons$ru extends Translations$report$reasons$en {
	_Translations$report$reasons$ru._(TranslationsRu root) : this._root = root, super.internal(root);

	final TranslationsRu _root; // ignore: unused_field

	// Translations
	@override String get spam => 'Спам';
	@override String get violence => 'Насилие и угрозы';
	@override String get pornography => 'Порнография';
	@override String get childAbuse => 'Насилие над детьми';
	@override String get drugs => 'Наркотики';
	@override String get personalData => 'Чужие личные данные';
	@override String get fake => 'Фейк или выдаёт себя за другого';
	@override String get copyright => 'Нарушение авторских прав';
	@override String get other => 'Другое';
}

/// The flat map containing all translations for locale <ru>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsRu {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'common.mobilePhone' => 'Номер мобильного телефона',
			'common.kContinue' => 'Продолжить',
			'common.ok' => 'ОК',
			'common.cancel' => 'Отмена',
			'common.notNow' => 'Не сейчас',
			'common.back' => 'Назад',
			'common.save' => 'Сохранить',
			'common.online' => 'В сети',
			'common.done' => 'Готово',
			'common.close' => 'Закрыть',
			'common.error' => 'Ошибка',
			'common.noConnectionTitle' => 'Нет соединения с интернетом',
			'common.noConnectionMessage' => 'Проверьте подключение и попробуйте снова.',
			'common.biometricAuthenticateReason' => 'Пройдите аутентификацию для разблокировки',
			'common.biometricPleaseEnterPasscode' => 'Введите код-пароль',
			'common.edit' => 'Изменить',
			'common.retry' => 'Повторить',
			'componentsConnectionTitle.waitingForNetwork' => 'Ожидание сети',
			'componentsConnectionTitle.connecting' => 'Подключение',
			'componentsConnectionTitle.updating' => 'Обновление',
			'componentsCamera.unavailable' => 'Камера недоступна',
			'componentsCamera.accessDenied' => 'Нет доступа к камере',
			'componentsCamera.openSettings' => 'Открыть настройки',
			'componentsCamera.photo' => 'Фото',
			'componentsCamera.video' => 'Видео',
			'screenHome.contacts' => 'Контакты',
			'screenHome.calls' => 'Звонки',
			'screenHome.chats' => _root.screenChats.chats,
			'screenHome.settings' => _root.screenSettings.settings,
			'split.selectChat' => 'Выберите чат, чтобы начать общение',
			'split.selectContact' => 'Выберите контакт',
			'split.selectCall' => 'Выберите звонок',
			'split.selectSection' => 'Выберите раздел настроек',
			'screenChats.chats' => 'Чаты',
			'screenChats.notificationPermissionTitle' => 'Включите уведомления',
			'screenChats.notificationPermissionMessage' => 'Разрешите уведомления, чтобы узнавать о новых сообщениях и контактах, даже когда Iperon свёрнут.',
			'screenChats.allowAccess' => 'Разрешить',
			'screenChats.allFolder' => 'Все чаты',
			'screenChats.search' => 'Поиск',
			'screenChats.empty' => 'Чатов пока нет',
			'screenChats.emptyFolder' => 'В этой папке пока нет чатов',
			'screenChats.emptyArchive' => 'Архив пуст',
			'screenChats.archive' => 'Архив',
			'screenChats.savedMessages' => 'Избранное',
			'screenChats.savedMessagesEmpty' => 'Ваши избранные сообщения',
			'screenChats.draft' => 'Черновик:',
			'screenChats.typing' => 'печатает…',
			'screenChats.typingName' => ({required Object name}) => '${name} печатает…',
			'screenChats.recordingVoice' => 'записывает аудио…',
			'screenChats.recordingVoiceName' => ({required Object name}) => '${name} записывает аудио…',
			'screenChats.recordingVideo' => 'записывает видео…',
			'screenChats.recordingVideoName' => ({required Object name}) => '${name} записывает видео…',
			'screenChats.sendingPhoto' => 'отправляет фото…',
			'screenChats.sendingPhotoName' => ({required Object name}) => '${name} отправляет фото…',
			'screenChats.sendingVideo' => 'отправляет видео…',
			'screenChats.sendingVideoName' => ({required Object name}) => '${name} отправляет видео…',
			'screenChats.sendingFile' => 'отправляет файл…',
			'screenChats.sendingFileName' => ({required Object name}) => '${name} отправляет файл…',
			'screenChats.typingTwo' => ({required Object first, required Object second}) => '${first} и ${second} печатают…',
			'screenChats.typingMany' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} человек печатает…', few: '${n} человека печатают…', many: '${n} человек печатают…', other: '${n} человека печатают…', ), 
			'screenChats.photo' => 'Фото',
			'screenChats.video' => 'Видео',
			'screenChats.file' => 'Файл',
			'screenChats.voice' => 'Голосовое сообщение',
			'screenChats.videoMessage' => 'Видеосообщение',
			'screenChats.videoMessageShape.circle' => 'Круг',
			'screenChats.videoMessageShape.roundedSquare' => 'Квадрат',
			'screenChats.videoMessageShape.star' => 'Звезда',
			'screenChats.videoMessageShape.poop' => 'Ёлочка, но это не точно',
			'screenChats.videoMessageShape.heart' => 'Сердечко',
			'screenChats.pin' => 'Закрепить',
			'screenChats.unpin' => 'Открепить',
			'screenChats.pinnedLimitTitle' => 'Закреплено слишком много чатов',
			'screenChats.pinnedLimitMessage' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: 'Можно закрепить не больше ${n} чата. Открепите один из закреплённых, чтобы закрепить этот.', other: 'Можно закрепить не больше ${n} чатов. Открепите один из закреплённых, чтобы закрепить этот.', ), 
			'screenChats.markRead' => 'Прочитано',
			'screenChats.markUnread' => 'Непрочитано',
			'screenChats.mute' => 'Выключить уведомления',
			'screenChats.unmute' => 'Включить уведомления',
			'screenChats.muteTitle' => 'Выключить уведомления',
			'screenChats.muteHour' => 'На 1 час',
			'screenChats.mute8Hours' => 'На 8 часов',
			'screenChats.mute2Days' => 'На 2 дня',
			'screenChats.muteForever' => 'Навсегда',
			'screenChats.mutedUntil' => ({required Object time}) => 'до ${time}',
			'screenChats.toArchive' => 'В архив',
			'screenChats.fromArchive' => 'Из архива',
			'screenChats.delete' => 'Удалить',
			'screenChats.swipeRead' => 'Прочитано',
			'screenChats.swipeUnread' => 'Непрочитано',
			'screenChats.swipeMute' => 'Выкл. звук',
			'screenChats.swipeUnmute' => 'Вкл. звук',
			'screenChats.swipeArchive' => 'Архив',
			'screenChats.swipeUnarchive' => 'Вернуть',
			'screenChats.deleteChatTitle' => 'Удалить чат?',
			'screenChats.deleteChatMessage' => ({required Object title}) => 'Чат «${title}» будет удалён из списка.',
			'screenChats.deleteChat' => 'Удалить чат',
			'screenChats.scopeMe' => 'У меня',
			'screenChats.scopeBoth' => 'У меня и собеседника',
			'screenChats.readAll' => 'Прочитать все',
			'screenChats.readReactions' => 'Прочитать реакции',
			'screenChats.deleteFolder' => 'Удалить папку',
			'screenChats.deleteFolderTitle' => ({required Object title}) => 'Удалить папку «${title}»?',
			'screenChats.deleteFolderMessage' => 'Чаты из папки не удаляются.',
			'screenChats.editFolder' => 'Изменить папку',
			'screenChats.editFolders' => 'Изменить папки',
			'screenChats.reorderFolders' => 'Изменить порядок',
			'screenChats.replies' => 'Ответы',
			'screenChats.repliesEmpty' => 'Здесь появятся ответы на ваши комментарии и упоминания вас в комментариях к постам каналов.',
			'screenChats.repliesInComments' => ({required Object title}) => 'в комментариях к ${title}',
			'screenChats.repliesInCommentsUnknown' => 'в комментариях',
			'screenChatFolders.folders' => 'Папки',
			'screenChatFolders.intro' => 'Создавайте папки для разных групп чатов и быстро переключайтесь между ними свайпом по списку.',
			'screenChatFolders.myFolders' => 'Мои папки',
			'screenChatFolders.createFolder' => 'Создать папку',
			'screenChatFolders.allChatsSubtitle' => 'Все ваши чаты',
			'screenChatFolders.reorderFooter' => ({required Object n}) => 'Чтобы изменить порядок, перетащите папку за ≡. Можно создать до ${n} папок вместе с «Все чаты».',
			'screenChatFolders.limitReached' => ({required Object n}) => 'Создано максимальное число папок — ${n}, вместе с «Все чаты». Удалите ненужную, чтобы добавить новую.',
			'screenChatFolders.recommended' => 'Рекомендованные папки',
			'screenChatFolders.add' => 'Добавить',
			'screenChatFolders.chatsCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} чат', few: '${n} чата', many: '${n} чатов', other: '${n} чата', ), 
			'screenChatFolders.noChats' => 'Нет чатов',
			'screenChatFolders.presetUnread' => 'Непрочитанные',
			'screenChatFolders.presetUnreadAbout' => 'Новые сообщения из всех чатов',
			'screenChatFolders.presetPersonal' => 'Личные',
			'screenChatFolders.presetPersonalAbout' => 'Сообщения только из личных чатов',
			'screenChatFolders.presetGroups' => 'Группы',
			'screenChatFolders.presetGroupsAbout' => 'Сообщения только из групп',
			'screenChatFolders.presetChannels' => 'Каналы',
			'screenChatFolders.presetChannelsAbout' => 'Сообщения только из каналов',
			'screenChatFolders.newFolder' => 'Новая папка',
			'screenChatFolders.editFolder' => 'Изменить папку',
			'screenChatFolders.create' => 'Создать',
			'screenChatFolders.name' => 'Название папки',
			'screenChatFolders.included' => 'Включённые чаты',
			'screenChatFolders.includedFooter' => 'Выберите чаты и типы чатов, которые будут в этой папке.',
			'screenChatFolders.addChats' => 'Добавить чаты',
			'screenChatFolders.excluded' => 'Исключённые чаты',
			'screenChatFolders.excludedFooter' => 'Выберите чаты и типы чатов, которые никогда не попадут в эту папку.',
			'screenChatFolders.excludeChats' => 'Исключить чаты',
			'screenChatFolders.deleteFolder' => 'Удалить папку',
			'screenChatFolders.chatTypes' => 'Типы чатов',
			'screenChatFolders.chats' => 'Чаты',
			'screenChatFolders.contacts' => 'Контакты',
			'screenChatFolders.nonContacts' => 'Не контакты',
			'screenChatFolders.groups' => 'Группы',
			'screenChatFolders.channels' => 'Каналы',
			'screenChatFolders.communities' => 'Сообщества',
			'screenChatFolders.muted' => 'Без уведомлений',
			'screenChatFolders.read' => 'Прочитанные',
			'screenChatFolders.search' => 'Поиск',
			'screenChatFolders.nothingFound' => 'Чатов не найдено',
			'screenChatFolders.selected' => ({required Object n}) => 'Выбрано: ${n}',
			'screenChatFolders.nameRequired' => 'Введите название папки.',
			'screenChatFolders.chatsRequired' => 'Добавьте в папку хотя бы один чат или тип чатов.',
			'screenChatFolders.discardTitle' => 'Не сохранять изменения?',
			'screenChatFolders.discardMessage' => 'Изменения папки будут потеряны.',
			'screenChatFolders.discard' => 'Не сохранять',
			'screenNewChat.title' => 'Новое сообщение',
			'screenNewChat.search' => 'Поиск',
			'screenNewChat.newGroup' => 'Новая группа',
			'screenNewChat.newChannel' => 'Новый канал',
			'screenNewChat.newCommunity' => 'Новое сообщество',
			'screenNewChat.contacts' => 'Контакты',
			'screenNewChat.noContacts' => 'Контакты не найдены',
			'screenNewChat.globalSearch' => 'Глобальный поиск',
			'screenNewChat.globalSearchEmpty' => 'Никого не найдено',
			'screenNewChat.globalSearchOffline' => 'Нет соединения — искать по @username и номеру телефона сейчас нельзя.',
			'screenNewChat.globalSearchFlood' => 'Слишком много запросов. Попробуйте позже.',
			'screenNewChat.globalSearchGroups' => 'Группы',
			'screenNewChat.addMembers' => 'Добавить участников',
			'screenNewChat.next' => 'Далее',
			'screenNewChat.selected' => ({required Object n}) => 'Выбрано: ${n}',
			'screenNewChat.noMembersHint' => 'Группу можно создать без участников и пригласить их позже.',
			'screenNewChat.addSubscribers' => 'Добавить подписчиков',
			'screenNewChat.noSubscribersHint' => 'Канал можно создать без подписчиков и пригласить их позже по ссылке.',
			'screenNewChat.groupTitle' => 'Новая группа',
			'screenNewChat.channelTitle' => 'Новый канал',
			'screenNewChat.communityTitle' => 'Новое сообщество',
			'screenNewChat.create' => 'Создать',
			'screenNewChat.groupName' => 'Название группы',
			'screenNewChat.channelName' => 'Название канала',
			'screenNewChat.communityName' => 'Название сообщества',
			'screenNewChat.description' => 'Описание',
			'screenNewChat.descriptionHint' => 'Необязательно',
			'screenNewChat.channelDescriptionFooter' => 'Расскажите подписчикам, о чём канал.',
			'screenNewChat.groupDescriptionFooter' => 'Расскажите участникам, о чём группа.',
			'screenNewChat.communityDescriptionFooter' => 'Расскажите об организации: чем занимаетесь, адрес, часы работы. Внутри сообщества будут канал объявлений и группы по темам.',
			'screenNewChat.members' => 'Участники',
			'screenNewChat.setPhoto' => 'Выбрать фото',
			'screenNewChat.changePhoto' => 'Изменить фото',
			'screenNewChat.removePhoto' => 'Удалить фото',
			'screenNewChat.cover' => 'Обложка',
			'screenNewChat.setCover' => 'Выбрать обложку',
			'screenNewChat.changeCover' => 'Изменить обложку',
			'screenNewChat.removeCover' => 'Удалить обложку',
			'screenNewChat.coverFooter' => 'Фон шапки страницы сообщества — например, фото зала или витрины.',
			'screenNewChat.contactsHeader' => 'Контакты',
			'screenNewChat.phone' => 'Телефон',
			'screenNewChat.address' => 'Адрес',
			'screenNewChat.latitude' => 'Широта',
			'screenNewChat.latitudeHint' => '55.650088',
			'screenNewChat.longitude' => 'Долгота',
			'screenNewChat.longitudeHint' => '37.606609',
			'screenNewChat.coordinatesFooter' => 'По широте и долготе строится маршрут в Яндекс Картах и 2ГИС. В картах их можно скопировать, удерживая точку.',
			'screenNewChat.coordinatesInvalid' => 'Нужны обе координаты числами: широта от −90 до 90, долгота от −180 до 180.',
			'screenNewChat.editPhoto' => 'Фото',
			'screenNewChat.type' => 'Тип',
			'screenNewChat.typePublic' => 'Публичный',
			'screenNewChat.typePrivate' => 'Частный',
			'screenNewChat.channelPublicFooter' => 'Публичный канал можно найти в поиске, подписаться на него может любой.',
			'screenNewChat.channelPrivateFooter' => 'На частный канал можно подписаться только по ссылке-приглашению.',
			'screenNewChat.groupPublicFooter' => 'Публичную группу можно найти по ссылке, и в неё может вступить любой.',
			'screenNewChat.groupPrivateFooter' => 'В частную группу можно вступить только по ссылке-приглашению.',
			'screenNewChat.communityPublicFooter' => 'Публичное сообщество можно найти в поиске, вступить в него может любой.',
			'screenNewChat.communityPrivateFooter' => 'В частное сообщество можно вступить только по ссылке-приглашению.',
			'screenNewChat.link' => 'Ссылка',
			'screenNewChat.usernameHint' => 'имя',
			'screenNewChat.usernameChecking' => 'Проверка…',
			'screenNewChat.usernameAvailable' => 'Ссылка свободна.',
			'screenNewChat.usernameTaken' => 'Эта ссылка уже занята.',
			'screenNewChat.usernameCheckFailed' => 'Не удалось проверить ссылку — нет соединения.',
			'screenNewChat.usernameInvalid' => 'От 5 до 24 символов: латинские буквы a–z, цифры и _.',
			'screenNewChat.usernameEmpty' => 'Придумайте ссылку, по которой его будут находить.',
			'screenNewChat.inviteLink' => 'Ссылка-приглашение',
			'screenNewChat.inviteLinkFooter' => 'По этой ссылке можно присоединиться. Нажмите, чтобы скопировать.',
			'screenNewChat.inviteLinkLater' => 'Ссылка-приглашение появится после сохранения.',
			'screenNewChat.copied' => 'Ссылка скопирована',
			'screenNewChat.commentsSwitch' => 'Комментарии',
			'screenNewChat.commentsFooter' => 'Подписчики смогут обсуждать каждый пост в комментариях.',
			'screenNewChat.commentsLimit' => 'Срок комментирования',
			'screenNewChat.commentsLimitFooter' => 'Сколько времени после публикации можно комментировать пост — дальше комментарии только читают. Действует на новые посты.',
			'screenNewChat.commentsLimitOff' => 'Без ограничения',
			'screenNewChat.commentsLimitHours' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} час', few: '${n} часа', many: '${n} часов', other: '${n} часа', ), 
			'screenNewChat.commentsLimitDays' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} день', few: '${n} дня', many: '${n} дней', other: '${n} дня', ), 
			'screenNewChat.commentsLimitWeek' => '1 неделя',
			'screenNewChat.commentsLimitMonth' => '1 месяц',
			'screenNewChat.commentsLimitYear' => '1 год',
			'screenNewChat.commentsWho' => 'Кто может комментировать',
			'screenNewChat.commentsWhoAll' => 'Все',
			'screenNewChat.commentsWhoSubscribers' => 'Подписчики',
			'screenNewChat.commentsMinSubscription' => 'Подписка не менее',
			'screenNewChat.commentsWhoFooter' => 'Не подписанные читают комментарии, но не пишут. Срок подписки защищает от спама: только что подписавшийся сможет комментировать, когда пройдёт выбранное время.',
			'screenNewChat.newcomerMedia' => 'Новичкам — без ссылок и медиа',
			'screenNewChat.newcomerMediaOff' => 'Выкл.',
			'screenNewChat.newcomerMediaFooterGroup' => 'Вступившие меньше выбранного срока назад пишут только текст — без ссылок, фото, видео, файлов, голосовых и опросов: так спам-боты не сразу смогут рекламировать. На админов не действует.',
			'screenNewChat.newcomerMediaFooterChannel' => 'Новички — не подписанные или подписанные меньше выбранного срока назад — пишут в комментариях только текст, без ссылок, фото, видео, файлов, голосовых и опросов.',
			'screenNewChat.signSwitch' => 'Подписывать сообщения',
			'screenNewChat.signFooter' => 'С подписями под постом видно имя админа, который его опубликовал.',
			'screenNewChat.hideMembers' => 'Скрыть участников',
			'screenNewChat.hideSubscribers' => 'Скрыть подписчиков',
			'screenNewChat.hideMembersFooter' => 'Список будут видеть только админы.',
			'screenNewChat.noForwards' => 'Запретить копирование',
			'screenNewChat.noForwardsFooterGroup' => 'Участники не смогут пересылать сообщения из группы, копировать текст, сохранять медиа и делать скриншоты.',
			'screenNewChat.noForwardsFooterChannel' => 'Подписчики не смогут пересылать сообщения из канала, копировать текст, сохранять медиа и делать скриншоты.',
			'screenNewChat.historyHidden' => 'Скрыть историю',
			'screenNewChat.historyHiddenFooter' => 'Новые участники не увидят сообщения, отправленные до их вступления.',
			'screenNewChat.historyShownFooter' => 'Новые участники увидят всю историю сообщений.',
			'screenNewChat.joinHeader' => 'Вступление',
			'screenNewChat.joinOpen' => 'Открытое',
			'screenNewChat.joinLink' => 'По ссылке',
			'screenNewChat.joinRequest' => 'По заявке',
			'screenNewChat.joinAdmins' => 'Добавляют админы',
			'screenNewChat.joinOpenFooter' => 'Найти можно в поиске, вступить может любой.',
			'screenNewChat.joinLinkFooter' => 'Вступить можно только по ссылке-приглашению.',
			'screenNewChat.joinRequestFooter' => 'По ссылке-приглашению подаётся заявка — вступление после одобрения админом.',
			'screenNewChat.joinAdminsFooter' => 'Вступить самостоятельно нельзя — админы добавляют участников сами или приглашают ссылками.',
			'screenNewChat.defaultRoleHeader' => 'Новые участники',
			'screenNewChat.roleReader' => 'Только чтение',
			'screenNewChat.roleWriter' => 'Чтение и сообщения',
			'screenNewChat.roleReaderFooter' => 'Вступившие читают, но не могут писать.',
			'screenNewChat.roleWriterFooter' => 'Вступившие могут читать и писать сообщения.',
			'screenNewChat.topicJoinOpen' => 'Одним нажатием',
			'screenNewChat.topicJoinRequest' => 'По заявке',
			'screenNewChat.topicJoinOpenFooter' => 'Любой участник сообщества вступает одним нажатием.',
			'screenNewChat.topicJoinRequestFooter' => 'Закрытая тема: участник сообщества подаёт заявку, вступление — после одобрения админом.',
			'screenNewChat.topicJoinHidden' => 'Скрытая',
			'screenNewChat.topicJoinHiddenFooter' => 'Группу видят только её участники и админы сообщества. Вступить самостоятельно нельзя — участников добавляют админы.',
			'screenChatInvites.inviteLinks' => 'Ссылки-приглашения',
			'screenChatInvites.joinRequests' => 'Заявки на вступление',
			'screenChatInvites.primaryLink' => 'Основная ссылка',
			'screenChatInvites.publicLink' => 'Публичная ссылка',
			'screenChatInvites.publicLinkFooter' => 'Публичная ссылка меняется в «Изменить». Дополнительные ссылки ниже работают как приглашения.',
			'screenChatInvites.primaryFooter' => 'Любой, у кого есть ссылка, может вступить.',
			'screenChatInvites.primaryFooterChannel' => 'Любой, у кого есть ссылка, может подписаться.',
			'screenChatInvites.primaryFooterRequest' => 'По ссылке подаётся заявка на вступление — её одобряет админ.',
			'screenChatInvites.adminsOnlyNote' => 'Сейчас участников добавляют только админы — сами или ссылками ниже; участники не приглашают. Способ вступления меняется в «Изменить».',
			'screenChatInvites.copy' => 'Копировать',
			'screenChatInvites.share' => 'Поделиться',
			'screenChatInvites.replace' => 'Заменить ссылку',
			'screenChatInvites.replaceTitle' => 'Заменить ссылку?',
			'screenChatInvites.replaceMessage' => 'Текущая ссылка перестанет работать, вместо неё появится новая.',
			'screenChatInvites.copied' => 'Ссылка скопирована',
			'screenChatInvites.createLink' => 'Создать ссылку',
			'screenChatInvites.additionalHeader' => 'Дополнительные ссылки',
			'screenChatInvites.additionalFooter' => 'Можно создать ссылки со сроком действия, лимитом вступлений или одобрением заявок.',
			'screenChatInvites.revokedHeader' => 'Отозванные ссылки',
			'screenChatInvites.deleteAllRevoked' => 'Удалить все отозванные',
			'screenChatInvites.joined' => ({required Object n}) => 'Вступили: ${n}',
			'screenChatInvites.left' => ({required Object n}) => 'осталось ${n}',
			'screenChatInvites.until' => ({required Object date}) => 'до ${date}',
			'screenChatInvites.expired' => 'истекла',
			'screenChatInvites.exhausted' => 'лимит исчерпан',
			'screenChatInvites.approval' => 'по заявке',
			'screenChatInvites.edit' => 'Изменить',
			'screenChatInvites.revoke' => 'Отозвать',
			'screenChatInvites.revokeTitle' => 'Отозвать ссылку?',
			'screenChatInvites.revokeMessage' => 'По ней больше нельзя будет вступить.',
			'screenChatInvites.delete' => 'Удалить',
			'screenChatInvites.newLink' => 'Новая ссылка',
			'screenChatInvites.editLink' => 'Изменить ссылку',
			'screenChatInvites.create' => 'Создать',
			'screenChatInvites.name' => 'Название ссылки',
			'screenChatInvites.nameHint' => 'Необязательно',
			'screenChatInvites.nameFooter' => 'Название видно только админам.',
			'screenChatInvites.approvalTitle' => 'Одобрение админом',
			'screenChatInvites.approvalFooter' => 'Перешедшие по ссылке подают заявку, админ её принимает или отклоняет.',
			'screenChatInvites.expireHeader' => 'Срок действия',
			'screenChatInvites.expireNever' => 'Без ограничений',
			'screenChatInvites.expireHour' => '1 час',
			'screenChatInvites.expireDay' => '1 день',
			'screenChatInvites.expireWeek' => '1 неделя',
			'screenChatInvites.expireCurrent' => ({required Object date}) => 'До ${date}',
			'screenChatInvites.limitHeader' => 'Лимит вступлений',
			'screenChatInvites.limitNone' => 'Без ограничений',
			'screenChatInvites.limitFooter' => 'Сколько человек может вступить по этой ссылке.',
			'screenChatInvites.requestsEmpty' => 'Заявок нет',
			'screenChatInvites.requestsEmptyHint' => 'Когда кто-то попросится вступить, заявка появится здесь.',
			'screenChatInvites.requestsFailed' => 'Не удалось загрузить заявки',
			'screenChatInvites.requestsFailedHint' => 'Проверьте соединение и попробуйте ещё раз.',
			'screenChatInvites.retry' => 'Повторить',
			'screenChatInvites.deleteAllRevokedHint' => 'Удаляются все отозванные ссылки сразу.',
			'screenChatInvites.approve' => 'Принять',
			'screenChatInvites.decline' => 'Отклонить',
			'screenChatInvites.approveAll' => 'Принять все',
			'screenChatInvites.declineAll' => 'Отклонить все',
			'screenChatInvites.all' => 'Все',
			'screenChatInvites.viaLink' => ({required Object title}) => 'по ссылке «${title}»',
			'screenChatInvites.requestsOffHint' => 'Заявки приходят, когда вступление «По заявке» или по ссылкам с одобрением админом.',
			'screenChatAdmins.admins' => 'Администраторы',
			'screenChatAdmins.addAdmin' => 'Добавить админа',
			'screenChatAdmins.adminsFooter' => 'Админы помогают управлять чатом. Права каждого настраиваются отдельно.',
			'screenChatAdmins.adminsFooterOfCommunity' => 'Админы сообщества — админы и во всех его группах и каналах, с теми же правами.',
			'screenChatAdmins.addModerator' => 'Добавить модератора',
			'screenChatAdmins.promoteModerator' => 'Назначить модератором',
			'screenChatAdmins.moderatorRights' => 'Права модератора',
			'screenChatAdmins.newModerator' => 'Новый модератор',
			'screenChatAdmins.moderatorRankHint' => 'модератор',
			'screenChatAdmins.moderatorRightsFooter' => 'Модератор управляет только этим чатом: может ограничить или исключить участника, но блокировать в сообществе и назначать модераторов могут только админы сообщества.',
			'screenChatAdmins.dismissModerator' => 'Снять модератора',
			'screenChatAdmins.dismissModeratorTitle' => ({required Object name}) => 'Снять ${name} с модераторов?',
			'screenChatAdmins.dismissModeratorMessage' => 'Участник останется в чате без прав модератора.',
			'screenChatAdmins.adminsFooterCommunity' => 'Владелец и админы сообщества управляют всеми его чатами — их права меняются в сообществе. Здесь можно назначить модераторов только этого чата.',
			'screenChatAdmins.promote' => 'Назначить админом',
			'screenChatAdmins.adminRights' => 'Права админа',
			'screenChatAdmins.newAdmin' => 'Новый админ',
			'screenChatAdmins.rightsHeader' => 'Что может этот админ',
			'screenChatAdmins.rightsFooterLimited' => 'Можно выдать только те права, которые есть у вас.',
			'screenChatAdmins.changeInfo' => 'Изменять профиль и настройки',
			'screenChatAdmins.postMessages' => 'Публиковать посты',
			'screenChatAdmins.editMessages' => 'Изменять чужие посты',
			'screenChatAdmins.deleteMessages' => 'Удалять чужие сообщения',
			'screenChatAdmins.banUsers' => 'Блокировать участников',
			'screenChatAdmins.inviteUsers' => 'Приглашать по ссылкам',
			'screenChatAdmins.pinMessages' => 'Закреплять сообщения',
			'screenChatAdmins.manageCalls' => 'Управлять звонками',
			'screenChatAdmins.anonymous' => 'Анонимность',
			'screenChatAdmins.addAdmins' => 'Назначать админов',
			'screenChatAdmins.anonymousFooter' => 'Сообщения анонимного админа подписываются названием группы.',
			'screenChatAdmins.rankHeader' => 'Звание',
			'screenChatAdmins.rankHint' => 'админ',
			'screenChatAdmins.rankFooter' => 'Показывается в списке участников и рядом с именем в сообщениях вместо «админ».',
			'screenChatAdmins.ownRankTitle' => 'Ваше звание',
			'screenChatAdmins.ownRankMessage' => 'Показывается в списке участников и рядом с вашим именем в сообщениях вместо «владелец». Пусто — «владелец».',
			'screenChatAdmins.ownRankHint' => 'владелец',
			'screenChatAdmins.dismiss' => 'Снять админа',
			'screenChatAdmins.dismissTitle' => ({required Object name}) => 'Снять ${name} с админов?',
			'screenChatAdmins.dismissMessage' => 'Участник останется в чате без прав админа.',
			'screenChatAdmins.transfer' => 'Передать владение',
			'screenChatAdmins.transferTitle' => ({required Object name}) => 'Передать владение ${name}?',
			'screenChatAdmins.transferMessage' => ({required Object name}) => '${name} станет владельцем, а вы — админом со всеми правами. Отменить это сможет только новый владелец.',
			'screenChatAdmins.transferPasswordTitle' => 'Облачный пароль',
			'screenChatAdmins.transferPasswordMessage' => 'Введите облачный пароль, чтобы передать владение.',
			'screenChatAdmins.passwordHint' => 'Пароль',
			'screenChatAdmins.cloudPasswordRequiredTitle' => 'Нужен облачный пароль',
			'screenChatAdmins.cloudPasswordRequiredMessage' => 'Передать владение можно только с облачным паролем. Сначала включите его в настройках конфиденциальности.',
			'screenChatAdmins.cloudPasswordSetup' => 'Включить',
			'screenChatAdmins.pickMember' => 'Выберите участника',
			'screenChatAdmins.noCandidates' => 'Некого назначить — все участники уже админы.',
			'screenPoll.newPoll' => 'Новый опрос',
			'screenPoll.question' => 'Вопрос',
			'screenPoll.questionHint' => 'Задайте вопрос',
			'screenPoll.options' => 'Варианты ответа',
			'screenPoll.optionHint' => 'Вариант',
			'screenPoll.addOption' => 'Добавить вариант',
			'screenPoll.optionsFooter' => 'Можно добавить до 10 вариантов.',
			'screenPoll.quizOptionsFooter' => 'Нажмите на кружок, чтобы отметить верный ответ.',
			'screenPoll.settings' => 'Настройки',
			'screenPoll.anonymous' => 'Анонимное голосование',
			'screenPoll.multiple' => 'Несколько ответов',
			'screenPoll.quiz' => 'Режим викторины',
			'screenPoll.quizFooter' => 'У викторины один верный ответ. После ответа участник увидит пояснение.',
			'screenPoll.channelFooter' => 'В канале голосование всегда анонимное.',
			'screenPoll.explanation' => 'Пояснение',
			'screenPoll.explanationHint' => 'Покажется после ответа (необязательно)',
			'screenPoll.create' => 'Создать',
			'screenChat.today' => 'Сегодня',
			'screenChat.yesterday' => 'Вчера',
			'screenChat.online' => 'в сети',
			'screenChat.lastSeenRecently' => 'был(а) недавно',
			'screenChat.accountBlocked' => 'Аккаунт заблокирован',
			'screenChat.moderationBlocked' => 'заблокирован за нарушение правил',
			'screenChat.moderationBlockedGroup' => 'Группа заблокирована',
			'screenChat.moderationBlockedChannel' => 'Канал заблокирован',
			'screenChat.moderationBlockedText' => 'Модераторы Iperon заблокировали этот чат за нарушение правил. Читать, писать и вступать в него нельзя.',
			'screenChat.members' => ({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${count} участник', few: '${count} участника', many: '${count} участников', other: '${count} участника', ), 
			'screenChat.subscribers' => ({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${count} подписчик', few: '${count} подписчика', many: '${count} подписчиков', other: '${count} подписчика', ), 
			'screenChat.comments' => ({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${count} комментарий', few: '${count} комментария', many: '${count} комментариев', other: '${count} комментария', ), 
			'screenChat.leaveComment' => 'Прокомментировать',
			'screenChat.commentsTitle' => 'Комментарии',
			'screenChat.commentsClosed' => 'Комментарии закрыты',
			'screenChat.commentsSubscribe' => 'Подписаться, чтобы комментировать',
			'screenChat.commentsWaitUntil' => ({required Object time}) => 'Комментировать можно с ${time}',
			'screenChat.newcomerTitle' => 'Только текст',
			'screenChat.newcomerWaitUntil' => ({required Object time}) => 'Ссылки, медиа, файлы и голосовые новичкам можно отправлять с ${time}.',
			'screenChat.newcomerSubscribe' => 'Ссылки, медиа, файлы и голосовые в комментариях могут отправлять только подписчики.',
			'screenChat.closeComments' => 'Закрыть комментарии',
			'screenChat.openComments' => 'Открыть комментарии',
			'screenChat.closeCommentsTitle' => 'Закрыть комментарии?',
			'screenChat.closeCommentsMessage' => 'Комментировать пост больше будет нельзя, оставленные комментарии останутся.',
			'screenChat.banCommenter' => 'Заблокировать в канале',
			'screenChat.banCommenterTitle' => ({required Object name}) => 'Заблокировать ${name}?',
			'screenChat.banCommenterMessage' => 'Пользователь не сможет комментировать посты и подписаться на канал, пока его не разблокируют.',
			'screenChat.retry' => 'Повторить',
			'screenChat.subscribe' => 'Подписаться',
			'screenChat.joinGroup' => 'Вступить в группу',
			'screenChat.requestJoin' => 'Подать заявку',
			'screenChat.requestSent' => 'Заявка отправлена',
			'screenChat.linkInvalid' => 'Ссылка недействительна или устарела.',
			'screenChat.userNotFound' => 'Пользователь с таким именем не найден.',
			'screenChat.poll' => 'Опрос',
			'screenChat.callOutgoing' => 'Исходящий звонок',
			'screenChat.callIncoming' => 'Входящий звонок',
			'screenChat.callMissed' => 'Пропущенный звонок',
			'screenChat.callCancelled' => 'Отменённый звонок',
			'screenChat.callDeclined' => 'Отклонённый звонок',
			'screenChat.callBusy' => 'Абонент был занят',
			'screenChat.videoCallOutgoing' => 'Исходящий видеозвонок',
			'screenChat.videoCallIncoming' => 'Входящий видеозвонок',
			'screenChat.videoCallMissed' => 'Пропущенный видеозвонок',
			'screenChat.videoCallCancelled' => 'Отменённый видеозвонок',
			'screenChat.videoCallDeclined' => 'Отклонённый видеозвонок',
			'screenChat.quiz' => 'Викторина',
			'screenChat.anonymousPoll' => 'Анонимный опрос',
			'screenChat.publicPoll' => 'Открытый опрос',
			'screenChat.anonymousQuiz' => 'Анонимная викторина',
			'screenChat.publicQuiz' => 'Викторина',
			'screenChat.votes' => ({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${count} голос', few: '${count} голоса', many: '${count} голосов', other: '${count} голоса', ), 
			'screenChat.noVotes' => 'Голосов пока нет',
			'screenChat.vote' => 'Голосовать',
			'screenChat.pollClosed' => 'Итоги',
			'screenChat.retractVote' => 'Отменить голос',
			'screenChat.closePoll' => 'Завершить опрос',
			'screenChat.closePollTitle' => 'Завершить опрос?',
			'screenChat.closePollMessage' => 'Голосовать больше будет нельзя, все увидят итоги.',
			'screenChat.pollVoters' => 'Голоса',
			'screenChat.reactionsList' => 'Реакции',
			'screenChat.reactionsListAll' => 'Все',
			'screenChat.reactionsListEmpty' => 'Реакций нет',
			'screenChat.reactionsListOffline' => 'Нет соединения — список не загрузился.',
			'screenChat.reactionsListFailed' => 'Не удалось загрузить список.',
			'screenChat.reactionsListRetry' => 'Повторить',
			'screenChat.reactionMore' => 'Ещё реакции',
			'screenChat.read' => 'Прочитано',
			'screenChat.readAt' => ({required Object date}) => 'Прочитано ${date}',
			'screenChat.readBy' => ({required Object count}) => 'Прочитали: ${count}',
			'screenChat.readByTitle' => 'Прочитали',
			'screenChat.message' => 'Сообщение',
			'screenChat.empty' => 'Сообщений пока нет',
			'screenChat.notFound' => 'Чат не найден',
			'screenChat.reply' => 'Ответить',
			'screenChat.quote' => 'Цитировать',
			'screenChat.replyQuoteTo' => ({required Object name}) => 'Цитата · ${name}',
			'screenChat.copy' => 'Копировать',
			'screenChat.copied' => 'Скопировано',
			'screenChat.copyText' => 'Копировать текст',
			'screenChat.shareMedia' => 'Поделиться',
			'screenChat.saveToGallery' => 'Сохранить в галерею',
			'screenChat.saveToFiles' => 'Сохранить в Файлы',
			'screenChat.saveToDownloads' => 'Сохранить в Загрузки',
			'screenChat.savedToGallery' => 'Сохранено в галерею',
			'screenChat.savedToDownloads' => 'Сохранено в Загрузки',
			'screenChat.saveToFolder' => ({required Object folder}) => 'Сохранить в «${folder}»',
			'screenChat.savedToFolder' => ({required Object folder}) => 'Сохранено в «${folder}»',
			'screenChat.mediaNotReady' => 'Файл ещё загружается',
			'screenChat.noAppToOpen' => 'Нет приложения, чтобы открыть этот файл',
			'screenChat.showInFinder' => 'Показать в Finder',
			'screenChat.showInFolder' => 'Показать в папке',
			'screenChat.galleryDenied' => 'Нет доступа к галерее — разрешите его в настройках',
			'screenChat.saveFailed' => 'Не удалось сохранить',
			'screenChat.copyFailed' => 'Не удалось скопировать',
			'screenChat.pasteFailed' => 'Не удалось вставить фото, видео или файл',
			'screenChat.dropFiles' => 'Отпустите файлы, чтобы отправить',
			'screenChat.edit' => 'Изменить',
			'screenChat.editing' => 'Редактирование',
			'screenChat.editMediaReplace' => 'Вложение будет заменено',
			'screenChat.editMediaAdd' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: 'Будет добавлено ${n} вложение', few: 'Будет добавлено ${n} вложения', many: 'Будет добавлено ${n} вложений', other: 'Будет добавлено ${n} вложения', ), 
			'screenChat.editMediaUploading' => ({required Object percent}) => 'Загрузка… ${percent}%',
			'screenChat.editMediaAlbumHint' => 'Нажмите на фото или видео над полем ввода, чтобы заменить его',
			'screenChat.editMediaLimit' => ({required Object n}) => 'В одном сообщении — не больше ${n} фото и видео',
			'screenChat.editMediaAlbumOnlyMedia' => 'В альбоме можно заменить только на фото или видео',
			'screenChat.editMediaReplaceItem' => 'Заменить',
			'screenChat.editMediaUndo' => 'Отменить замену',
			_ => null,
		} ?? switch (path) {
			'screenChat.edited' => 'изм.',
			'screenChat.delete' => 'Удалить',
			'screenChat.deleteTitle' => 'Удалить сообщение?',
			'screenChat.deleteMessage' => 'Сообщение будет удалено у всех участников чата.',
			'screenChat.you' => 'Вы',
			'screenChat.mute' => 'Выключить звук',
			'screenChat.unmute' => 'Включить звук',
			'screenChat.photo' => _root.screenChats.photo,
			'screenChat.video' => _root.screenChats.video,
			'screenChat.file' => _root.screenChats.file,
			'screenChat.voice' => _root.screenChats.voice,
			'screenChat.videoMessage' => _root.screenChats.videoMessage,
			'screenChat.selected' => ({required Object n}) => 'Выбрано: ${n}',
			'screenChat.search' => 'Поиск',
			'screenChat.searchNoResults' => 'Нет результатов',
			'screenChat.searchLoading' => 'Поиск…',
			'screenChat.searchOffline' => 'Нет соединения — показаны только сообщения на устройстве',
			'screenChat.unreadMessages' => 'Непрочитанные сообщения',
			'screenChat.select' => 'Выбрать',
			'screenChat.videoCompressing' => 'Сжатие видео',
			'screenChat.pin' => 'Закрепить',
			'screenChat.unpin' => 'Открепить',
			'screenChat.pinnedTitle' => 'Закреплённое сообщение',
			'screenChat.pinnedNumber' => ({required Object n}) => 'Закреплённое сообщение #${n}',
			'screenChat.unpinTitle' => 'Открепить сообщение?',
			'screenChat.pinTitle' => 'Закрепить сообщение?',
			'screenChat.scopeForBoth' => 'У меня и у собеседника',
			'screenChat.scopeForMe' => 'Только у меня',
			'screenChat.emojiSearch' => 'Поиск эмодзи',
			'screenChat.emoji' => 'Эмодзи',
			'screenChat.keyboard' => 'Клавиатура',
			'screenChat.pinnedServiceYou' => ({required Object text}) => 'Вы закрепили «${text}»',
			'screenChat.pinnedServiceYouMessage' => 'Вы закрепили сообщение',
			'screenChat.pinnedService' => ({required Object name, required Object text}) => '${name} закрепил(а) «${text}»',
			'screenChat.pinnedServiceMessage' => ({required Object name}) => '${name} закрепил(а) сообщение',
			'screenChat.pinnedList' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} закреплённое сообщение', few: '${n} закреплённых сообщения', many: '${n} закреплённых сообщений', other: '${n} закреплённых сообщения', ), 
			'screenChat.pinnedAll' => 'Все закреплённые',
			'screenChat.unpinAll' => 'Открепить все сообщения',
			'screenChat.unpinAllTitle' => 'Открепить все сообщения?',
			'screenChat.goToMessage' => 'Перейти к сообщению',
			'screenChat.sendSilent' => 'Отправить без звука',
			'screenChat.sendLater' => 'Отправить позже',
			'screenChat.slowMode' => 'Медленный режим',
			'screenChat.slowModeWait' => ({required Object time}) => 'В этом чате включён медленный режим. Следующее сообщение можно отправить через ${time}.',
			'screenChat.floodTitle' => 'Слишком часто',
			'screenChat.floodWait' => ({required Object time}) => 'Вы отправляете сообщения слишком часто. Следующее можно отправить через ${time}.',
			'screenChat.floodNewChats' => ({required Object time}) => 'Вы начинаете новые чаты слишком часто. Попробуйте через ${time}.',
			'screenChat.privacyRestricted' => 'Вы не можете написать в этот чат.',
			'screenChat.readOnly' => 'Только чтение: писать в эту группу нельзя.',
			'screenChat.blockedNote' => 'Вы заблокировали этого пользователя',
			'screenChat.unblock' => 'Разблокировать',
			'screenChat.retrySend' => 'Отправить ещё раз',
			'screenChat.slowModeOneMessage' => 'В медленном режиме можно отправить только одно сообщение за раз.',
			'screenChat.scheduledTitle' => 'Отложенные сообщения',
			'screenChat.schedule' => 'Запланировать',
			'screenChat.sendNow' => 'Отправить сейчас',
			'screenChat.reschedule' => 'Изменить время',
			'screenChat.deleteScheduledTitle' => 'Удалить отложенное сообщение?',
			'screenChat.scheduledHint' => 'Отложенные сообщения',
			'screenChat.linkPreview' => 'Предпросмотр ссылки',
			'screenChat.forward' => 'Переслать',
			'screenChat.forwardTo' => 'Переслать в…',
			'screenChat.forwardedFrom' => ({required Object name}) => 'Переслано от ${name}',
			'screenChat.forwardHidden' => 'Аккаунт скрыт пользователем',
			'screenChat.forwardedFromChannel' => ({required Object name}) => 'Переслано из ${name}',
			'screenChat.forwardChannelUnavailable' => 'Канал недоступен: вы не подписаны на него',
			'screenChat.forwardFrom' => ({required Object names}) => 'От: ${names}',
			'screenChat.forwardSenderHidden' => 'Без имени отправителя',
			'screenChat.forwardHideSender' => 'Скрыть имя отправителя',
			'screenChat.forwardShowSender' => 'Показать имя отправителя',
			'screenChat.forwardHideCaptions' => 'Скрыть подписи',
			'screenChat.forwardShowCaptions' => 'Показать подписи',
			'screenChat.forwardChangeRecipient' => 'Изменить получателя',
			'screenChat.forwardOptions' => 'Настройки пересылки',
			'screenChat.savedToFavorites' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: 'Сообщение сохранено в Избранном', few: 'Сообщения сохранены в Избранном', many: 'Сообщения сохранены в Избранном', other: 'Сообщения сохранены в Избранном', ), 
			'screenChat.forwardMessages' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: 'Переслать ${n} сообщение', few: 'Переслать ${n} сообщения', many: 'Переслать ${n} сообщений', other: 'Переслать ${n} сообщения', ), 
			'screenChat.deleteSelectedTitle' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: 'Удалить ${n} сообщение?', few: 'Удалить ${n} сообщения?', many: 'Удалить ${n} сообщений?', other: 'Удалить ${n} сообщения?', ), 
			'screenChat.deleteSelectedMessage' => 'Сообщения будут удалены у всех участников чата.',
			'screenChat.deleteMessageSelf' => 'Сообщение будет удалено из «Избранного».',
			'screenChat.deleteSelectedMessageSelf' => 'Сообщения будут удалены из «Избранного».',
			'screenChat.voiceSlideToCancel' => 'Влево — отмена',
			'screenChat.voiceHoldHint' => 'Удерживайте, чтобы записать',
			'screenChat.voiceDictateSpeak' => 'Говорите…',
			'screenChat.voiceDictateTarget' => 'Продиктовать текстом вместо голосового',
			'screenChat.voiceDictateTargetLabel' => 'Текст',
			'screenChat.voiceDictateRelease' => 'Отпустите — текст',
			'screenChat.voiceDictateUnsupported' => 'Диктовка недоступна: на устройстве нет офлайн-распознавания для языка приложения.',
			'screenChat.voiceDictateFailed' => 'Не удалось распознать речь',
			'screenChat.voiceRecordFailed' => 'Не удалось записать голосовое сообщение',
			'screenChat.voiceSendFailed' => 'Голосовое сообщение не отправлено',
			'screenChat.voicePreviewDelete' => 'Удалить запись',
			'screenChat.voicePreviewPlay' => 'Прослушать',
			'screenChat.voicePreviewPause' => 'Пауза',
			'screenChat.voicePreviewSend' => 'Отправить голосовое',
			'screenChat.voiceSpeed' => 'Скорость воспроизведения',
			'screenChat.micDeniedTitle' => 'Нет доступа к микрофону',
			'screenChat.micDeniedMessage' => 'Разрешите доступ к микрофону в настройках, чтобы записывать голосовые сообщения.',
			'screenChat.cameraDeniedTitle' => 'Нет доступа к камере',
			'screenChat.cameraDeniedMessage' => 'Разрешите доступ к камере в настройках, чтобы записывать видео-сообщения.',
			'screenChat.videoEditsLostTitle' => 'Видео не отправлено',
			'screenChat.videoEditsLostMessage' => 'Не удалось обработать видео с правками из редактора. Повторите попытку или отправьте видео без правок.',
			'screenChat.videoSendWithoutEdits' => 'Отправить без правок',
			'screenChat.videoUncompressedDecoder' => ({required Object codec}) => 'Видео отправлено без сжатия: на этом устройстве нет декодера \$${codec}.',
			'screenChat.videoHevcExtension' => 'Расширение видео HEVC',
			'screenChat.videoHevcExtensionHint' => 'Видео HEVC (обычно с iPhone) обрабатываются на этом устройстве без сжатия. Декодер HEVC для Windows — платное «Расширение видео HEVC» в Microsoft Store (около 1 \$).',
			'screenChat.videoHevcOpenFailed' => 'Не удалось открыть страницу расширения. Сделайте это вручную: Microsoft Store, «Расширение видео HEVC».',
			'screenChat.videoUncompressedCompress' => 'Видео отправлено без сжатия: обработать его не удалось.',
			'screenChat.videoHoldHint' => 'Удерживайте, чтобы записать видео',
			'screenChat.videoRecordFailed' => 'Не удалось записать видео-сообщение',
			'screenChat.videoSendFailed' => 'Видео-сообщение не отправлено',
			'screenChat.videoPreparing' => 'Обработка видео…',
			'screenChat.videoShape' => 'Форма видео',
			'screenChat.videoFlipCamera' => 'Сменить камеру',
			'screenChat.videoMute' => 'Выключить звук',
			'screenChat.videoUnmute' => 'Включить звук',
			'screenChat.videoPreviewDelete' => 'Удалить видео',
			'screenChat.videoPreviewSend' => 'Отправить видео',
			'screenChat.openSettings' => 'Настройки',
			'screenChat.hideWithSpoiler' => 'Скрыть под спойлер',
			'screenChat.removeSpoiler' => 'Убрать спойлер',
			'screenChat.videoHdOn' => 'Видео в HD: 1080p',
			'screenChat.videoHdOff' => 'Стандартное качество: 720p',
			'screenChat.videoSound' => 'Звук',
			'screenChat.videoMuted' => 'Без звука',
			'screenChat.videoCover' => 'Обложка',
			'screenChat.videoCoverSet' => 'Обложка выбрана',
			'screenChat.videoReset' => 'Сбросить',
			'screenChat.videoCrop' => 'Кадрировать',
			'screenChat.videoRotate' => 'Повернуть',
			'screenChat.videoAspectFree' => 'Свободно',
			'screenChat.videoAspectOriginal' => 'Исходное',
			'screenChat.videoAspectSquare' => 'Квадрат',
			'screenChat.videoEditFailed' => 'Не удалось открыть видео',
			'screenChat.photoDraw' => 'Рисовать',
			'screenChat.photoUndo' => 'Отменить',
			'screenChat.photoEditFailed' => 'Не удалось открыть фото',
			'screenChat.format' => 'Форматирование',
			'screenChat.formatBold' => 'Жирный',
			'screenChat.formatItalic' => 'Курсив',
			'screenChat.formatStrike' => 'Зачёркнутый',
			'screenChat.formatSpoiler' => 'Спойлер',
			'screenChat.formatCode' => 'Моноширинный',
			'screenChat.formatLink' => 'Ссылка',
			'screenChat.formatQuote' => 'Цитата',
			'screenChat.formatPlain' => 'Обычный',
			'screenChat.formatUnderline' => 'Подчёркнутый',
			'screenChat.formatPre' => 'Блок кода',
			'screenChat.formatMention' => 'Упомянуть',
			'screenChat.formatQuoteExpandable' => 'Сворачиваемая цитата',
			'screenChat.textMenu.lookUp' => ({required Object text}) => 'Найти «${text}»',
			'screenChat.textMenu.searchGoogle' => 'Искать в Google',
			'screenChat.textMenu.cut' => 'Вырезать',
			'screenChat.textMenu.copy' => 'Скопировать',
			'screenChat.textMenu.paste' => 'Вставить',
			'screenChat.textMenu.share' => 'Поделиться',
			'screenChat.textMenu.spelling' => 'Правописание и грамматика',
			'screenChat.textMenu.checkNow' => 'Проверить документ сейчас',
			'screenChat.textMenu.learnSpelling' => 'Запомнить написание',
			'screenChat.textMenu.ignoreSpelling' => 'Пропустить написание',
			'screenChat.textMenu.noGuesses' => 'Нет вариантов',
			'screenChat.textMenu.transformations' => 'Преобразования',
			'screenChat.textMenu.upper' => 'Сделать заглавными',
			'screenChat.textMenu.lower' => 'Сделать строчными',
			'screenChat.textMenu.capitalize' => 'Каждое слово с заглавной',
			'screenChat.textMenu.speech' => 'Речь',
			'screenChat.textMenu.startSpeaking' => 'Начать говорить',
			'screenChat.textMenu.stopSpeaking' => 'Прекратить говорить',
			'screenChat.mentionPickTitle' => 'Кого упомянуть',
			'screenChat.linkTitle' => 'Добавить ссылку',
			'screenChat.linkAdd' => 'Добавить',
			'screenChat.uploadProgress' => ({required Object done, required Object total}) => '${done} из ${total}',
			'screenChat.kb' => 'КБ',
			'screenChat.mb' => 'МБ',
			'screenChat.gb' => 'ГБ',
			'screenChat.mediaCounter' => ({required Object current, required Object total}) => '${current} из ${total}',
			'screenChat.addCaption' => 'Добавить подпись…',
			'screenChat.send' => 'Отправить',
			'screenChat.attachMedia' => 'Фото или видео',
			'screenSettings.settings' => 'Настройки',
			'screenSettings.myProfile' => 'Мой профиль',
			'screenSettings.devices' => _root.screenSettingsDevices.devices,
			'screenSettings.language' => 'Язык',
			'screenSettings.appearance' => _root.screenSettingsAppearance.appearance,
			'screenSettings.folders' => _root.screenChatFolders.folders,
			'screenSettings.notifications' => _root.screenSettingsNotifications.notifications,
			'screenSettings.dataAndStorage' => _root.screenSettingsData.dataAndStorage,
			'screenSettings.privacyAndSecurity' => 'Конфиденциальность',
			'screenSettings.aboutApplication' => 'О приложении',
			'screenSettings.ticketsMy' => 'Служба поддержки',
			'screenSettings.licenses' => 'Лицензии',
			'screenSettings.logs' => 'Логи',
			'screenSettings.logout' => 'Выйти',
			'screenSettings.addAccount' => 'Добавить аккаунт',
			'screenSettings.accountsLimit' => ({required Object count}) => 'Можно добавить не больше ${count} аккаунтов',
			'screenSettings.general' => 'Общие',
			'screenSettings.launchAtLogin' => 'Запускать при входе в систему',
			'screenSettings.launchAtLoginApproval' => 'Разрешите Iperon в Системных настройках → Основные → Объекты входа',
			'screenSettings.launchAtLoginFailed' => ({required Object error}) => 'Не удалось изменить автозапуск: ${error}',
			'screenSettings.trayOpen' => 'Открыть Iperon',
			'screenSettings.trayQuit' => 'Завершить Iperon',
			'screenSettings.trayUpdates' => 'Проверить обновления…',
			'screenSettings.accountSwitchCallActive' => 'Во время звонка аккаунт не переключить',
			'screenSettingsGeneral.checkUpdates' => 'Проверить обновления',
			'screenSettingsGeneral.updateAvailable' => ({required Object version}) => 'Доступна новая версия ${version}',
			'screenSettingsGeneral.upToDate' => 'Установлена последняя версия',
			'screenSettingsGeneral.updatesOff' => 'Обновления в этой сборке выключены',
			'screenSettingsGeneral.calls' => 'Звонки',
			'screenSettingsGeneral.noCamera' => 'Камера не найдена',
			'screenSettingsGeneral.general' => 'Общие',
			'screenSettingsGeneral.sendMessage' => 'Отправка сообщения',
			'screenSettingsGeneral.newLineShiftEnter' => 'Shift + Enter — новая строка',
			'screenSettingsGeneral.newLineEnter' => 'Enter — новая строка',
			'screenSettingsGeneral.microphone' => 'Микрофон',
			'screenSettingsGeneral.camera' => 'Камера',
			'screenSettingsGeneral.systemDefault' => 'Как в системе',
			'screenSettingsGeneral.microphoneNoAccess' => 'Нет доступа к микрофону',
			'screenSettingsGeneral.cameraNoAccess' => 'Нет доступа к камере',
			'screenSettingsGeneral.allow' => 'Разрешить',
			'screenSettingsGeneral.openSettings' => 'Открыть настройки',
			'screenSettingsGeneral.microphoneHint' => 'Для голосовых сообщений и звонков.',
			'screenSettingsGeneral.cameraHint' => 'Для видеозвонков. Камера включена, только пока открыт этот экран или идёт звонок.',
			'screenSettingsGeneral.speaker' => 'Динамик',
			'screenSettingsGeneral.testSpeaker' => 'Проверить звук',
			'screenSettingsGeneral.speakerHint' => 'Звук звонков. Выбранное устройство сразу проиграет короткий звук.',
			'screenSettingsNotifications.notifications' => 'Уведомления и звуки',
			'screenSettingsNotifications.messageNotifications' => 'Уведомления о сообщениях',
			'screenSettingsNotifications.privateChats' => 'Личные чаты',
			'screenSettingsNotifications.groups' => 'Группы',
			'screenSettingsNotifications.channels' => 'Каналы',
			'screenSettingsNotifications.on' => 'Вкл.',
			'screenSettingsNotifications.off' => 'Выкл.',
			'screenSettingsNotifications.events' => 'События',
			'screenSettingsNotifications.contactJoined' => 'Контакт присоединился к Iperon',
			'screenSettingsNotifications.missedCalls' => 'Пропущенные звонки',
			'screenSettingsNotifications.reactions' => 'Реакции',
			'screenSettingsNotifications.reactionsPrivate' => 'В личных чатах',
			'screenSettingsNotifications.reactionsGroups' => 'В группах',
			'screenSettingsNotifications.reactionsFrom' => 'Уведомлять о реакциях от',
			'screenSettingsNotifications.reactionsFromShort' => 'От кого',
			'screenSettingsNotifications.reactionsFromAll' => 'Всех',
			'screenSettingsNotifications.reactionsFromContacts' => 'Моих контактов',
			'screenSettingsNotifications.reactionsNote' => 'Уведомления о реакциях на ваши сообщения. В каналах реакции анонимные — о них не уведомляем.',
			'screenSettingsNotifications.showNotifications' => 'Показывать уведомления',
			'screenSettingsNotifications.messagePreview' => 'Предпросмотр сообщений',
			'screenSettingsNotifications.sound' => 'Звук',
			'screenSettingsNotifications.messagePreviewNote' => 'Без предпросмотра в уведомлении видно только, от кого сообщение.',
			'screenSettingsNotifications.settingsSyncNote' => 'Настройки действуют на всех ваших устройствах.',
			'screenSettingsNotifications.permissionMissingTitle' => 'Уведомления выключены',
			'screenSettingsNotifications.permissionMissingMessage' => 'Iperon не может показывать уведомления на этом устройстве — настройки ниже не сработают.',
			'screenSettingsNotifications.enable' => 'Включить',
			'screenSettingsNotifications.loadError' => 'Не удалось загрузить настройки',
			'screenSettingsNotifications.offlineNote' => 'Нет соединения. Изменение станет доступно, когда появится сеть.',
			'screenSettingsNotifications.retry' => 'Повторить',
			'screenSettingsData.dataAndStorage' => 'Данные и память',
			'screenSettingsData.usage' => 'Использование',
			'screenSettingsData.voiceMessages' => 'Голосовые сообщения',
			'screenSettingsData.voiceSpeed' => 'Скорость голосовых',
			'screenSettingsData.dictation' => 'Диктовка в голосовых сообщениях',
			'screenSettingsData.dictationNoteSpeech' => 'При включении система спросит разрешение на распознавание речи. Распознавание — на устройстве',
			'screenSettingsData.dictationNoteBridge' => 'Голосовое записывается вместе с текстом. Для этого в Speech Services by Google нужен офлайн-язык',
			'screenSettingsData.dictationNoteGesture' => 'Удерживайте микрофон и потяните к «Текст», чтобы продиктовать текст вместо голосового',
			'screenSettingsData.speechNoAccessTitle' => 'Нет доступа к распознаванию речи',
			'screenSettingsData.speechRestrictedTitle' => 'Распознавание речи ограничено системой',
			'screenSettingsData.storageUsage' => 'Использование памяти',
			'screenSettingsData.networkUsage' => 'Использование трафика',
			'screenSettingsData.storageNote' => 'Сколько места занимают файлы чатов на этом устройстве и сколько трафика потратил Iperon.',
			'screenSettingsData.downloads' => 'Загрузки',
			'screenSettingsData.downloadsDir' => 'Папка для загрузок',
			'screenSettingsData.downloadsDefault' => 'Загрузки/Iperon',
			'screenSettingsData.downloadsReset' => 'По умолчанию',
			'screenSettingsData.downloadsNote' => 'Сюда сохраняются файлы из чатов, а также файлы, которые вы открываете или показываете в Finder.',
			'screenSettingsData.downloadsNoteWindows' => 'Сюда сохраняются файлы из чатов, а также файлы, которые вы открываете или показываете в Проводнике.',
			'screenSettingsData.calculating' => 'Подсчёт…',
			'screenSettingsData.onDevice' => 'на этом устройстве',
			'screenSettingsData.photos' => 'Фото',
			'screenSettingsData.videos' => 'Видео',
			'screenSettingsData.files' => 'Файлы',
			'screenSettingsData.audio' => 'Музыка и голосовые',
			'screenSettingsData.other' => 'Аватарки и прочее',
			'screenSettingsData.clearCache' => 'Очистить кэш',
			'screenSettingsData.clearCacheSize' => ({required Object size}) => 'Очистить кэш · ${size}',
			'screenSettingsData.clearCacheTitle' => 'Очистить кэш?',
			'screenSettingsData.clearCacheMessage' => 'Файлы удалятся только с этого устройства. Они останутся в облаке Iperon — их можно будет скачать снова.',
			'screenSettingsData.clear' => 'Очистить',
			'screenSettingsData.cacheNote' => 'Аватарки контактов и групп не удаляются.',
			'screenSettingsData.keepMedia' => 'Хранить медиа',
			'screenSettingsData.keepMediaNote' => 'Файлы, которые вы не открывали дольше этого срока, удалятся с устройства, но останутся в облаке.',
			'screenSettingsData.days3' => '3 дня',
			'screenSettingsData.week' => '1 неделя',
			'screenSettingsData.month' => '1 месяц',
			'screenSettingsData.forever' => 'Всегда',
			'screenSettingsData.maxCache' => 'Максимальный размер кэша',
			'screenSettingsData.maxCacheNote' => 'Когда кэш станет больше, удалятся файлы, которые дольше всего не открывали.',
			'screenSettingsData.unlimited' => '∞',
			'screenSettingsData.chats' => 'Чаты',
			'screenSettingsData.otherChats' => 'Другие чаты',
			'screenSettingsData.clearChatTitle' => ({required Object title}) => 'Очистить файлы «${title}»?',
			'screenSettingsData.service' => 'Прочее',
			'screenSettingsData.database' => 'База данных',
			'screenSettingsData.databaseNote' => 'База — это сообщения, настройки и неотправленные файлы, она не очищается. Анимированные эмодзи и временные файлы скачаются или создадутся снова.',
			'screenSettingsData.emoji' => 'Анимированные эмодзи',
			'screenSettingsData.temp' => 'Временные файлы',
			'screenSettingsData.empty' => 'Нет скачанных файлов',
			'screenSettingsData.mobile' => 'Мобильная сеть',
			'screenSettingsData.wifi' => 'Wi-Fi',
			'screenSettingsData.messages' => 'Сообщения',
			'screenSettingsData.calls' => 'Звонки',
			'screenSettingsData.total' => 'Всего',
			'screenSettingsData.sent' => 'Отправлено',
			'screenSettingsData.received' => 'Получено',
			'screenSettingsData.resetStatistics' => 'Сбросить статистику',
			'screenSettingsData.resetTitle' => 'Сбросить статистику?',
			'screenSettingsData.resetMessage' => 'Счётчики трафика по мобильной сети и Wi-Fi обнулятся.',
			'screenSettingsData.reset' => 'Сбросить',
			'screenSettingsData.since' => ({required Object date}) => 'Статистика с ${date}',
			'screenSettingsData.noTraffic' => 'Трафика пока не было',
			'screenSettingsData.networkNote' => 'Iperon считает трафик сам, без служебных заголовков соединения, поэтому оператор может насчитать немного больше.',
			'screenDeveloper.developer' => 'Разработчик',
			'screenDeveloper.logs' => _root.screenSettings.logs,
			'screenDeveloper.exportLogs' => 'Экспорт логов',
			'screenDeveloper.callPreview' => 'Превью экрана звонка',
			'screenDeveloper.accounts' => 'Аккаунты (разработка)',
			'screenDeveloper.accountsNew' => 'Добавить аккаунт',
			'screenDeveloper.accountsActive' => 'активный',
			'screenDeveloper.accountsEmpty' => 'без входа',
			'screenDeveloper.accountsCallActive' => 'Во время звонка аккаунт не переключить',
			'screenDeveloper.chatsDemo' => 'Демо чатов',
			'screenDeveloper.callsRelayOnly' => 'Звонки только через TURN',
			'screenDeveloper.testPush' => 'Тестовое уведомление',
			'screenDeveloper.testPushSent' => ({required Object apns, required Object fcm, required Object failed}) => 'Отправлено: APNs — ${apns}, FCM — ${fcm}, ошибок — ${failed}. Сверните приложение или заблокируйте экран, чтобы проверить доставку в фоне.',
			'screenDeveloper.testPushNoTokens' => 'Ни у одного вашего устройства нет push-токена. Проверьте, что уведомления разрешены, и перезапустите приложение.',
			'screenDeveloper.testPushError' => ({required Object error}) => 'Не удалось отправить: ${error}',
			'screenDeveloper.testPushEncrypted' => 'Тестовое уведомление (шифрованное)',
			'screenDeveloper.testPushQueued' => 'Поставлено в очередь сервера. На Android придёт «Шифрованное тестовое уведомление: расшифровка работает», на iPhone пока — «Новое уведомление» (расшифровка на iOS появится позже).',
			'screenDeveloper.serverConfig' => 'Обновить настройки с сервера',
			'screenDeveloper.serverConfigHint' => 'Флаги из админки («Настройки»)',
			'screenDeveloper.serverConfigUpdated' => 'Новые настройки применены.',
			'screenDeveloper.serverConfigUnchanged' => 'Изменений нет — настройки уже актуальные.',
			'screenDeveloper.serverConfigError' => 'Не удалось загрузить настройки с сервера.',
			'screenDeveloper.bootstrapConfig' => 'Обновить адреса серверов',
			'screenDeveloper.bootstrapConfigInfo' => ({required Object serial, required Object environment, required Object address}) => 'config.json №${serial} · ${environment} · ${address}',
			'screenDeveloper.bootstrapConfigUpdated' => 'Новый config.json применён. Адрес сервера сменится при переключении аккаунта или после перезапуска приложения.',
			'screenDeveloper.bootstrapConfigUnchanged' => 'Изменений нет — config.json уже актуальный.',
			'screenDeveloper.bootstrapConfigError' => 'Не удалось загрузить config.json ни с одного адреса.',
			'screenSettingsAppearance.appearance' => 'Оформление',
			'screenSettingsAppearance.colorTheme' => 'Цветовая тема',
			'screenSettingsAppearance.colorThemeDefault' => 'Синяя',
			'screenSettingsAppearance.colorThemeGreen' => 'Зелёная',
			'screenSettingsAppearance.colorThemePurple' => 'Фиолетовая',
			'screenSettingsAppearance.colorThemeOrange' => 'Оранжевая',
			'screenSettingsAppearance.darkMode' => 'Тёмная тема',
			'screenSettingsAppearance.darkModeSystem' => 'Системная',
			'screenSettingsAppearance.darkModeAlwaysOn' => 'Всегда включена',
			'screenSettingsAppearance.darkModeDisabled' => 'Отключена',
			'screenSettingsAppearance.darkModeSystemDescription' => 'Как в настройках устройства',
			'screenSettingsAppearance.darkModeAlwaysOnDescription' => 'Тёмная тема всегда включена',
			'screenSettingsAppearance.darkModeDisabledDescription' => 'Тёмная тема отключена',
			'screenSettingsAppearance.blurOnInactive' => 'Размытие в неактивном состоянии',
			'screenSettingsAppearance.blurOnInactiveDescription' => 'Приложение отображается размытым в списке открытых приложений',
			'screenSettingsAppearance.chatThemes' => 'Темы для чатов',
			'screenSettingsAppearance.quickReaction' => 'Быстрая реакция',
			'screenSettingsAppearance.quickReactionDescription' => 'Ставится двойным тапом по сообщению',
			'screenChatInfo.message' => 'Сообщение',
			'screenChatInfo.call' => 'Звонок',
			'screenChatInfo.video' => 'Видео',
			'screenChatInfo.mute' => 'Выкл. звук',
			'screenChatInfo.unmute' => 'Вкл. звук',
			'screenChatInfo.sound' => 'Звук',
			'screenChatInfo.search' => 'Поиск',
			'screenChatInfo.about' => 'О себе',
			'screenChatInfo.description' => 'Описание',
			'screenChatInfo.username' => 'Имя пользователя',
			'screenChatInfo.link' => 'Ссылка',
			'screenChatInfo.tabMembers' => 'Участники',
			'screenChatInfo.tabSubscribers' => 'Подписчики',
			'screenChatInfo.tabMedia' => 'Медиа',
			'screenChatInfo.tabFiles' => 'Файлы',
			'screenChatInfo.tabLinks' => 'Ссылки',
			'screenChatInfo.tabVoice' => 'Голосовые',
			'screenChatInfo.emptyMedia' => 'Здесь будут фото и видео из чата',
			'screenChatInfo.emptyFiles' => 'Здесь будут файлы из чата',
			'screenChatInfo.emptyLinks' => 'Здесь будут ссылки из чата',
			'screenChatInfo.emptyVoice' => 'Здесь будут голосовые сообщения',
			'screenChatInfo.roleOwner' => 'владелец',
			'screenChatInfo.roleAdmin' => 'админ',
			'screenChatInfo.roleReader' => 'только чтение',
			'screenChatInfo.roleCommunityOwner' => 'владелец сообщества',
			'screenChatInfo.roleCommunityAdmin' => 'админ сообщества',
			'screenChatInfo.roleModerator' => 'модератор',
			'screenChatInfo.membersSearch' => 'Имя или @username',
			'screenChatInfo.membersNotFound' => 'Никого не найдено',
			'screenChatInfo.membersSearchNote' => 'По имени ищутся админы, недавно активные и ваши контакты, остальные — по @username.',
			'screenChatInfo.membersHiddenNote' => 'Список участников видят только админы.',
			'screenChatInfo.communityDefaults' => 'Как в сообществе',
			'screenChatInfo.communityDefaultsOwn' => ({required Object list}) => 'Свои: ${list}',
			'screenChatInfo.communityDefaultsTitle' => 'Вернуть настройки сообщества?',
			'screenChatInfo.communityDefaultsMessage' => 'Права новых участников, медленный режим, реакции и ограничения для новичков снова будут как в сообществе и будут меняться вместе с ним.',
			'screenChatInfo.communityDefaultsReset' => 'Вернуть',
			'screenChatInfo.inheritedDefaultRole' => 'права новых участников',
			'screenChatInfo.inheritedSlowMode' => 'медленный режим',
			'screenChatInfo.inheritedReactions' => 'реакции',
			'screenChatInfo.inheritedNewcomer' => 'ограничения для новичков',
			'screenChatInfo.you' => 'Вы',
			'screenChatInfo.addMembers' => 'Добавить участников',
			'screenChatInfo.add' => 'Добавить',
			'screenChatInfo.sendMessage' => 'Написать сообщение',
			'screenChatInfo.allowWriting' => 'Разрешить писать',
			'screenChatInfo.makeReadOnly' => 'Только чтение',
			'screenChatInfo.removeMember' => 'Исключить',
			'screenChatInfo.removeMemberTitle' => ({required Object name}) => 'Исключить ${name}?',
			'screenChatInfo.removeMemberMessage' => 'Вернуться можно будет по ссылке-приглашению.',
			'screenChatInfo.banMember' => 'Заблокировать',
			'screenChatInfo.banMemberTitle' => ({required Object name}) => 'Заблокировать ${name}?',
			'screenChatInfo.banMemberMessage' => 'Участник будет исключён и не сможет вернуться по ссылкам-приглашениям, пока его не разблокируют.',
			'screenChatInfo.removeInCommunityMessage' => 'Участник останется в сообществе и сможет вступить в чат снова.',
			'screenChatInfo.banInCommunityTitle' => ({required Object name}) => 'Заблокировать ${name} в сообществе?',
			'screenChatInfo.banInCommunityMessage' => 'Участник будет исключён из сообщества и всех его чатов и не сможет вернуться, пока его не разблокируют.',
			'screenChatInfo.banned' => 'Заблокированные',
			'screenChatInfo.bannedEmpty' => 'Заблокированных нет',
			'screenChatInfo.bannedFooter' => 'Заблокированные не могут вступить по ссылкам-приглашениям. Если добавить вручную — блокировка снимется.',
			'screenChatInfo.bannedLoadFailed' => 'Не удалось загрузить список: нет соединения.',
			'screenChatInfo.unban' => 'Разблокировать',
			'screenChatInfo.banUser' => 'Заблокировать пользователя',
			'screenChatInfo.banUserPick' => 'Кого заблокировать',
			'screenChatInfo.banUserEmpty' => 'Некого заблокировать: нет контактов и участников, которых можно заблокировать.',
			'screenChatInfo.banUserMessage' => 'Не сможет вступить ни по ссылке, ни заявкой, ни по публичному имени. Если он в группе — будет исключён.',
			'screenChatInfo.reactions' => 'Реакции',
			'screenChatInfo.reactionsAll' => 'Все реакции',
			'screenChatInfo.reactionsSome' => 'Некоторые',
			'screenChatInfo.reactionsNone' => 'Нет реакций',
			'screenChatInfo.reactionsAllShort' => 'Все',
			'screenChatInfo.reactionsNoneShort' => 'Выкл.',
			'screenChatInfo.reactionsFooter' => 'Какие реакции участники могут ставить на сообщения. Уже поставленные реакции останутся.',
			'screenChatInfo.reactionsPick' => 'Разрешённые реакции',
			'screenChatInfo.reactionsPickAdd' => 'Добавить',
			'screenChatInfo.reactionsPickLimit' => ({required Object n}) => 'Можно разрешить не больше ${n} реакций',
			'screenChatInfo.maxReactions' => 'Максимум реакций под постом',
			'screenChatInfo.maxReactionsFooter' => 'Сколько разных реакций может быть под одним постом, в том числе под уже опубликованными. Когда лимит набран, можно ставить только те реакции, что уже есть под постом.',
			'screenChatInfo.slowMode' => 'Медленный режим',
			'screenChatInfo.slowModeOff' => 'Выкл.',
			'screenChatInfo.slowModeSeconds' => ({required Object n}) => '${n} с',
			'screenChatInfo.slowModeMinutes' => ({required Object n}) => '${n} мин',
			'screenChatInfo.slowModeHours' => ({required Object n}) => '${n} ч',
			'screenChatInfo.slowModeFooter' => 'Участники смогут отправлять не больше одного сообщения за выбранный интервал. На админов ограничение не действует.',
			'screenChatInfo.deleteChat' => 'Удалить чат',
			'screenChatInfo.leaveGroup' => 'Покинуть группу',
			'screenChatInfo.leaveChannel' => 'Покинуть канал',
			'screenChatInfo.leaveCommunity' => 'Покинуть сообщество',
			'screenChatInfo.leaveShort' => 'Покинуть',
			'screenChatInfo.deleteChatTitle' => ({required Object name}) => 'Удалить чат с ${name}?',
			'screenChatInfo.leaveGroupTitle' => ({required Object name}) => 'Покинуть «${name}»?',
			'screenChatInfo.deleteGroup' => 'Удалить группу',
			'screenChatInfo.deleteChannel' => 'Удалить канал',
			'screenChatInfo.deleteCommunity' => 'Удалить сообщество',
			'screenChatInfo.deleteShort' => 'Удалить',
			'screenChatInfo.more' => 'Ещё',
			'screenChatInfo.deleteInCommunityTitle' => ({required Object name}) => 'Удалить «${name}»?',
			'screenChatInfo.deleteInCommunityMessage' => 'Чат удалится у всех участников сообщества.',
			'screenChatInfo.deleteCommunityMessage' => 'Сообщество удалится вместе со всеми его группами и каналами.',
			'screenChatInfo.communityChats' => 'Чаты',
			'screenChatInfo.communityChatsFooter' => 'Участники сообщества вступают в группы и каналы одним нажатием, в закрытые темы — по заявке.',
			'screenChatInfo.announcements' => 'Объявления',
			'screenChatInfo.closedTopic' => 'По заявке',
			'screenChatInfo.hiddenTopic' => 'Скрытая',
			'screenChatInfo.createGroup' => 'Создать группу',
			'screenChatInfo.createChannel' => 'Создать канал',
			'screenChatInfo.join' => 'Вступить',
			'screenChatInfo.requestPending' => 'Ждёт',
			'screenChatInfo.joinCommunity' => 'Вступить в сообщество',
			'screenChatInfo.phone' => 'Телефон',
			'screenChatInfo.address' => 'Адрес',
			'screenChatInfo.route' => 'Маршрут',
			'screenChatInfo.routeYandex' => 'Яндекс Карты',
			'screenChatInfo.route2gis' => '2ГИС',
			'screenChatInfo.lastSeenMinutes' => ({required Object n}) => 'был(а) ${n} мин. назад',
			'screenChatInfo.lastSeenAt' => ({required Object time}) => 'был(а) в ${time}',
			'screenChatInfo.lastSeenYesterday' => ({required Object time}) => 'был(а) вчера в ${time}',
			'screenChatInfo.lastSeenDate' => ({required Object date}) => 'был(а) ${date}',
			'screenChatThemes.title' => _root.screenSettingsAppearance.chatThemes,
			'screenChatThemes.pattern' => 'Узор',
			'screenChatThemes.intensity' => 'Интенсивность узора',
			'screenChatThemes.color' => 'Цвет',
			'screenChatThemes.footer' => 'Обои показываются во всех чатах и в переписке с поддержкой на этом устройстве и сами подстраиваются под светлую и тёмную тему.',
			'screenChatThemes.previewName' => 'Анна',
			'screenChatThemes.previewIncoming' => 'Привет! Как тебе новые обои? 🎨',
			'screenChatThemes.previewOutgoing' => 'Отлично смотрятся, оставлю эти 😍',
			'screenChatThemes.patternChat' => 'Общение',
			'screenChatThemes.patternSpace' => 'Космос',
			'screenChatThemes.patternNature' => 'Природа',
			'screenChatThemes.patternMusic' => 'Музыка',
			'screenChatThemes.patternGeometry' => 'Геометрия',
			'screenChatThemes.patternFood' => 'Еда',
			'screenSettingsDevices.devices' => 'Устройства',
			'screenSettingsDevices.thisDevice' => 'Это устройство',
			'screenSettingsDevices.deviceSessionListTileSubtitle' => ({required Object location, required Object updateAt}) => '${location} · ${updateAt}',
			'screenSettingsDevices.terminateAllOtherDeviceSessions' => 'Завершить все другие сеансы',
			'screenSettingsDevices.activeDeviceSession' => 'Активные сеансы',
			'screenSettingsDevices.terminateDeviceSession' => 'Завершить сеанс',
			'screenSettingsDevices.areYouSureYouLogOutFromThisDevice' => 'Вы уверены, что хотите выйти на этом устройстве?',
			'screenSettingsDevices.cancel' => _root.common.cancel,
			'screenSettingsDevices.online' => _root.common.online,
			'screenSettingsDevices.terminate' => 'Завершить',
			'screenSettingsDevices.session' => 'Сеанс',
			'screenSettingsDevices.device' => 'Устройство',
			'screenSettingsDevices.application' => 'Приложение',
			'screenSettingsDevices.version' => 'Версия',
			'screenSettingsDevices.os' => 'ОС',
			'screenSettingsDevices.connection' => 'Подключение',
			'screenSettingsDevices.location' => 'Геопозиция',
			'screenSettingsDevices.firstLoginDate' => 'Дата первого входа',
			'screenSettingsDevices.lastActivityDate' => 'Последняя активность',
			'screenSettingsDevices.unknownDate' => 'Неизвестна',
			_ => null,
		} ?? switch (path) {
			'screenSettingsDevices.acceptOnDevice' => 'Принимать на этом устройстве',
			'screenSettingsDevices.newSecretChats' => 'Новые секретные чаты',
			'screenSettingsDevices.incomingCalls' => 'Входящие звонки',
			'screenSettingsDevices.sessionNotFound' => 'Сеанс уже завершён',
			'screenSettingsDevices.changeNotConfirmed' => 'Сервер не подтвердил изменение. Проверьте подключение и попробуйте снова.',
			'screenTickets.title' => 'Мои обращения',
			'screenTickets.newTicket' => 'Новое обращение',
			'screenTickets.empty' => 'Сообщите об ошибке или предложите идею — поддержка ответит здесь.',
			'screenTickets.loadFailed' => 'Не удалось загрузить обращения',
			'screenTickets.retry' => 'Повторить',
			'screenTickets.stale' => 'Не удалось обновить — показаны сохранённые обращения. Нажмите, чтобы повторить.',
			'screenTickets.statusNew' => 'Новый',
			'screenTickets.statusInProgress' => 'В обработке',
			'screenTickets.statusClosed' => 'Закрыт',
			'screenTickets.statusDone' => 'Выполнено',
			'screenTickets.categoryBug' => 'Ошибка',
			'screenTickets.categoryFeature' => 'Предложение',
			'screenTickets.categoryQuestion' => 'Вопрос',
			'screenTickets.newAnswer' => 'Новый ответ',
			'screenTickets.comments' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} комментарий', few: '${n} комментария', many: '${n} комментариев', other: '${n} комментария', ), 
			'screenTickets.wait.hours' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} час', few: '${n} часа', many: '${n} часов', other: '${n} часа', ), 
			'screenTickets.wait.minutes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} минута', few: '${n} минуты', many: '${n} минут', other: '${n} минуты', ), 
			'screenTickets.wait.seconds' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} секунда', few: '${n} секунды', many: '${n} секунд', other: '${n} секунды', ), 
			'screenTickets.create.title' => 'Новое обращение',
			'screenTickets.create.category' => 'Категория',
			'screenTickets.create.subject' => 'Тема',
			'screenTickets.create.subjectPlaceholder' => 'Коротко: что случилось',
			'screenTickets.create.description' => 'Описание',
			'screenTickets.create.descriptionPlaceholder' => 'Что вы делали, что ожидали и что получилось',
			'screenTickets.create.attachments' => 'Вложения',
			'screenTickets.create.attachmentsHint' => ({required Object count, required Object size}) => 'До ${count} файлов по ${size} МБ — скриншоты, фото или любой файл.',
			'screenTickets.create.addAttachment' => 'Добавить файл',
			'screenTickets.create.removeAttachment' => 'Убрать файл',
			'screenTickets.create.deviceCaption' => ({required Object device, required Object os, required Object version, required Object build}) => 'Сведения об устройстве будут отправлены автоматически: ${device}, ${os}, Iperon ${version} (${build}).',
			'screenTickets.create.send' => 'Отправить обращение',
			'screenTickets.create.sending' => ({required Object percent}) => 'Отправка… ${percent}%',
			'screenTickets.card.number' => 'Номер',
			'screenTickets.card.copyNumber' => 'Скопировать номер',
			'screenTickets.card.numberCopied' => 'Номер обращения скопирован',
			'screenTickets.card.created' => ({required Object date}) => 'Создано ${date}',
			'screenTickets.card.category' => 'Категория',
			'screenTickets.card.description' => 'Описание',
			'screenTickets.card.attachments' => 'Вложения',
			'screenTickets.card.openFile' => 'Открыть',
			'screenTickets.card.downloading' => 'Загрузка…',
			'screenTickets.card.device' => 'Сведения об устройстве',
			'screenTickets.card.deviceValue' => ({required Object kind, required Object os, required Object app}) => '${kind}, ${os}, Iperon ${app}',
			'screenTickets.card.devicePhone' => 'Телефон',
			'screenTickets.card.deviceTablet' => 'Планшет',
			'screenTickets.card.deviceComputer' => 'Компьютер',
			'screenTickets.card.deviceModel' => 'Модель',
			'screenTickets.card.deviceSystem' => 'Система',
			'screenTickets.card.deviceApp' => 'Приложение',
			'screenTickets.card.deviceLocale' => 'Язык',
			'screenTickets.card.deviceEmulator' => 'Эмулятор (не физическое устройство)',
			'screenTickets.card.fixedIn' => ({required Object version}) => 'Исправлено в версии ${version}',
			'screenTickets.card.support' => 'Поддержка Iperon',
			'screenTickets.card.you' => 'Вы',
			'screenTickets.card.statusChanged' => ({required Object status}) => 'Статус изменён на «${status}»',
			'screenTickets.card.inputPlaceholder' => 'Сообщение поддержке',
			'screenTickets.card.send' => 'Отправить',
			'screenTickets.card.finishedNote' => 'Обращение закрыто. Поддержка больше не ответит по нему — при необходимости заведите новое.',
			'screenTickets.card.closeTicket' => 'Закрыть обращение',
			'screenTickets.card.closeTitle' => 'Закрыть обращение?',
			'screenTickets.card.closeMessage' => 'Поддержка больше не ответит по этому обращению. Отменить закрытие нельзя.',
			'screenTickets.error.subject' => ({required Object count}) => 'Укажите тему — до ${count} символов.',
			'screenTickets.error.description' => ({required Object count}) => 'Укажите описание — до ${count} символов.',
			'screenTickets.error.commentTooLong' => ({required Object count}) => 'Сообщение слишком длинное — до ${count} символов.',
			'screenTickets.error.tooManyFiles' => ({required Object count}) => 'Можно прикрепить не больше ${count} файлов.',
			'screenTickets.error.fileTooLarge' => ({required Object size}) => 'Файл больше ${size} МБ прикрепить нельзя.',
			'screenTickets.error.upload' => 'Файл не загрузился. Проверьте соединение и попробуйте ещё раз.',
			'screenTickets.error.attachment' => 'Сервер не принял файлы обращения. Попробуйте ещё раз.',
			'screenTickets.error.closed' => 'Обращение уже закрыто — написать поддержке по нему нельзя.',
			'screenTickets.error.limit' => 'У вас слишком много открытых обращений. Дождитесь ответа поддержки или закройте лишние.',
			'screenTickets.error.invalid' => 'Сервер отклонил обращение. Проверьте тему, описание и вложения.',
			'screenTickets.error.notFound' => 'Обращение не найдено.',
			'screenTickets.error.disabled' => 'Обращения в поддержку временно отключены.',
			'screenTickets.error.flood' => ({required Object time}) => 'Слишком много действий подряд. Попробуйте через ${time}.',
			'screenTickets.error.unknown' => 'Не получилось. Попробуйте ещё раз.',
			'screenTickets.error.download' => 'Файл не загрузился. Проверьте соединение и попробуйте ещё раз.',
			'screenSettingsAboutApplication.aboutApplication' => _root.screenSettings.aboutApplication,
			'screenSettingsAboutApplication.version' => ({required Object version, required Object build}) => 'Версия ${version} (${build})',
			'screenSettingsAboutApplication.licenses' => 'Лицензии',
			'screenSettingsAboutApplication.licensesCount' => ({required Object n}) => 'Лицензий: ${n}',
			'screenSettingsAboutApplication.noLicenses' => 'Лицензии не найдены',
			'screenSettingsAboutApplication.appVersion' => 'Версия приложения',
			'screenSettingsAboutApplication.flutterVersion' => 'Flutter',
			'screenSettingsAboutApplication.dartVersion' => 'Dart',
			'screenSettingsLanguage.language' => 'Язык',
			'screenSettingsPasscode.passcode' => 'Код-пароль',
			'screenSettingsPasscode.passcodeAndFaceID' => 'Код-пароль и Face ID',
			'screenSettingsPasscode.passcodeAndBiometric' => 'Код-пароль и биометрия',
			'screenSettingsPasscode.passcodeAndHello' => 'Код-пароль и Windows Hello',
			'screenSettingsPasscode.note' => 'Примечание: если вы забудете код-пароль, потребуется переустановить приложение',
			'screenSettingsPasscode.turnOn' => 'Включить код-пароль',
			'screenSettingsPasscode.turnOff' => 'Отключить код-пароль',
			'screenSettingsPasscode.change' => 'Изменить код-пароль',
			'screenSettingsPasscode.autoLock' => 'Автоблокировка',
			'screenSettingsPasscode.faceIDUnlock' => 'Разблокировка с Face ID',
			'screenSettingsPasscode.biometricUnlock' => 'Разблокировка по биометрии',
			'screenSettingsPasscode.helloUnlock' => 'Разблокировка по Windows Hello',
			'screenSettingsPasscode.autoLockOff' => 'Выключена',
			'screenSettingsPasscode.autoLockMinutes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: 'Через ${n} минуту', other: 'Через ${n} минут', ), 
			'screenSettingsPasscode.autoLockHours' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: 'Через ${n} час', other: 'Через ${n} часов', ), 
			'screenSettingsPasscode.notificationContent' => 'Имя и текст в уведомлениях',
			'screenSettingsPasscode.notificationContentNote' => 'С код-паролем уведомления показываются без имени отправителя и текста. Включите, чтобы видеть их, как без кода.',
			'screenSettingsPasscode.pleaseEnterPasscode' => 'Введите код-пароль',
			'screenSettingsPasscode.cancel' => _root.common.cancel,
			'settingsPasscodeCreate.pleaseEnterNewPasscode' => 'Введите новый код-пароль',
			'settingsPasscodeCreate.pleaseEnterNewPasscodeAgain' => 'Введите новый код-пароль ещё раз',
			'settingsPasscodeCreate.cancel' => _root.common.cancel,
			'sessionsPrivacyAndSecurity.privacyAndSecurity' => 'Конфиденциальность',
			'sessionsPrivacyAndSecurity.passcodeAndFaceID' => 'Код-пароль и Face ID',
			'sessionsPrivacyAndSecurity.passcodeAndBiometric' => 'Код-пароль и биометрия',
			'sessionsPrivacyAndSecurity.passcodeAndHello' => 'Код-пароль и Windows Hello',
			'sessionsPrivacyAndSecurity.passcode' => 'Код-пароль',
			'sessionsPrivacyAndSecurity.cloudPassword' => 'Облачный пароль',
			'sessionsPrivacyAndSecurity.passkeys' => 'Ключи доступа',
			'sessionsPrivacyAndSecurity.whoCanCall' => 'Кто может звонить',
			'sessionsPrivacyAndSecurity.calls' => 'Звонки',
			'sessionsPrivacyAndSecurity.callsEverybody' => 'Все',
			'sessionsPrivacyAndSecurity.callsContacts' => 'Мои контакты',
			'sessionsPrivacyAndSecurity.callsNobody' => 'Никто',
			'sessionsPrivacyAndSecurity.callsLoadError' => 'Не удалось загрузить настройку',
			'sessionsPrivacyAndSecurity.callsOfflineNote' => 'Нет соединения. Изменение станет доступно, когда появится сеть.',
			'sessionsPrivacyAndSecurity.retry' => 'Повторить',
			'sessionsPrivacyAndSecurity.exceptions' => 'Исключения',
			'sessionsPrivacyAndSecurity.callsAlwaysAllow' => 'Всегда разрешать',
			'sessionsPrivacyAndSecurity.callsAlwaysDeny' => 'Всегда запрещать',
			'sessionsPrivacyAndSecurity.callsAllowEmpty' => 'Нет контактов, зарегистрированных в Iperon',
			'sessionsPrivacyAndSecurity.callsEncryption' => 'Сквозное шифрование',
			'sessionsPrivacyAndSecurity.callsEncryptionNote' => 'Голос и видео шифруются на устройствах собеседников — сервер не может их расшифровать. Работает, если сквозное шифрование включено у обоих; иначе звонок идёт без него.',
			'sessionsPrivacyAndSecurity.birthday' => 'День рождения',
			'sessionsPrivacyAndSecurity.birthdayPreviewHidden' => 'День рождения не виден',
			'sessionsPrivacyAndSecurity.whoCanSeeBirthday' => 'Кто может видеть мой день рождения',
			'sessionsPrivacyAndSecurity.hideBirthYear' => 'Скрывать год рождения',
			'sessionsPrivacyAndSecurity.hideBirthYearNote' => 'Контакты увидят только день и месяц — без года рождения и возраста.',
			'sessionsPrivacyAndSecurity.hideReadTime' => 'Скрывать время прочтения',
			'sessionsPrivacyAndSecurity.hideReadTimeNote' => 'Те, кому не видно ваше время захода, не узнают, когда вы прочитали их сообщения (галочки останутся). Взаимно: вы тоже не будете видеть время прочтения других.',
			'sessionsPrivacyAndSecurity.aboutMe' => 'О себе',
			'sessionsPrivacyAndSecurity.aboutMePreviewHidden' => '«О себе» не видно',
			'sessionsPrivacyAndSecurity.aboutMePreviewSample' => 'Люблю горы и хороший кофе ☕',
			'sessionsPrivacyAndSecurity.whoCanSeeAboutMe' => 'Кто может видеть моё «О себе»',
			'sessionsPrivacyAndSecurity.lastSeen' => 'Время захода',
			'sessionsPrivacyAndSecurity.whoCanSeeLastSeen' => 'Кто может видеть время моего захода',
			'sessionsPrivacyAndSecurity.lastSeenPreviewAll' => 'Так вас видят все',
			'sessionsPrivacyAndSecurity.lastSeenPreviewContacts' => 'Так вас видят контакты',
			'sessionsPrivacyAndSecurity.lastSeenPreviewOthers' => 'Так вас видят остальные',
			'sessionsPrivacyAndSecurity.lastSeenReciprocityNote' => 'Если выбрано «Никто», вы тоже не будете видеть время захода и статус других.',
			'sessionsPrivacyAndSecurity.messages' => 'Сообщения',
			'sessionsPrivacyAndSecurity.whoCanMessage' => 'Кто может мне писать',
			'sessionsPrivacyAndSecurity.messagesReplyNote' => 'Тем, кому вы написали сами, ответить можно всегда.',
			'sessionsPrivacyAndSecurity.forwards' => 'Пересылка сообщений',
			'sessionsPrivacyAndSecurity.whoCanLinkForwards' => 'Кто может добавлять ссылку на мой аккаунт при пересылке моих сообщений',
			'sessionsPrivacyAndSecurity.forwardsNote' => 'Остальные увидят в «Переслано от …» только ваше имя — без перехода в ваш профиль.',
			'sessionsPrivacyAndSecurity.forwardsPreviewText' => 'Напомни, во сколько завтра встречаемся?',
			'sessionsPrivacyAndSecurity.groupInvites' => 'Группы и каналы',
			'sessionsPrivacyAndSecurity.whoCanAddToGroups' => 'Кто может добавлять меня в группы и каналы',
			'sessionsPrivacyAndSecurity.groupInvitesNote' => 'Остальные не смогут добавить вас в группу или канал — вы просто не попадёте в число участников или подписчиков.',
			'sessionsPrivacyAndSecurity.phoneNumber' => 'Номер телефона',
			'sessionsPrivacyAndSecurity.whoCanSeePhoneNumber' => 'Кто видит мой номер телефона',
			'sessionsPrivacyAndSecurity.phoneNumberNote' => 'Тот, у кого ваш номер уже записан в контактах, видит его всегда.',
			'sessionsPrivacyAndSecurity.whoCanFindByPhone' => 'Кто может найти меня по номеру',
			'sessionsPrivacyAndSecurity.phoneNumberFindNote' => 'Остальные не найдут вас поиском по номеру телефона.',
			'sessionsPrivacyAndSecurity.blocked' => 'Заблокированные',
			'sessionsPrivacyAndSecurity.blockedEmpty' => 'Вы никого не заблокировали',
			'sessionsPrivacyAndSecurity.blockedNotFound' => 'Никого не найдено',
			'sessionsPrivacyAndSecurity.blockedNote' => 'Заблокированные не могут писать вам и звонить, не видят ваше время захода, фото, «О себе» и день рождения. Заблокировать можно и в профиле пользователя.',
			'sessionsPrivacyAndSecurity.unblock' => 'Разблокировать',
			'sessionsPrivacyAndSecurity.unknownUser' => 'Пользователь',
			'sessionsPrivacyAndSecurity.blockUser' => 'Заблокировать пользователя',
			'sessionsPrivacyAndSecurity.blockUserPick' => 'Выберите пользователя',
			'sessionsPrivacyAndSecurity.blockUserEmpty' => 'Пока некого заблокировать: начните чат или добавьте контакт',
			'cloudPassword.title' => 'Облачный пароль',
			'cloudPassword.description' => 'Дополнительный пароль, будет запрашивается при входе с нового устройства. Укажите email чтобы восстановить доступ, если забудете пароль.',
			'cloudPassword.enterPasswordHint' => 'Введите облачный пароль',
			'cloudPassword.unlockInfo' => 'Включена двухэтапная авторизация. Ваш аккаунт защищён дополнительным паролем.',
			'cloudPassword.setupEmailHint' => 'Укажите email, чтобы восстановить доступ, если забудете облачный пароль.',
			'cloudPassword.setupPasswordHint' => 'Теперь задайте облачный пароль. Его спросят при входе на новом устройстве.',
			'cloudPassword.changePasswordHint' => 'Введите новый облачный пароль.',
			'cloudPassword.enableButton' => 'Включить',
			'cloudPassword.passwordPlaceholder' => 'Облачный пароль',
			'cloudPassword.continueButton' => 'Продолжить',
			'cloudPassword.next' => 'Далее',
			'cloudPassword.forgotPassword' => 'Забыли пароль?',
			'cloudPassword.recoveryHint' => ({required Object email}) => 'Мы отправили код восстановления на ${email}',
			'cloudPassword.recoveryEmailHint' => 'Укажите email, привязанный к аккаунту. Если он совпадёт, мы отправим на него код восстановления.',
			'cloudPassword.codePlaceholder' => 'Код из письма',
			'cloudPassword.newPasswordPlaceholder' => 'Новый пароль',
			'cloudPassword.repeatPasswordPlaceholder' => 'Повторите пароль',
			'cloudPassword.currentPasswordPlaceholder' => 'Текущий пароль',
			'cloudPassword.resetPassword' => 'Сбросить пароль',
			'cloudPassword.reset' => 'Сбросить',
			'cloudPassword.attemptsLeft' => ({required Object count}) => 'Осталось попыток: ${count}',
			'cloudPassword.attemptsLeftInline' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: 'осталось ${n} попытка', few: 'осталось ${n} попытки', many: 'осталось ${n} попыток', ), 
			'cloudPassword.setPassword' => 'Установить пароль',
			'cloudPassword.newPasswordTitle' => 'Новый пароль',
			'cloudPassword.newPasswordDescription' => 'Задайте облачный пароль. Его запросят при входе с нового устройства.',
			'cloudPassword.changePassword' => 'Изменить пароль',
			'cloudPassword.email' => 'Email',
			'cloudPassword.emailPlaceholder' => 'Email',
			'cloudPassword.emailNotSet' => 'Не задан',
			'cloudPassword.emailCodeSent' => 'Мы отправили код подтверждения на ваш email.',
			'cloudPassword.verifyEmail' => 'Подтвердить email',
			'cloudPassword.disable' => 'Отключить пароль',
			'cloudPassword.loadError' => 'Не удалось загрузить настройки облачного пароля',
			'cloudPassword.retry' => 'Повторить',
			'cloudPassword.emailRequired' => 'Введите email',
			'cloudPassword.passwordRequired' => 'Введите пароль',
			'cloudPassword.passwordTooShort' => 'Пароль должен быть не короче 5 символов',
			'cloudPassword.codeRequired' => 'Введите код',
			'cloudPassword.passwordsDoNotMatch' => 'Пароли не совпадают',
			'cloudPassword.wrongPassword' => 'Неверный пароль',
			'cloudPassword.tooManyAttempts' => 'Слишком много попыток. Начните заново.',
			'cloudPassword.codeMismatch' => 'Неверный код',
			'cloudPassword.notSet' => 'Облачный пароль не установлен',
			'cloudPassword.invalidEmail' => 'Некорректный email',
			'cloudPassword.sessionExpired' => 'Сессия истекла. Начните заново.',
			'cloudPassword.handshakeExpired' => 'Проверка пароля прервалась. Попробуйте ещё раз.',
			'cloudPassword.unlockRequired' => 'Подтвердите облачный пароль ещё раз.',
			'cloudPassword.recoveryRequired' => 'Сначала подтвердите код из письма.',
			'cloudPassword.invalidMessage' => 'Не удалось проверить пароль. Попробуйте ещё раз.',
			'screenMyProfile.myprofile' => 'Мой профиль',
			'screenMyProfile.firstName' => 'Имя',
			'screenMyProfile.lastName' => 'Фамилия',
			'screenMyProfile.aboutMe' => 'О себе',
			'screenMyProfile.tellUsAboutYourself' => 'Расскажите о себе',
			'screenMyProfile.add' => 'Указать',
			'screenMyProfile.birthDate' => 'Дата рождения',
			'screenMyProfile.username' => 'Имя пользователя',
			'screenMyProfile.validationFirstNameMaxLength' => 'Должно содержать не более 25 символов',
			'screenMyProfile.validationLastNameMaxLength' => 'Должно содержать не более 25 символов',
			'screenMyProfile.validationAboutMeMaxLength' => 'Должно содержать не более 140 символов',
			'screenMyProfile.cancel' => _root.common.cancel,
			'screenMyProfile.done' => _root.common.done,
			'screenMyProfile.edit' => _root.common.edit,
			'screenMyProfile.close' => _root.common.close,
			'screenMyProfile.error' => _root.common.error,
			'screenMyProfile.errorSavingProfile' => 'Сохранение профиля',
			'screenMyProfile.errorSavingAvatar' => 'Сохранение аватара',
			'screenMyProfile.birthDayFormat' => ({required Object date}) => '${date}',
			'screenMyProfile.birthDayRemove' => 'Удалить дату рождения',
			'screenMyProfile.editPhoto' => 'Изменить фото',
			'screenMyProfile.emojiStatus' => 'Эмодзи-статус',
			'screenMyProfile.changeEmojiStatus' => 'Сменить эмодзи-статус',
			'screenMyProfile.setEmojiStatus' => 'Установить статус',
			'screenMyProfile.emojiStatusSearch' => 'Поиск эмодзи',
			'screenMyProfile.emojiStatusNotFound' => 'Ничего не найдено',
			'screenMyProfile.emojiStatusCategoryPopular' => 'Популярные',
			'screenMyProfile.emojiStatusCategorySmileys' => 'Смайлы',
			'screenMyProfile.emojiStatusCategoryPeople' => 'Люди',
			'screenMyProfile.emojiStatusCategoryAnimals' => 'Животные и природа',
			'screenMyProfile.emojiStatusCategoryFood' => 'Еда и напитки',
			'screenMyProfile.emojiStatusCategoryActivities' => 'Активность',
			'screenMyProfile.emojiStatusCategoryTravel' => 'Путешествия',
			'screenMyProfile.emojiStatusCategoryObjects' => 'Предметы',
			'screenMyProfile.emojiStatusCategorySymbols' => 'Символы',
			'screenMyProfile.removeEmojiStatus' => 'Удалить статус',
			'screenMyProfile.emojiStatusDuration' => 'Срок действия',
			'screenMyProfile.emojiStatusUnlimited' => 'Без срока',
			'screenMyProfile.emojiStatusHour' => '1 час',
			'screenMyProfile.emojiStatusFourHours' => '4 часа',
			'screenMyProfile.emojiStatusEightHours' => '8 часов',
			'screenMyProfile.emojiStatusDay' => '1 день',
			'screenMyProfile.doNotDisturb' => 'Не беспокоить',
			'screenMyProfile.doNotDisturbHint' => 'До конца срока статуса не будут приходить уведомления и входящие звонки. Без срока действия уведомления не отключаются.',
			'screenMyProfile.emojiStatusUntil' => ({required Object emoji, required Object until}) => '${emoji} (до ${until})',
			'screenMyProfile.errorSavingStatus' => 'Не удалось сохранить эмодзи-статус',
			'screenMyProfile.emojiStatusInvalid' => 'Выберите эмодзи и срок действия для режима «Не беспокоить»',
			'screenMyProfile.takePhoto' => 'Сделать фото',
			'screenMyProfile.chooseFromGallery' => 'Выбрать из галереи',
			'screenMyProfile.chooseFile' => 'Файл',
			'screenMyProfile.pickDocument' => 'Выбрать файл',
			'screenMyProfile.pickDocumentHint' => 'Документы, архивы и любые другие файлы',
			'screenMyProfile.pickMediaAsFile' => 'Фото или видео без сжатия',
			'screenMyProfile.pickMediaAsFileHint' => 'Отправятся файлом, в исходном качестве',
			'screenMyProfile.chooseEmoji' => 'Эмодзи',
			'screenMyProfile.chooseLink' => 'Ссылка',
			'screenMyProfile.galleryEmpty' => 'Нет фотографий',
			'screenMyProfile.galleryAccessDenied' => 'Нет доступа к фото',
			'screenMyProfile.galleryOpenSettings' => 'Открыть настройки',
			'screenMyProfile.galleryManageAccess' => 'Управлять доступом',
			'screenMyProfile.galleryExportFailed' => 'Не удалось получить файл из галереи. Проверьте сеть и попробуйте ещё раз.',
			'screenMyProfile.mobilePhone' => 'Номер телефона',
			'screenMyProfile.number' => 'Номер',
			'screenMyProfile.copy' => 'Скопировать',
			'screenMyProfile.copied' => 'Скопировано',
			'screenMyProfile.usernameHint' => 'имя пользователя',
			'screenMyProfile.usernameDescription' => 'Вы можете выбрать имя пользователя. Используйте 5–24 символа: строчные латинские буквы, цифры и подчёркивания',
			'screenMyProfile.usernameInvalid' => 'Имя пользователя должно содержать 5–24 символа:\nстрочные латинские буквы, цифры и подчёркивания',
			'screenMyProfile.usernameTaken' => 'Это имя пользователя уже занято',
			'screenMyProfile.errorSavingUsername' => 'Сохранение имени пользователя',
			'screenProfile.copyLink' => 'Скопировать ссылку',
			'screenProfile.callIperon' => 'Позвонить через Iperon',
			'screenProfile.callCellular' => 'Позвонить по сотовой связи',
			'screenProfile.profile' => 'Профиль',
			'screenProfile.firstName' => _root.screenMyProfile.firstName,
			'screenProfile.lastName' => _root.screenMyProfile.lastName,
			'screenProfile.mobilePhone' => _root.screenMyProfile.mobilePhone,
			'screenProfile.username' => _root.screenMyProfile.username,
			'screenProfile.aboutMe' => _root.screenMyProfile.aboutMe,
			'screenProfile.birthDate' => _root.screenMyProfile.birthDate,
			'screenProfile.age' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} год', few: '${n} года', many: '${n} лет', other: '${n} года', ), 
			'screenProfile.copy' => _root.screenMyProfile.copy,
			'screenProfile.hideProfile' => 'Скрыть профиль',
			'screenProfile.block' => 'Заблокировать',
			'screenProfile.unblock' => 'Разблокировать',
			'screenProfile.blockTitle' => ({required Object name}) => 'Заблокировать ${name}?',
			'screenProfile.blockMessage' => 'Пользователь не сможет писать вам и звонить, не увидит ваше время захода, фото, «О себе» и день рождения. Сообщать ему об этом мы не будем.',
			'screenProfile.blockedNote' => 'Вы заблокировали этого пользователя',
			'screenHideProfile.title' => 'Скрыть профиль',
			'screenHideProfile.description' => 'Собеседник исчезнет из ваших Контактов, Звонков и Чатов на этом устройстве. Чтобы снова показать его, введите в поиске «/код-фразу». Код-фраза хранится только в виде хеша и не покидает устройство.',
			'screenHideProfile.phrasePlaceholder' => 'Код-фраза',
			'screenHideProfile.hideAction' => 'Скрыть',
			'screenHideProfile.resetAction' => 'Сбросить код-фразу',
			'screenHideProfile.errorEmptyPhrase' => 'Введите код-фразу, чтобы скрыть профиль.',
			'screenContacts.title' => 'Контакты',
			'screenContacts.onIperon' => 'В Iperon',
			'screenContacts.onContacts' => 'В контактах',
			'screenContacts.cloudContacts' => 'Облачные контакты',
			'screenContacts.invite' => 'Пригласить',
			'screenContacts.inviteAction' => 'Пригласить',
			'screenContacts.search' => 'Поиск',
			'screenContacts.permissionTitle' => 'Нужен доступ к контактам',
			'screenContacts.permissionMessage' => 'Разрешите доступ к контактам, чтобы найти друзей, которые уже в Iperon. Ваши номера сверяются приватно и не раскрываются серверу.',
			'screenContacts.allowAccess' => 'Разрешить доступ',
			'screenContacts.openSettings' => 'Открыть настройки',
			'screenContacts.empty' => 'Контакты не найдены',
			'screenContacts.searchingBook' => 'Ищем контакты в телефонной книге…',
			'screenContacts.inviteMessage' => 'Давай общаться в Iperon',
			'screenContacts.statusOnline' => 'в сети',
			'screenContacts.statusLastSeenRecently' => 'был(а) недавно',
			'screenContacts.statusLastSeen' => ({required Object date}) => 'был(а) ${date}',
			'screenContacts.addByNumber' => 'Добавить по номеру',
			'screenContacts.addContact' => 'Добавить контакт',
			'screenContacts.addByNumberHint' => 'Номер телефона',
			'screenContacts.addFirstName' => 'Имя',
			'screenContacts.addLastName' => 'Фамилия',
			'screenContacts.add' => 'Добавить',
			'screenContacts.addInvalidNumber' => 'Неверный номер телефона',
			'screenContacts.addFailed' => 'Не удалось добавить контакт',
			'screenContacts.validationCloudLimitReached' => 'Достигнут лимит облачных контактов',
			'screenContacts.addSyncHint' => 'Контакт будет доступен на всех ваших устройствах',
			'screenContacts.remove' => 'Удалить',
			'screenContacts.removeTitle' => 'Удалить контакт?',
			'screenContacts.removeMessage' => 'Он больше не сможет вам звонить, если в настройках приватности не разрешены звонки от всех.',
			'screenContacts.editContact' => 'Изменить контакт',
			'screenContacts.addToContacts' => 'Добавить в контакты',
			'screenContacts.removeContact' => 'Удалить контакт',
			'screenContacts.removeFailed' => 'Не удалось удалить контакт',
			'screenCalls.newCall' => 'Новый звонок',
			'screenCalls.clearHistory' => 'Очистить историю звонков',
			'screenCalls.groupAudio' => 'Групповой аудиозвонок',
			'screenCalls.groupVideo' => 'Групповой видеозвонок',
			'screenCalls.pickTitle' => 'Кому позвонить',
			'screenCalls.pickSelected' => ({required Object n, required Object max}) => 'Выбрано: ${n} из ${max}',
			'screenCalls.pickCall' => 'Позвонить',
			'screenCalls.title' => 'Звонки',
			'screenCalls.empty' => 'Здесь появятся ваши звонки',
			'screenCalls.emptyMissed' => 'Нет пропущенных звонков',
			'screenCalls.comingSoon' => 'Звонки появятся в следующем обновлении',
			'screenCalls.permissionTitle' => 'Нужен доступ к микрофону',
			'screenCalls.permissionMessage' => 'Разрешите доступ к микрофону, чтобы совершать и принимать звонки в Iperon.',
			'screenCalls.notificationPermissionTitle' => 'Включите уведомления о звонках',
			'screenCalls.notificationPermissionMessage' => 'Разрешите уведомления, чтобы видеть входящие звонки, даже когда Iperon свёрнут.',
			'screenCalls.permissionsTitle' => 'Настройка звонков',
			'screenCalls.permissionsMessage' => 'Разрешите доступ к микрофону и уведомлениям, чтобы совершать звонки и видеть входящие в Iperon.',
			'screenCalls.pipPermissionTitle' => 'Мини-окно во время звонка',
			'screenCalls.pipPermissionMessage' => 'Разрешите «Картинку в картинке», чтобы видеозвонок продолжался в маленьком окне поверх экрана, когда вы сворачиваете Iperon.',
			'screenCalls.allowAccess' => 'Разрешить доступ',
			'screenCalls.openSettings' => 'Открыть настройки',
			'screenCalls.search' => 'Поиск',
			'screenCalls.filterAll' => 'Все',
			'screenCalls.filterMissed' => 'Пропущенные',
			'screenCalls.incoming' => 'Входящий',
			'screenCalls.outgoing' => 'Исходящий',
			'screenCalls.missed' => 'Пропущенный',
			'screenCalls.cancelled' => 'Отменённый',
			'screenCalls.durationSec' => ({required Object s}) => '${s} сек',
			'screenCalls.durationMin' => ({required Object m}) => '${m} мин',
			'screenCalls.durationHour' => ({required Object h}) => '${h} час',
			'screenCalls.durationHourMin' => ({required Object h, required Object m}) => '${h} час ${m} мин',
			'screenCalls.unknown' => 'Неизвестный',
			'screenCalls.delete' => 'Удалить',
			'screenCalls.clear' => 'Очистить',
			'screenCalls.clearTitle' => 'Очистить историю звонков?',
			'screenCalls.clearMessage' => 'Все записи о звонках будут удалены. Это действие необратимо.',
			'screenAuth.enterYourMobilePhoneNumber' => 'Введите номер мобильного телефона',
			'screenAuth.currentlyWeOnlySupportPhoneNumbersFromRussianMobileOperators' => 'Сейчас мы поддерживаем только номера российских мобильных операторов',
			'screenAuth.insertDebugPhone' => 'Вставить тестовый номер',
			'screenAuth.callForFree' => 'Позвонить бесплатно',
			'screenAuth.weAreExpectingYourCallWithin' => ({required Object duration}) => 'Мы ждём вашего звонка в течение ${duration}',
			'screenAuth.signInWith' => 'Войти через',
			'screenAuth.signInWithVk' => 'Войти через VK ID',
			'screenAuth.kContinue' => _root.common.kContinue,
			'screenAuth.invalidPhoneNumber' => 'Неверный номер телефона',
			'screenAuthModerationApplicationStore.verificationCodeMismatch' => 'Неверный код подтверждения',
			'screenAuthModerationApplicationStore.moderationApplicationStoreSessionNotFound' => 'Сессия не найдена',
			'screenAuthModerationApplicationStore.invalidPublicSharedKey' => 'Неверный публичный общий ключ',
			'screenAuthModerationApplicationStore.invalidPublicSaltKey' => 'Неверный публичный ключ соли',
			'screenAuthModerationApplicationStore.enterTheCode' => 'Введите код',
			'screenAuthModerationApplicationStore.sentConfirmationCodeToNumber' => ({required Object phoneNumber}) => 'Мы отправили код подтверждения на номер ${phoneNumber}',
			'screenAuthModerationApplicationStore.signatureVerificationFailed' => 'Не удалось проверить подпись',
			'screenAuthModerationApplicationStore.serverKeyMismatch' => 'Не удалось подтвердить подлинность сервера. Возможно, соединение перехватывается — попробуйте другую сеть.',
			'screenAuthCallpasswordConfirmation.weAreExpectingYourCallWithin' => ({required Object duration}) => 'Мы ждём вашего звонка в течение ${duration}',
			'screenAuthCallpasswordConfirmation.confirmYourNumberDetail' => ({required Object confirmationPhoneNumberRu}) => 'Позвоните на номер ${confirmationPhoneNumberRu} с указанного вами номера телефона и дождитесь сброса вызова.',
			'screenAuthCallpasswordConfirmation.callForFree' => 'Позвонить бесплатно',
			'screenAuthCallpasswordConfirmation.signatureVerificationFailed' => 'Не удалось проверить подпись',
			'screenAuthCallpasswordConfirmation.serverKeyMismatch' => 'Не удалось подтвердить подлинность сервера. Возможно, соединение перехватывается — попробуйте другую сеть.',
			'inAppNotice.appName' => 'Iperon',
			'inAppNotice.newMessage' => 'Новое сообщение',
			'grpcError.errorConnectingServer' => 'Ошибка подключения к серверу',
			'grpcError.unauthenticated' => 'Неавторизован',
			'grpcError.unableConnectServer' => 'Не удалось подключиться к серверу',
			'grpcError.internalServerError' => 'Внутренняя ошибка сервера',
			'grpcError.unknownError' => 'Unknown error',
			'grpcError.accountAlreadyAdded' => 'Этот аккаунт уже добавлен на устройство',
			'dateTime.relativeDateTimeToday' => ({required Object time}) => 'сегодня в ${time}',
			'dateTime.relativeDateTimeYesterday' => ({required Object time}) => 'вчера в ${time}',
			'dateTime.relativeDateTimeOther' => ({required Object date, required Object time}) => '${date} в ${time}',
			'screenCall.addParticipant' => 'Добавить участника',
			'screenCall.addParticipantEmpty' => 'Некого добавить',
			'screenCall.inviteDeclined' => ({required Object name}) => '${name}: звонок отклонён',
			'screenCall.inviteBusy' => ({required Object name}) => '${name}: занято',
			'screenCall.inviteNoAnswer' => ({required Object name}) => '${name}: нет ответа',
			'screenCall.inviteSomeone' => 'Приглашённый',
			'screenCall.groupInvite' => 'Групповой звонок',
			'screenCall.groupCallTitle' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} участник', few: '${n} участника', many: '${n} участников', other: '${n} участника', ), 
			'screenCall.you' => 'Вы',
			'screenCall.inviteRinging' => 'звонит…',
			'screenCall.fullTitle' => 'Звонок заполнен',
			'screenCall.fullMessage' => 'В звонке может быть не больше 8 участников.',
			'screenCall.title' => 'Звонок',
			'screenCall.returnToCall' => 'Коснитесь, чтобы вернуться к звонку',
			'screenCall.collapseCard' => 'Свернуть',
			'screenCall.bannerRinging' => 'Вызов',
			'screenCall.bannerActive' => 'Идёт разговор',
			'screenCall.bannerLocalOnHold' => 'Вы на другой линии',
			'screenCall.bannerOnHold' => 'Собеседник на другой линии',
			'screenCall.bannerReconnecting' => 'Переподключение…',
			'screenCall.incomingAudio' => 'Входящий звонок',
			'screenCall.incomingVideo' => 'Входящий видеозвонок',
			'screenCall.calling' => 'Вызов…',
			'screenCall.connecting' => 'Соединение…',
			'screenCall.connectingAttempt' => ({required Object n, required Object total}) => 'Соединение… · попытка ${n}/${total}',
			'screenCall.talking' => 'Идёт разговор',
			'screenCall.endedRejected' => 'Звонок отклонён',
			'screenCall.endedFailed' => 'Не удалось соединиться',
			'screenCall.endedBusy' => 'Занято',
			'screenCall.endedNotAllowed' => 'Нельзя позвонить этому пользователю',
			'screenCall.notAllowedTitle' => 'Звонок недоступен',
			'screenCall.notAllowedMessage' => 'Этот пользователь принимает звонки только от своих контактов. Чтобы вы могли позвонить, он должен добавить вас в контакты.',
			'screenCall.endedCallsDisabled' => 'Пользователь не принимает звонки',
			'screenCall.callsDisabledTitle' => 'Пользователь не принимает звонки',
			'screenCall.callsDisabledMessage' => 'Входящие звонки выключены на всех устройствах этого пользователя.',
			'screenCall.deviceBusyTitle' => 'Вы уже в звонке',
			'screenCall.deviceBusyMessage' => 'Телефон занят другим звонком. Завершите текущий звонок, чтобы позвонить.',
			'screenCall.endedNoConnection' => 'Нет соединения с интернетом',
			'screenCall.endedUnavailable' => 'Абонент недоступен',
			'screenCall.endedConnectionLost' => 'Связь прервалась',
			'screenCall.endedPeerNotJoined' => 'Собеседник не подключился',
			'screenCall.endedAnsweredElsewhere' => 'Принято на другом устройстве',
			'screenCall.ended' => 'Звонок завершён',
			'screenCall.decline' => 'Отклонить',
			'screenCall.accept' => 'Принять',
			'screenCall.hangup' => 'Завершить',
			'screenCall.micOn' => 'Вкл. звук',
			'screenCall.micOff' => 'Выкл. звук',
			'screenCall.speakerOn' => 'Вкл. динамик',
			'screenCall.speakerOff' => 'Выкл. динамик',
			'screenCall.audioOutput' => 'Динамик',
			'screenCall.audioOutputTitle' => 'Вывод звука',
			'screenCall.routeEarpiece' => 'Телефон',
			'screenCall.routeSpeaker' => 'Динамик',
			'screenCall.routeWiredHeadset' => 'Наушники',
			'screenCall.routeBluetooth' => 'Bluetooth',
			'screenCall.routeHearingAid' => 'Слуховой аппарат',
			'screenCall.routeCar' => 'Автомобиль',
			'screenCall.routeUnknown' => 'Другое',
			'screenCall.routeUnavailable' => 'Нет доступных аудиовыходов',
			'screenCall.cameraOn' => 'Вкл. камеру',
			'screenCall.cameraOff' => 'Выкл. камеру',
			'screenCall.startVideo' => 'Видео',
			'screenCall.switchCamera' => 'Сменить камеру',
			'screenCall.qualityPoor' => 'Слабый сигнал',
			'screenCall.qualityGood' => 'Хорошее соединение',
			'screenCall.qualityExcellent' => 'Отличное соединение',
			'screenCall.localOnHold' => 'Вы на другой линии — собеседник вас не слышит',
			'screenCall.remoteMicMuted' => 'Микрофон собеседника выключен',
			'screenCall.remoteOnHold' => 'Собеседник на другой линии',
			'screenCall.reconnecting' => 'Переподключение…',
			'screenCall.remoteReconnecting' => 'Собеседник переподключается…',
			'screenCall.encrypted' => 'Сквозное шифрование',
			'screenCall.notEncrypted' => 'Без сквозного шифрования',
			'screenCall.verifyEmoji' => 'Сверьте эмодзи с собеседником',
			'screenCall.sharingPickTitle' => 'Что показать?',
			'screenCall.sharingPickScreens' => 'Экраны',
			'screenCall.sharingPickWindows' => 'Окна',
			'screenCall.sharingPickShare' => ({required Object name}) => 'Показать «${name}»',
			'screenCall.sharingPermissionTitle' => 'Нет разрешения на запись экрана',
			'screenCall.sharingPermissionHint' => 'Разрешите запись экрана в Системных настройках → Конфиденциальность и защита → Запись экрана. После разрешения macOS попросит перезапустить Iperon.',
			'screenCall.sharingPermissionSettings' => 'Открыть настройки',
			'screenCall.sharingRestartHint' => 'Разрешение на запись экрана получено. Перезапустите Iperon, чтобы показывать экран в звонке.',
			'screenCall.sharingNoSourcesTitle' => 'Не удалось получить список экранов и окон',
			'screenCall.sharingNoSourcesHint' => 'Попробуйте ещё раз. Не поможет — перезапустите Iperon.',
			'screenCall.sharingFailed' => 'Не удалось начать демонстрацию экрана',
			'screenCall.sharingScreenTitle' => 'Демонстрация экрана',
			'screenCall.more' => 'Ещё',
			'screenCall.shareScreen' => 'Поделиться экраном',
			'screenCall.sharingCancel' => 'Отменить',
			'screenCall.stopSharing' => 'Прекратить демонстрацию',
			'screenCall.sharingScreen' => 'Вы демонстрируете экран',
			_ => null,
		} ?? switch (path) {
			'screenCall.peerSharingScreen' => ({required Object name}) => '${name} демонстрирует экран',
			'passkey.title' => 'Ключи доступа',
			'passkey.description' => 'Ключи доступа надёжно хранятся в вашем менеджере паролей.',
			'passkey.add' => 'Добавить ключ',
			'passkey.genericName' => 'Ключ доступа',
			'passkey.created' => ({required Object date}) => 'Добавлен ${date}',
			'passkey.lastUsed' => ({required Object date}) => 'Вход ${date}',
			'passkey.alreadyOnThisDevice' => 'На этом устройстве уже есть ключ доступа для этого аккаунта. Добавьте ключ на другом устройстве или в другом менеджере паролей.',
			'passkey.delete' => 'Удалить',
			'passkey.deleteConfirmTitle' => 'Удалить ключ доступа?',
			'passkey.deleteConfirmMessage' => 'Войти с помощью этого ключа больше не получится.',
			'passkey.loadError' => 'Не удалось загрузить ключи',
			'passkey.retry' => 'Повторить',
			'passkey.verificationFailed' => 'Не удалось проверить ключ. Попробуйте ещё раз.',
			'passkey.ceremonyExpired' => 'Срок запроса истёк. Попробуйте ещё раз.',
			'passkey.unknownCredential' => 'Этот ключ не распознан.',
			'passkey.alreadyRegistered' => 'Этот ключ уже зарегистрирован.',
			'passkey.notFound' => 'Ключ не найден.',
			'yandex.failed' => 'Не удалось войти через Яндекс. Попробуйте ещё раз.',
			'yandex.invalidToken' => 'Не удалось подтвердить вход через Яндекс. Попробуйте ещё раз.',
			'yandex.phoneMissing' => 'К аккаунту Яндекс ID не привязан номер телефона. Добавьте его в Яндекс ID или войдите по номеру.',
			'yandex.invalidPhone' => 'Номер телефона в Яндекс ID не подходит для входа. Войдите по номеру.',
			'yandex.unavailable' => 'Яндекс ID сейчас недоступен. Попробуйте позже.',
			'vk.failed' => 'Не удалось войти через VK ID. Попробуйте ещё раз.',
			'vk.invalidToken' => 'Не удалось подтвердить вход через VK ID. Попробуйте ещё раз.',
			'vk.phoneMissing' => 'VK ID не передал номер телефона аккаунта. Войдите по номеру телефона.',
			'vk.invalidPhone' => 'Номер телефона в VK ID не подходит для входа. Войдите по номеру.',
			'vk.unavailable' => 'VK ID сейчас недоступен. Попробуйте позже.',
			'chatAction.createdYou' => ({required Object title}) => 'Вы создали группу «${title}»',
			'chatAction.created' => ({required Object name, required Object title}) => '${name} создал(а) группу «${title}»',
			'chatAction.addedYou' => ({required Object names}) => 'Вы добавили ${names}',
			'chatAction.added' => ({required Object name, required Object names}) => '${name} добавил(а) ${names}',
			'chatAction.joinedYou' => 'Вы вступили в группу',
			'chatAction.joined' => ({required Object name}) => '${name} вступил(а) в группу',
			'chatAction.leftYou' => 'Вы вышли из группы',
			'chatAction.left' => ({required Object name}) => '${name} вышел(а) из группы',
			'chatAction.removedYou' => ({required Object names}) => 'Вы исключили ${names}',
			'chatAction.removed' => ({required Object name, required Object names}) => '${name} исключил(а) ${names}',
			'chatAction.titleYou' => ({required Object title}) => 'Вы изменили название группы на «${title}»',
			'chatAction.title' => ({required Object name, required Object title}) => '${name} изменил(а) название группы на «${title}»',
			'chatAction.photoYou' => 'Вы изменили фото группы',
			'chatAction.photo' => ({required Object name}) => '${name} изменил(а) фото группы',
			'chatAction.photoRemovedYou' => 'Вы удалили фото группы',
			'chatAction.photoRemoved' => ({required Object name}) => '${name} удалил(а) фото группы',
			'chatAction.youObject' => 'вас',
			'chatAction.restrictedTitle' => 'Не все добавлены',
			'chatAction.restricted' => ({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${count} человек не добавлен: его настройки приватности не разрешают добавлять в группы и каналы.', few: '${count} человека не добавлены: их настройки приватности не разрешают добавлять в группы и каналы.', many: '${count} человек не добавлены: их настройки приватности не разрешают добавлять в группы и каналы.', other: '${count} человека не добавлены: их настройки приватности не разрешают добавлять в группы и каналы.', ), 
			'chatAction.deleteGroupMessage' => 'Группа удалится у всех участников.',
			'chatAction.deleteChannelMessage' => 'Канал удалится у всех подписчиков.',
			'chatAction.failed' => 'Не удалось выполнить действие. Попробуйте ещё раз.',
			'chatAction.titleInvalid' => 'Название группы — от 1 до 128 символов.',
			'chatAction.groupsDisabled' => 'Группы сейчас недоступны.',
			'chatAction.channelsDisabled' => 'Каналы сейчас недоступны.',
			'chatAction.channelCreated' => ({required Object title}) => 'Канал «${title}» создан',
			'chatAction.channelTitle' => ({required Object title}) => 'Название канала изменено на «${title}»',
			'chatAction.channelPhoto' => 'Фото канала изменено',
			'chatAction.channelPhotoRemoved' => 'Фото канала удалено',
			'chatAction.ownerYou' => ({required Object names}) => 'Вы передали владение группой: ${names}',
			'chatAction.owner' => ({required Object name, required Object names}) => '${name} передал(а) владение группой: ${names}',
			'chatAction.rightsTooWide' => 'Нельзя выдать права, которых нет у вас.',
			'chatAction.rankInvalid' => 'Звание — не длиннее 16 символов.',
			'chatAction.membersLimit' => 'В группе уже максимальное число участников.',
			'chatAction.chatWriteForbidden' => 'В этой группе вы можете только читать.',
			'chatAction.chatBlocked' => 'Чат заблокирован модерацией за нарушение правил.',
			'chatAction.passwordInvalid' => 'Неверный облачный пароль.',
			'chatAction.permissionDenied' => 'Недостаточно прав для этого действия.',
			'chatAction.banned' => 'Вы заблокированы в этой группе.',
			'chatAction.groupsLimit' => 'Вы уже состоите в максимальном числе групп.',
			'chatAction.linkInvalid' => 'Ссылка недействительна или устарела.',
			'chatAction.linksLimit' => 'Достигнут предел ссылок-приглашений.',
			'chatAction.usernameTaken' => 'Эта ссылка уже занята.',
			'chatAction.usernameInvalid' => 'Ссылка — от 5 до 24 символов: латиница, цифры и «_».',
			'chatAction.newcomerRestricted' => 'Вы недавно вступили в группу: пока можно отправлять только текст без ссылок и медиа.',
			'chatAction.slowModeWait' => 'В группе включён медленный режим — сообщение отправится, когда закончится ожидание.',
			'chatAction.pollClosed' => 'Опрос уже завершён.',
			'chatAction.pollForward' => 'Опрос нельзя переслать.',
			'chatAction.mediaInvalid' => 'Не удалось изменить вложения: такое сочетание или вид вложений в этом сообщении недопустим.',
			'chatAction.reactionsLimit' => 'Под этим постом уже набран максимум разных реакций. Можно поставить только ту, что уже есть.',
			'chatAction.subscribeRequired' => 'Подпишитесь на канал, чтобы ставить реакции и голосовать в опросах.',
			'chatAction.commentsDisabled' => 'Комментарии к этому посту выключены.',
			'chatAction.commentsClosed' => 'Комментарии к этому посту закрыты — их можно только читать.',
			'chatAction.commentsSubscribersOnly' => 'Комментировать могут только подписчики канала.',
			'chatAction.commentsTooNew' => ({required Object time}) => 'Вы недавно подписались на канал — комментировать можно с ${time}.',
			'chatTtl.title' => 'Автоудаление',
			'chatTtl.titleLong' => 'Автоудаление сообщений',
			'chatTtl.off' => 'Выкл',
			'chatTtl.turnOff' => 'Выключить',
			'chatTtl.other' => 'Другое…',
			'chatTtl.customTitle' => 'Удалять через',
			'chatTtl.done' => 'Готово',
			'chatTtl.days' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} день', few: '${n} дня', many: '${n} дней', other: '${n} дня', ), 
			'chatTtl.weeks' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} неделя', few: '${n} недели', many: '${n} недель', other: '${n} недели', ), 
			'chatTtl.months' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} месяц', few: '${n} месяца', many: '${n} месяцев', other: '${n} месяца', ), 
			'chatTtl.years' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} год', few: '${n} года', many: '${n} лет', other: '${n} года', ), 
			'chatTtl.chatFooter' => 'Новые сообщения в этом чате будут удаляться у вас и у собеседника через выбранное время после отправки.',
			'chatTtl.defaultFooter' => 'В чатах, которые вы начинаете, новые сообщения будут удаляться через выбранное время после отправки. Существующие чаты не меняются.',
			'chatTtl.serviceYou' => ({required Object period}) => 'Вы включили автоудаление сообщений: ${period}',
			'chatTtl.serviceYouOff' => 'Вы выключили автоудаление сообщений',
			'chatTtl.service' => ({required Object name, required Object period}) => '${name} включил(а) автоудаление сообщений: ${period}',
			'chatTtl.serviceOff' => ({required Object name}) => '${name} выключил(а) автоудаление сообщений',
			'chatTtl.restricted' => 'Собеседник ограничил, кто может ему писать, — изменить автоудаление нельзя.',
			'chatNoForwards.disable' => 'Запретить копирование',
			'chatNoForwards.allow' => 'Разрешить копирование',
			'chatNoForwards.requestAllow' => 'Попросить разрешить копирование',
			'chatNoForwards.serviceYouOn' => 'Вы запретили копирование и пересылку в этом чате',
			'chatNoForwards.serviceYouOff' => 'Вы разрешили копирование и пересылку в этом чате',
			'chatNoForwards.serviceOn' => ({required Object name}) => '${name} запретил(а) копирование и пересылку в этом чате',
			'chatNoForwards.serviceOff' => ({required Object name}) => '${name} разрешил(а) копирование и пересылку в этом чате',
			'chatNoForwards.serviceYouRefused' => 'Вы отклонили запрос разрешить копирование',
			'chatNoForwards.serviceRefused' => ({required Object name}) => '${name} отклонил(а) запрос разрешить копирование',
			'chatNoForwards.requestYou' => 'Вы попросили разрешить копирование и пересылку',
			'chatNoForwards.request' => ({required Object name}) => '${name} просит разрешить копирование и пересылку',
			'chatNoForwards.accept' => 'Разрешить',
			'chatNoForwards.refuse' => 'Отклонить',
			'chatNoForwards.requestExpired' => 'Запрос уже неактуален.',
			'chatNoForwards.restricted' => 'Копирование и пересылка в этом чате запрещены.',
			'secretChat.start' => 'Начать секретный чат',
			'secretChat.title' => 'Секретный чат',
			'secretChat.waitingFor' => ({required Object name}) => 'Ожидание, пока ${name} появится в сети…',
			'secretChat.waitingShort' => 'Ожидание собеседника…',
			'secretChat.created' => 'Секретный чат создан',
			'secretChat.closed' => 'Секретный чат закрыт',
			'secretChat.closedHint' => 'Новые сообщения сюда больше не придут. Переписка осталась только на этом устройстве.',
			'secretChat.deleteChatShort' => 'Удалить чат',
			'secretChat.deleteClosedConfirm' => 'Переписка будет удалена с этого устройства.',
			'secretChat.intro' => 'Сообщения в этом чате защищены сквозным шифрованием: их видите только вы и собеседник, сервер прочитать их не может. Чат есть только на этом устройстве — на других ваших устройствах его нет, и он не сохраняется в облаке.',
			'secretChat.inputPlaceholder' => 'Секретное сообщение',
			'secretChat.encryptionKey' => 'Ключ шифрования',
			'secretChat.keyDescription' => ({required Object name}) => 'Если эти эмодзи совпадают с теми, что видит ${name}, ваш чат защищён сквозным шифрованием на 100%. Сверьте их лично или во время звонка.',
			'secretChat.keyNotReady' => 'Ключ появится, когда собеседник подключится.',
			'secretChat.delete' => 'Удалить секретный чат',
			'secretChat.deleteConfirm' => 'Чат будет закрыт и удалён у вас и у собеседника.',
			'secretChat.deleteMessage' => 'Удалить у обоих',
			'secretChat.copy' => 'Копировать',
			'secretChat.sendFailed' => 'Сообщение не отправлено: чат ещё не готов.',
			'secretChat.errorPremiumRequired' => 'Секретные чаты доступны в Premium.',
			'secretChat.errorPeerUnsupported' => 'У собеседника нет устройства с поддержкой секретных чатов. Попросите его обновить приложение.',
			'secretChat.errorPeerDeclined' => 'Собеседник не принимает новые секретные чаты.',
			'secretChat.errorDisabled' => 'Секретные чаты сейчас недоступны.',
			'secretChat.errorFrozen' => 'Секретные чаты временно приостановлены.',
			'secretChat.errorPrivacyRestricted' => 'Собеседник ограничил, кто может ему писать.',
			'secretChat.errorFlood' => 'Слишком много запросов. Попробуйте позже.',
			'secretChat.errorGeneric' => 'Не удалось начать секретный чат.',
			'secretChat.ttl' => 'Таймер самоуничтожения',
			'secretChat.ttlOff' => 'Выкл',
			'secretChat.ttlShortDays' => ({required Object n}) => '${n} д',
			'secretChat.ttlShortHours' => ({required Object n}) => '${n} ч',
			'secretChat.ttlFooter' => 'Новые сообщения будут удаляться у вас и у собеседника через выбранное время после того, как их прочитают.',
			'secretChat.ttlSeconds' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} секунда', few: '${n} секунды', many: '${n} секунд', other: '${n} секунды', ), 
			'secretChat.ttlMinutes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} минута', few: '${n} минуты', many: '${n} минут', other: '${n} минуты', ), 
			'secretChat.ttlHours' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} час', few: '${n} часа', many: '${n} часов', other: '${n} часа', ), 
			'secretChat.ttlDays' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} день', few: '${n} дня', many: '${n} дней', other: '${n} дня', ), 
			'secretChat.ttlWeeks' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} неделя', few: '${n} недели', many: '${n} недель', other: '${n} недели', ), 
			'secretChat.ttlServiceYou' => ({required Object period}) => 'Вы установили таймер самоуничтожения: ${period}',
			'secretChat.ttlServiceYouOff' => 'Вы выключили таймер самоуничтожения',
			'secretChat.ttlService' => ({required Object name, required Object period}) => '${name} установил(а) таймер самоуничтожения: ${period}',
			'secretChat.ttlServiceOff' => ({required Object name}) => '${name} выключил(а) таймер самоуничтожения',
			'secretChat.screenshotYou' => 'Вы сделали скриншот',
			'secretChat.screenshot' => ({required Object name}) => '${name} сделал(а) скриншот',
			'systemNotice.subtitle' => 'Служебные уведомления',
			'systemNotice.newLoginTitle' => 'Новый вход в аккаунт',
			'systemNotice.newLogin' => 'В ваш аккаунт вошли с нового устройства.',
			'systemNotice.device' => ({required Object value}) => 'Устройство: ${value}',
			'systemNotice.app' => ({required Object value}) => 'Приложение: Iperon ${value}',
			'systemNotice.location' => ({required Object value}) => 'Место: ${value}',
			'systemNotice.ip' => ({required Object value}) => 'IP-адрес: ${value}',
			'systemNotice.method' => ({required Object value}) => 'Способ входа: ${value}',
			'systemNotice.methodCallPassword' => 'звонок',
			'systemNotice.methodSms' => 'SMS',
			'systemNotice.methodPasskey' => 'ключ доступа',
			'systemNotice.methodYandex' => 'Яндекс ID',
			'systemNotice.methodVk' => 'VK ID',
			'systemNotice.notMeHint' => 'Если это были не вы, нажмите «Это не я», чтобы завершить сеанс, и включите облачный пароль.',
			'systemNotice.cloudPasswordSetTitle' => 'Облачный пароль включён',
			'systemNotice.cloudPasswordSet' => 'Теперь для входа в аккаунт на новом устройстве нужен облачный пароль.',
			'systemNotice.cloudPasswordChangedTitle' => 'Облачный пароль изменён',
			'systemNotice.cloudPasswordChanged' => 'Облачный пароль вашего аккаунта изменён.',
			'systemNotice.cloudPasswordDisabledTitle' => 'Облачный пароль выключен',
			'systemNotice.cloudPasswordDisabled' => 'Двухэтапная проверка выключена: для входа облачный пароль больше не нужен.',
			'systemNotice.cloudPasswordResetTitle' => 'Облачный пароль сброшен',
			'systemNotice.cloudPasswordReset' => 'Облачный пароль сброшен по коду из письма и задан заново.',
			'systemNotice.cloudPasswordWrongTitle' => 'Неудачная попытка входа',
			'systemNotice.cloudPasswordWrong' => 'Кто-то подтвердил вход в ваш аккаунт, но ввёл неверный облачный пароль. Вход не выполнен.',
			'systemNotice.cloudPasswordWrongHint' => 'Если это были не вы, значит, кто-то знает код входа. Не сообщайте его никому и не отключайте облачный пароль.',
			'systemNotice.recoveryEmailSetTitle' => 'Почта для восстановления подтверждена',
			'systemNotice.recoveryEmailSet' => ({required Object email}) => 'Сбросить облачный пароль теперь можно через ${email}.',
			'systemNotice.recoveryEmailSetNoEmail' => 'Сбросить облачный пароль теперь можно через почту.',
			'systemNotice.passkeyAddedTitle' => 'Добавлен ключ доступа',
			'systemNotice.passkeyAdded' => ({required Object label}) => 'К аккаунту добавлен ключ доступа «${label}»: с ним можно входить без звонка.',
			'systemNotice.passkeyAddedNoLabel' => 'К аккаунту добавлен ключ доступа: с ним можно входить без звонка.',
			'systemNotice.passkeyRemovedTitle' => 'Ключ доступа удалён',
			'systemNotice.passkeyRemoved' => 'Ключ доступа удалён из аккаунта.',
			'systemNotice.unknown' => 'Служебное уведомление. Обновите приложение, чтобы его прочитать.',
			'systemNotice.devices' => 'Устройства',
			'systemNotice.notMe' => 'Это не я',
			'systemNotice.notMeTitle' => 'Завершить этот сеанс?',
			'systemNotice.notMeMessage' => ({required Object device}) => 'Устройство «${device}» выйдет из вашего аккаунта.',
			'systemNotice.notMeMessageUnknown' => 'Это устройство выйдет из вашего аккаунта.',
			'systemNotice.terminate' => 'Завершить',
			'systemNotice.terminatedTitle' => 'Сеанс завершён',
			'systemNotice.terminatedMessage' => 'Включите облачный пароль: с ним никто не войдёт в аккаунт на новом устройстве, даже зная код входа.',
			'systemNotice.enableCloudPassword' => 'Включить облачный пароль',
			'systemNotice.later' => 'Позже',
			'systemNotice.terminateFailed' => 'Не удалось завершить сеанс. Попробуйте ещё раз.',
			'authQr.title' => 'Вход в Iperon',
			'authQr.step1' => 'Откройте Iperon на телефоне',
			'authQr.step2' => 'Перейдите в Настройки → Устройства → Подключить устройство',
			'authQr.step3' => 'Наведите камеру телефона на этот QR-код',
			'authQr.completing' => 'Входим…',
			'authQr.retry' => 'Повторить',
			'authQr.phoneLogin' => 'Войти по номеру (debug)',
			'deviceLink.linkDevice' => 'Подключить устройство',
			'deviceLink.hint' => 'Откройте Iperon на компьютере и наведите камеру на QR-код',
			'deviceLink.confirmTitle' => 'Войти на этом устройстве?',
			'deviceLink.confirmMessage' => 'Подтверждайте, только если это ваш компьютер и вы сами открыли на нём Iperon.',
			'deviceLink.confirm' => 'Войти',
			'deviceLink.linked' => 'Устройство подключено',
			'deviceLink.invalidCode' => 'Это не QR-код входа в Iperon',
			'deviceLink.cameraDenied' => 'Нет доступа к камере. Разрешите его в настройках.',
			'qrLogin.expired' => 'QR-код устарел — отсканируйте новый на компьютере',
			'auth.accountBlocked' => 'Аккаунт заблокирован',
			'appUpdate.title' => 'Обновите приложение',
			'appUpdate.text' => 'Эта версия Iperon устарела и больше не поддерживается. Установите новую, чтобы продолжить.',
			'appUpdate.button' => 'Обновить',
			'appUpdate.version' => ({required Object current, required Object minimal}) => 'Установлена ${current}, нужна ${minimal} или новее.',
			'appUpdate.bannerTitle' => ({required Object version}) => 'Доступна версия ${version}',
			'appUpdate.bannerText' => 'Установите новую версию Iperon — с исправлениями и новыми возможностями.',
			'appUpdate.downloading' => ({required Object percent}) => 'Загрузка обновления… ${percent} %',
			'appUpdate.mobileTitle' => 'Загрузить по мобильной сети?',
			'appUpdate.mobileText' => ({required Object size}) => 'Обновление весит около ${size} МБ. Можно подождать Wi-Fi.',
			'appUpdate.mobileDownload' => 'Загрузить',
			'appUpdate.permissionTitle' => 'Разрешите установку обновлений',
			'appUpdate.permissionText' => 'Чтобы обновлять Iperon прямо из приложения, Android попросит разрешение. В настройках включите «Разрешить установку из этого источника» и вернитесь назад.',
			'appUpdate.failed' => 'Не удалось установить обновление',
			'appUpdate.openInBrowser' => 'В браузере',
			'screenAuthBlocked.title' => 'Аккаунт заблокирован',
			'screenAuthBlocked.text' => 'Войти в этот аккаунт сейчас нельзя: он заблокирован за нарушение правил Iperon.',
			'screenAuthBlocked.reason' => ({required Object reason}) => 'Причина: ${reason}',
			'screenAuthBlocked.until' => ({required Object date}) => 'Блокировка действует до ${date}.',
			'screenAuthBlocked.forever' => 'Блокировка бессрочная.',
			'screenAuthBlocked.support' => 'Если вы считаете, что это ошибка, напишите в поддержку:',
			'screenAuthBlocked.back' => 'Назад',
			'screenAuthBlocked.reasons.spam' => 'спам',
			'screenAuthBlocked.reasons.fraud' => 'мошенничество',
			'screenAuthBlocked.reasons.abuse' => 'оскорбления и угрозы',
			'screenAuthBlocked.reasons.illegal' => 'незаконный контент',
			'screenAuthBlocked.reasons.rules' => 'нарушение правил',
			'report.title' => 'Пожаловаться',
			'report.question' => 'Что не так? Модераторы увидят причину и комментарий, нарушитель не узнает, кто пожаловался.',
			'report.comment' => 'Комментарий (необязательно)',
			'report.send' => 'Отправить',
			'report.thanks' => 'Спасибо! Модераторы рассмотрят жалобу.',
			'report.offline' => 'Нет соединения — жалоба не отправлена.',
			'report.flood' => 'Слишком много жалоб подряд. Попробуйте позже.',
			'report.failed' => 'Не удалось отправить жалобу. Попробуйте ещё раз.',
			'report.reasons.spam' => 'Спам',
			'report.reasons.violence' => 'Насилие и угрозы',
			'report.reasons.pornography' => 'Порнография',
			'report.reasons.childAbuse' => 'Насилие над детьми',
			'report.reasons.drugs' => 'Наркотики',
			'report.reasons.personalData' => 'Чужие личные данные',
			'report.reasons.fake' => 'Фейк или выдаёт себя за другого',
			'report.reasons.copyright' => 'Нарушение авторских прав',
			'report.reasons.other' => 'Другое',
			'accountDeletion.title' => 'Удаление аккаунта',
			'accountDeletion.autoDeleteTitle' => 'Удалить аккаунт, если я не захожу',
			'accountDeletion.autoDeleteShortTitle' => 'Удалить аккаунт, через',
			'accountDeletion.autoDeleteDescription' => 'Если вы не будете заходить в Iperon в течение выбранного периода, аккаунт и его личные данные будут удалены. Сообщения останутся у собеседников.',
			'accountDeletion.months' => ({required Object count}) => '${count} мес.',
			'accountDeletion.warning' => 'Аккаунт будет удалён через 7 дней. До начала удаления его можно отменить. Профиль, контакты, настройки, облачный пароль и секретные чаты будут удалены. Сообщения в обычных чатах останутся у собеседников.',
			'accountDeletion.phonePlaceholder' => 'Полный номер телефона',
			'accountDeletion.passwordPlaceholder' => 'Облачный пароль (если установлен)',
			'accountDeletion.confirm' => 'Удалить аккаунт через 7 дней',
			'accountDeletion.cancel' => 'Отменить удаление аккаунта',
			'accountDeletion.scheduled' => ({required Object date, required Object remaining}) => 'Удаление аккаунта запланировано на ${date} (${remaining}).',
			'accountDeletion.remaining' => ({required Object parts}) => 'осталось ${parts}',
			'accountDeletion.remainingDays' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} день', few: '${n} дня', many: '${n} дней', other: '${n} дня', ), 
			'accountDeletion.remainingHours' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} час', few: '${n} часа', many: '${n} часов', other: '${n} часа', ), 
			'accountDeletion.remainingMinutes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ru'))(n, one: '${n} минута', few: '${n} минуты', many: '${n} минут', other: '${n} минуты', ), 
			'accountDeletion.requestError' => 'Не удалось выполнить операцию. Проверьте сеть и облачный пароль.',
			'accountDeletion.keep' => 'Оставить аккаунт',
			'accountDeletion.scheduledNotice' => ({required Object date}) => 'Удаление аккаунта запланировано на ${date}. До начала очистки его можно отменить.',
			'accountDeletion.cancelledNotice' => 'Удаление аккаунта отменено.',
			'accountDeletion.autoWarningNotice' => ({required Object date}) => 'Аккаунт будет удалён из-за неактивности ${date}.',
			'accountDeletion.autoExtendedNotice' => ({required Object date}) => 'Срок автоудаления аккаунта перенесён на ${date}.',
			'accountDeletion.deletedAccount' => 'Удалённый аккаунт',
			_ => null,
		};
	}
}
