///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'translations.g.dart';

// Path: <root>
typedef TranslationsEn = Translations; // ignore: unused_element
class Translations with BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations
	late final Translations$common$en common = Translations$common$en.internal(_root);
	late final Translations$componentsConnectionTitle$en componentsConnectionTitle = Translations$componentsConnectionTitle$en.internal(_root);
	late final Translations$componentsCamera$en componentsCamera = Translations$componentsCamera$en.internal(_root);
	late final Translations$screenHome$en screenHome = Translations$screenHome$en.internal(_root);
	late final Translations$split$en split = Translations$split$en.internal(_root);
	late final Translations$screenChats$en screenChats = Translations$screenChats$en.internal(_root);
	late final Translations$screenChatFolders$en screenChatFolders = Translations$screenChatFolders$en.internal(_root);
	late final Translations$screenNewChat$en screenNewChat = Translations$screenNewChat$en.internal(_root);
	late final Translations$screenChatInvites$en screenChatInvites = Translations$screenChatInvites$en.internal(_root);
	late final Translations$screenChatAdmins$en screenChatAdmins = Translations$screenChatAdmins$en.internal(_root);
	late final Translations$screenPoll$en screenPoll = Translations$screenPoll$en.internal(_root);
	late final Translations$screenChat$en screenChat = Translations$screenChat$en.internal(_root);
	late final Translations$screenSettings$en screenSettings = Translations$screenSettings$en.internal(_root);
	late final Translations$screenSettingsGeneral$en screenSettingsGeneral = Translations$screenSettingsGeneral$en.internal(_root);
	late final Translations$screenSettingsNotifications$en screenSettingsNotifications = Translations$screenSettingsNotifications$en.internal(_root);
	late final Translations$screenSettingsData$en screenSettingsData = Translations$screenSettingsData$en.internal(_root);
	late final Translations$screenDeveloper$en screenDeveloper = Translations$screenDeveloper$en.internal(_root);
	late final Translations$screenSettingsAppearance$en screenSettingsAppearance = Translations$screenSettingsAppearance$en.internal(_root);
	late final Translations$screenChatInfo$en screenChatInfo = Translations$screenChatInfo$en.internal(_root);
	late final Translations$screenChatThemes$en screenChatThemes = Translations$screenChatThemes$en.internal(_root);
	late final Translations$screenSettingsDevices$en screenSettingsDevices = Translations$screenSettingsDevices$en.internal(_root);
	late final Translations$screenTickets$en screenTickets = Translations$screenTickets$en.internal(_root);
	late final Translations$screenSettingsAboutApplication$en screenSettingsAboutApplication = Translations$screenSettingsAboutApplication$en.internal(_root);
	late final Translations$screenSettingsLanguage$en screenSettingsLanguage = Translations$screenSettingsLanguage$en.internal(_root);
	late final Translations$screenSettingsPasscode$en screenSettingsPasscode = Translations$screenSettingsPasscode$en.internal(_root);
	late final Translations$settingsPasscodeCreate$en settingsPasscodeCreate = Translations$settingsPasscodeCreate$en.internal(_root);
	late final Translations$sessionsPrivacyAndSecurity$en sessionsPrivacyAndSecurity = Translations$sessionsPrivacyAndSecurity$en.internal(_root);
	late final Translations$cloudPassword$en cloudPassword = Translations$cloudPassword$en.internal(_root);
	late final Translations$screenMyProfile$en screenMyProfile = Translations$screenMyProfile$en.internal(_root);
	late final Translations$screenProfile$en screenProfile = Translations$screenProfile$en.internal(_root);
	late final Translations$screenHideProfile$en screenHideProfile = Translations$screenHideProfile$en.internal(_root);
	late final Translations$screenContacts$en screenContacts = Translations$screenContacts$en.internal(_root);
	late final Translations$screenCalls$en screenCalls = Translations$screenCalls$en.internal(_root);
	late final Translations$screenAuth$en screenAuth = Translations$screenAuth$en.internal(_root);
	late final Translations$screenAuthModerationApplicationStore$en screenAuthModerationApplicationStore = Translations$screenAuthModerationApplicationStore$en.internal(_root);
	late final Translations$screenAuthCallpasswordConfirmation$en screenAuthCallpasswordConfirmation = Translations$screenAuthCallpasswordConfirmation$en.internal(_root);
	late final Translations$inAppNotice$en inAppNotice = Translations$inAppNotice$en.internal(_root);
	late final Translations$grpcError$en grpcError = Translations$grpcError$en.internal(_root);
	late final Translations$dateTime$en dateTime = Translations$dateTime$en.internal(_root);
	late final Translations$screenCall$en screenCall = Translations$screenCall$en.internal(_root);
	late final Translations$passkey$en passkey = Translations$passkey$en.internal(_root);
	late final Translations$yandex$en yandex = Translations$yandex$en.internal(_root);
	late final Translations$vk$en vk = Translations$vk$en.internal(_root);
	late final Translations$chatAction$en chatAction = Translations$chatAction$en.internal(_root);
	late final Translations$chatTtl$en chatTtl = Translations$chatTtl$en.internal(_root);
	late final Translations$chatNoForwards$en chatNoForwards = Translations$chatNoForwards$en.internal(_root);
	late final Translations$secretChat$en secretChat = Translations$secretChat$en.internal(_root);
	late final Translations$systemNotice$en systemNotice = Translations$systemNotice$en.internal(_root);
	late final Translations$authQr$en authQr = Translations$authQr$en.internal(_root);
	late final Translations$deviceLink$en deviceLink = Translations$deviceLink$en.internal(_root);
	late final Translations$qrLogin$en qrLogin = Translations$qrLogin$en.internal(_root);
	late final Translations$auth$en auth = Translations$auth$en.internal(_root);
	late final Translations$appUpdate$en appUpdate = Translations$appUpdate$en.internal(_root);
	late final Translations$screenAuthBlocked$en screenAuthBlocked = Translations$screenAuthBlocked$en.internal(_root);
	late final Translations$report$en report = Translations$report$en.internal(_root);
	late final Translations$accountDeletion$en accountDeletion = Translations$accountDeletion$en.internal(_root);
}

// Path: common
class Translations$common$en {
	Translations$common$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Mobile phone number'
	String get mobilePhone => 'Mobile phone number';

	/// en: 'Continue'
	String get kContinue => 'Continue';

	/// en: 'OK'
	String get ok => 'OK';

	/// en: 'Cancel'
	String get cancel => 'Cancel';

	/// en: 'Not now'
	String get notNow => 'Not now';

	/// en: 'Back'
	String get back => 'Back';

	/// en: 'Save'
	String get save => 'Save';

	/// en: 'Online'
	String get online => 'Online';

	/// en: 'Done'
	String get done => 'Done';

	/// en: 'Close'
	String get close => 'Close';

	/// en: 'Error'
	String get error => 'Error';

	/// en: 'No internet connection'
	String get noConnectionTitle => 'No internet connection';

	/// en: 'Check your connection and try again.'
	String get noConnectionMessage => 'Check your connection and try again.';

	/// en: 'Authenticate to unlock'
	String get biometricAuthenticateReason => 'Authenticate to unlock';

	/// en: 'Please enter passcode'
	String get biometricPleaseEnterPasscode => 'Please enter passcode';

	/// en: 'Edit'
	String get edit => 'Edit';

	/// en: 'Try again'
	String get retry => 'Try again';
}

// Path: componentsConnectionTitle
class Translations$componentsConnectionTitle$en {
	Translations$componentsConnectionTitle$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Waiting for network'
	String get waitingForNetwork => 'Waiting for network';

	/// en: 'Connecting'
	String get connecting => 'Connecting';

	/// en: 'Updating'
	String get updating => 'Updating';
}

// Path: componentsCamera
class Translations$componentsCamera$en {
	Translations$componentsCamera$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Camera unavailable'
	String get unavailable => 'Camera unavailable';

	/// en: 'No access to camera'
	String get accessDenied => 'No access to camera';

	/// en: 'Open settings'
	String get openSettings => 'Open settings';

	/// en: 'Photo'
	String get photo => 'Photo';

	/// en: 'Video'
	String get video => 'Video';
}

// Path: screenHome
class Translations$screenHome$en {
	Translations$screenHome$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Contacts'
	String get contacts => 'Contacts';

	/// en: 'Calls'
	String get calls => 'Calls';

	/// en: 'Chats'
	String get chats => _root.screenChats.chats;

	/// en: 'Settings'
	String get settings => _root.screenSettings.settings;
}

// Path: split
class Translations$split$en {
	Translations$split$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Select a chat to start messaging'
	String get selectChat => 'Select a chat to start messaging';

	/// en: 'Select a contact'
	String get selectContact => 'Select a contact';

	/// en: 'Select a call'
	String get selectCall => 'Select a call';

	/// en: 'Select a settings section'
	String get selectSection => 'Select a settings section';
}

// Path: screenChats
class Translations$screenChats$en {
	Translations$screenChats$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Chats'
	String get chats => 'Chats';

	/// en: 'Turn on notifications'
	String get notificationPermissionTitle => 'Turn on notifications';

	/// en: 'Allow notifications to hear about new messages and contacts even when Iperon is in the background.'
	String get notificationPermissionMessage => 'Allow notifications to hear about new messages and contacts even when Iperon is in the background.';

	/// en: 'Allow'
	String get allowAccess => 'Allow';

	/// en: 'All chats'
	String get allFolder => 'All chats';

	/// en: 'Search'
	String get search => 'Search';

	/// en: 'No chats yet'
	String get empty => 'No chats yet';

	/// en: 'No chats in this folder yet'
	String get emptyFolder => 'No chats in this folder yet';

	/// en: 'Archive is empty'
	String get emptyArchive => 'Archive is empty';

	/// en: 'Archive'
	String get archive => 'Archive';

	/// en: 'Saved Messages'
	String get savedMessages => 'Saved Messages';

	/// en: 'Your saved messages'
	String get savedMessagesEmpty => 'Your saved messages';

	/// en: 'Draft:'
	String get draft => 'Draft:';

	/// en: 'typing…'
	String get typing => 'typing…';

	/// en: '{name} is typing…'
	String typingName({required Object name}) => '${name} is typing…';

	/// en: 'recording audio…'
	String get recordingVoice => 'recording audio…';

	/// en: '{name} is recording audio…'
	String recordingVoiceName({required Object name}) => '${name} is recording audio…';

	/// en: 'recording a video message…'
	String get recordingVideo => 'recording a video message…';

	/// en: '{name} is recording a video message…'
	String recordingVideoName({required Object name}) => '${name} is recording a video message…';

	/// en: 'sending a photo…'
	String get sendingPhoto => 'sending a photo…';

	/// en: '{name} is sending a photo…'
	String sendingPhotoName({required Object name}) => '${name} is sending a photo…';

	/// en: 'sending a video…'
	String get sendingVideo => 'sending a video…';

	/// en: '{name} is sending a video…'
	String sendingVideoName({required Object name}) => '${name} is sending a video…';

	/// en: 'sending a file…'
	String get sendingFile => 'sending a file…';

	/// en: '{name} is sending a file…'
	String sendingFileName({required Object name}) => '${name} is sending a file…';

	/// en: '{first} and {second} are typing…'
	String typingTwo({required Object first, required Object second}) => '${first} and ${second} are typing…';

	/// en: '(one) {{n} person is typing…} (other) {{n} people are typing…}'
	String typingMany({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} person is typing…',
		other: '${n} people are typing…',
	);

	/// en: 'Photo'
	String get photo => 'Photo';

	/// en: 'Video'
	String get video => 'Video';

	/// en: 'File'
	String get file => 'File';

	/// en: 'Voice message'
	String get voice => 'Voice message';

	/// en: 'Video message'
	String get videoMessage => 'Video message';

	late final Translations$screenChats$videoMessageShape$en videoMessageShape = Translations$screenChats$videoMessageShape$en.internal(_root);

	/// en: 'Pin'
	String get pin => 'Pin';

	/// en: 'Unpin'
	String get unpin => 'Unpin';

	/// en: 'Too many pinned chats'
	String get pinnedLimitTitle => 'Too many pinned chats';

	/// en: '(one) {You can pin up to {n} chat. Unpin one of your pinned chats to pin this one.} (other) {You can pin up to {n} chats. Unpin one of your pinned chats to pin this one.}'
	String pinnedLimitMessage({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'You can pin up to ${n} chat. Unpin one of your pinned chats to pin this one.',
		other: 'You can pin up to ${n} chats. Unpin one of your pinned chats to pin this one.',
	);

	/// en: 'Mark as read'
	String get markRead => 'Mark as read';

	/// en: 'Mark as unread'
	String get markUnread => 'Mark as unread';

	/// en: 'Mute'
	String get mute => 'Mute';

	/// en: 'Unmute'
	String get unmute => 'Unmute';

	/// en: 'Mute Notifications'
	String get muteTitle => 'Mute Notifications';

	/// en: 'For 1 Hour'
	String get muteHour => 'For 1 Hour';

	/// en: 'For 8 Hours'
	String get mute8Hours => 'For 8 Hours';

	/// en: 'For 2 Days'
	String get mute2Days => 'For 2 Days';

	/// en: 'Forever'
	String get muteForever => 'Forever';

	/// en: 'until {time}'
	String mutedUntil({required Object time}) => 'until ${time}';

	/// en: 'Archive'
	String get toArchive => 'Archive';

	/// en: 'Unarchive'
	String get fromArchive => 'Unarchive';

	/// en: 'Delete'
	String get delete => 'Delete';

	/// en: 'Read'
	String get swipeRead => 'Read';

	/// en: 'Unread'
	String get swipeUnread => 'Unread';

	/// en: 'Mute'
	String get swipeMute => 'Mute';

	/// en: 'Unmute'
	String get swipeUnmute => 'Unmute';

	/// en: 'Archive'
	String get swipeArchive => 'Archive';

	/// en: 'Unarchive'
	String get swipeUnarchive => 'Unarchive';

	/// en: 'Delete chat?'
	String get deleteChatTitle => 'Delete chat?';

	/// en: 'Chat "{title}" will be removed from the list.'
	String deleteChatMessage({required Object title}) => 'Chat "${title}" will be removed from the list.';

	/// en: 'Delete chat'
	String get deleteChat => 'Delete chat';

	/// en: 'For me'
	String get scopeMe => 'For me';

	/// en: 'For me and the other person'
	String get scopeBoth => 'For me and the other person';

	/// en: 'Read all'
	String get readAll => 'Read all';

	/// en: 'Read reactions'
	String get readReactions => 'Read reactions';

	/// en: 'Delete folder'
	String get deleteFolder => 'Delete folder';

	/// en: 'Delete folder "{title}"?'
	String deleteFolderTitle({required Object title}) => 'Delete folder "${title}"?';

	/// en: 'Chats in the folder are not deleted.'
	String get deleteFolderMessage => 'Chats in the folder are not deleted.';

	/// en: 'Edit folder'
	String get editFolder => 'Edit folder';

	/// en: 'Edit folders'
	String get editFolders => 'Edit folders';

	/// en: 'Reorder'
	String get reorderFolders => 'Reorder';

	/// en: 'Replies'
	String get replies => 'Replies';

	/// en: 'Replies to your comments and mentions of you in channel post comments will appear here.'
	String get repliesEmpty => 'Replies to your comments and mentions of you in channel post comments will appear here.';

	/// en: 'in comments to {title}'
	String repliesInComments({required Object title}) => 'in comments to ${title}';

	/// en: 'in comments'
	String get repliesInCommentsUnknown => 'in comments';
}

// Path: screenChatFolders
class Translations$screenChatFolders$en {
	Translations$screenChatFolders$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Folders'
	String get folders => 'Folders';

	/// en: 'Create folders for different groups of chats and quickly switch between them by swiping the list.'
	String get intro => 'Create folders for different groups of chats and quickly switch between them by swiping the list.';

	/// en: 'My folders'
	String get myFolders => 'My folders';

	/// en: 'Create folder'
	String get createFolder => 'Create folder';

	/// en: 'All your chats'
	String get allChatsSubtitle => 'All your chats';

	/// en: 'Drag a folder by ≡ to change the order. You can have up to {n} folders including "All chats".'
	String reorderFooter({required Object n}) => 'Drag a folder by ≡ to change the order. You can have up to ${n} folders including "All chats".';

	/// en: 'You have reached the limit of {n} folders, including "All chats". Delete one to add a new one.'
	String limitReached({required Object n}) => 'You have reached the limit of ${n} folders, including "All chats". Delete one to add a new one.';

	/// en: 'Recommended folders'
	String get recommended => 'Recommended folders';

	/// en: 'Add'
	String get add => 'Add';

	/// en: '(one) {{n} chat} (other) {{n} chats}'
	String chatsCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} chat',
		other: '${n} chats',
	);

	/// en: 'No chats'
	String get noChats => 'No chats';

	/// en: 'Unread'
	String get presetUnread => 'Unread';

	/// en: 'New messages from all chats'
	String get presetUnreadAbout => 'New messages from all chats';

	/// en: 'Personal'
	String get presetPersonal => 'Personal';

	/// en: 'Only messages from personal chats'
	String get presetPersonalAbout => 'Only messages from personal chats';

	/// en: 'Groups'
	String get presetGroups => 'Groups';

	/// en: 'Only messages from groups'
	String get presetGroupsAbout => 'Only messages from groups';

	/// en: 'Channels'
	String get presetChannels => 'Channels';

	/// en: 'Only messages from channels'
	String get presetChannelsAbout => 'Only messages from channels';

	/// en: 'New folder'
	String get newFolder => 'New folder';

	/// en: 'Edit folder'
	String get editFolder => 'Edit folder';

	/// en: 'Create'
	String get create => 'Create';

	/// en: 'Folder name'
	String get name => 'Folder name';

	/// en: 'Included chats'
	String get included => 'Included chats';

	/// en: 'Choose chats and types of chats that will appear in this folder.'
	String get includedFooter => 'Choose chats and types of chats that will appear in this folder.';

	/// en: 'Add chats'
	String get addChats => 'Add chats';

	/// en: 'Excluded chats'
	String get excluded => 'Excluded chats';

	/// en: 'Choose chats and types of chats that will never appear in this folder.'
	String get excludedFooter => 'Choose chats and types of chats that will never appear in this folder.';

	/// en: 'Exclude chats'
	String get excludeChats => 'Exclude chats';

	/// en: 'Delete folder'
	String get deleteFolder => 'Delete folder';

	/// en: 'Chat types'
	String get chatTypes => 'Chat types';

	/// en: 'Chats'
	String get chats => 'Chats';

	/// en: 'Contacts'
	String get contacts => 'Contacts';

	/// en: 'Non-contacts'
	String get nonContacts => 'Non-contacts';

	/// en: 'Groups'
	String get groups => 'Groups';

	/// en: 'Channels'
	String get channels => 'Channels';

	/// en: 'Communities'
	String get communities => 'Communities';

	/// en: 'Muted'
	String get muted => 'Muted';

	/// en: 'Read'
	String get read => 'Read';

	/// en: 'Search'
	String get search => 'Search';

	/// en: 'No chats found'
	String get nothingFound => 'No chats found';

	/// en: 'Selected: {n}'
	String selected({required Object n}) => 'Selected: ${n}';

	/// en: 'Enter a folder name.'
	String get nameRequired => 'Enter a folder name.';

	/// en: 'Add at least one chat or chat type to the folder.'
	String get chatsRequired => 'Add at least one chat or chat type to the folder.';

	/// en: 'Discard changes?'
	String get discardTitle => 'Discard changes?';

	/// en: 'Your changes to the folder will be lost.'
	String get discardMessage => 'Your changes to the folder will be lost.';

	/// en: 'Discard'
	String get discard => 'Discard';
}

// Path: screenNewChat
class Translations$screenNewChat$en {
	Translations$screenNewChat$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'New Message'
	String get title => 'New Message';

	/// en: 'Search'
	String get search => 'Search';

	/// en: 'New Group'
	String get newGroup => 'New Group';

	/// en: 'New Channel'
	String get newChannel => 'New Channel';

	/// en: 'New Community'
	String get newCommunity => 'New Community';

	/// en: 'Contacts'
	String get contacts => 'Contacts';

	/// en: 'No contacts found'
	String get noContacts => 'No contacts found';

	/// en: 'Global search'
	String get globalSearch => 'Global search';

	/// en: 'No one found'
	String get globalSearchEmpty => 'No one found';

	/// en: 'No connection — searching by @username and phone number is unavailable right now.'
	String get globalSearchOffline => 'No connection — searching by @username and phone number is unavailable right now.';

	/// en: 'Too many requests. Try again later.'
	String get globalSearchFlood => 'Too many requests. Try again later.';

	/// en: 'Groups'
	String get globalSearchGroups => 'Groups';

	/// en: 'Add Members'
	String get addMembers => 'Add Members';

	/// en: 'Next'
	String get next => 'Next';

	/// en: 'Selected: {n}'
	String selected({required Object n}) => 'Selected: ${n}';

	/// en: 'You can create a group without members and invite them later.'
	String get noMembersHint => 'You can create a group without members and invite them later.';

	/// en: 'Add subscribers'
	String get addSubscribers => 'Add subscribers';

	/// en: 'You can create the channel without subscribers and invite them later with a link.'
	String get noSubscribersHint => 'You can create the channel without subscribers and invite them later with a link.';

	/// en: 'New Group'
	String get groupTitle => 'New Group';

	/// en: 'New Channel'
	String get channelTitle => 'New Channel';

	/// en: 'New Community'
	String get communityTitle => 'New Community';

	/// en: 'Create'
	String get create => 'Create';

	/// en: 'Group Name'
	String get groupName => 'Group Name';

	/// en: 'Channel Name'
	String get channelName => 'Channel Name';

	/// en: 'Community Name'
	String get communityName => 'Community Name';

	/// en: 'Description'
	String get description => 'Description';

	/// en: 'Optional'
	String get descriptionHint => 'Optional';

	/// en: 'Tell subscribers what the channel is about.'
	String get channelDescriptionFooter => 'Tell subscribers what the channel is about.';

	/// en: 'Tell members what the group is about.'
	String get groupDescriptionFooter => 'Tell members what the group is about.';

	/// en: 'Tell people about your organization: what you do, address, opening hours. The community will have an announcements channel and topic groups.'
	String get communityDescriptionFooter => 'Tell people about your organization: what you do, address, opening hours. The community will have an announcements channel and topic groups.';

	/// en: 'Members'
	String get members => 'Members';

	/// en: 'Set Photo'
	String get setPhoto => 'Set Photo';

	/// en: 'Change Photo'
	String get changePhoto => 'Change Photo';

	/// en: 'Remove Photo'
	String get removePhoto => 'Remove Photo';

	/// en: 'Cover'
	String get cover => 'Cover';

	/// en: 'Choose Cover'
	String get setCover => 'Choose Cover';

	/// en: 'Change Cover'
	String get changeCover => 'Change Cover';

	/// en: 'Remove Cover'
	String get removeCover => 'Remove Cover';

	/// en: 'The header background of the community page — e.g. a photo of your venue or storefront.'
	String get coverFooter => 'The header background of the community page — e.g. a photo of your venue or storefront.';

	/// en: 'Contacts'
	String get contactsHeader => 'Contacts';

	/// en: 'Phone'
	String get phone => 'Phone';

	/// en: 'Address'
	String get address => 'Address';

	/// en: 'Latitude'
	String get latitude => 'Latitude';

	/// en: '55.650088'
	String get latitudeHint => '55.650088';

	/// en: 'Longitude'
	String get longitude => 'Longitude';

	/// en: '37.606609'
	String get longitudeHint => '37.606609';

	/// en: 'Latitude and longitude are used to build a route in Yandex Maps and 2GIS. You can copy them in a maps app by holding the point.'
	String get coordinatesFooter => 'Latitude and longitude are used to build a route in Yandex Maps and 2GIS. You can copy them in a maps app by holding the point.';

	/// en: 'Enter both coordinates as numbers: latitude from −90 to 90, longitude from −180 to 180.'
	String get coordinatesInvalid => 'Enter both coordinates as numbers: latitude from −90 to 90, longitude from −180 to 180.';

	/// en: 'Edit Photo'
	String get editPhoto => 'Edit Photo';

	/// en: 'Type'
	String get type => 'Type';

	/// en: 'Public'
	String get typePublic => 'Public';

	/// en: 'Private'
	String get typePrivate => 'Private';

	/// en: 'Anyone can find a public channel in search and subscribe.'
	String get channelPublicFooter => 'Anyone can find a public channel in search and subscribe.';

	/// en: 'Private channels can only be joined via an invite link.'
	String get channelPrivateFooter => 'Private channels can only be joined via an invite link.';

	/// en: 'Anyone can find a public group by its link and join it.'
	String get groupPublicFooter => 'Anyone can find a public group by its link and join it.';

	/// en: 'Private groups can only be joined via an invite link.'
	String get groupPrivateFooter => 'Private groups can only be joined via an invite link.';

	/// en: 'Anyone can find a public community in search and join it.'
	String get communityPublicFooter => 'Anyone can find a public community in search and join it.';

	/// en: 'Private communities can only be joined via an invite link.'
	String get communityPrivateFooter => 'Private communities can only be joined via an invite link.';

	/// en: 'Link'
	String get link => 'Link';

	/// en: 'name'
	String get usernameHint => 'name';

	/// en: 'Checking…'
	String get usernameChecking => 'Checking…';

	/// en: 'This link is available.'
	String get usernameAvailable => 'This link is available.';

	/// en: 'This link is already taken.'
	String get usernameTaken => 'This link is already taken.';

	/// en: 'Couldn't check the link — no connection.'
	String get usernameCheckFailed => 'Couldn\'t check the link — no connection.';

	/// en: '5–24 characters: Latin letters a–z, digits and _.'
	String get usernameInvalid => '5–24 characters: Latin letters a–z, digits and _.';

	/// en: 'Pick a link people will use to find it.'
	String get usernameEmpty => 'Pick a link people will use to find it.';

	/// en: 'Invite Link'
	String get inviteLink => 'Invite Link';

	/// en: 'Anyone with this link can join. Tap to copy.'
	String get inviteLinkFooter => 'Anyone with this link can join. Tap to copy.';

	/// en: 'The invite link will appear once you save.'
	String get inviteLinkLater => 'The invite link will appear once you save.';

	/// en: 'Link copied'
	String get copied => 'Link copied';

	/// en: 'Comments'
	String get commentsSwitch => 'Comments';

	/// en: 'Subscribers can discuss each post in its comments.'
	String get commentsFooter => 'Subscribers can discuss each post in its comments.';

	/// en: 'Comment Period'
	String get commentsLimit => 'Comment Period';

	/// en: 'How long after publishing a post can be commented on — after that, comments are read-only. Applies to new posts.'
	String get commentsLimitFooter => 'How long after publishing a post can be commented on — after that, comments are read-only. Applies to new posts.';

	/// en: 'No Limit'
	String get commentsLimitOff => 'No Limit';

	/// en: '(one) {{n} hour} (other) {{n} hours}'
	String commentsLimitHours({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} hour',
		other: '${n} hours',
	);

	/// en: '(one) {{n} day} (other) {{n} days}'
	String commentsLimitDays({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} day',
		other: '${n} days',
	);

	/// en: '1 week'
	String get commentsLimitWeek => '1 week';

	/// en: '1 month'
	String get commentsLimitMonth => '1 month';

	/// en: '1 year'
	String get commentsLimitYear => '1 year';

	/// en: 'Who Can Comment'
	String get commentsWho => 'Who Can Comment';

	/// en: 'Everyone'
	String get commentsWhoAll => 'Everyone';

	/// en: 'Subscribers'
	String get commentsWhoSubscribers => 'Subscribers';

	/// en: 'Subscribed For At Least'
	String get commentsMinSubscription => 'Subscribed For At Least';

	/// en: 'Non-subscribers can read comments but not write them. The subscription period protects against spam: a new subscriber can comment once the chosen time has passed.'
	String get commentsWhoFooter => 'Non-subscribers can read comments but not write them. The subscription period protects against spam: a new subscriber can comment once the chosen time has passed.';

	/// en: 'No Links or Media from Newcomers'
	String get newcomerMedia => 'No Links or Media from Newcomers';

	/// en: 'Off'
	String get newcomerMediaOff => 'Off';

	/// en: 'Members who joined less than the chosen time ago can send only text — no links, photos, videos, files, voice messages or polls — so spam bots can't advertise right away. Admins are not affected.'
	String get newcomerMediaFooterGroup => 'Members who joined less than the chosen time ago can send only text — no links, photos, videos, files, voice messages or polls — so spam bots can\'t advertise right away. Admins are not affected.';

	/// en: 'Newcomers — non-subscribers or those who subscribed less than the chosen time ago — can comment with text only, no links, photos, videos, files, voice messages or polls.'
	String get newcomerMediaFooterChannel => 'Newcomers — non-subscribers or those who subscribed less than the chosen time ago — can comment with text only, no links, photos, videos, files, voice messages or polls.';

	/// en: 'Sign Messages'
	String get signSwitch => 'Sign Messages';

	/// en: 'With signatures, posts show the name of the admin who published them.'
	String get signFooter => 'With signatures, posts show the name of the admin who published them.';

	/// en: 'Hide Members'
	String get hideMembers => 'Hide Members';

	/// en: 'Hide Subscribers'
	String get hideSubscribers => 'Hide Subscribers';

	/// en: 'Only admins will see the list.'
	String get hideMembersFooter => 'Only admins will see the list.';

	/// en: 'Restrict Saving Content'
	String get noForwards => 'Restrict Saving Content';

	/// en: 'Members won't be able to forward messages from this group, copy text, save media or take screenshots.'
	String get noForwardsFooterGroup => 'Members won\'t be able to forward messages from this group, copy text, save media or take screenshots.';

	/// en: 'Subscribers won't be able to forward messages from this channel, copy text, save media or take screenshots.'
	String get noForwardsFooterChannel => 'Subscribers won\'t be able to forward messages from this channel, copy text, save media or take screenshots.';

	/// en: 'Hide History'
	String get historyHidden => 'Hide History';

	/// en: 'New members won't see messages sent before they joined.'
	String get historyHiddenFooter => 'New members won\'t see messages sent before they joined.';

	/// en: 'New members will see the whole message history.'
	String get historyShownFooter => 'New members will see the whole message history.';

	/// en: 'Joining'
	String get joinHeader => 'Joining';

	/// en: 'Open'
	String get joinOpen => 'Open';

	/// en: 'By Invite Link'
	String get joinLink => 'By Invite Link';

	/// en: 'By Request'
	String get joinRequest => 'By Request';

	/// en: 'Added by Admins'
	String get joinAdmins => 'Added by Admins';

	/// en: 'Anyone can find it in search and join.'
	String get joinOpenFooter => 'Anyone can find it in search and join.';

	/// en: 'Only people with the invite link can join.'
	String get joinLinkFooter => 'Only people with the invite link can join.';

	/// en: 'People with the invite link send a request; they join after an admin approves it.'
	String get joinRequestFooter => 'People with the invite link send a request; they join after an admin approves it.';

	/// en: 'Nobody can join on their own — admins add members or invite them with links.'
	String get joinAdminsFooter => 'Nobody can join on their own — admins add members or invite them with links.';

	/// en: 'New Members'
	String get defaultRoleHeader => 'New Members';

	/// en: 'Read Only'
	String get roleReader => 'Read Only';

	/// en: 'Can Send Messages'
	String get roleWriter => 'Can Send Messages';

	/// en: 'New members can read but not send messages.'
	String get roleReaderFooter => 'New members can read but not send messages.';

	/// en: 'New members can read and send messages.'
	String get roleWriterFooter => 'New members can read and send messages.';

	/// en: 'In One Tap'
	String get topicJoinOpen => 'In One Tap';

	/// en: 'By Request'
	String get topicJoinRequest => 'By Request';

	/// en: 'Any community member can join in one tap.'
	String get topicJoinOpenFooter => 'Any community member can join in one tap.';

	/// en: 'Closed topic: community members send a request and join once an admin approves it.'
	String get topicJoinRequestFooter => 'Closed topic: community members send a request and join once an admin approves it.';

	/// en: 'Hidden'
	String get topicJoinHidden => 'Hidden';

	/// en: 'Only its members and community admins can see the group. Members can't join on their own — admins add them.'
	String get topicJoinHiddenFooter => 'Only its members and community admins can see the group. Members can\'t join on their own — admins add them.';
}

// Path: screenChatInvites
class Translations$screenChatInvites$en {
	Translations$screenChatInvites$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Invite Links'
	String get inviteLinks => 'Invite Links';

	/// en: 'Join Requests'
	String get joinRequests => 'Join Requests';

	/// en: 'Primary Link'
	String get primaryLink => 'Primary Link';

	/// en: 'Public Link'
	String get publicLink => 'Public Link';

	/// en: 'The public link is changed in Edit. Additional links below work as invitations.'
	String get publicLinkFooter => 'The public link is changed in Edit. Additional links below work as invitations.';

	/// en: 'Anyone with the link can join.'
	String get primaryFooter => 'Anyone with the link can join.';

	/// en: 'Anyone with the link can subscribe.'
	String get primaryFooterChannel => 'Anyone with the link can subscribe.';

	/// en: 'People with the link send a join request that an admin approves.'
	String get primaryFooterRequest => 'People with the link send a join request that an admin approves.';

	/// en: 'Members are currently added by admins only — directly or with the links below; members can't invite. Change the joining method in Edit.'
	String get adminsOnlyNote => 'Members are currently added by admins only — directly or with the links below; members can\'t invite. Change the joining method in Edit.';

	/// en: 'Copy'
	String get copy => 'Copy';

	/// en: 'Share'
	String get share => 'Share';

	/// en: 'Replace Link'
	String get replace => 'Replace Link';

	/// en: 'Replace the link?'
	String get replaceTitle => 'Replace the link?';

	/// en: 'The current link will stop working, and a new one will be created.'
	String get replaceMessage => 'The current link will stop working, and a new one will be created.';

	/// en: 'Link copied'
	String get copied => 'Link copied';

	/// en: 'Create a New Link'
	String get createLink => 'Create a New Link';

	/// en: 'Additional Links'
	String get additionalHeader => 'Additional Links';

	/// en: 'Create links with an expiry date, a member limit or admin approval.'
	String get additionalFooter => 'Create links with an expiry date, a member limit or admin approval.';

	/// en: 'Revoked Links'
	String get revokedHeader => 'Revoked Links';

	/// en: 'Delete All Revoked Links'
	String get deleteAllRevoked => 'Delete All Revoked Links';

	/// en: 'Joined: {n}'
	String joined({required Object n}) => 'Joined: ${n}';

	/// en: '{n} left'
	String left({required Object n}) => '${n} left';

	/// en: 'until {date}'
	String until({required Object date}) => 'until ${date}';

	/// en: 'expired'
	String get expired => 'expired';

	/// en: 'limit reached'
	String get exhausted => 'limit reached';

	/// en: 'by request'
	String get approval => 'by request';

	/// en: 'Edit'
	String get edit => 'Edit';

	/// en: 'Revoke'
	String get revoke => 'Revoke';

	/// en: 'Revoke the link?'
	String get revokeTitle => 'Revoke the link?';

	/// en: 'Nobody will be able to join via this link.'
	String get revokeMessage => 'Nobody will be able to join via this link.';

	/// en: 'Delete'
	String get delete => 'Delete';

	/// en: 'New Link'
	String get newLink => 'New Link';

	/// en: 'Edit Link'
	String get editLink => 'Edit Link';

	/// en: 'Create'
	String get create => 'Create';

	/// en: 'Link Name'
	String get name => 'Link Name';

	/// en: 'Optional'
	String get nameHint => 'Optional';

	/// en: 'Only admins see the link name.'
	String get nameFooter => 'Only admins see the link name.';

	/// en: 'Request Admin Approval'
	String get approvalTitle => 'Request Admin Approval';

	/// en: 'People who follow the link send a request; an admin approves or declines it.'
	String get approvalFooter => 'People who follow the link send a request; an admin approves or declines it.';

	/// en: 'Expires'
	String get expireHeader => 'Expires';

	/// en: 'Never'
	String get expireNever => 'Never';

	/// en: 'In 1 hour'
	String get expireHour => 'In 1 hour';

	/// en: 'In 1 day'
	String get expireDay => 'In 1 day';

	/// en: 'In 1 week'
	String get expireWeek => 'In 1 week';

	/// en: 'Until {date}'
	String expireCurrent({required Object date}) => 'Until ${date}';

	/// en: 'Member Limit'
	String get limitHeader => 'Member Limit';

	/// en: 'No limit'
	String get limitNone => 'No limit';

	/// en: 'How many people can join via this link.'
	String get limitFooter => 'How many people can join via this link.';

	/// en: 'No join requests'
	String get requestsEmpty => 'No join requests';

	/// en: 'When someone asks to join, the request will appear here.'
	String get requestsEmptyHint => 'When someone asks to join, the request will appear here.';

	/// en: 'Couldn't load requests'
	String get requestsFailed => 'Couldn\'t load requests';

	/// en: 'Check your connection and try again.'
	String get requestsFailedHint => 'Check your connection and try again.';

	/// en: 'Retry'
	String get retry => 'Retry';

	/// en: 'All revoked links are deleted at once.'
	String get deleteAllRevokedHint => 'All revoked links are deleted at once.';

	/// en: 'Accept'
	String get approve => 'Accept';

	/// en: 'Decline'
	String get decline => 'Decline';

	/// en: 'Accept All'
	String get approveAll => 'Accept All';

	/// en: 'Decline All'
	String get declineAll => 'Decline All';

	/// en: 'All'
	String get all => 'All';

	/// en: 'via “{title}”'
	String viaLink({required Object title}) => 'via “${title}”';

	/// en: 'Requests come when joining is set to “By Request” or via links with admin approval.'
	String get requestsOffHint => 'Requests come when joining is set to “By Request” or via links with admin approval.';
}

// Path: screenChatAdmins
class Translations$screenChatAdmins$en {
	Translations$screenChatAdmins$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Administrators'
	String get admins => 'Administrators';

	/// en: 'Add Admin'
	String get addAdmin => 'Add Admin';

	/// en: 'Admins help manage the chat. Each admin's rights are set separately.'
	String get adminsFooter => 'Admins help manage the chat. Each admin\'s rights are set separately.';

	/// en: 'Community admins are also admins in all its groups and channels, with the same rights.'
	String get adminsFooterOfCommunity => 'Community admins are also admins in all its groups and channels, with the same rights.';

	/// en: 'Add Moderator'
	String get addModerator => 'Add Moderator';

	/// en: 'Make Moderator'
	String get promoteModerator => 'Make Moderator';

	/// en: 'Moderator Rights'
	String get moderatorRights => 'Moderator Rights';

	/// en: 'New Moderator'
	String get newModerator => 'New Moderator';

	/// en: 'moderator'
	String get moderatorRankHint => 'moderator';

	/// en: 'A moderator manages only this chat: they can restrict or remove members, but only community admins can ban from the community and appoint moderators.'
	String get moderatorRightsFooter => 'A moderator manages only this chat: they can restrict or remove members, but only community admins can ban from the community and appoint moderators.';

	/// en: 'Dismiss Moderator'
	String get dismissModerator => 'Dismiss Moderator';

	/// en: 'Dismiss {name} as moderator?'
	String dismissModeratorTitle({required Object name}) => 'Dismiss ${name} as moderator?';

	/// en: 'They will stay in the chat without moderator rights.'
	String get dismissModeratorMessage => 'They will stay in the chat without moderator rights.';

	/// en: 'The community owner and admins manage all its chats — their rights are changed in the community. Here you can appoint moderators of this chat only.'
	String get adminsFooterCommunity => 'The community owner and admins manage all its chats — their rights are changed in the community. Here you can appoint moderators of this chat only.';

	/// en: 'Make Admin'
	String get promote => 'Make Admin';

	/// en: 'Admin Rights'
	String get adminRights => 'Admin Rights';

	/// en: 'New Admin'
	String get newAdmin => 'New Admin';

	/// en: 'What can this admin do?'
	String get rightsHeader => 'What can this admin do?';

	/// en: 'You can only grant the rights you have yourself.'
	String get rightsFooterLimited => 'You can only grant the rights you have yourself.';

	/// en: 'Change Info and Settings'
	String get changeInfo => 'Change Info and Settings';

	/// en: 'Post Messages'
	String get postMessages => 'Post Messages';

	/// en: 'Edit Others' Posts'
	String get editMessages => 'Edit Others\' Posts';

	/// en: 'Delete Others' Messages'
	String get deleteMessages => 'Delete Others\' Messages';

	/// en: 'Ban Users'
	String get banUsers => 'Ban Users';

	/// en: 'Invite Users via Link'
	String get inviteUsers => 'Invite Users via Link';

	/// en: 'Pin Messages'
	String get pinMessages => 'Pin Messages';

	/// en: 'Manage Voice Chats'
	String get manageCalls => 'Manage Voice Chats';

	/// en: 'Remain Anonymous'
	String get anonymous => 'Remain Anonymous';

	/// en: 'Add New Admins'
	String get addAdmins => 'Add New Admins';

	/// en: 'An anonymous admin's messages are signed with the group name.'
	String get anonymousFooter => 'An anonymous admin\'s messages are signed with the group name.';

	/// en: 'Custom Title'
	String get rankHeader => 'Custom Title';

	/// en: 'admin'
	String get rankHint => 'admin';

	/// en: 'Shown instead of “admin” in the member list and next to the name in messages.'
	String get rankFooter => 'Shown instead of “admin” in the member list and next to the name in messages.';

	/// en: 'Your Title'
	String get ownRankTitle => 'Your Title';

	/// en: 'Shown instead of “owner” in the member list and next to your name in messages. Empty — “owner”.'
	String get ownRankMessage => 'Shown instead of “owner” in the member list and next to your name in messages. Empty — “owner”.';

	/// en: 'owner'
	String get ownRankHint => 'owner';

	/// en: 'Dismiss Admin'
	String get dismiss => 'Dismiss Admin';

	/// en: 'Dismiss {name}?'
	String dismissTitle({required Object name}) => 'Dismiss ${name}?';

	/// en: 'They will stay in the chat without admin rights.'
	String get dismissMessage => 'They will stay in the chat without admin rights.';

	/// en: 'Transfer Ownership'
	String get transfer => 'Transfer Ownership';

	/// en: 'Transfer ownership to {name}?'
	String transferTitle({required Object name}) => 'Transfer ownership to ${name}?';

	/// en: '{name} will become the owner and you will remain an admin with all rights. Only the new owner can undo this.'
	String transferMessage({required Object name}) => '${name} will become the owner and you will remain an admin with all rights. Only the new owner can undo this.';

	/// en: 'Cloud password'
	String get transferPasswordTitle => 'Cloud password';

	/// en: 'Enter your cloud password to transfer ownership.'
	String get transferPasswordMessage => 'Enter your cloud password to transfer ownership.';

	/// en: 'Password'
	String get passwordHint => 'Password';

	/// en: 'Cloud password required'
	String get cloudPasswordRequiredTitle => 'Cloud password required';

	/// en: 'Ownership can only be transferred with a cloud password. Turn it on in privacy settings first.'
	String get cloudPasswordRequiredMessage => 'Ownership can only be transferred with a cloud password. Turn it on in privacy settings first.';

	/// en: 'Turn on'
	String get cloudPasswordSetup => 'Turn on';

	/// en: 'Choose a Member'
	String get pickMember => 'Choose a Member';

	/// en: 'Nobody to promote — everyone is already an admin.'
	String get noCandidates => 'Nobody to promote — everyone is already an admin.';
}

// Path: screenPoll
class Translations$screenPoll$en {
	Translations$screenPoll$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'New Poll'
	String get newPoll => 'New Poll';

	/// en: 'Question'
	String get question => 'Question';

	/// en: 'Ask a question'
	String get questionHint => 'Ask a question';

	/// en: 'Answer Options'
	String get options => 'Answer Options';

	/// en: 'Option'
	String get optionHint => 'Option';

	/// en: 'Add an Option'
	String get addOption => 'Add an Option';

	/// en: 'You can add up to 10 options.'
	String get optionsFooter => 'You can add up to 10 options.';

	/// en: 'Tap the circle to mark the correct answer.'
	String get quizOptionsFooter => 'Tap the circle to mark the correct answer.';

	/// en: 'Settings'
	String get settings => 'Settings';

	/// en: 'Anonymous Voting'
	String get anonymous => 'Anonymous Voting';

	/// en: 'Multiple Answers'
	String get multiple => 'Multiple Answers';

	/// en: 'Quiz Mode'
	String get quiz => 'Quiz Mode';

	/// en: 'A quiz has one correct answer. After answering, people see the explanation.'
	String get quizFooter => 'A quiz has one correct answer. After answering, people see the explanation.';

	/// en: 'Voting in channels is always anonymous.'
	String get channelFooter => 'Voting in channels is always anonymous.';

	/// en: 'Explanation'
	String get explanation => 'Explanation';

	/// en: 'Shown after answering (optional)'
	String get explanationHint => 'Shown after answering (optional)';

	/// en: 'Create'
	String get create => 'Create';
}

// Path: screenChat
class Translations$screenChat$en {
	Translations$screenChat$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Today'
	String get today => 'Today';

	/// en: 'Yesterday'
	String get yesterday => 'Yesterday';

	/// en: 'online'
	String get online => 'online';

	/// en: 'last seen recently'
	String get lastSeenRecently => 'last seen recently';

	/// en: 'Account blocked'
	String get accountBlocked => 'Account blocked';

	/// en: 'blocked for violating the rules'
	String get moderationBlocked => 'blocked for violating the rules';

	/// en: 'Group blocked'
	String get moderationBlockedGroup => 'Group blocked';

	/// en: 'Channel blocked'
	String get moderationBlockedChannel => 'Channel blocked';

	/// en: 'Iperon moderators blocked this chat for violating the rules. It can't be read, written to or joined.'
	String get moderationBlockedText => 'Iperon moderators blocked this chat for violating the rules. It can\'t be read, written to or joined.';

	/// en: '(one) {{count} member} (other) {{count} members}'
	String members({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${count} member',
		other: '${count} members',
	);

	/// en: '(one) {{count} subscriber} (other) {{count} subscribers}'
	String subscribers({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${count} subscriber',
		other: '${count} subscribers',
	);

	/// en: '(one) {{count} comment} (other) {{count} comments}'
	String comments({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${count} comment',
		other: '${count} comments',
	);

	/// en: 'Leave a Comment'
	String get leaveComment => 'Leave a Comment';

	/// en: 'Comments'
	String get commentsTitle => 'Comments';

	/// en: 'Comments are closed'
	String get commentsClosed => 'Comments are closed';

	/// en: 'Subscribe to Comment'
	String get commentsSubscribe => 'Subscribe to Comment';

	/// en: 'You can comment from {time}'
	String commentsWaitUntil({required Object time}) => 'You can comment from ${time}';

	/// en: 'Text Only'
	String get newcomerTitle => 'Text Only';

	/// en: 'As a newcomer, you can send links, media, files and voice messages from {time}.'
	String newcomerWaitUntil({required Object time}) => 'As a newcomer, you can send links, media, files and voice messages from ${time}.';

	/// en: 'Only subscribers can send links, media, files and voice messages in comments.'
	String get newcomerSubscribe => 'Only subscribers can send links, media, files and voice messages in comments.';

	/// en: 'Close Comments'
	String get closeComments => 'Close Comments';

	/// en: 'Open Comments'
	String get openComments => 'Open Comments';

	/// en: 'Close comments?'
	String get closeCommentsTitle => 'Close comments?';

	/// en: 'No one will be able to comment on this post anymore; existing comments will stay.'
	String get closeCommentsMessage => 'No one will be able to comment on this post anymore; existing comments will stay.';

	/// en: 'Ban from Channel'
	String get banCommenter => 'Ban from Channel';

	/// en: 'Ban {name}?'
	String banCommenterTitle({required Object name}) => 'Ban ${name}?';

	/// en: 'They won't be able to comment on posts or subscribe to the channel until unbanned.'
	String get banCommenterMessage => 'They won\'t be able to comment on posts or subscribe to the channel until unbanned.';

	/// en: 'Retry'
	String get retry => 'Retry';

	/// en: 'Subscribe'
	String get subscribe => 'Subscribe';

	/// en: 'Join Group'
	String get joinGroup => 'Join Group';

	/// en: 'Request to Join'
	String get requestJoin => 'Request to Join';

	/// en: 'Request Sent'
	String get requestSent => 'Request Sent';

	/// en: 'This link is invalid or has expired.'
	String get linkInvalid => 'This link is invalid or has expired.';

	/// en: 'No user with this username.'
	String get userNotFound => 'No user with this username.';

	/// en: 'Poll'
	String get poll => 'Poll';

	/// en: 'Outgoing call'
	String get callOutgoing => 'Outgoing call';

	/// en: 'Incoming call'
	String get callIncoming => 'Incoming call';

	/// en: 'Missed call'
	String get callMissed => 'Missed call';

	/// en: 'Cancelled call'
	String get callCancelled => 'Cancelled call';

	/// en: 'Declined call'
	String get callDeclined => 'Declined call';

	/// en: 'Line was busy'
	String get callBusy => 'Line was busy';

	/// en: 'Outgoing video call'
	String get videoCallOutgoing => 'Outgoing video call';

	/// en: 'Incoming video call'
	String get videoCallIncoming => 'Incoming video call';

	/// en: 'Missed video call'
	String get videoCallMissed => 'Missed video call';

	/// en: 'Cancelled video call'
	String get videoCallCancelled => 'Cancelled video call';

	/// en: 'Declined video call'
	String get videoCallDeclined => 'Declined video call';

	/// en: 'Quiz'
	String get quiz => 'Quiz';

	/// en: 'Anonymous Poll'
	String get anonymousPoll => 'Anonymous Poll';

	/// en: 'Public Poll'
	String get publicPoll => 'Public Poll';

	/// en: 'Anonymous Quiz'
	String get anonymousQuiz => 'Anonymous Quiz';

	/// en: 'Quiz'
	String get publicQuiz => 'Quiz';

	/// en: '(one) {{count} vote} (other) {{count} votes}'
	String votes({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${count} vote',
		other: '${count} votes',
	);

	/// en: 'No votes yet'
	String get noVotes => 'No votes yet';

	/// en: 'Vote'
	String get vote => 'Vote';

	/// en: 'Final results'
	String get pollClosed => 'Final results';

	/// en: 'Retract Vote'
	String get retractVote => 'Retract Vote';

	/// en: 'Stop Poll'
	String get closePoll => 'Stop Poll';

	/// en: 'Stop the poll?'
	String get closePollTitle => 'Stop the poll?';

	/// en: 'Nobody will be able to vote anymore; everyone will see the results.'
	String get closePollMessage => 'Nobody will be able to vote anymore; everyone will see the results.';

	/// en: 'Votes'
	String get pollVoters => 'Votes';

	/// en: 'Reactions'
	String get reactionsList => 'Reactions';

	/// en: 'All'
	String get reactionsListAll => 'All';

	/// en: 'No reactions'
	String get reactionsListEmpty => 'No reactions';

	/// en: 'No connection — the list didn't load.'
	String get reactionsListOffline => 'No connection — the list didn\'t load.';

	/// en: 'Couldn't load the list.'
	String get reactionsListFailed => 'Couldn\'t load the list.';

	/// en: 'Retry'
	String get reactionsListRetry => 'Retry';

	/// en: 'More reactions'
	String get reactionMore => 'More reactions';

	/// en: 'Read'
	String get read => 'Read';

	/// en: 'Read {date}'
	String readAt({required Object date}) => 'Read ${date}';

	/// en: 'Seen by {count}'
	String readBy({required Object count}) => 'Seen by ${count}';

	/// en: 'Seen by'
	String get readByTitle => 'Seen by';

	/// en: 'Message'
	String get message => 'Message';

	/// en: 'No messages yet'
	String get empty => 'No messages yet';

	/// en: 'Chat not found'
	String get notFound => 'Chat not found';

	/// en: 'Reply'
	String get reply => 'Reply';

	/// en: 'Quote'
	String get quote => 'Quote';

	/// en: 'Quote · {name}'
	String replyQuoteTo({required Object name}) => 'Quote · ${name}';

	/// en: 'Copy'
	String get copy => 'Copy';

	/// en: 'Copied'
	String get copied => 'Copied';

	/// en: 'Copy Text'
	String get copyText => 'Copy Text';

	/// en: 'Share'
	String get shareMedia => 'Share';

	/// en: 'Save to Gallery'
	String get saveToGallery => 'Save to Gallery';

	/// en: 'Save to Files'
	String get saveToFiles => 'Save to Files';

	/// en: 'Save to Downloads'
	String get saveToDownloads => 'Save to Downloads';

	/// en: 'Saved to Gallery'
	String get savedToGallery => 'Saved to Gallery';

	/// en: 'Saved to Downloads'
	String get savedToDownloads => 'Saved to Downloads';

	/// en: 'Save to “{folder}”'
	String saveToFolder({required Object folder}) => 'Save to “${folder}”';

	/// en: 'Saved to “{folder}”'
	String savedToFolder({required Object folder}) => 'Saved to “${folder}”';

	/// en: 'The file is still loading'
	String get mediaNotReady => 'The file is still loading';

	/// en: 'No app to open this file'
	String get noAppToOpen => 'No app to open this file';

	/// en: 'Show in Finder'
	String get showInFinder => 'Show in Finder';

	/// en: 'Show in folder'
	String get showInFolder => 'Show in folder';

	/// en: 'No access to the gallery — allow it in Settings'
	String get galleryDenied => 'No access to the gallery — allow it in Settings';

	/// en: 'Couldn't save'
	String get saveFailed => 'Couldn\'t save';

	/// en: 'Couldn't copy'
	String get copyFailed => 'Couldn\'t copy';

	/// en: 'Couldn't paste the photo, video or file'
	String get pasteFailed => 'Couldn\'t paste the photo, video or file';

	/// en: 'Drop files here to send them'
	String get dropFiles => 'Drop files here to send them';

	/// en: 'Edit'
	String get edit => 'Edit';

	/// en: 'Editing'
	String get editing => 'Editing';

	/// en: 'The attachment will be replaced'
	String get editMediaReplace => 'The attachment will be replaced';

	/// en: '(one) {{n} attachment will be added} (other) {{n} attachments will be added}'
	String editMediaAdd({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} attachment will be added',
		other: '${n} attachments will be added',
	);

	/// en: 'Uploading… {percent}%'
	String editMediaUploading({required Object percent}) => 'Uploading… ${percent}%';

	/// en: 'Tap a photo or video above the input field to replace it'
	String get editMediaAlbumHint => 'Tap a photo or video above the input field to replace it';

	/// en: 'A message can have at most {n} photos and videos'
	String editMediaLimit({required Object n}) => 'A message can have at most ${n} photos and videos';

	/// en: 'An album item can only be replaced with a photo or video'
	String get editMediaAlbumOnlyMedia => 'An album item can only be replaced with a photo or video';

	/// en: 'Replace'
	String get editMediaReplaceItem => 'Replace';

	/// en: 'Undo replacement'
	String get editMediaUndo => 'Undo replacement';

	/// en: 'edited'
	String get edited => 'edited';

	/// en: 'Delete'
	String get delete => 'Delete';

	/// en: 'Delete message?'
	String get deleteTitle => 'Delete message?';

	/// en: 'The message will be deleted for everyone in the chat.'
	String get deleteMessage => 'The message will be deleted for everyone in the chat.';

	/// en: 'You'
	String get you => 'You';

	/// en: 'Mute'
	String get mute => 'Mute';

	/// en: 'Unmute'
	String get unmute => 'Unmute';

	/// en: 'Photo'
	String get photo => _root.screenChats.photo;

	/// en: 'Video'
	String get video => _root.screenChats.video;

	/// en: 'File'
	String get file => _root.screenChats.file;

	/// en: 'Voice message'
	String get voice => _root.screenChats.voice;

	/// en: 'Video message'
	String get videoMessage => _root.screenChats.videoMessage;

	/// en: 'Selected: {n}'
	String selected({required Object n}) => 'Selected: ${n}';

	/// en: 'Search'
	String get search => 'Search';

	/// en: 'No results'
	String get searchNoResults => 'No results';

	/// en: 'Searching…'
	String get searchLoading => 'Searching…';

	/// en: 'No connection — showing only messages on this device'
	String get searchOffline => 'No connection — showing only messages on this device';

	/// en: 'Unread messages'
	String get unreadMessages => 'Unread messages';

	/// en: 'Select'
	String get select => 'Select';

	/// en: 'Compressing video'
	String get videoCompressing => 'Compressing video';

	/// en: 'Pin'
	String get pin => 'Pin';

	/// en: 'Unpin'
	String get unpin => 'Unpin';

	/// en: 'Pinned message'
	String get pinnedTitle => 'Pinned message';

	/// en: 'Pinned message #{n}'
	String pinnedNumber({required Object n}) => 'Pinned message #${n}';

	/// en: 'Unpin message?'
	String get unpinTitle => 'Unpin message?';

	/// en: 'Pin message?'
	String get pinTitle => 'Pin message?';

	/// en: 'For me and the other person'
	String get scopeForBoth => 'For me and the other person';

	/// en: 'Only for me'
	String get scopeForMe => 'Only for me';

	/// en: 'Search emoji'
	String get emojiSearch => 'Search emoji';

	/// en: 'Emoji'
	String get emoji => 'Emoji';

	/// en: 'Keyboard'
	String get keyboard => 'Keyboard';

	/// en: 'You pinned «{text}»'
	String pinnedServiceYou({required Object text}) => 'You pinned «${text}»';

	/// en: 'You pinned a message'
	String get pinnedServiceYouMessage => 'You pinned a message';

	/// en: '{name} pinned «{text}»'
	String pinnedService({required Object name, required Object text}) => '${name} pinned «${text}»';

	/// en: '{name} pinned a message'
	String pinnedServiceMessage({required Object name}) => '${name} pinned a message';

	/// en: '(one) {{n} pinned message} (other) {{n} pinned messages}'
	String pinnedList({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} pinned message',
		other: '${n} pinned messages',
	);

	/// en: 'All pinned messages'
	String get pinnedAll => 'All pinned messages';

	/// en: 'Unpin all messages'
	String get unpinAll => 'Unpin all messages';

	/// en: 'Unpin all messages?'
	String get unpinAllTitle => 'Unpin all messages?';

	/// en: 'Go to message'
	String get goToMessage => 'Go to message';

	/// en: 'Send without sound'
	String get sendSilent => 'Send without sound';

	/// en: 'Schedule message'
	String get sendLater => 'Schedule message';

	/// en: 'Slow mode'
	String get slowMode => 'Slow mode';

	/// en: 'Slow mode is enabled in this chat. You can send your next message in {time}.'
	String slowModeWait({required Object time}) => 'Slow mode is enabled in this chat. You can send your next message in ${time}.';

	/// en: 'Too many requests'
	String get floodTitle => 'Too many requests';

	/// en: 'You are sending messages too often. You can send the next one in {time}.'
	String floodWait({required Object time}) => 'You are sending messages too often. You can send the next one in ${time}.';

	/// en: 'You are starting new chats too often. Try again in {time}.'
	String floodNewChats({required Object time}) => 'You are starting new chats too often. Try again in ${time}.';

	/// en: 'You can't message this chat.'
	String get privacyRestricted => 'You can\'t message this chat.';

	/// en: 'Read-only: you can't post in this group.'
	String get readOnly => 'Read-only: you can\'t post in this group.';

	/// en: 'You blocked this user'
	String get blockedNote => 'You blocked this user';

	/// en: 'Unblock'
	String get unblock => 'Unblock';

	/// en: 'Send again'
	String get retrySend => 'Send again';

	/// en: 'In slow mode you can send only one message at a time.'
	String get slowModeOneMessage => 'In slow mode you can send only one message at a time.';

	/// en: 'Scheduled messages'
	String get scheduledTitle => 'Scheduled messages';

	/// en: 'Schedule'
	String get schedule => 'Schedule';

	/// en: 'Send now'
	String get sendNow => 'Send now';

	/// en: 'Reschedule'
	String get reschedule => 'Reschedule';

	/// en: 'Delete scheduled message?'
	String get deleteScheduledTitle => 'Delete scheduled message?';

	/// en: 'Scheduled messages'
	String get scheduledHint => 'Scheduled messages';

	/// en: 'Link preview'
	String get linkPreview => 'Link preview';

	/// en: 'Forward'
	String get forward => 'Forward';

	/// en: 'Forward to…'
	String get forwardTo => 'Forward to…';

	/// en: 'Forwarded from {name}'
	String forwardedFrom({required Object name}) => 'Forwarded from ${name}';

	/// en: 'The account was hidden by the user'
	String get forwardHidden => 'The account was hidden by the user';

	/// en: 'Forwarded from {name}'
	String forwardedFromChannel({required Object name}) => 'Forwarded from ${name}';

	/// en: 'The channel is unavailable: you are not subscribed to it'
	String get forwardChannelUnavailable => 'The channel is unavailable: you are not subscribed to it';

	/// en: 'From: {names}'
	String forwardFrom({required Object names}) => 'From: ${names}';

	/// en: 'Sender name hidden'
	String get forwardSenderHidden => 'Sender name hidden';

	/// en: 'Hide sender name'
	String get forwardHideSender => 'Hide sender name';

	/// en: 'Show sender name'
	String get forwardShowSender => 'Show sender name';

	/// en: 'Hide captions'
	String get forwardHideCaptions => 'Hide captions';

	/// en: 'Show captions'
	String get forwardShowCaptions => 'Show captions';

	/// en: 'Change recipient'
	String get forwardChangeRecipient => 'Change recipient';

	/// en: 'Forward options'
	String get forwardOptions => 'Forward options';

	/// en: '(one) {Message saved to Saved Messages} (other) {Messages saved to Saved Messages}'
	String savedToFavorites({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Message saved to Saved Messages',
		other: 'Messages saved to Saved Messages',
	);

	/// en: '(one) {Forward {n} message} (other) {Forward {n} messages}'
	String forwardMessages({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Forward ${n} message',
		other: 'Forward ${n} messages',
	);

	/// en: '(one) {Delete {n} message?} (other) {Delete {n} messages?}'
	String deleteSelectedTitle({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Delete ${n} message?',
		other: 'Delete ${n} messages?',
	);

	/// en: 'Messages will be deleted for everyone in the chat.'
	String get deleteSelectedMessage => 'Messages will be deleted for everyone in the chat.';

	/// en: 'The message will be deleted from Saved Messages.'
	String get deleteMessageSelf => 'The message will be deleted from Saved Messages.';

	/// en: 'The messages will be deleted from Saved Messages.'
	String get deleteSelectedMessageSelf => 'The messages will be deleted from Saved Messages.';

	/// en: 'Slide to cancel'
	String get voiceSlideToCancel => 'Slide to cancel';

	/// en: 'Hold to record'
	String get voiceHoldHint => 'Hold to record';

	/// en: 'Speaking…'
	String get voiceDictateSpeak => 'Speaking…';

	/// en: 'Dictate as text instead of a voice message'
	String get voiceDictateTarget => 'Dictate as text instead of a voice message';

	/// en: 'Text'
	String get voiceDictateTargetLabel => 'Text';

	/// en: 'Release for text'
	String get voiceDictateRelease => 'Release for text';

	/// en: 'Dictation is unavailable: this device has no on-device speech recognition for the app language.'
	String get voiceDictateUnsupported => 'Dictation is unavailable: this device has no on-device speech recognition for the app language.';

	/// en: 'Speech recognition failed'
	String get voiceDictateFailed => 'Speech recognition failed';

	/// en: 'Could not record a voice message'
	String get voiceRecordFailed => 'Could not record a voice message';

	/// en: 'The voice message was not sent'
	String get voiceSendFailed => 'The voice message was not sent';

	/// en: 'Delete recording'
	String get voicePreviewDelete => 'Delete recording';

	/// en: 'Listen'
	String get voicePreviewPlay => 'Listen';

	/// en: 'Pause'
	String get voicePreviewPause => 'Pause';

	/// en: 'Send voice message'
	String get voicePreviewSend => 'Send voice message';

	/// en: 'Playback speed'
	String get voiceSpeed => 'Playback speed';

	/// en: 'No microphone access'
	String get micDeniedTitle => 'No microphone access';

	/// en: 'Allow microphone access in Settings to record voice messages.'
	String get micDeniedMessage => 'Allow microphone access in Settings to record voice messages.';

	/// en: 'No camera access'
	String get cameraDeniedTitle => 'No camera access';

	/// en: 'Allow camera access in Settings to record video messages.'
	String get cameraDeniedMessage => 'Allow camera access in Settings to record video messages.';

	/// en: 'Video not sent'
	String get videoEditsLostTitle => 'Video not sent';

	/// en: 'The edited video could not be processed. Try again, or send the video without the edits.'
	String get videoEditsLostMessage => 'The edited video could not be processed. Try again, or send the video without the edits.';

	/// en: 'Send without edits'
	String get videoSendWithoutEdits => 'Send without edits';

	/// en: 'The video is sent uncompressed: this device has no ${codec} decoder.'
	String videoUncompressedDecoder({required Object codec}) => 'The video is sent uncompressed: this device has no \$${codec} decoder.';

	/// en: 'HEVC Video Extensions'
	String get videoHevcExtension => 'HEVC Video Extensions';

	/// en: 'HEVC videos (usually from an iPhone) are processed on this device without compression. The HEVC decoder for Windows is the paid HEVC Video Extensions in the Microsoft Store (about $1).'
	String get videoHevcExtensionHint => 'HEVC videos (usually from an iPhone) are processed on this device without compression. The HEVC decoder for Windows is the paid HEVC Video Extensions in the Microsoft Store (about \$1).';

	/// en: 'Couldn’t open the extension page. Do it manually: Microsoft Store, “HEVC Video Extensions”.'
	String get videoHevcOpenFailed => 'Couldn’t open the extension page. Do it manually: Microsoft Store, “HEVC Video Extensions”.';

	/// en: 'The video is sent uncompressed: it could not be processed.'
	String get videoUncompressedCompress => 'The video is sent uncompressed: it could not be processed.';

	/// en: 'Hold to record a video'
	String get videoHoldHint => 'Hold to record a video';

	/// en: 'Could not record the video message'
	String get videoRecordFailed => 'Could not record the video message';

	/// en: 'Video message not sent'
	String get videoSendFailed => 'Video message not sent';

	/// en: 'Processing video…'
	String get videoPreparing => 'Processing video…';

	/// en: 'Video shape'
	String get videoShape => 'Video shape';

	/// en: 'Flip camera'
	String get videoFlipCamera => 'Flip camera';

	/// en: 'Mute'
	String get videoMute => 'Mute';

	/// en: 'Unmute'
	String get videoUnmute => 'Unmute';

	/// en: 'Delete video'
	String get videoPreviewDelete => 'Delete video';

	/// en: 'Send video'
	String get videoPreviewSend => 'Send video';

	/// en: 'Settings'
	String get openSettings => 'Settings';

	/// en: 'Hide with spoiler'
	String get hideWithSpoiler => 'Hide with spoiler';

	/// en: 'Remove spoiler'
	String get removeSpoiler => 'Remove spoiler';

	/// en: 'HD video: 1080p'
	String get videoHdOn => 'HD video: 1080p';

	/// en: 'Standard quality: 720p'
	String get videoHdOff => 'Standard quality: 720p';

	/// en: 'Sound'
	String get videoSound => 'Sound';

	/// en: 'Muted'
	String get videoMuted => 'Muted';

	/// en: 'Cover'
	String get videoCover => 'Cover';

	/// en: 'Cover set'
	String get videoCoverSet => 'Cover set';

	/// en: 'Reset'
	String get videoReset => 'Reset';

	/// en: 'Crop'
	String get videoCrop => 'Crop';

	/// en: 'Rotate'
	String get videoRotate => 'Rotate';

	/// en: 'Free'
	String get videoAspectFree => 'Free';

	/// en: 'Original'
	String get videoAspectOriginal => 'Original';

	/// en: 'Square'
	String get videoAspectSquare => 'Square';

	/// en: 'Couldn't open the video'
	String get videoEditFailed => 'Couldn\'t open the video';

	/// en: 'Draw'
	String get photoDraw => 'Draw';

	/// en: 'Undo'
	String get photoUndo => 'Undo';

	/// en: 'Couldn't open the photo'
	String get photoEditFailed => 'Couldn\'t open the photo';

	/// en: 'Formatting'
	String get format => 'Formatting';

	/// en: 'Bold'
	String get formatBold => 'Bold';

	/// en: 'Italic'
	String get formatItalic => 'Italic';

	/// en: 'Strikethrough'
	String get formatStrike => 'Strikethrough';

	/// en: 'Spoiler'
	String get formatSpoiler => 'Spoiler';

	/// en: 'Monospace'
	String get formatCode => 'Monospace';

	/// en: 'Link'
	String get formatLink => 'Link';

	/// en: 'Quote'
	String get formatQuote => 'Quote';

	/// en: 'Regular'
	String get formatPlain => 'Regular';

	/// en: 'Underline'
	String get formatUnderline => 'Underline';

	/// en: 'Code Block'
	String get formatPre => 'Code Block';

	/// en: 'Mention'
	String get formatMention => 'Mention';

	/// en: 'Collapsible Quote'
	String get formatQuoteExpandable => 'Collapsible Quote';

	late final Translations$screenChat$textMenu$en textMenu = Translations$screenChat$textMenu$en.internal(_root);

	/// en: 'Mention'
	String get mentionPickTitle => 'Mention';

	/// en: 'Add link'
	String get linkTitle => 'Add link';

	/// en: 'Add'
	String get linkAdd => 'Add';

	/// en: '{done} of {total}'
	String uploadProgress({required Object done, required Object total}) => '${done} of ${total}';

	/// en: 'KB'
	String get kb => 'KB';

	/// en: 'MB'
	String get mb => 'MB';

	/// en: 'GB'
	String get gb => 'GB';

	/// en: '{current} of {total}'
	String mediaCounter({required Object current, required Object total}) => '${current} of ${total}';

	/// en: 'Add a caption…'
	String get addCaption => 'Add a caption…';

	/// en: 'Send'
	String get send => 'Send';

	/// en: 'Photo or video'
	String get attachMedia => 'Photo or video';
}

// Path: screenSettings
class Translations$screenSettings$en {
	Translations$screenSettings$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Settings'
	String get settings => 'Settings';

	/// en: 'My profile'
	String get myProfile => 'My profile';

	/// en: 'Devices'
	String get devices => _root.screenSettingsDevices.devices;

	/// en: 'Language'
	String get language => 'Language';

	/// en: 'Appearance'
	String get appearance => _root.screenSettingsAppearance.appearance;

	/// en: 'Folders'
	String get folders => _root.screenChatFolders.folders;

	/// en: 'Notifications and sounds'
	String get notifications => _root.screenSettingsNotifications.notifications;

	/// en: 'Data and storage'
	String get dataAndStorage => _root.screenSettingsData.dataAndStorage;

	/// en: 'Privacy and security'
	String get privacyAndSecurity => 'Privacy and security';

	/// en: 'About the application'
	String get aboutApplication => 'About the application';

	/// en: 'Support'
	String get ticketsMy => 'Support';

	/// en: 'Licenses'
	String get licenses => 'Licenses';

	/// en: 'Logs'
	String get logs => 'Logs';

	/// en: 'Logout'
	String get logout => 'Logout';

	/// en: 'Add account'
	String get addAccount => 'Add account';

	/// en: 'You can add up to {count} accounts'
	String accountsLimit({required Object count}) => 'You can add up to ${count} accounts';

	/// en: 'General'
	String get general => 'General';

	/// en: 'Launch at login'
	String get launchAtLogin => 'Launch at login';

	/// en: 'Allow Iperon in System Settings → General → Login Items'
	String get launchAtLoginApproval => 'Allow Iperon in System Settings → General → Login Items';

	/// en: 'Couldn't change launch at login: {error}'
	String launchAtLoginFailed({required Object error}) => 'Couldn\'t change launch at login: ${error}';

	/// en: 'Open Iperon'
	String get trayOpen => 'Open Iperon';

	/// en: 'Quit Iperon'
	String get trayQuit => 'Quit Iperon';

	/// en: 'Check for Updates…'
	String get trayUpdates => 'Check for Updates…';

	/// en: 'Can't switch accounts during a call'
	String get accountSwitchCallActive => 'Can\'t switch accounts during a call';
}

// Path: screenSettingsGeneral
class Translations$screenSettingsGeneral$en {
	Translations$screenSettingsGeneral$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Check for updates'
	String get checkUpdates => 'Check for updates';

	/// en: 'New version {version} is available'
	String updateAvailable({required Object version}) => 'New version ${version} is available';

	/// en: 'You're on the latest version'
	String get upToDate => 'You\'re on the latest version';

	/// en: 'Updates are off in this build'
	String get updatesOff => 'Updates are off in this build';

	/// en: 'Calls'
	String get calls => 'Calls';

	/// en: 'No camera found'
	String get noCamera => 'No camera found';

	/// en: 'General'
	String get general => 'General';

	/// en: 'Send message'
	String get sendMessage => 'Send message';

	/// en: 'Shift + Enter — new line'
	String get newLineShiftEnter => 'Shift + Enter — new line';

	/// en: 'Enter — new line'
	String get newLineEnter => 'Enter — new line';

	/// en: 'Microphone'
	String get microphone => 'Microphone';

	/// en: 'Camera'
	String get camera => 'Camera';

	/// en: 'System default'
	String get systemDefault => 'System default';

	/// en: 'No access to the microphone'
	String get microphoneNoAccess => 'No access to the microphone';

	/// en: 'No access to the camera'
	String get cameraNoAccess => 'No access to the camera';

	/// en: 'Allow'
	String get allow => 'Allow';

	/// en: 'Open settings'
	String get openSettings => 'Open settings';

	/// en: 'Used for voice messages and calls.'
	String get microphoneHint => 'Used for voice messages and calls.';

	/// en: 'Used for video calls. The camera is on only while this screen is open or during a call.'
	String get cameraHint => 'Used for video calls. The camera is on only while this screen is open or during a call.';

	/// en: 'Speaker'
	String get speaker => 'Speaker';

	/// en: 'Test sound'
	String get testSpeaker => 'Test sound';

	/// en: 'Call audio. The chosen device plays a short sound right away.'
	String get speakerHint => 'Call audio. The chosen device plays a short sound right away.';
}

// Path: screenSettingsNotifications
class Translations$screenSettingsNotifications$en {
	Translations$screenSettingsNotifications$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Notifications and sounds'
	String get notifications => 'Notifications and sounds';

	/// en: 'Message notifications'
	String get messageNotifications => 'Message notifications';

	/// en: 'Private chats'
	String get privateChats => 'Private chats';

	/// en: 'Groups'
	String get groups => 'Groups';

	/// en: 'Channels'
	String get channels => 'Channels';

	/// en: 'On'
	String get on => 'On';

	/// en: 'Off'
	String get off => 'Off';

	/// en: 'Events'
	String get events => 'Events';

	/// en: 'Contact joined Iperon'
	String get contactJoined => 'Contact joined Iperon';

	/// en: 'Missed calls'
	String get missedCalls => 'Missed calls';

	/// en: 'Reactions'
	String get reactions => 'Reactions';

	/// en: 'In private chats'
	String get reactionsPrivate => 'In private chats';

	/// en: 'In groups'
	String get reactionsGroups => 'In groups';

	/// en: 'Notify about reactions from'
	String get reactionsFrom => 'Notify about reactions from';

	/// en: 'From'
	String get reactionsFromShort => 'From';

	/// en: 'Everybody'
	String get reactionsFromAll => 'Everybody';

	/// en: 'My contacts'
	String get reactionsFromContacts => 'My contacts';

	/// en: 'Notifications about reactions to your messages. Reactions in channels are anonymous, so there are no notifications for them.'
	String get reactionsNote => 'Notifications about reactions to your messages. Reactions in channels are anonymous, so there are no notifications for them.';

	/// en: 'Show notifications'
	String get showNotifications => 'Show notifications';

	/// en: 'Message preview'
	String get messagePreview => 'Message preview';

	/// en: 'Sound'
	String get sound => 'Sound';

	/// en: 'Without a preview, notifications show only who sent the message.'
	String get messagePreviewNote => 'Without a preview, notifications show only who sent the message.';

	/// en: 'Settings apply to all your devices.'
	String get settingsSyncNote => 'Settings apply to all your devices.';

	/// en: 'Notifications are turned off'
	String get permissionMissingTitle => 'Notifications are turned off';

	/// en: 'Iperon isn't allowed to show notifications on this device, so these settings won't take effect.'
	String get permissionMissingMessage => 'Iperon isn\'t allowed to show notifications on this device, so these settings won\'t take effect.';

	/// en: 'Turn on'
	String get enable => 'Turn on';

	/// en: 'Couldn't load the settings'
	String get loadError => 'Couldn\'t load the settings';

	/// en: 'No connection. You can change this once you're back online.'
	String get offlineNote => 'No connection. You can change this once you\'re back online.';

	/// en: 'Retry'
	String get retry => 'Retry';
}

// Path: screenSettingsData
class Translations$screenSettingsData$en {
	Translations$screenSettingsData$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Data and storage'
	String get dataAndStorage => 'Data and storage';

	/// en: 'Usage'
	String get usage => 'Usage';

	/// en: 'Voice messages'
	String get voiceMessages => 'Voice messages';

	/// en: 'Voice message speed'
	String get voiceSpeed => 'Voice message speed';

	/// en: 'Dictation in voice messages'
	String get dictation => 'Dictation in voice messages';

	/// en: 'When turned on, the system asks for permission to recognize speech. Recognition stays on the device'
	String get dictationNoteSpeech => 'When turned on, the system asks for permission to recognize speech. Recognition stays on the device';

	/// en: 'The voice message is recorded together with its text. This needs an offline language in Speech Services by Google'
	String get dictationNoteBridge => 'The voice message is recorded together with its text. This needs an offline language in Speech Services by Google';

	/// en: 'Hold the microphone and drag to “Text” to dictate text instead of a voice message'
	String get dictationNoteGesture => 'Hold the microphone and drag to “Text” to dictate text instead of a voice message';

	/// en: 'No access to speech recognition'
	String get speechNoAccessTitle => 'No access to speech recognition';

	/// en: 'Speech recognition is restricted on this device'
	String get speechRestrictedTitle => 'Speech recognition is restricted on this device';

	/// en: 'Storage usage'
	String get storageUsage => 'Storage usage';

	/// en: 'Network usage'
	String get networkUsage => 'Network usage';

	/// en: 'How much space chat files take on this device and how much data Iperon has used.'
	String get storageNote => 'How much space chat files take on this device and how much data Iperon has used.';

	/// en: 'Downloads'
	String get downloads => 'Downloads';

	/// en: 'Download folder'
	String get downloadsDir => 'Download folder';

	/// en: 'Downloads/Iperon'
	String get downloadsDefault => 'Downloads/Iperon';

	/// en: 'Default'
	String get downloadsReset => 'Default';

	/// en: 'Files you save from chats go here, as well as files you open or show in Finder.'
	String get downloadsNote => 'Files you save from chats go here, as well as files you open or show in Finder.';

	/// en: 'Files you save from chats go here, as well as files you open or show in File Explorer.'
	String get downloadsNoteWindows => 'Files you save from chats go here, as well as files you open or show in File Explorer.';

	/// en: 'Calculating…'
	String get calculating => 'Calculating…';

	/// en: 'on this device'
	String get onDevice => 'on this device';

	/// en: 'Photos'
	String get photos => 'Photos';

	/// en: 'Videos'
	String get videos => 'Videos';

	/// en: 'Files'
	String get files => 'Files';

	/// en: 'Music and voice'
	String get audio => 'Music and voice';

	/// en: 'Avatars and other'
	String get other => 'Avatars and other';

	/// en: 'Clear cache'
	String get clearCache => 'Clear cache';

	/// en: 'Clear cache · {size}'
	String clearCacheSize({required Object size}) => 'Clear cache · ${size}';

	/// en: 'Clear cache?'
	String get clearCacheTitle => 'Clear cache?';

	/// en: 'Files will be removed from this device only. They stay in the Iperon cloud and can be downloaded again.'
	String get clearCacheMessage => 'Files will be removed from this device only. They stay in the Iperon cloud and can be downloaded again.';

	/// en: 'Clear'
	String get clear => 'Clear';

	/// en: 'Contact and group profile photos are kept.'
	String get cacheNote => 'Contact and group profile photos are kept.';

	/// en: 'Keep media'
	String get keepMedia => 'Keep media';

	/// en: 'Files you haven't opened for longer than this will be removed from the device but stay in the cloud.'
	String get keepMediaNote => 'Files you haven\'t opened for longer than this will be removed from the device but stay in the cloud.';

	/// en: '3 days'
	String get days3 => '3 days';

	/// en: '1 week'
	String get week => '1 week';

	/// en: '1 month'
	String get month => '1 month';

	/// en: 'Forever'
	String get forever => 'Forever';

	/// en: 'Maximum cache size'
	String get maxCache => 'Maximum cache size';

	/// en: 'When the cache grows larger, the files you haven't opened the longest will be removed.'
	String get maxCacheNote => 'When the cache grows larger, the files you haven\'t opened the longest will be removed.';

	/// en: '∞'
	String get unlimited => '∞';

	/// en: 'Chats'
	String get chats => 'Chats';

	/// en: 'Other chats'
	String get otherChats => 'Other chats';

	/// en: 'Clear files of “{title}”?'
	String clearChatTitle({required Object title}) => 'Clear files of “${title}”?';

	/// en: 'Other'
	String get service => 'Other';

	/// en: 'Database'
	String get database => 'Database';

	/// en: 'The database holds messages, settings and unsent files and is never cleared. Animated emoji and temporary files will be downloaded or created again.'
	String get databaseNote => 'The database holds messages, settings and unsent files and is never cleared. Animated emoji and temporary files will be downloaded or created again.';

	/// en: 'Animated emoji'
	String get emoji => 'Animated emoji';

	/// en: 'Temporary files'
	String get temp => 'Temporary files';

	/// en: 'No downloaded files'
	String get empty => 'No downloaded files';

	/// en: 'Mobile'
	String get mobile => 'Mobile';

	/// en: 'Wi-Fi'
	String get wifi => 'Wi-Fi';

	/// en: 'Messages'
	String get messages => 'Messages';

	/// en: 'Calls'
	String get calls => 'Calls';

	/// en: 'Total'
	String get total => 'Total';

	/// en: 'Sent'
	String get sent => 'Sent';

	/// en: 'Received'
	String get received => 'Received';

	/// en: 'Reset statistics'
	String get resetStatistics => 'Reset statistics';

	/// en: 'Reset statistics?'
	String get resetTitle => 'Reset statistics?';

	/// en: 'Mobile and Wi-Fi data counters will be set to zero.'
	String get resetMessage => 'Mobile and Wi-Fi data counters will be set to zero.';

	/// en: 'Reset'
	String get reset => 'Reset';

	/// en: 'Statistics since {date}'
	String since({required Object date}) => 'Statistics since ${date}';

	/// en: 'No data used yet'
	String get noTraffic => 'No data used yet';

	/// en: 'Iperon counts data itself, without connection headers, so your carrier may count slightly more.'
	String get networkNote => 'Iperon counts data itself, without connection headers, so your carrier may count slightly more.';
}

// Path: screenDeveloper
class Translations$screenDeveloper$en {
	Translations$screenDeveloper$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Developer'
	String get developer => 'Developer';

	/// en: 'Logs'
	String get logs => _root.screenSettings.logs;

	/// en: 'Export logs'
	String get exportLogs => 'Export logs';

	/// en: 'Call screen preview'
	String get callPreview => 'Call screen preview';

	/// en: 'Accounts (development)'
	String get accounts => 'Accounts (development)';

	/// en: 'Add account'
	String get accountsNew => 'Add account';

	/// en: 'active'
	String get accountsActive => 'active';

	/// en: 'signed out'
	String get accountsEmpty => 'signed out';

	/// en: 'Can't switch accounts during a call'
	String get accountsCallActive => 'Can\'t switch accounts during a call';

	/// en: 'Chats demo'
	String get chatsDemo => 'Chats demo';

	/// en: 'Calls via TURN only'
	String get callsRelayOnly => 'Calls via TURN only';

	/// en: 'Test notification'
	String get testPush => 'Test notification';

	/// en: 'Sent: APNs — {apns}, FCM — {fcm}, failed — {failed}. Minimize the app or lock the screen to check background delivery.'
	String testPushSent({required Object apns, required Object fcm, required Object failed}) => 'Sent: APNs — ${apns}, FCM — ${fcm}, failed — ${failed}. Minimize the app or lock the screen to check background delivery.';

	/// en: 'None of your devices has a push token. Make sure notifications are allowed and restart the app.'
	String get testPushNoTokens => 'None of your devices has a push token. Make sure notifications are allowed and restart the app.';

	/// en: 'Failed to send: {error}'
	String testPushError({required Object error}) => 'Failed to send: ${error}';

	/// en: 'Test notification (encrypted)'
	String get testPushEncrypted => 'Test notification (encrypted)';

	/// en: 'Queued on the server. Android shows "Encrypted test notification: decryption works"; iPhone shows "New notification" for now (iOS decryption comes later).'
	String get testPushQueued => 'Queued on the server. Android shows "Encrypted test notification: decryption works"; iPhone shows "New notification" for now (iOS decryption comes later).';

	/// en: 'Refresh server settings'
	String get serverConfig => 'Refresh server settings';

	/// en: 'Flags from the admin panel («Settings»)'
	String get serverConfigHint => 'Flags from the admin panel («Settings»)';

	/// en: 'New settings applied.'
	String get serverConfigUpdated => 'New settings applied.';

	/// en: 'No changes — the settings are already up to date.'
	String get serverConfigUnchanged => 'No changes — the settings are already up to date.';

	/// en: 'Could not load the settings from the server.'
	String get serverConfigError => 'Could not load the settings from the server.';

	/// en: 'Refresh server addresses'
	String get bootstrapConfig => 'Refresh server addresses';

	/// en: 'config.json #{serial} · {environment} · {address}'
	String bootstrapConfigInfo({required Object serial, required Object environment, required Object address}) => 'config.json #${serial} · ${environment} · ${address}';

	/// en: 'New config.json applied. The server address changes when you switch accounts or restart the app.'
	String get bootstrapConfigUpdated => 'New config.json applied. The server address changes when you switch accounts or restart the app.';

	/// en: 'No changes — config.json is already up to date.'
	String get bootstrapConfigUnchanged => 'No changes — config.json is already up to date.';

	/// en: 'Couldn't download config.json from any address.'
	String get bootstrapConfigError => 'Couldn\'t download config.json from any address.';
}

// Path: screenSettingsAppearance
class Translations$screenSettingsAppearance$en {
	Translations$screenSettingsAppearance$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Appearance'
	String get appearance => 'Appearance';

	/// en: 'Color theme'
	String get colorTheme => 'Color theme';

	/// en: 'Blue'
	String get colorThemeDefault => 'Blue';

	/// en: 'Green'
	String get colorThemeGreen => 'Green';

	/// en: 'Purple'
	String get colorThemePurple => 'Purple';

	/// en: 'Orange'
	String get colorThemeOrange => 'Orange';

	/// en: 'Dark mode'
	String get darkMode => 'Dark mode';

	/// en: 'System'
	String get darkModeSystem => 'System';

	/// en: 'Always on'
	String get darkModeAlwaysOn => 'Always on';

	/// en: 'Disabled'
	String get darkModeDisabled => 'Disabled';

	/// en: 'As in the device settings'
	String get darkModeSystemDescription => 'As in the device settings';

	/// en: 'Dark mode is always on'
	String get darkModeAlwaysOnDescription => 'Dark mode is always on';

	/// en: 'Dark mode is disabled'
	String get darkModeDisabledDescription => 'Dark mode is disabled';

	/// en: 'Blur on inactive'
	String get blurOnInactive => 'Blur on inactive';

	/// en: 'The app appears blurry in the list of open apps'
	String get blurOnInactiveDescription => 'The app appears blurry in the list of open apps';

	/// en: 'Chat themes'
	String get chatThemes => 'Chat themes';

	/// en: 'Quick reaction'
	String get quickReaction => 'Quick reaction';

	/// en: 'Set by double-tapping a message'
	String get quickReactionDescription => 'Set by double-tapping a message';
}

// Path: screenChatInfo
class Translations$screenChatInfo$en {
	Translations$screenChatInfo$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Message'
	String get message => 'Message';

	/// en: 'Call'
	String get call => 'Call';

	/// en: 'Video'
	String get video => 'Video';

	/// en: 'Mute'
	String get mute => 'Mute';

	/// en: 'Unmute'
	String get unmute => 'Unmute';

	/// en: 'Sound'
	String get sound => 'Sound';

	/// en: 'Search'
	String get search => 'Search';

	/// en: 'Bio'
	String get about => 'Bio';

	/// en: 'Description'
	String get description => 'Description';

	/// en: 'Username'
	String get username => 'Username';

	/// en: 'Link'
	String get link => 'Link';

	/// en: 'Members'
	String get tabMembers => 'Members';

	/// en: 'Subscribers'
	String get tabSubscribers => 'Subscribers';

	/// en: 'Media'
	String get tabMedia => 'Media';

	/// en: 'Files'
	String get tabFiles => 'Files';

	/// en: 'Links'
	String get tabLinks => 'Links';

	/// en: 'Voice'
	String get tabVoice => 'Voice';

	/// en: 'Photos and videos from this chat will appear here'
	String get emptyMedia => 'Photos and videos from this chat will appear here';

	/// en: 'Files from this chat will appear here'
	String get emptyFiles => 'Files from this chat will appear here';

	/// en: 'Links from this chat will appear here'
	String get emptyLinks => 'Links from this chat will appear here';

	/// en: 'Voice messages will appear here'
	String get emptyVoice => 'Voice messages will appear here';

	/// en: 'owner'
	String get roleOwner => 'owner';

	/// en: 'admin'
	String get roleAdmin => 'admin';

	/// en: 'read only'
	String get roleReader => 'read only';

	/// en: 'community owner'
	String get roleCommunityOwner => 'community owner';

	/// en: 'community admin'
	String get roleCommunityAdmin => 'community admin';

	/// en: 'moderator'
	String get roleModerator => 'moderator';

	/// en: 'Name or @username'
	String get membersSearch => 'Name or @username';

	/// en: 'No one found'
	String get membersNotFound => 'No one found';

	/// en: 'Names match admins, recently active members and your contacts; others by @username.'
	String get membersSearchNote => 'Names match admins, recently active members and your contacts; others by @username.';

	/// en: 'Only admins can see the member list.'
	String get membersHiddenNote => 'Only admins can see the member list.';

	/// en: 'Same as Community'
	String get communityDefaults => 'Same as Community';

	/// en: 'Own: {list}'
	String communityDefaultsOwn({required Object list}) => 'Own: ${list}';

	/// en: 'Restore community settings?'
	String get communityDefaultsTitle => 'Restore community settings?';

	/// en: 'New member rights, slow mode, reactions and newcomer limits will follow the community again and change along with it.'
	String get communityDefaultsMessage => 'New member rights, slow mode, reactions and newcomer limits will follow the community again and change along with it.';

	/// en: 'Restore'
	String get communityDefaultsReset => 'Restore';

	/// en: 'new member rights'
	String get inheritedDefaultRole => 'new member rights';

	/// en: 'slow mode'
	String get inheritedSlowMode => 'slow mode';

	/// en: 'reactions'
	String get inheritedReactions => 'reactions';

	/// en: 'newcomer limits'
	String get inheritedNewcomer => 'newcomer limits';

	/// en: 'You'
	String get you => 'You';

	/// en: 'Add Members'
	String get addMembers => 'Add Members';

	/// en: 'Add'
	String get add => 'Add';

	/// en: 'Send Message'
	String get sendMessage => 'Send Message';

	/// en: 'Allow Sending Messages'
	String get allowWriting => 'Allow Sending Messages';

	/// en: 'Make Read Only'
	String get makeReadOnly => 'Make Read Only';

	/// en: 'Remove'
	String get removeMember => 'Remove';

	/// en: 'Remove {name}?'
	String removeMemberTitle({required Object name}) => 'Remove ${name}?';

	/// en: 'They can come back via an invite link.'
	String get removeMemberMessage => 'They can come back via an invite link.';

	/// en: 'Ban'
	String get banMember => 'Ban';

	/// en: 'Ban {name}?'
	String banMemberTitle({required Object name}) => 'Ban ${name}?';

	/// en: 'They will be removed and won't be able to come back via invite links until unbanned.'
	String get banMemberMessage => 'They will be removed and won\'t be able to come back via invite links until unbanned.';

	/// en: 'They will stay in the community and can join this chat again.'
	String get removeInCommunityMessage => 'They will stay in the community and can join this chat again.';

	/// en: 'Ban {name} from the community?'
	String banInCommunityTitle({required Object name}) => 'Ban ${name} from the community?';

	/// en: 'They will be removed from the community and all its chats and won't be able to come back until unbanned.'
	String get banInCommunityMessage => 'They will be removed from the community and all its chats and won\'t be able to come back until unbanned.';

	/// en: 'Banned'
	String get banned => 'Banned';

	/// en: 'No banned users'
	String get bannedEmpty => 'No banned users';

	/// en: 'Banned users can't join via invite links. Adding them manually unbans them.'
	String get bannedFooter => 'Banned users can\'t join via invite links. Adding them manually unbans them.';

	/// en: 'Couldn't load the list: no connection.'
	String get bannedLoadFailed => 'Couldn\'t load the list: no connection.';

	/// en: 'Unban'
	String get unban => 'Unban';

	/// en: 'Ban a User'
	String get banUser => 'Ban a User';

	/// en: 'Whom to Ban'
	String get banUserPick => 'Whom to Ban';

	/// en: 'Nobody to ban: no contacts or members that can be banned.'
	String get banUserEmpty => 'Nobody to ban: no contacts or members that can be banned.';

	/// en: 'They won't be able to join via links, requests or the public name. If they are in the group, they will be removed.'
	String get banUserMessage => 'They won\'t be able to join via links, requests or the public name. If they are in the group, they will be removed.';

	/// en: 'Reactions'
	String get reactions => 'Reactions';

	/// en: 'All reactions'
	String get reactionsAll => 'All reactions';

	/// en: 'Some reactions'
	String get reactionsSome => 'Some reactions';

	/// en: 'No reactions'
	String get reactionsNone => 'No reactions';

	/// en: 'All'
	String get reactionsAllShort => 'All';

	/// en: 'Off'
	String get reactionsNoneShort => 'Off';

	/// en: 'Which reactions members can add to messages. Existing reactions stay.'
	String get reactionsFooter => 'Which reactions members can add to messages. Existing reactions stay.';

	/// en: 'Available reactions'
	String get reactionsPick => 'Available reactions';

	/// en: 'Add'
	String get reactionsPickAdd => 'Add';

	/// en: 'Up to {n} reactions can be allowed'
	String reactionsPickLimit({required Object n}) => 'Up to ${n} reactions can be allowed';

	/// en: 'Maximum reactions per post'
	String get maxReactions => 'Maximum reactions per post';

	/// en: 'How many different reactions a post can have, including already published posts. Once the limit is reached, only reactions already on the post can be added.'
	String get maxReactionsFooter => 'How many different reactions a post can have, including already published posts. Once the limit is reached, only reactions already on the post can be added.';

	/// en: 'Slow mode'
	String get slowMode => 'Slow mode';

	/// en: 'Off'
	String get slowModeOff => 'Off';

	/// en: '{n}s'
	String slowModeSeconds({required Object n}) => '${n}s';

	/// en: '{n}m'
	String slowModeMinutes({required Object n}) => '${n}m';

	/// en: '{n}h'
	String slowModeHours({required Object n}) => '${n}h';

	/// en: 'Members will be able to send only one message per chosen interval. Admins are not limited.'
	String get slowModeFooter => 'Members will be able to send only one message per chosen interval. Admins are not limited.';

	/// en: 'Delete chat'
	String get deleteChat => 'Delete chat';

	/// en: 'Leave group'
	String get leaveGroup => 'Leave group';

	/// en: 'Leave channel'
	String get leaveChannel => 'Leave channel';

	/// en: 'Leave community'
	String get leaveCommunity => 'Leave community';

	/// en: 'Leave'
	String get leaveShort => 'Leave';

	/// en: 'Delete chat with {name}?'
	String deleteChatTitle({required Object name}) => 'Delete chat with ${name}?';

	/// en: 'Leave «{name}»?'
	String leaveGroupTitle({required Object name}) => 'Leave «${name}»?';

	/// en: 'Delete Group'
	String get deleteGroup => 'Delete Group';

	/// en: 'Delete Channel'
	String get deleteChannel => 'Delete Channel';

	/// en: 'Delete Community'
	String get deleteCommunity => 'Delete Community';

	/// en: 'Delete'
	String get deleteShort => 'Delete';

	/// en: 'More'
	String get more => 'More';

	/// en: 'Delete «{name}»?'
	String deleteInCommunityTitle({required Object name}) => 'Delete «${name}»?';

	/// en: 'The chat will be deleted for all community members.'
	String get deleteInCommunityMessage => 'The chat will be deleted for all community members.';

	/// en: 'The community will be deleted together with all its groups and channels.'
	String get deleteCommunityMessage => 'The community will be deleted together with all its groups and channels.';

	/// en: 'Chats'
	String get communityChats => 'Chats';

	/// en: 'Community members join groups and channels in one tap, closed topics by request.'
	String get communityChatsFooter => 'Community members join groups and channels in one tap, closed topics by request.';

	/// en: 'Announcements'
	String get announcements => 'Announcements';

	/// en: 'By request'
	String get closedTopic => 'By request';

	/// en: 'Hidden'
	String get hiddenTopic => 'Hidden';

	/// en: 'Create Group'
	String get createGroup => 'Create Group';

	/// en: 'Create Channel'
	String get createChannel => 'Create Channel';

	/// en: 'Join'
	String get join => 'Join';

	/// en: 'Pending'
	String get requestPending => 'Pending';

	/// en: 'Join Community'
	String get joinCommunity => 'Join Community';

	/// en: 'Phone'
	String get phone => 'Phone';

	/// en: 'Address'
	String get address => 'Address';

	/// en: 'Route'
	String get route => 'Route';

	/// en: 'Yandex Maps'
	String get routeYandex => 'Yandex Maps';

	/// en: '2GIS'
	String get route2gis => '2GIS';

	/// en: 'last seen {n} min ago'
	String lastSeenMinutes({required Object n}) => 'last seen ${n} min ago';

	/// en: 'last seen at {time}'
	String lastSeenAt({required Object time}) => 'last seen at ${time}';

	/// en: 'last seen yesterday at {time}'
	String lastSeenYesterday({required Object time}) => 'last seen yesterday at ${time}';

	/// en: 'last seen {date}'
	String lastSeenDate({required Object date}) => 'last seen ${date}';
}

// Path: screenChatThemes
class Translations$screenChatThemes$en {
	Translations$screenChatThemes$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Chat themes'
	String get title => _root.screenSettingsAppearance.chatThemes;

	/// en: 'Pattern'
	String get pattern => 'Pattern';

	/// en: 'Pattern intensity'
	String get intensity => 'Pattern intensity';

	/// en: 'Color'
	String get color => 'Color';

	/// en: 'The wallpaper is shown in all chats and in support conversations on this device and adapts to light and dark mode.'
	String get footer => 'The wallpaper is shown in all chats and in support conversations on this device and adapts to light and dark mode.';

	/// en: 'Anna'
	String get previewName => 'Anna';

	/// en: 'Hi! How do you like the new wallpaper? 🎨'
	String get previewIncoming => 'Hi! How do you like the new wallpaper? 🎨';

	/// en: 'Looks great, I'll keep this one 😍'
	String get previewOutgoing => 'Looks great, I\'ll keep this one 😍';

	/// en: 'Chat'
	String get patternChat => 'Chat';

	/// en: 'Space'
	String get patternSpace => 'Space';

	/// en: 'Nature'
	String get patternNature => 'Nature';

	/// en: 'Music'
	String get patternMusic => 'Music';

	/// en: 'Geometry'
	String get patternGeometry => 'Geometry';

	/// en: 'Food'
	String get patternFood => 'Food';
}

// Path: screenSettingsDevices
class Translations$screenSettingsDevices$en {
	Translations$screenSettingsDevices$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Devices'
	String get devices => 'Devices';

	/// en: 'This device'
	String get thisDevice => 'This device';

	/// en: '{location} · {updateAt}'
	String deviceSessionListTileSubtitle({required Object location, required Object updateAt}) => '${location} · ${updateAt}';

	/// en: 'Terminate all other sessions'
	String get terminateAllOtherDeviceSessions => 'Terminate all other sessions';

	/// en: 'Active sessions'
	String get activeDeviceSession => 'Active sessions';

	/// en: 'Terminate session'
	String get terminateDeviceSession => 'Terminate session';

	/// en: 'Are you sure you want to log out from this device?'
	String get areYouSureYouLogOutFromThisDevice => 'Are you sure you want to log out from this device?';

	/// en: 'Cancel'
	String get cancel => _root.common.cancel;

	/// en: 'Online'
	String get online => _root.common.online;

	/// en: 'Terminate'
	String get terminate => 'Terminate';

	/// en: 'Session'
	String get session => 'Session';

	/// en: 'Device'
	String get device => 'Device';

	/// en: 'Application'
	String get application => 'Application';

	/// en: 'Version'
	String get version => 'Version';

	/// en: 'OS'
	String get os => 'OS';

	/// en: 'Connection'
	String get connection => 'Connection';

	/// en: 'Location'
	String get location => 'Location';

	/// en: 'First login'
	String get firstLoginDate => 'First login';

	/// en: 'Last activity'
	String get lastActivityDate => 'Last activity';

	/// en: 'Unknown'
	String get unknownDate => 'Unknown';

	/// en: 'Accept on this device'
	String get acceptOnDevice => 'Accept on this device';

	/// en: 'New secret chats'
	String get newSecretChats => 'New secret chats';

	/// en: 'Incoming calls'
	String get incomingCalls => 'Incoming calls';

	/// en: 'This session has already been terminated'
	String get sessionNotFound => 'This session has already been terminated';

	/// en: 'The server did not confirm the change. Check your connection and try again.'
	String get changeNotConfirmed => 'The server did not confirm the change. Check your connection and try again.';
}

// Path: screenTickets
class Translations$screenTickets$en {
	Translations$screenTickets$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'My tickets'
	String get title => 'My tickets';

	/// en: 'New ticket'
	String get newTicket => 'New ticket';

	/// en: 'Report a bug or suggest an idea — support will reply here.'
	String get empty => 'Report a bug or suggest an idea — support will reply here.';

	/// en: 'Couldn't load tickets'
	String get loadFailed => 'Couldn\'t load tickets';

	/// en: 'Retry'
	String get retry => 'Retry';

	/// en: 'Couldn't update — showing saved tickets. Tap to retry.'
	String get stale => 'Couldn\'t update — showing saved tickets. Tap to retry.';

	/// en: 'New'
	String get statusNew => 'New';

	/// en: 'In progress'
	String get statusInProgress => 'In progress';

	/// en: 'Closed'
	String get statusClosed => 'Closed';

	/// en: 'Done'
	String get statusDone => 'Done';

	/// en: 'Bug'
	String get categoryBug => 'Bug';

	/// en: 'Suggestion'
	String get categoryFeature => 'Suggestion';

	/// en: 'Question'
	String get categoryQuestion => 'Question';

	/// en: 'New reply'
	String get newAnswer => 'New reply';

	/// en: '(one) {{n} comment} (other) {{n} comments}'
	String comments({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} comment',
		other: '${n} comments',
	);

	late final Translations$screenTickets$wait$en wait = Translations$screenTickets$wait$en.internal(_root);
	late final Translations$screenTickets$create$en create = Translations$screenTickets$create$en.internal(_root);
	late final Translations$screenTickets$card$en card = Translations$screenTickets$card$en.internal(_root);
	late final Translations$screenTickets$error$en error = Translations$screenTickets$error$en.internal(_root);
}

// Path: screenSettingsAboutApplication
class Translations$screenSettingsAboutApplication$en {
	Translations$screenSettingsAboutApplication$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'About the application'
	String get aboutApplication => _root.screenSettings.aboutApplication;

	/// en: 'Version {version} ({build})'
	String version({required Object version, required Object build}) => 'Version ${version} (${build})';

	/// en: 'Licenses'
	String get licenses => 'Licenses';

	/// en: '{n} licenses'
	String licensesCount({required Object n}) => '${n} licenses';

	/// en: 'No licenses found'
	String get noLicenses => 'No licenses found';

	/// en: 'App version'
	String get appVersion => 'App version';

	/// en: 'Flutter'
	String get flutterVersion => 'Flutter';

	/// en: 'Dart'
	String get dartVersion => 'Dart';
}

// Path: screenSettingsLanguage
class Translations$screenSettingsLanguage$en {
	Translations$screenSettingsLanguage$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Language'
	String get language => 'Language';
}

// Path: screenSettingsPasscode
class Translations$screenSettingsPasscode$en {
	Translations$screenSettingsPasscode$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Passcode'
	String get passcode => 'Passcode';

	/// en: 'Passcode & Face ID'
	String get passcodeAndFaceID => 'Passcode & Face ID';

	/// en: 'Passcode & Biometric'
	String get passcodeAndBiometric => 'Passcode & Biometric';

	/// en: 'Passcode & Windows Hello'
	String get passcodeAndHello => 'Passcode & Windows Hello';

	/// en: 'Note: If you forget your passcode, you will need to reinstall the app'
	String get note => 'Note: If you forget your passcode, you will need to reinstall the app';

	/// en: 'Turn passcode on'
	String get turnOn => 'Turn passcode on';

	/// en: 'Turn passcode off'
	String get turnOff => 'Turn passcode off';

	/// en: 'Change passcode'
	String get change => 'Change passcode';

	/// en: 'Auto-Lock'
	String get autoLock => 'Auto-Lock';

	/// en: 'Unlock with Face ID'
	String get faceIDUnlock => 'Unlock with Face ID';

	/// en: 'Unlock with biometric'
	String get biometricUnlock => 'Unlock with biometric';

	/// en: 'Unlock with Windows Hello'
	String get helloUnlock => 'Unlock with Windows Hello';

	/// en: 'Off'
	String get autoLockOff => 'Off';

	/// en: '(one) {After {n} minute} (other) {After {n} minutes}'
	String autoLockMinutes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'After ${n} minute',
		other: 'After ${n} minutes',
	);

	/// en: '(one) {After {n} hour} (other) {After {n} hours}'
	String autoLockHours({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'After ${n} hour',
		other: 'After ${n} hours',
	);

	/// en: 'Show names and text in notifications'
	String get notificationContent => 'Show names and text in notifications';

	/// en: 'With a passcode, notifications hide the sender and the message text. Turn on to show them as without a passcode.'
	String get notificationContentNote => 'With a passcode, notifications hide the sender and the message text. Turn on to show them as without a passcode.';

	/// en: 'Please enter passcode'
	String get pleaseEnterPasscode => 'Please enter passcode';

	/// en: 'Cancel'
	String get cancel => _root.common.cancel;
}

// Path: settingsPasscodeCreate
class Translations$settingsPasscodeCreate$en {
	Translations$settingsPasscodeCreate$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Please enter new passcode'
	String get pleaseEnterNewPasscode => 'Please enter new passcode';

	/// en: 'Please enter new passcode again'
	String get pleaseEnterNewPasscodeAgain => 'Please enter new passcode again';

	/// en: 'Cancel'
	String get cancel => _root.common.cancel;
}

// Path: sessionsPrivacyAndSecurity
class Translations$sessionsPrivacyAndSecurity$en {
	Translations$sessionsPrivacyAndSecurity$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Privacy and security'
	String get privacyAndSecurity => 'Privacy and security';

	/// en: 'Passcode & Face ID'
	String get passcodeAndFaceID => 'Passcode & Face ID';

	/// en: 'Passcode & Biometric'
	String get passcodeAndBiometric => 'Passcode & Biometric';

	/// en: 'Passcode & Windows Hello'
	String get passcodeAndHello => 'Passcode & Windows Hello';

	/// en: 'Passcode'
	String get passcode => 'Passcode';

	/// en: 'Cloud password'
	String get cloudPassword => 'Cloud password';

	/// en: 'Passkeys'
	String get passkeys => 'Passkeys';

	/// en: 'Who can call me'
	String get whoCanCall => 'Who can call me';

	/// en: 'Calls'
	String get calls => 'Calls';

	/// en: 'Everybody'
	String get callsEverybody => 'Everybody';

	/// en: 'My contacts'
	String get callsContacts => 'My contacts';

	/// en: 'Nobody'
	String get callsNobody => 'Nobody';

	/// en: 'Couldn't load the setting'
	String get callsLoadError => 'Couldn\'t load the setting';

	/// en: 'No connection. You can change this once you're back online.'
	String get callsOfflineNote => 'No connection. You can change this once you\'re back online.';

	/// en: 'Retry'
	String get retry => 'Retry';

	/// en: 'Exceptions'
	String get exceptions => 'Exceptions';

	/// en: 'Always allow'
	String get callsAlwaysAllow => 'Always allow';

	/// en: 'Always deny'
	String get callsAlwaysDeny => 'Always deny';

	/// en: 'No contacts registered on Iperon'
	String get callsAllowEmpty => 'No contacts registered on Iperon';

	/// en: 'End-to-end encryption'
	String get callsEncryption => 'End-to-end encryption';

	/// en: 'Voice and video are encrypted on the participants' devices — the server can't decrypt them. Works when both sides have end-to-end encryption on; otherwise the call goes without it.'
	String get callsEncryptionNote => 'Voice and video are encrypted on the participants\' devices — the server can\'t decrypt them. Works when both sides have end-to-end encryption on; otherwise the call goes without it.';

	/// en: 'Birthday'
	String get birthday => 'Birthday';

	/// en: 'Birthday is hidden'
	String get birthdayPreviewHidden => 'Birthday is hidden';

	/// en: 'Who can see my birthday'
	String get whoCanSeeBirthday => 'Who can see my birthday';

	/// en: 'Hide birth year'
	String get hideBirthYear => 'Hide birth year';

	/// en: 'Contacts will see only the day and month — no birth year or age.'
	String get hideBirthYearNote => 'Contacts will see only the day and month — no birth year or age.';

	/// en: 'Hide read time'
	String get hideReadTime => 'Hide read time';

	/// en: 'People who can't see your last seen won't know when you read their messages (the checkmarks stay). This works both ways: you won't see other people's read time either.'
	String get hideReadTimeNote => 'People who can\'t see your last seen won\'t know when you read their messages (the checkmarks stay). This works both ways: you won\'t see other people\'s read time either.';

	/// en: 'About me'
	String get aboutMe => 'About me';

	/// en: 'About me is hidden'
	String get aboutMePreviewHidden => 'About me is hidden';

	/// en: 'I love mountains and good coffee ☕'
	String get aboutMePreviewSample => 'I love mountains and good coffee ☕';

	/// en: 'Who can see my About me'
	String get whoCanSeeAboutMe => 'Who can see my About me';

	/// en: 'Last seen'
	String get lastSeen => 'Last seen';

	/// en: 'Who can see my last seen'
	String get whoCanSeeLastSeen => 'Who can see my last seen';

	/// en: 'How everyone sees you'
	String get lastSeenPreviewAll => 'How everyone sees you';

	/// en: 'How your contacts see you'
	String get lastSeenPreviewContacts => 'How your contacts see you';

	/// en: 'How everyone else sees you'
	String get lastSeenPreviewOthers => 'How everyone else sees you';

	/// en: 'If you choose Nobody, you won't see others' last seen or online status either.'
	String get lastSeenReciprocityNote => 'If you choose Nobody, you won\'t see others\' last seen or online status either.';

	/// en: 'Messages'
	String get messages => 'Messages';

	/// en: 'Who can message me'
	String get whoCanMessage => 'Who can message me';

	/// en: 'People you message first can always reply to you.'
	String get messagesReplyNote => 'People you message first can always reply to you.';

	/// en: 'Forwarded messages'
	String get forwards => 'Forwarded messages';

	/// en: 'Who can add a link to my account when forwarding my messages'
	String get whoCanLinkForwards => 'Who can add a link to my account when forwarding my messages';

	/// en: 'Everyone else will see only your name in "Forwarded from…", without a link to your profile.'
	String get forwardsNote => 'Everyone else will see only your name in "Forwarded from…", without a link to your profile.';

	/// en: 'Remind me, what time are we meeting tomorrow?'
	String get forwardsPreviewText => 'Remind me, what time are we meeting tomorrow?';

	/// en: 'Groups & Channels'
	String get groupInvites => 'Groups & Channels';

	/// en: 'Who can add me to groups and channels'
	String get whoCanAddToGroups => 'Who can add me to groups and channels';

	/// en: 'Everyone else won't be able to add you to a group or channel — you just won't be among its members or subscribers.'
	String get groupInvitesNote => 'Everyone else won\'t be able to add you to a group or channel — you just won\'t be among its members or subscribers.';

	/// en: 'Phone number'
	String get phoneNumber => 'Phone number';

	/// en: 'Who can see my phone number'
	String get whoCanSeePhoneNumber => 'Who can see my phone number';

	/// en: 'People who already have your number saved in their contacts will always see it.'
	String get phoneNumberNote => 'People who already have your number saved in their contacts will always see it.';

	/// en: 'Who can find me by my number'
	String get whoCanFindByPhone => 'Who can find me by my number';

	/// en: 'Others won't be able to find you by searching for your phone number.'
	String get phoneNumberFindNote => 'Others won\'t be able to find you by searching for your phone number.';

	/// en: 'Blocked Users'
	String get blocked => 'Blocked Users';

	/// en: 'You haven't blocked anyone'
	String get blockedEmpty => 'You haven\'t blocked anyone';

	/// en: 'No one found'
	String get blockedNotFound => 'No one found';

	/// en: 'Blocked users can't message or call you and can't see your last seen, photo, bio or birthday. You can also block someone from their profile.'
	String get blockedNote => 'Blocked users can\'t message or call you and can\'t see your last seen, photo, bio or birthday. You can also block someone from their profile.';

	/// en: 'Unblock'
	String get unblock => 'Unblock';

	/// en: 'User'
	String get unknownUser => 'User';

	/// en: 'Block user'
	String get blockUser => 'Block user';

	/// en: 'Select user'
	String get blockUserPick => 'Select user';

	/// en: 'No one to block yet: start a chat or add a contact'
	String get blockUserEmpty => 'No one to block yet: start a chat or add a contact';
}

// Path: cloudPassword
class Translations$cloudPassword$en {
	Translations$cloudPassword$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Cloud password'
	String get title => 'Cloud password';

	/// en: 'An additional password asked when signing in on a new device. Add an email so you can recover access if you forget it.'
	String get description => 'An additional password asked when signing in on a new device. Add an email so you can recover access if you forget it.';

	/// en: 'Enter your cloud password'
	String get enterPasswordHint => 'Enter your cloud password';

	/// en: 'Two-step verification is enabled. Your account is protected by an additional password.'
	String get unlockInfo => 'Two-step verification is enabled. Your account is protected by an additional password.';

	/// en: 'Add an email to recover access if you forget your cloud password.'
	String get setupEmailHint => 'Add an email to recover access if you forget your cloud password.';

	/// en: 'Now set a cloud password. You'll be asked for it when signing in on a new device.'
	String get setupPasswordHint => 'Now set a cloud password. You\'ll be asked for it when signing in on a new device.';

	/// en: 'Enter a new cloud password.'
	String get changePasswordHint => 'Enter a new cloud password.';

	/// en: 'Enable'
	String get enableButton => 'Enable';

	/// en: 'Cloud password'
	String get passwordPlaceholder => 'Cloud password';

	/// en: 'Continue'
	String get continueButton => 'Continue';

	/// en: 'Next'
	String get next => 'Next';

	/// en: 'Forgot password?'
	String get forgotPassword => 'Forgot password?';

	/// en: 'We sent a recovery code to {email}'
	String recoveryHint({required Object email}) => 'We sent a recovery code to ${email}';

	/// en: 'Enter the email linked to your account. If it matches, we'll send a recovery code to it.'
	String get recoveryEmailHint => 'Enter the email linked to your account. If it matches, we\'ll send a recovery code to it.';

	/// en: 'Code from email'
	String get codePlaceholder => 'Code from email';

	/// en: 'New password'
	String get newPasswordPlaceholder => 'New password';

	/// en: 'Repeat password'
	String get repeatPasswordPlaceholder => 'Repeat password';

	/// en: 'Current password'
	String get currentPasswordPlaceholder => 'Current password';

	/// en: 'Reset password'
	String get resetPassword => 'Reset password';

	/// en: 'Reset'
	String get reset => 'Reset';

	/// en: 'Attempts left: {count}'
	String attemptsLeft({required Object count}) => 'Attempts left: ${count}';

	/// en: '(one) {{n} attempt left} (other) {{n} attempts left}'
	String attemptsLeftInline({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} attempt left',
		other: '${n} attempts left',
	);

	/// en: 'Set password'
	String get setPassword => 'Set password';

	/// en: 'New password'
	String get newPasswordTitle => 'New password';

	/// en: 'Set a cloud password. You'll be asked for it when signing in on a new device.'
	String get newPasswordDescription => 'Set a cloud password. You\'ll be asked for it when signing in on a new device.';

	/// en: 'Change password'
	String get changePassword => 'Change password';

	/// en: 'Email'
	String get email => 'Email';

	/// en: 'Email'
	String get emailPlaceholder => 'Email';

	/// en: 'Not set'
	String get emailNotSet => 'Not set';

	/// en: 'We sent a verification code to your email.'
	String get emailCodeSent => 'We sent a verification code to your email.';

	/// en: 'Verify email'
	String get verifyEmail => 'Verify email';

	/// en: 'Disable password'
	String get disable => 'Disable password';

	/// en: 'Couldn't load cloud password settings'
	String get loadError => 'Couldn\'t load cloud password settings';

	/// en: 'Retry'
	String get retry => 'Retry';

	/// en: 'Enter an email'
	String get emailRequired => 'Enter an email';

	/// en: 'Enter a password'
	String get passwordRequired => 'Enter a password';

	/// en: 'Password must be at least 5 characters'
	String get passwordTooShort => 'Password must be at least 5 characters';

	/// en: 'Enter the code'
	String get codeRequired => 'Enter the code';

	/// en: 'Passwords don't match'
	String get passwordsDoNotMatch => 'Passwords don\'t match';

	/// en: 'Wrong password'
	String get wrongPassword => 'Wrong password';

	/// en: 'Too many attempts. Please start again.'
	String get tooManyAttempts => 'Too many attempts. Please start again.';

	/// en: 'Wrong code'
	String get codeMismatch => 'Wrong code';

	/// en: 'Cloud password is not set'
	String get notSet => 'Cloud password is not set';

	/// en: 'Invalid email'
	String get invalidEmail => 'Invalid email';

	/// en: 'Session expired. Please start again.'
	String get sessionExpired => 'Session expired. Please start again.';

	/// en: 'Password check was interrupted. Please try again.'
	String get handshakeExpired => 'Password check was interrupted. Please try again.';

	/// en: 'Please confirm your cloud password again.'
	String get unlockRequired => 'Please confirm your cloud password again.';

	/// en: 'Confirm the code from the email first.'
	String get recoveryRequired => 'Confirm the code from the email first.';

	/// en: 'Could not check the password. Please try again.'
	String get invalidMessage => 'Could not check the password. Please try again.';
}

// Path: screenMyProfile
class Translations$screenMyProfile$en {
	Translations$screenMyProfile$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'My profile'
	String get myprofile => 'My profile';

	/// en: 'First name'
	String get firstName => 'First name';

	/// en: 'Last name'
	String get lastName => 'Last name';

	/// en: 'About me'
	String get aboutMe => 'About me';

	/// en: 'Tell us about yourself'
	String get tellUsAboutYourself => 'Tell us about yourself';

	/// en: 'Add'
	String get add => 'Add';

	/// en: 'Birth date'
	String get birthDate => 'Birth date';

	/// en: 'Username'
	String get username => 'Username';

	/// en: 'Must contain no more than 25 characters'
	String get validationFirstNameMaxLength => 'Must contain no more than 25 characters';

	/// en: 'Must contain no more than 25 characters'
	String get validationLastNameMaxLength => 'Must contain no more than 25 characters';

	/// en: 'Must contain no more than 140 characters'
	String get validationAboutMeMaxLength => 'Must contain no more than 140 characters';

	/// en: 'Cancel'
	String get cancel => _root.common.cancel;

	/// en: 'Done'
	String get done => _root.common.done;

	/// en: 'Edit'
	String get edit => _root.common.edit;

	/// en: 'Close'
	String get close => _root.common.close;

	/// en: 'Error'
	String get error => _root.common.error;

	/// en: 'Saving profile'
	String get errorSavingProfile => 'Saving profile';

	/// en: 'Saving avatar'
	String get errorSavingAvatar => 'Saving avatar';

	/// en: '{date}'
	String birthDayFormat({required Object date}) => '${date}';

	/// en: 'Remove date birth'
	String get birthDayRemove => 'Remove date birth';

	/// en: 'Edit photo'
	String get editPhoto => 'Edit photo';

	/// en: 'Emoji status'
	String get emojiStatus => 'Emoji status';

	/// en: 'Change emoji status'
	String get changeEmojiStatus => 'Change emoji status';

	/// en: 'Set status'
	String get setEmojiStatus => 'Set status';

	/// en: 'Search emoji'
	String get emojiStatusSearch => 'Search emoji';

	/// en: 'Nothing found'
	String get emojiStatusNotFound => 'Nothing found';

	/// en: 'Popular'
	String get emojiStatusCategoryPopular => 'Popular';

	/// en: 'Smileys'
	String get emojiStatusCategorySmileys => 'Smileys';

	/// en: 'People'
	String get emojiStatusCategoryPeople => 'People';

	/// en: 'Animals & Nature'
	String get emojiStatusCategoryAnimals => 'Animals & Nature';

	/// en: 'Food & Drink'
	String get emojiStatusCategoryFood => 'Food & Drink';

	/// en: 'Activities'
	String get emojiStatusCategoryActivities => 'Activities';

	/// en: 'Travel & Places'
	String get emojiStatusCategoryTravel => 'Travel & Places';

	/// en: 'Objects'
	String get emojiStatusCategoryObjects => 'Objects';

	/// en: 'Symbols'
	String get emojiStatusCategorySymbols => 'Symbols';

	/// en: 'Remove status'
	String get removeEmojiStatus => 'Remove status';

	/// en: 'Duration'
	String get emojiStatusDuration => 'Duration';

	/// en: 'No time limit'
	String get emojiStatusUnlimited => 'No time limit';

	/// en: '1 hour'
	String get emojiStatusHour => '1 hour';

	/// en: '4 hours'
	String get emojiStatusFourHours => '4 hours';

	/// en: '8 hours'
	String get emojiStatusEightHours => '8 hours';

	/// en: '1 day'
	String get emojiStatusDay => '1 day';

	/// en: 'Do Not Disturb'
	String get doNotDisturb => 'Do Not Disturb';

	/// en: 'Notifications and incoming calls are muted until the status expires. Without a time limit, notifications stay enabled.'
	String get doNotDisturbHint => 'Notifications and incoming calls are muted until the status expires. Without a time limit, notifications stay enabled.';

	/// en: '{emoji} (until {until})'
	String emojiStatusUntil({required Object emoji, required Object until}) => '${emoji} (until ${until})';

	/// en: 'Couldn’t save emoji status'
	String get errorSavingStatus => 'Couldn’t save emoji status';

	/// en: 'Choose an emoji and a duration for Do Not Disturb'
	String get emojiStatusInvalid => 'Choose an emoji and a duration for Do Not Disturb';

	/// en: 'Take photo'
	String get takePhoto => 'Take photo';

	/// en: 'Choose from gallery'
	String get chooseFromGallery => 'Choose from gallery';

	/// en: 'File'
	String get chooseFile => 'File';

	/// en: 'Choose file'
	String get pickDocument => 'Choose file';

	/// en: 'Documents, archives and any other files'
	String get pickDocumentHint => 'Documents, archives and any other files';

	/// en: 'Photo or video without compression'
	String get pickMediaAsFile => 'Photo or video without compression';

	/// en: 'Sent as a file, in original quality'
	String get pickMediaAsFileHint => 'Sent as a file, in original quality';

	/// en: 'Emoji'
	String get chooseEmoji => 'Emoji';

	/// en: 'Link'
	String get chooseLink => 'Link';

	/// en: 'No photos'
	String get galleryEmpty => 'No photos';

	/// en: 'No access to photos'
	String get galleryAccessDenied => 'No access to photos';

	/// en: 'Open settings'
	String get galleryOpenSettings => 'Open settings';

	/// en: 'Manage access'
	String get galleryManageAccess => 'Manage access';

	/// en: 'Couldn't load the item from the photo library. Check your connection and try again.'
	String get galleryExportFailed => 'Couldn\'t load the item from the photo library. Check your connection and try again.';

	/// en: 'Mobile phone'
	String get mobilePhone => 'Mobile phone';

	/// en: 'Number'
	String get number => 'Number';

	/// en: 'Copy'
	String get copy => 'Copy';

	/// en: 'Copied'
	String get copied => 'Copied';

	/// en: 'username'
	String get usernameHint => 'username';

	/// en: 'You can choose a username. Use 5–24 characters: lowercase Latin letters, digits and underscores'
	String get usernameDescription => 'You can choose a username. Use 5–24 characters: lowercase Latin letters, digits and underscores';

	/// en: 'Username must contain 5–24 characters: lowercase Latin letters, digits and underscores'
	String get usernameInvalid => 'Username must contain 5–24 characters:\nlowercase Latin letters, digits and underscores';

	/// en: 'This username is already taken'
	String get usernameTaken => 'This username is already taken';

	/// en: 'Saving username'
	String get errorSavingUsername => 'Saving username';
}

// Path: screenProfile
class Translations$screenProfile$en {
	Translations$screenProfile$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Copy link'
	String get copyLink => 'Copy link';

	/// en: 'Call via Iperon'
	String get callIperon => 'Call via Iperon';

	/// en: 'Call via mobile network'
	String get callCellular => 'Call via mobile network';

	/// en: 'Profile'
	String get profile => 'Profile';

	/// en: 'First name'
	String get firstName => _root.screenMyProfile.firstName;

	/// en: 'Last name'
	String get lastName => _root.screenMyProfile.lastName;

	/// en: 'Mobile phone'
	String get mobilePhone => _root.screenMyProfile.mobilePhone;

	/// en: 'Username'
	String get username => _root.screenMyProfile.username;

	/// en: 'About me'
	String get aboutMe => _root.screenMyProfile.aboutMe;

	/// en: 'Birth date'
	String get birthDate => _root.screenMyProfile.birthDate;

	/// en: '(one) {{n} year} (other) {{n} years}'
	String age({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} year',
		other: '${n} years',
	);

	/// en: 'Copy'
	String get copy => _root.screenMyProfile.copy;

	/// en: 'Hide profile'
	String get hideProfile => 'Hide profile';

	/// en: 'Block'
	String get block => 'Block';

	/// en: 'Unblock'
	String get unblock => 'Unblock';

	/// en: 'Block {name}?'
	String blockTitle({required Object name}) => 'Block ${name}?';

	/// en: 'They won't be able to message or call you or see your last seen, photo, bio or birthday. We won't tell them.'
	String get blockMessage => 'They won\'t be able to message or call you or see your last seen, photo, bio or birthday. We won\'t tell them.';

	/// en: 'You blocked this user'
	String get blockedNote => 'You blocked this user';
}

// Path: screenHideProfile
class Translations$screenHideProfile$en {
	Translations$screenHideProfile$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Hide profile'
	String get title => 'Hide profile';

	/// en: 'The person disappears from your Contacts, Calls, and Chats on this device. To show them again, type “/passphrase” in search. The passphrase is stored only as a hash and never leaves the device.'
	String get description => 'The person disappears from your Contacts, Calls, and Chats on this device. To show them again, type “/passphrase” in search. The passphrase is stored only as a hash and never leaves the device.';

	/// en: 'Passphrase'
	String get phrasePlaceholder => 'Passphrase';

	/// en: 'Hide'
	String get hideAction => 'Hide';

	/// en: 'Reset passphrase'
	String get resetAction => 'Reset passphrase';

	/// en: 'Enter a passphrase to hide the profile.'
	String get errorEmptyPhrase => 'Enter a passphrase to hide the profile.';
}

// Path: screenContacts
class Translations$screenContacts$en {
	Translations$screenContacts$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Contacts'
	String get title => 'Contacts';

	/// en: 'On Iperon'
	String get onIperon => 'On Iperon';

	/// en: 'On Contacts'
	String get onContacts => 'On Contacts';

	/// en: 'Cloud contacts'
	String get cloudContacts => 'Cloud contacts';

	/// en: 'Invite'
	String get invite => 'Invite';

	/// en: 'Invite'
	String get inviteAction => 'Invite';

	/// en: 'Search'
	String get search => 'Search';

	/// en: 'Contacts access needed'
	String get permissionTitle => 'Contacts access needed';

	/// en: 'Allow access to your contacts to find friends already on Iperon. Your phone numbers are matched privately and never revealed to the server.'
	String get permissionMessage => 'Allow access to your contacts to find friends already on Iperon. Your phone numbers are matched privately and never revealed to the server.';

	/// en: 'Allow access'
	String get allowAccess => 'Allow access';

	/// en: 'Open settings'
	String get openSettings => 'Open settings';

	/// en: 'No contacts found'
	String get empty => 'No contacts found';

	/// en: 'Looking for contacts in your address book…'
	String get searchingBook => 'Looking for contacts in your address book…';

	/// en: 'Let's chat on Iperon'
	String get inviteMessage => 'Let\'s chat on Iperon';

	/// en: 'online'
	String get statusOnline => 'online';

	/// en: 'last seen recently'
	String get statusLastSeenRecently => 'last seen recently';

	/// en: 'last seen {date}'
	String statusLastSeen({required Object date}) => 'last seen ${date}';

	/// en: 'Add by number'
	String get addByNumber => 'Add by number';

	/// en: 'Add contact'
	String get addContact => 'Add contact';

	/// en: 'Phone number'
	String get addByNumberHint => 'Phone number';

	/// en: 'First name'
	String get addFirstName => 'First name';

	/// en: 'Last name'
	String get addLastName => 'Last name';

	/// en: 'Add'
	String get add => 'Add';

	/// en: 'Invalid phone number'
	String get addInvalidNumber => 'Invalid phone number';

	/// en: 'Couldn’t add contact'
	String get addFailed => 'Couldn’t add contact';

	/// en: 'Cloud contacts limit reached'
	String get validationCloudLimitReached => 'Cloud contacts limit reached';

	/// en: 'This contact will be available on all your devices'
	String get addSyncHint => 'This contact will be available on all your devices';

	/// en: 'Remove'
	String get remove => 'Remove';

	/// en: 'Remove contact?'
	String get removeTitle => 'Remove contact?';

	/// en: 'They will no longer be able to call you unless your call privacy allows everyone.'
	String get removeMessage => 'They will no longer be able to call you unless your call privacy allows everyone.';

	/// en: 'Edit Contact'
	String get editContact => 'Edit Contact';

	/// en: 'Add to Contacts'
	String get addToContacts => 'Add to Contacts';

	/// en: 'Delete Contact'
	String get removeContact => 'Delete Contact';

	/// en: 'Couldn't delete the contact'
	String get removeFailed => 'Couldn\'t delete the contact';
}

// Path: screenCalls
class Translations$screenCalls$en {
	Translations$screenCalls$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'New call'
	String get newCall => 'New call';

	/// en: 'Clear call history'
	String get clearHistory => 'Clear call history';

	/// en: 'Group audio call'
	String get groupAudio => 'Group audio call';

	/// en: 'Group video call'
	String get groupVideo => 'Group video call';

	/// en: 'Who to call'
	String get pickTitle => 'Who to call';

	/// en: 'Selected: {n} of {max}'
	String pickSelected({required Object n, required Object max}) => 'Selected: ${n} of ${max}';

	/// en: 'Call'
	String get pickCall => 'Call';

	/// en: 'Calls'
	String get title => 'Calls';

	/// en: 'Your calls will appear here'
	String get empty => 'Your calls will appear here';

	/// en: 'No missed calls'
	String get emptyMissed => 'No missed calls';

	/// en: 'Calls will arrive in the next update'
	String get comingSoon => 'Calls will arrive in the next update';

	/// en: 'Microphone access needed'
	String get permissionTitle => 'Microphone access needed';

	/// en: 'Allow microphone access to make and receive calls on Iperon.'
	String get permissionMessage => 'Allow microphone access to make and receive calls on Iperon.';

	/// en: 'Enable call notifications'
	String get notificationPermissionTitle => 'Enable call notifications';

	/// en: 'Allow notifications so you can see incoming calls even when Iperon is in the background.'
	String get notificationPermissionMessage => 'Allow notifications so you can see incoming calls even when Iperon is in the background.';

	/// en: 'Set up calls'
	String get permissionsTitle => 'Set up calls';

	/// en: 'Allow microphone and notifications so you can make calls and see incoming ones on Iperon.'
	String get permissionsMessage => 'Allow microphone and notifications so you can make calls and see incoming ones on Iperon.';

	/// en: 'Mini window during calls'
	String get pipPermissionTitle => 'Mini window during calls';

	/// en: 'Allow Picture-in-Picture so a video call keeps playing in a small window over your screen when you minimize Iperon.'
	String get pipPermissionMessage => 'Allow Picture-in-Picture so a video call keeps playing in a small window over your screen when you minimize Iperon.';

	/// en: 'Allow access'
	String get allowAccess => 'Allow access';

	/// en: 'Open settings'
	String get openSettings => 'Open settings';

	/// en: 'Search'
	String get search => 'Search';

	/// en: 'All'
	String get filterAll => 'All';

	/// en: 'Missed'
	String get filterMissed => 'Missed';

	/// en: 'Incoming'
	String get incoming => 'Incoming';

	/// en: 'Outgoing'
	String get outgoing => 'Outgoing';

	/// en: 'Missed'
	String get missed => 'Missed';

	/// en: 'Cancelled'
	String get cancelled => 'Cancelled';

	/// en: '{s} sec'
	String durationSec({required Object s}) => '${s} sec';

	/// en: '{m} min'
	String durationMin({required Object m}) => '${m} min';

	/// en: '{h} h'
	String durationHour({required Object h}) => '${h} h';

	/// en: '{h} h {m} min'
	String durationHourMin({required Object h, required Object m}) => '${h} h ${m} min';

	/// en: 'Unknown'
	String get unknown => 'Unknown';

	/// en: 'Delete'
	String get delete => 'Delete';

	/// en: 'Clear'
	String get clear => 'Clear';

	/// en: 'Clear call history?'
	String get clearTitle => 'Clear call history?';

	/// en: 'All call records will be deleted. This cannot be undone.'
	String get clearMessage => 'All call records will be deleted. This cannot be undone.';
}

// Path: screenAuth
class Translations$screenAuth$en {
	Translations$screenAuth$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Enter your mobile phone number'
	String get enterYourMobilePhoneNumber => 'Enter your mobile phone number';

	/// en: 'Currently, we only support phone numbers from Russian mobile operators'
	String get currentlyWeOnlySupportPhoneNumbersFromRussianMobileOperators => 'Currently, we only support phone numbers from Russian mobile operators';

	/// en: 'Insert debug phone'
	String get insertDebugPhone => 'Insert debug phone';

	/// en: 'Call for free'
	String get callForFree => 'Call for free';

	/// en: 'We are expecting your call within {duration}'
	String weAreExpectingYourCallWithin({required Object duration}) => 'We are expecting your call within ${duration}';

	/// en: 'Sign in with'
	String get signInWith => 'Sign in with';

	/// en: 'Sign in with VK ID'
	String get signInWithVk => 'Sign in with VK ID';

	/// en: 'Continue'
	String get kContinue => _root.common.kContinue;

	/// en: 'Invalid phone number'
	String get invalidPhoneNumber => 'Invalid phone number';
}

// Path: screenAuthModerationApplicationStore
class Translations$screenAuthModerationApplicationStore$en {
	Translations$screenAuthModerationApplicationStore$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Verification code mismatch'
	String get verificationCodeMismatch => 'Verification code mismatch';

	/// en: 'Moderation application store session not found'
	String get moderationApplicationStoreSessionNotFound => 'Moderation application store session not found';

	/// en: 'Invalid public shared key'
	String get invalidPublicSharedKey => 'Invalid public shared key';

	/// en: 'Invalid public salt key'
	String get invalidPublicSaltKey => 'Invalid public salt key';

	/// en: 'Enter the code'
	String get enterTheCode => 'Enter the code';

	/// en: 'We sent a confirmation code to the number {phoneNumber}'
	String sentConfirmationCodeToNumber({required Object phoneNumber}) => 'We sent a confirmation code to the number ${phoneNumber}';

	/// en: 'Signature verification failed'
	String get signatureVerificationFailed => 'Signature verification failed';

	/// en: 'Couldn't verify the server. The connection may be intercepted — try another network.'
	String get serverKeyMismatch => 'Couldn\'t verify the server. The connection may be intercepted — try another network.';
}

// Path: screenAuthCallpasswordConfirmation
class Translations$screenAuthCallpasswordConfirmation$en {
	Translations$screenAuthCallpasswordConfirmation$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'We are expecting your call within {duration}'
	String weAreExpectingYourCallWithin({required Object duration}) => 'We are expecting your call within ${duration}';

	/// en: 'Call {confirmationPhoneNumberRu} from the phone number you provided and wait for the call to be disconnected.'
	String confirmYourNumberDetail({required Object confirmationPhoneNumberRu}) => 'Call ${confirmationPhoneNumberRu} from the phone number you provided and wait for the call to be disconnected.';

	/// en: 'Call for free'
	String get callForFree => 'Call for free';

	/// en: 'Signature verification failed'
	String get signatureVerificationFailed => 'Signature verification failed';

	/// en: 'Couldn't verify the server. The connection may be intercepted — try another network.'
	String get serverKeyMismatch => 'Couldn\'t verify the server. The connection may be intercepted — try another network.';
}

// Path: inAppNotice
class Translations$inAppNotice$en {
	Translations$inAppNotice$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Iperon'
	String get appName => 'Iperon';

	/// en: 'New message'
	String get newMessage => 'New message';
}

// Path: grpcError
class Translations$grpcError$en {
	Translations$grpcError$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Error connecting to the server'
	String get errorConnectingServer => 'Error connecting to the server';

	/// en: 'Unauthenticated'
	String get unauthenticated => 'Unauthenticated';

	/// en: 'Unable to connect to the server'
	String get unableConnectServer => 'Unable to connect to the server';

	/// en: 'Internal server error'
	String get internalServerError => 'Internal server error';

	/// en: 'Unknown error'
	String get unknownError => 'Unknown error';

	/// en: 'This account is already added on this device'
	String get accountAlreadyAdded => 'This account is already added on this device';
}

// Path: dateTime
class Translations$dateTime$en {
	Translations$dateTime$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'today at {time}'
	String relativeDateTimeToday({required Object time}) => 'today at ${time}';

	/// en: 'yesterday at {time}'
	String relativeDateTimeYesterday({required Object time}) => 'yesterday at ${time}';

	/// en: '{date} at {time}'
	String relativeDateTimeOther({required Object date, required Object time}) => '${date} at ${time}';
}

// Path: screenCall
class Translations$screenCall$en {
	Translations$screenCall$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Add participant'
	String get addParticipant => 'Add participant';

	/// en: 'No one to add'
	String get addParticipantEmpty => 'No one to add';

	/// en: '{name} declined the call'
	String inviteDeclined({required Object name}) => '${name} declined the call';

	/// en: '{name} is busy'
	String inviteBusy({required Object name}) => '${name} is busy';

	/// en: '{name} didn't answer'
	String inviteNoAnswer({required Object name}) => '${name} didn\'t answer';

	/// en: 'Invitee'
	String get inviteSomeone => 'Invitee';

	/// en: 'Group call'
	String get groupInvite => 'Group call';

	/// en: '(one) {{n} participant} (other) {{n} participants}'
	String groupCallTitle({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} participant',
		other: '${n} participants',
	);

	/// en: 'You'
	String get you => 'You';

	/// en: 'ringing…'
	String get inviteRinging => 'ringing…';

	/// en: 'Call is full'
	String get fullTitle => 'Call is full';

	/// en: 'A call can have up to 8 participants.'
	String get fullMessage => 'A call can have up to 8 participants.';

	/// en: 'Call'
	String get title => 'Call';

	/// en: 'Tap to return to the call'
	String get returnToCall => 'Tap to return to the call';

	/// en: 'Collapse'
	String get collapseCard => 'Collapse';

	/// en: 'Call'
	String get bannerRinging => 'Call';

	/// en: 'In call'
	String get bannerActive => 'In call';

	/// en: 'You're on another call'
	String get bannerLocalOnHold => 'You\'re on another call';

	/// en: 'On another call'
	String get bannerOnHold => 'On another call';

	/// en: 'Reconnecting…'
	String get bannerReconnecting => 'Reconnecting…';

	/// en: 'Incoming call'
	String get incomingAudio => 'Incoming call';

	/// en: 'Incoming video call'
	String get incomingVideo => 'Incoming video call';

	/// en: 'Calling…'
	String get calling => 'Calling…';

	/// en: 'Connecting…'
	String get connecting => 'Connecting…';

	/// en: 'Connecting… · attempt {n}/{total}'
	String connectingAttempt({required Object n, required Object total}) => 'Connecting… · attempt ${n}/${total}';

	/// en: 'In call'
	String get talking => 'In call';

	/// en: 'Call declined'
	String get endedRejected => 'Call declined';

	/// en: 'Couldn’t connect'
	String get endedFailed => 'Couldn’t connect';

	/// en: 'Busy'
	String get endedBusy => 'Busy';

	/// en: 'Can’t call this user'
	String get endedNotAllowed => 'Can’t call this user';

	/// en: 'Call not available'
	String get notAllowedTitle => 'Call not available';

	/// en: 'This user only accepts calls from their contacts. They need to add you before you can call them.'
	String get notAllowedMessage => 'This user only accepts calls from their contacts. They need to add you before you can call them.';

	/// en: 'User doesn’t accept calls'
	String get endedCallsDisabled => 'User doesn’t accept calls';

	/// en: 'User doesn’t accept calls'
	String get callsDisabledTitle => 'User doesn’t accept calls';

	/// en: 'Incoming calls are turned off on all of this user’s devices.'
	String get callsDisabledMessage => 'Incoming calls are turned off on all of this user’s devices.';

	/// en: 'You’re already on a call'
	String get deviceBusyTitle => 'You’re already on a call';

	/// en: 'Your phone is busy with another call. End the current call before making a new one.'
	String get deviceBusyMessage => 'Your phone is busy with another call. End the current call before making a new one.';

	/// en: 'No internet connection'
	String get endedNoConnection => 'No internet connection';

	/// en: 'Subscriber unavailable'
	String get endedUnavailable => 'Subscriber unavailable';

	/// en: 'Connection lost'
	String get endedConnectionLost => 'Connection lost';

	/// en: 'The caller didn’t join'
	String get endedPeerNotJoined => 'The caller didn’t join';

	/// en: 'Answered on another device'
	String get endedAnsweredElsewhere => 'Answered on another device';

	/// en: 'Call ended'
	String get ended => 'Call ended';

	/// en: 'Decline'
	String get decline => 'Decline';

	/// en: 'Accept'
	String get accept => 'Accept';

	/// en: 'End'
	String get hangup => 'End';

	/// en: 'Unmute'
	String get micOn => 'Unmute';

	/// en: 'Mute'
	String get micOff => 'Mute';

	/// en: 'Speaker on'
	String get speakerOn => 'Speaker on';

	/// en: 'Speaker off'
	String get speakerOff => 'Speaker off';

	/// en: 'Speaker'
	String get audioOutput => 'Speaker';

	/// en: 'Audio output'
	String get audioOutputTitle => 'Audio output';

	/// en: 'Phone'
	String get routeEarpiece => 'Phone';

	/// en: 'Speaker'
	String get routeSpeaker => 'Speaker';

	/// en: 'Headphones'
	String get routeWiredHeadset => 'Headphones';

	/// en: 'Bluetooth'
	String get routeBluetooth => 'Bluetooth';

	/// en: 'Hearing aid'
	String get routeHearingAid => 'Hearing aid';

	/// en: 'Car'
	String get routeCar => 'Car';

	/// en: 'Other'
	String get routeUnknown => 'Other';

	/// en: 'No audio outputs available'
	String get routeUnavailable => 'No audio outputs available';

	/// en: 'Camera on'
	String get cameraOn => 'Camera on';

	/// en: 'Camera off'
	String get cameraOff => 'Camera off';

	/// en: 'Video'
	String get startVideo => 'Video';

	/// en: 'Flip camera'
	String get switchCamera => 'Flip camera';

	/// en: 'Poor connection'
	String get qualityPoor => 'Poor connection';

	/// en: 'Good connection'
	String get qualityGood => 'Good connection';

	/// en: 'Excellent connection'
	String get qualityExcellent => 'Excellent connection';

	/// en: 'You're on another call — they can't hear you'
	String get localOnHold => 'You\'re on another call — they can\'t hear you';

	/// en: 'Their microphone is off'
	String get remoteMicMuted => 'Their microphone is off';

	/// en: 'They're on another call'
	String get remoteOnHold => 'They\'re on another call';

	/// en: 'Reconnecting…'
	String get reconnecting => 'Reconnecting…';

	/// en: 'Waiting for them to reconnect…'
	String get remoteReconnecting => 'Waiting for them to reconnect…';

	/// en: 'End-to-end encrypted'
	String get encrypted => 'End-to-end encrypted';

	/// en: 'Not end-to-end encrypted'
	String get notEncrypted => 'Not end-to-end encrypted';

	/// en: 'Compare these emoji with the other person'
	String get verifyEmoji => 'Compare these emoji with the other person';

	/// en: 'What would you like to share?'
	String get sharingPickTitle => 'What would you like to share?';

	/// en: 'Screens'
	String get sharingPickScreens => 'Screens';

	/// en: 'Windows'
	String get sharingPickWindows => 'Windows';

	/// en: 'Share “{name}”'
	String sharingPickShare({required Object name}) => 'Share “${name}”';

	/// en: 'Screen recording isn’t allowed'
	String get sharingPermissionTitle => 'Screen recording isn’t allowed';

	/// en: 'Allow screen recording in System Settings → Privacy & Security → Screen Recording. macOS will then ask you to reopen Iperon.'
	String get sharingPermissionHint => 'Allow screen recording in System Settings → Privacy & Security → Screen Recording. macOS will then ask you to reopen Iperon.';

	/// en: 'Open settings'
	String get sharingPermissionSettings => 'Open settings';

	/// en: 'Screen recording permission granted. Restart Iperon to share your screen in a call.'
	String get sharingRestartHint => 'Screen recording permission granted. Restart Iperon to share your screen in a call.';

	/// en: 'Couldn’t list screens and windows'
	String get sharingNoSourcesTitle => 'Couldn’t list screens and windows';

	/// en: 'Try again. If it keeps failing, restart Iperon.'
	String get sharingNoSourcesHint => 'Try again. If it keeps failing, restart Iperon.';

	/// en: 'Couldn’t start screen sharing'
	String get sharingFailed => 'Couldn’t start screen sharing';

	/// en: 'Screen sharing'
	String get sharingScreenTitle => 'Screen sharing';

	/// en: 'More'
	String get more => 'More';

	/// en: 'Share screen'
	String get shareScreen => 'Share screen';

	/// en: 'Cancel'
	String get sharingCancel => 'Cancel';

	/// en: 'Stop sharing'
	String get stopSharing => 'Stop sharing';

	/// en: 'You’re sharing your screen'
	String get sharingScreen => 'You’re sharing your screen';

	/// en: '{name} is sharing their screen'
	String peerSharingScreen({required Object name}) => '${name} is sharing their screen';
}

// Path: passkey
class Translations$passkey$en {
	Translations$passkey$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Passkeys'
	String get title => 'Passkeys';

	/// en: 'Passkeys are stored securely in your password manager.'
	String get description => 'Passkeys are stored securely in your password manager.';

	/// en: 'Add a passkey'
	String get add => 'Add a passkey';

	/// en: 'Passkey'
	String get genericName => 'Passkey';

	/// en: 'Added {date}'
	String created({required Object date}) => 'Added ${date}';

	/// en: 'Signed in {date}'
	String lastUsed({required Object date}) => 'Signed in ${date}';

	/// en: 'This account already has a passkey on this device. Add one on another device or in a different password manager.'
	String get alreadyOnThisDevice => 'This account already has a passkey on this device. Add one on another device or in a different password manager.';

	/// en: 'Delete'
	String get delete => 'Delete';

	/// en: 'Delete passkey?'
	String get deleteConfirmTitle => 'Delete passkey?';

	/// en: 'You won't be able to sign in with this passkey anymore.'
	String get deleteConfirmMessage => 'You won\'t be able to sign in with this passkey anymore.';

	/// en: 'Couldn't load passkeys'
	String get loadError => 'Couldn\'t load passkeys';

	/// en: 'Retry'
	String get retry => 'Retry';

	/// en: 'Couldn't verify the passkey. Please try again.'
	String get verificationFailed => 'Couldn\'t verify the passkey. Please try again.';

	/// en: 'The request expired. Please try again.'
	String get ceremonyExpired => 'The request expired. Please try again.';

	/// en: 'This passkey isn't recognized.'
	String get unknownCredential => 'This passkey isn\'t recognized.';

	/// en: 'This passkey is already registered.'
	String get alreadyRegistered => 'This passkey is already registered.';

	/// en: 'Passkey not found.'
	String get notFound => 'Passkey not found.';
}

// Path: yandex
class Translations$yandex$en {
	Translations$yandex$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Couldn't sign in with Yandex. Please try again.'
	String get failed => 'Couldn\'t sign in with Yandex. Please try again.';

	/// en: 'Couldn't verify the Yandex sign-in. Please try again.'
	String get invalidToken => 'Couldn\'t verify the Yandex sign-in. Please try again.';

	/// en: 'Your Yandex ID has no phone number. Add one in Yandex ID or sign in with your phone number.'
	String get phoneMissing => 'Your Yandex ID has no phone number. Add one in Yandex ID or sign in with your phone number.';

	/// en: 'The phone number in your Yandex ID can't be used to sign in. Sign in with your phone number.'
	String get invalidPhone => 'The phone number in your Yandex ID can\'t be used to sign in. Sign in with your phone number.';

	/// en: 'Yandex ID is unavailable right now. Please try again later.'
	String get unavailable => 'Yandex ID is unavailable right now. Please try again later.';
}

// Path: vk
class Translations$vk$en {
	Translations$vk$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Couldn't sign in with VK ID. Please try again.'
	String get failed => 'Couldn\'t sign in with VK ID. Please try again.';

	/// en: 'Couldn't verify the VK ID sign-in. Please try again.'
	String get invalidToken => 'Couldn\'t verify the VK ID sign-in. Please try again.';

	/// en: 'VK ID didn't provide the account's phone number. Sign in with your phone number.'
	String get phoneMissing => 'VK ID didn\'t provide the account\'s phone number. Sign in with your phone number.';

	/// en: 'The phone number in your VK ID can't be used to sign in. Sign in with your phone number.'
	String get invalidPhone => 'The phone number in your VK ID can\'t be used to sign in. Sign in with your phone number.';

	/// en: 'VK ID is unavailable right now. Please try again later.'
	String get unavailable => 'VK ID is unavailable right now. Please try again later.';
}

// Path: chatAction
class Translations$chatAction$en {
	Translations$chatAction$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'You created the group «{title}»'
	String createdYou({required Object title}) => 'You created the group «${title}»';

	/// en: '{name} created the group «{title}»'
	String created({required Object name, required Object title}) => '${name} created the group «${title}»';

	/// en: 'You added {names}'
	String addedYou({required Object names}) => 'You added ${names}';

	/// en: '{name} added {names}'
	String added({required Object name, required Object names}) => '${name} added ${names}';

	/// en: 'You joined the group'
	String get joinedYou => 'You joined the group';

	/// en: '{name} joined the group'
	String joined({required Object name}) => '${name} joined the group';

	/// en: 'You left the group'
	String get leftYou => 'You left the group';

	/// en: '{name} left the group'
	String left({required Object name}) => '${name} left the group';

	/// en: 'You removed {names}'
	String removedYou({required Object names}) => 'You removed ${names}';

	/// en: '{name} removed {names}'
	String removed({required Object name, required Object names}) => '${name} removed ${names}';

	/// en: 'You changed the group name to «{title}»'
	String titleYou({required Object title}) => 'You changed the group name to «${title}»';

	/// en: '{name} changed the group name to «{title}»'
	String title({required Object name, required Object title}) => '${name} changed the group name to «${title}»';

	/// en: 'You changed the group photo'
	String get photoYou => 'You changed the group photo';

	/// en: '{name} changed the group photo'
	String photo({required Object name}) => '${name} changed the group photo';

	/// en: 'You removed the group photo'
	String get photoRemovedYou => 'You removed the group photo';

	/// en: '{name} removed the group photo'
	String photoRemoved({required Object name}) => '${name} removed the group photo';

	/// en: 'you'
	String get youObject => 'you';

	/// en: 'Not everyone was added'
	String get restrictedTitle => 'Not everyone was added';

	/// en: '(one) {{count} person wasn't added: their privacy settings don't allow adding them to groups and channels.} (other) {{count} people weren't added: their privacy settings don't allow adding them to groups and channels.}'
	String restricted({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${count} person wasn\'t added: their privacy settings don\'t allow adding them to groups and channels.',
		other: '${count} people weren\'t added: their privacy settings don\'t allow adding them to groups and channels.',
	);

	/// en: 'The group will be deleted for all members.'
	String get deleteGroupMessage => 'The group will be deleted for all members.';

	/// en: 'The channel will be deleted for all subscribers.'
	String get deleteChannelMessage => 'The channel will be deleted for all subscribers.';

	/// en: 'Couldn't complete the action. Please try again.'
	String get failed => 'Couldn\'t complete the action. Please try again.';

	/// en: 'The group name must be 1 to 128 characters.'
	String get titleInvalid => 'The group name must be 1 to 128 characters.';

	/// en: 'Groups are unavailable right now.'
	String get groupsDisabled => 'Groups are unavailable right now.';

	/// en: 'Channels are unavailable right now.'
	String get channelsDisabled => 'Channels are unavailable right now.';

	/// en: 'Channel «{title}» created'
	String channelCreated({required Object title}) => 'Channel «${title}» created';

	/// en: 'Channel name changed to «{title}»'
	String channelTitle({required Object title}) => 'Channel name changed to «${title}»';

	/// en: 'Channel photo updated'
	String get channelPhoto => 'Channel photo updated';

	/// en: 'Channel photo removed'
	String get channelPhotoRemoved => 'Channel photo removed';

	/// en: 'You transferred group ownership: {names}'
	String ownerYou({required Object names}) => 'You transferred group ownership: ${names}';

	/// en: '{name} transferred group ownership: {names}'
	String owner({required Object name, required Object names}) => '${name} transferred group ownership: ${names}';

	/// en: 'You can't grant rights you don't have.'
	String get rightsTooWide => 'You can\'t grant rights you don\'t have.';

	/// en: 'The title must be 16 characters or fewer.'
	String get rankInvalid => 'The title must be 16 characters or fewer.';

	/// en: 'The group has reached the member limit.'
	String get membersLimit => 'The group has reached the member limit.';

	/// en: 'You can only read this group.'
	String get chatWriteForbidden => 'You can only read this group.';

	/// en: 'This chat is blocked by moderation for violating the rules.'
	String get chatBlocked => 'This chat is blocked by moderation for violating the rules.';

	/// en: 'Wrong cloud password.'
	String get passwordInvalid => 'Wrong cloud password.';

	/// en: 'You don't have permission for this action.'
	String get permissionDenied => 'You don\'t have permission for this action.';

	/// en: 'You are banned from this group.'
	String get banned => 'You are banned from this group.';

	/// en: 'You are already in the maximum number of groups.'
	String get groupsLimit => 'You are already in the maximum number of groups.';

	/// en: 'This link is invalid or has expired.'
	String get linkInvalid => 'This link is invalid or has expired.';

	/// en: 'The invite link limit has been reached.'
	String get linksLimit => 'The invite link limit has been reached.';

	/// en: 'This link is already taken.'
	String get usernameTaken => 'This link is already taken.';

	/// en: 'The link must be 5–24 characters: Latin letters, digits and «_».'
	String get usernameInvalid => 'The link must be 5–24 characters: Latin letters, digits and «_».';

	/// en: 'You joined this group recently: for now you can only send text without links or media.'
	String get newcomerRestricted => 'You joined this group recently: for now you can only send text without links or media.';

	/// en: 'Slow mode is on in this group — the message will be sent when the wait is over.'
	String get slowModeWait => 'Slow mode is on in this group — the message will be sent when the wait is over.';

	/// en: 'This poll has already ended.'
	String get pollClosed => 'This poll has already ended.';

	/// en: 'Polls can't be forwarded.'
	String get pollForward => 'Polls can\'t be forwarded.';

	/// en: 'Couldn't change the attachments: this combination or type of attachments isn't allowed in this message.'
	String get mediaInvalid => 'Couldn\'t change the attachments: this combination or type of attachments isn\'t allowed in this message.';

	/// en: 'This post already has the maximum number of different reactions. You can only add one that's already there.'
	String get reactionsLimit => 'This post already has the maximum number of different reactions. You can only add one that\'s already there.';

	/// en: 'Subscribe to the channel to react and vote in polls.'
	String get subscribeRequired => 'Subscribe to the channel to react and vote in polls.';

	/// en: 'Comments are turned off for this post.'
	String get commentsDisabled => 'Comments are turned off for this post.';

	/// en: 'Comments on this post are closed — you can only read them.'
	String get commentsClosed => 'Comments on this post are closed — you can only read them.';

	/// en: 'Only channel subscribers can comment.'
	String get commentsSubscribersOnly => 'Only channel subscribers can comment.';

	/// en: 'You subscribed to the channel recently — you can comment from {time}.'
	String commentsTooNew({required Object time}) => 'You subscribed to the channel recently — you can comment from ${time}.';
}

// Path: chatTtl
class Translations$chatTtl$en {
	Translations$chatTtl$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Auto-delete'
	String get title => 'Auto-delete';

	/// en: 'Auto-delete messages'
	String get titleLong => 'Auto-delete messages';

	/// en: 'Off'
	String get off => 'Off';

	/// en: 'Turn off'
	String get turnOff => 'Turn off';

	/// en: 'Other…'
	String get other => 'Other…';

	/// en: 'Delete after'
	String get customTitle => 'Delete after';

	/// en: 'Done'
	String get done => 'Done';

	/// en: '(one) {{n} day} (other) {{n} days}'
	String days({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} day',
		other: '${n} days',
	);

	/// en: '(one) {{n} week} (other) {{n} weeks}'
	String weeks({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} week',
		other: '${n} weeks',
	);

	/// en: '(one) {{n} month} (other) {{n} months}'
	String months({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} month',
		other: '${n} months',
	);

	/// en: '(one) {{n} year} (other) {{n} years}'
	String years({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} year',
		other: '${n} years',
	);

	/// en: 'New messages in this chat will be deleted for you and the other person after the selected time.'
	String get chatFooter => 'New messages in this chat will be deleted for you and the other person after the selected time.';

	/// en: 'In chats you start, new messages will be deleted after the selected time. Existing chats are not affected.'
	String get defaultFooter => 'In chats you start, new messages will be deleted after the selected time. Existing chats are not affected.';

	/// en: 'You set messages to auto-delete in {period}'
	String serviceYou({required Object period}) => 'You set messages to auto-delete in ${period}';

	/// en: 'You disabled auto-delete'
	String get serviceYouOff => 'You disabled auto-delete';

	/// en: '{name} set messages to auto-delete in {period}'
	String service({required Object name, required Object period}) => '${name} set messages to auto-delete in ${period}';

	/// en: '{name} disabled auto-delete'
	String serviceOff({required Object name}) => '${name} disabled auto-delete';

	/// en: 'The other person has restricted who can message them, so auto-delete can't be changed.'
	String get restricted => 'The other person has restricted who can message them, so auto-delete can\'t be changed.';
}

// Path: chatNoForwards
class Translations$chatNoForwards$en {
	Translations$chatNoForwards$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Disable sharing'
	String get disable => 'Disable sharing';

	/// en: 'Enable sharing'
	String get allow => 'Enable sharing';

	/// en: 'Ask to enable sharing'
	String get requestAllow => 'Ask to enable sharing';

	/// en: 'You disabled copying and forwarding in this chat'
	String get serviceYouOn => 'You disabled copying and forwarding in this chat';

	/// en: 'You enabled copying and forwarding in this chat'
	String get serviceYouOff => 'You enabled copying and forwarding in this chat';

	/// en: '{name} disabled copying and forwarding in this chat'
	String serviceOn({required Object name}) => '${name} disabled copying and forwarding in this chat';

	/// en: '{name} enabled copying and forwarding in this chat'
	String serviceOff({required Object name}) => '${name} enabled copying and forwarding in this chat';

	/// en: 'You declined the request to enable sharing'
	String get serviceYouRefused => 'You declined the request to enable sharing';

	/// en: '{name} declined the request to enable sharing'
	String serviceRefused({required Object name}) => '${name} declined the request to enable sharing';

	/// en: 'You asked to enable copying and forwarding'
	String get requestYou => 'You asked to enable copying and forwarding';

	/// en: '{name} asks to enable copying and forwarding'
	String request({required Object name}) => '${name} asks to enable copying and forwarding';

	/// en: 'Enable'
	String get accept => 'Enable';

	/// en: 'Decline'
	String get refuse => 'Decline';

	/// en: 'This request is no longer valid.'
	String get requestExpired => 'This request is no longer valid.';

	/// en: 'Copying and forwarding are disabled in this chat.'
	String get restricted => 'Copying and forwarding are disabled in this chat.';
}

// Path: secretChat
class Translations$secretChat$en {
	Translations$secretChat$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Start Secret Chat'
	String get start => 'Start Secret Chat';

	/// en: 'Secret Chat'
	String get title => 'Secret Chat';

	/// en: 'Waiting for {name} to get online…'
	String waitingFor({required Object name}) => 'Waiting for ${name} to get online…';

	/// en: 'Waiting for the contact…'
	String get waitingShort => 'Waiting for the contact…';

	/// en: 'Secret chat created'
	String get created => 'Secret chat created';

	/// en: 'Secret chat closed'
	String get closed => 'Secret chat closed';

	/// en: 'No new messages will arrive here. The history is kept only on this device.'
	String get closedHint => 'No new messages will arrive here. The history is kept only on this device.';

	/// en: 'Delete chat'
	String get deleteChatShort => 'Delete chat';

	/// en: 'The history will be deleted from this device.'
	String get deleteClosedConfirm => 'The history will be deleted from this device.';

	/// en: 'Messages in this chat use end-to-end encryption: only you and your contact can read them, the server can't. The chat exists only on this device — it isn't on your other devices and isn't stored in the cloud.'
	String get intro => 'Messages in this chat use end-to-end encryption: only you and your contact can read them, the server can\'t. The chat exists only on this device — it isn\'t on your other devices and isn\'t stored in the cloud.';

	/// en: 'Secret message'
	String get inputPlaceholder => 'Secret message';

	/// en: 'Encryption Key'
	String get encryptionKey => 'Encryption Key';

	/// en: 'If these emoji match the ones {name} sees, your chat is 100% end-to-end encrypted. Compare them in person or during a call.'
	String keyDescription({required Object name}) => 'If these emoji match the ones ${name} sees, your chat is 100% end-to-end encrypted. Compare them in person or during a call.';

	/// en: 'The key will appear once your contact connects.'
	String get keyNotReady => 'The key will appear once your contact connects.';

	/// en: 'Delete Secret Chat'
	String get delete => 'Delete Secret Chat';

	/// en: 'The chat will be closed and deleted for you and your contact.'
	String get deleteConfirm => 'The chat will be closed and deleted for you and your contact.';

	/// en: 'Delete for both'
	String get deleteMessage => 'Delete for both';

	/// en: 'Copy'
	String get copy => 'Copy';

	/// en: 'Message not sent: the chat isn't ready yet.'
	String get sendFailed => 'Message not sent: the chat isn\'t ready yet.';

	/// en: 'Secret chats are available with Premium.'
	String get errorPremiumRequired => 'Secret chats are available with Premium.';

	/// en: 'Your contact has no device that supports secret chats. Ask them to update the app.'
	String get errorPeerUnsupported => 'Your contact has no device that supports secret chats. Ask them to update the app.';

	/// en: 'Your contact doesn’t accept new secret chats.'
	String get errorPeerDeclined => 'Your contact doesn’t accept new secret chats.';

	/// en: 'Secret chats are unavailable right now.'
	String get errorDisabled => 'Secret chats are unavailable right now.';

	/// en: 'Secret chats are temporarily paused.'
	String get errorFrozen => 'Secret chats are temporarily paused.';

	/// en: 'This person restricted who can message them.'
	String get errorPrivacyRestricted => 'This person restricted who can message them.';

	/// en: 'Too many requests. Try again later.'
	String get errorFlood => 'Too many requests. Try again later.';

	/// en: 'Couldn't start a secret chat.'
	String get errorGeneric => 'Couldn\'t start a secret chat.';

	/// en: 'Self-destruct timer'
	String get ttl => 'Self-destruct timer';

	/// en: 'Off'
	String get ttlOff => 'Off';

	/// en: '{n}d'
	String ttlShortDays({required Object n}) => '${n}d';

	/// en: '{n}h'
	String ttlShortHours({required Object n}) => '${n}h';

	/// en: 'New messages will be deleted for you and your contact this long after they are read.'
	String get ttlFooter => 'New messages will be deleted for you and your contact this long after they are read.';

	/// en: '(one) {{n} second} (other) {{n} seconds}'
	String ttlSeconds({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} second',
		other: '${n} seconds',
	);

	/// en: '(one) {{n} minute} (other) {{n} minutes}'
	String ttlMinutes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} minute',
		other: '${n} minutes',
	);

	/// en: '(one) {{n} hour} (other) {{n} hours}'
	String ttlHours({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} hour',
		other: '${n} hours',
	);

	/// en: '(one) {{n} day} (other) {{n} days}'
	String ttlDays({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} day',
		other: '${n} days',
	);

	/// en: '(one) {{n} week} (other) {{n} weeks}'
	String ttlWeeks({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} week',
		other: '${n} weeks',
	);

	/// en: 'You set the self-destruct timer to {period}'
	String ttlServiceYou({required Object period}) => 'You set the self-destruct timer to ${period}';

	/// en: 'You disabled the self-destruct timer'
	String get ttlServiceYouOff => 'You disabled the self-destruct timer';

	/// en: '{name} set the self-destruct timer to {period}'
	String ttlService({required Object name, required Object period}) => '${name} set the self-destruct timer to ${period}';

	/// en: '{name} disabled the self-destruct timer'
	String ttlServiceOff({required Object name}) => '${name} disabled the self-destruct timer';

	/// en: 'You took a screenshot'
	String get screenshotYou => 'You took a screenshot';

	/// en: '{name} took a screenshot'
	String screenshot({required Object name}) => '${name} took a screenshot';
}

// Path: systemNotice
class Translations$systemNotice$en {
	Translations$systemNotice$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Service notifications'
	String get subtitle => 'Service notifications';

	/// en: 'New login'
	String get newLoginTitle => 'New login';

	/// en: 'Someone logged in to your account from a new device.'
	String get newLogin => 'Someone logged in to your account from a new device.';

	/// en: 'Device: {value}'
	String device({required Object value}) => 'Device: ${value}';

	/// en: 'App: Iperon {value}'
	String app({required Object value}) => 'App: Iperon ${value}';

	/// en: 'Location: {value}'
	String location({required Object value}) => 'Location: ${value}';

	/// en: 'IP address: {value}'
	String ip({required Object value}) => 'IP address: ${value}';

	/// en: 'Login method: {value}'
	String method({required Object value}) => 'Login method: ${value}';

	/// en: 'phone call'
	String get methodCallPassword => 'phone call';

	/// en: 'SMS'
	String get methodSms => 'SMS';

	/// en: 'passkey'
	String get methodPasskey => 'passkey';

	/// en: 'Yandex ID'
	String get methodYandex => 'Yandex ID';

	/// en: 'VK ID'
	String get methodVk => 'VK ID';

	/// en: 'If this wasn't you, tap “Not me” to end that session, and turn on a cloud password.'
	String get notMeHint => 'If this wasn\'t you, tap “Not me” to end that session, and turn on a cloud password.';

	/// en: 'Cloud password enabled'
	String get cloudPasswordSetTitle => 'Cloud password enabled';

	/// en: 'A cloud password is now required to log in to your account on a new device.'
	String get cloudPasswordSet => 'A cloud password is now required to log in to your account on a new device.';

	/// en: 'Cloud password changed'
	String get cloudPasswordChangedTitle => 'Cloud password changed';

	/// en: 'The cloud password of your account has been changed.'
	String get cloudPasswordChanged => 'The cloud password of your account has been changed.';

	/// en: 'Cloud password disabled'
	String get cloudPasswordDisabledTitle => 'Cloud password disabled';

	/// en: 'Two-step verification is off: a cloud password is no longer required to log in.'
	String get cloudPasswordDisabled => 'Two-step verification is off: a cloud password is no longer required to log in.';

	/// en: 'Cloud password reset'
	String get cloudPasswordResetTitle => 'Cloud password reset';

	/// en: 'Your cloud password was reset with a code from the email and set again.'
	String get cloudPasswordReset => 'Your cloud password was reset with a code from the email and set again.';

	/// en: 'Failed login attempt'
	String get cloudPasswordWrongTitle => 'Failed login attempt';

	/// en: 'Someone confirmed a login to your account but entered a wrong cloud password. They were not logged in.'
	String get cloudPasswordWrong => 'Someone confirmed a login to your account but entered a wrong cloud password. They were not logged in.';

	/// en: 'If this wasn't you, someone knows your login code. Never share it and keep your cloud password on.'
	String get cloudPasswordWrongHint => 'If this wasn\'t you, someone knows your login code. Never share it and keep your cloud password on.';

	/// en: 'Recovery email confirmed'
	String get recoveryEmailSetTitle => 'Recovery email confirmed';

	/// en: 'You can now reset your cloud password via {email}.'
	String recoveryEmailSet({required Object email}) => 'You can now reset your cloud password via ${email}.';

	/// en: 'You can now reset your cloud password via email.'
	String get recoveryEmailSetNoEmail => 'You can now reset your cloud password via email.';

	/// en: 'Passkey added'
	String get passkeyAddedTitle => 'Passkey added';

	/// en: 'Passkey “{label}” was added to your account: it lets you log in without a phone call.'
	String passkeyAdded({required Object label}) => 'Passkey “${label}” was added to your account: it lets you log in without a phone call.';

	/// en: 'A passkey was added to your account: it lets you log in without a phone call.'
	String get passkeyAddedNoLabel => 'A passkey was added to your account: it lets you log in without a phone call.';

	/// en: 'Passkey removed'
	String get passkeyRemovedTitle => 'Passkey removed';

	/// en: 'A passkey was removed from your account.'
	String get passkeyRemoved => 'A passkey was removed from your account.';

	/// en: 'Service notification. Update the app to read it.'
	String get unknown => 'Service notification. Update the app to read it.';

	/// en: 'Devices'
	String get devices => 'Devices';

	/// en: 'Not me'
	String get notMe => 'Not me';

	/// en: 'End this session?'
	String get notMeTitle => 'End this session?';

	/// en: '“{device}” will be logged out of your account.'
	String notMeMessage({required Object device}) => '“${device}” will be logged out of your account.';

	/// en: 'This device will be logged out of your account.'
	String get notMeMessageUnknown => 'This device will be logged out of your account.';

	/// en: 'End session'
	String get terminate => 'End session';

	/// en: 'Session ended'
	String get terminatedTitle => 'Session ended';

	/// en: 'Turn on a cloud password: with it, nobody can log in on a new device, even with your login code.'
	String get terminatedMessage => 'Turn on a cloud password: with it, nobody can log in on a new device, even with your login code.';

	/// en: 'Turn on cloud password'
	String get enableCloudPassword => 'Turn on cloud password';

	/// en: 'Later'
	String get later => 'Later';

	/// en: 'Couldn't end the session. Please try again.'
	String get terminateFailed => 'Couldn\'t end the session. Please try again.';
}

// Path: authQr
class Translations$authQr$en {
	Translations$authQr$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Log in to Iperon'
	String get title => 'Log in to Iperon';

	/// en: 'Open Iperon on your phone'
	String get step1 => 'Open Iperon on your phone';

	/// en: 'Go to Settings → Devices → Link a device'
	String get step2 => 'Go to Settings → Devices → Link a device';

	/// en: 'Point your phone at this QR code'
	String get step3 => 'Point your phone at this QR code';

	/// en: 'Logging in…'
	String get completing => 'Logging in…';

	/// en: 'Retry'
	String get retry => 'Retry';

	/// en: 'Log in with phone number (debug)'
	String get phoneLogin => 'Log in with phone number (debug)';
}

// Path: deviceLink
class Translations$deviceLink$en {
	Translations$deviceLink$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Link a device'
	String get linkDevice => 'Link a device';

	/// en: 'Open Iperon on your computer and point the camera at the QR code'
	String get hint => 'Open Iperon on your computer and point the camera at the QR code';

	/// en: 'Log in on this device?'
	String get confirmTitle => 'Log in on this device?';

	/// en: 'Confirm only if this is your computer and you opened Iperon on it yourself.'
	String get confirmMessage => 'Confirm only if this is your computer and you opened Iperon on it yourself.';

	/// en: 'Log in'
	String get confirm => 'Log in';

	/// en: 'Device linked'
	String get linked => 'Device linked';

	/// en: 'This is not an Iperon login QR code'
	String get invalidCode => 'This is not an Iperon login QR code';

	/// en: 'No camera access. Allow it in settings.'
	String get cameraDenied => 'No camera access. Allow it in settings.';
}

// Path: qrLogin
class Translations$qrLogin$en {
	Translations$qrLogin$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'The QR code has expired — scan a new one on your computer'
	String get expired => 'The QR code has expired — scan a new one on your computer';
}

// Path: auth
class Translations$auth$en {
	Translations$auth$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Account blocked'
	String get accountBlocked => 'Account blocked';
}

// Path: appUpdate
class Translations$appUpdate$en {
	Translations$appUpdate$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Update the app'
	String get title => 'Update the app';

	/// en: 'This version of Iperon is out of date and no longer supported. Install the new one to continue.'
	String get text => 'This version of Iperon is out of date and no longer supported. Install the new one to continue.';

	/// en: 'Update'
	String get button => 'Update';

	/// en: 'Installed {current}, {minimal} or newer is required.'
	String version({required Object current, required Object minimal}) => 'Installed ${current}, ${minimal} or newer is required.';

	/// en: 'Version {version} is available'
	String bannerTitle({required Object version}) => 'Version ${version} is available';

	/// en: 'Install the new version of Iperon with fixes and new features.'
	String get bannerText => 'Install the new version of Iperon with fixes and new features.';

	/// en: 'Downloading the update… {percent}%'
	String downloading({required Object percent}) => 'Downloading the update… ${percent}%';

	/// en: 'Download over mobile data?'
	String get mobileTitle => 'Download over mobile data?';

	/// en: 'The update is about {size} MB. You can wait for Wi-Fi.'
	String mobileText({required Object size}) => 'The update is about ${size} MB. You can wait for Wi-Fi.';

	/// en: 'Download'
	String get mobileDownload => 'Download';

	/// en: 'Allow installing updates'
	String get permissionTitle => 'Allow installing updates';

	/// en: 'To update Iperon right from the app, Android will ask for permission. In settings, turn on «Allow from this source» and come back.'
	String get permissionText => 'To update Iperon right from the app, Android will ask for permission. In settings, turn on «Allow from this source» and come back.';

	/// en: 'Couldn't install the update'
	String get failed => 'Couldn\'t install the update';

	/// en: 'In browser'
	String get openInBrowser => 'In browser';
}

// Path: screenAuthBlocked
class Translations$screenAuthBlocked$en {
	Translations$screenAuthBlocked$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Account blocked'
	String get title => 'Account blocked';

	/// en: 'You can't sign in to this account right now: it has been blocked for violating the Iperon rules.'
	String get text => 'You can\'t sign in to this account right now: it has been blocked for violating the Iperon rules.';

	/// en: 'Reason: {reason}'
	String reason({required Object reason}) => 'Reason: ${reason}';

	/// en: 'The block lasts until {date}.'
	String until({required Object date}) => 'The block lasts until ${date}.';

	/// en: 'The block is permanent.'
	String get forever => 'The block is permanent.';

	/// en: 'If you think this is a mistake, contact support:'
	String get support => 'If you think this is a mistake, contact support:';

	/// en: 'Back'
	String get back => 'Back';

	late final Translations$screenAuthBlocked$reasons$en reasons = Translations$screenAuthBlocked$reasons$en.internal(_root);
}

// Path: report
class Translations$report$en {
	Translations$report$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Report'
	String get title => 'Report';

	/// en: 'What's wrong? Moderators will see the reason and comment; the reported person won't know who reported them.'
	String get question => 'What\'s wrong? Moderators will see the reason and comment; the reported person won\'t know who reported them.';

	/// en: 'Comment (optional)'
	String get comment => 'Comment (optional)';

	/// en: 'Send'
	String get send => 'Send';

	/// en: 'Thank you! Moderators will review the report.'
	String get thanks => 'Thank you! Moderators will review the report.';

	/// en: 'No connection — the report was not sent.'
	String get offline => 'No connection — the report was not sent.';

	/// en: 'Too many reports in a row. Please try later.'
	String get flood => 'Too many reports in a row. Please try later.';

	/// en: 'Could not send the report. Please try again.'
	String get failed => 'Could not send the report. Please try again.';

	late final Translations$report$reasons$en reasons = Translations$report$reasons$en.internal(_root);
}

// Path: accountDeletion
class Translations$accountDeletion$en {
	Translations$accountDeletion$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Account deletion'
	String get title => 'Account deletion';

	/// en: 'Delete account if inactive'
	String get autoDeleteTitle => 'Delete account if inactive';

	/// en: 'Delete account after'
	String get autoDeleteShortTitle => 'Delete account after';

	/// en: 'If you do not open Iperon during the selected period, your account and personal data will be deleted. Messages will remain with your contacts.'
	String get autoDeleteDescription => 'If you do not open Iperon during the selected period, your account and personal data will be deleted. Messages will remain with your contacts.';

	/// en: '{count} months'
	String months({required Object count}) => '${count} months';

	/// en: 'Your account will be deleted after 7 days. You can cancel until deletion starts. Your profile, contacts, settings, cloud password and secret chats will be deleted. Messages in regular chats will remain with your contacts.'
	String get warning => 'Your account will be deleted after 7 days. You can cancel until deletion starts. Your profile, contacts, settings, cloud password and secret chats will be deleted. Messages in regular chats will remain with your contacts.';

	/// en: 'Full phone number'
	String get phonePlaceholder => 'Full phone number';

	/// en: 'Cloud password (if enabled)'
	String get passwordPlaceholder => 'Cloud password (if enabled)';

	/// en: 'Delete my account in 7 days'
	String get confirm => 'Delete my account in 7 days';

	/// en: 'Cancel account deletion'
	String get cancel => 'Cancel account deletion';

	/// en: 'Account deletion is scheduled for {date} ({remaining}).'
	String scheduled({required Object date, required Object remaining}) => 'Account deletion is scheduled for ${date} (${remaining}).';

	/// en: '{parts} left'
	String remaining({required Object parts}) => '${parts} left';

	/// en: '(one) {{n} day} (other) {{n} days}'
	String remainingDays({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} day',
		other: '${n} days',
	);

	/// en: '(one) {{n} hour} (other) {{n} hours}'
	String remainingHours({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} hour',
		other: '${n} hours',
	);

	/// en: '(one) {{n} minute} (other) {{n} minutes}'
	String remainingMinutes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} minute',
		other: '${n} minutes',
	);

	/// en: 'Could not complete the operation. Check the network and cloud password.'
	String get requestError => 'Could not complete the operation. Check the network and cloud password.';

	/// en: 'Keep account'
	String get keep => 'Keep account';

	/// en: 'Your account is scheduled for deletion on {date}. You can cancel until deletion starts.'
	String scheduledNotice({required Object date}) => 'Your account is scheduled for deletion on ${date}. You can cancel until deletion starts.';

	/// en: 'Account deletion has been cancelled.'
	String get cancelledNotice => 'Account deletion has been cancelled.';

	/// en: 'Your account will be deleted due to inactivity on {date}.'
	String autoWarningNotice({required Object date}) => 'Your account will be deleted due to inactivity on ${date}.';

	/// en: 'Account auto-deletion has been moved to {date}.'
	String autoExtendedNotice({required Object date}) => 'Account auto-deletion has been moved to ${date}.';

	/// en: 'Deleted account'
	String get deletedAccount => 'Deleted account';
}

// Path: screenChats.videoMessageShape
class Translations$screenChats$videoMessageShape$en {
	Translations$screenChats$videoMessageShape$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Circle'
	String get circle => 'Circle';

	/// en: 'Square'
	String get roundedSquare => 'Square';

	/// en: 'Star'
	String get star => 'Star';

	/// en: 'Christmas tree (maybe)'
	String get poop => 'Christmas tree (maybe)';

	/// en: 'Heart'
	String get heart => 'Heart';
}

// Path: screenChat.textMenu
class Translations$screenChat$textMenu$en {
	Translations$screenChat$textMenu$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Look Up “{text}”'
	String lookUp({required Object text}) => 'Look Up “${text}”';

	/// en: 'Search with Google'
	String get searchGoogle => 'Search with Google';

	/// en: 'Cut'
	String get cut => 'Cut';

	/// en: 'Copy'
	String get copy => 'Copy';

	/// en: 'Paste'
	String get paste => 'Paste';

	/// en: 'Share'
	String get share => 'Share';

	/// en: 'Spelling and Grammar'
	String get spelling => 'Spelling and Grammar';

	/// en: 'Check Document Now'
	String get checkNow => 'Check Document Now';

	/// en: 'Learn Spelling'
	String get learnSpelling => 'Learn Spelling';

	/// en: 'Ignore Spelling'
	String get ignoreSpelling => 'Ignore Spelling';

	/// en: 'No Guesses Found'
	String get noGuesses => 'No Guesses Found';

	/// en: 'Transformations'
	String get transformations => 'Transformations';

	/// en: 'Make Upper Case'
	String get upper => 'Make Upper Case';

	/// en: 'Make Lower Case'
	String get lower => 'Make Lower Case';

	/// en: 'Capitalize'
	String get capitalize => 'Capitalize';

	/// en: 'Speech'
	String get speech => 'Speech';

	/// en: 'Start Speaking'
	String get startSpeaking => 'Start Speaking';

	/// en: 'Stop Speaking'
	String get stopSpeaking => 'Stop Speaking';
}

// Path: screenTickets.wait
class Translations$screenTickets$wait$en {
	Translations$screenTickets$wait$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: '(one) {{n} hour} (other) {{n} hours}'
	String hours({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} hour',
		other: '${n} hours',
	);

	/// en: '(one) {{n} minute} (other) {{n} minutes}'
	String minutes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} minute',
		other: '${n} minutes',
	);

	/// en: '(one) {{n} second} (other) {{n} seconds}'
	String seconds({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} second',
		other: '${n} seconds',
	);
}

// Path: screenTickets.create
class Translations$screenTickets$create$en {
	Translations$screenTickets$create$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'New ticket'
	String get title => 'New ticket';

	/// en: 'Category'
	String get category => 'Category';

	/// en: 'Subject'
	String get subject => 'Subject';

	/// en: 'In short: what happened'
	String get subjectPlaceholder => 'In short: what happened';

	/// en: 'Description'
	String get description => 'Description';

	/// en: 'What you did, what you expected and what happened'
	String get descriptionPlaceholder => 'What you did, what you expected and what happened';

	/// en: 'Attachments'
	String get attachments => 'Attachments';

	/// en: 'Up to {count} files of {size} MB each — screenshots, photos or any file.'
	String attachmentsHint({required Object count, required Object size}) => 'Up to ${count} files of ${size} MB each — screenshots, photos or any file.';

	/// en: 'Add file'
	String get addAttachment => 'Add file';

	/// en: 'Remove file'
	String get removeAttachment => 'Remove file';

	/// en: 'Device info is sent automatically: {device}, {os}, Iperon {version} ({build}).'
	String deviceCaption({required Object device, required Object os, required Object version, required Object build}) => 'Device info is sent automatically: ${device}, ${os}, Iperon ${version} (${build}).';

	/// en: 'Submit ticket'
	String get send => 'Submit ticket';

	/// en: 'Sending… {percent}%'
	String sending({required Object percent}) => 'Sending… ${percent}%';
}

// Path: screenTickets.card
class Translations$screenTickets$card$en {
	Translations$screenTickets$card$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Number'
	String get number => 'Number';

	/// en: 'Copy ticket number'
	String get copyNumber => 'Copy ticket number';

	/// en: 'Ticket number copied'
	String get numberCopied => 'Ticket number copied';

	/// en: 'Created {date}'
	String created({required Object date}) => 'Created ${date}';

	/// en: 'Category'
	String get category => 'Category';

	/// en: 'Description'
	String get description => 'Description';

	/// en: 'Attachments'
	String get attachments => 'Attachments';

	/// en: 'Open'
	String get openFile => 'Open';

	/// en: 'Downloading…'
	String get downloading => 'Downloading…';

	/// en: 'Device info'
	String get device => 'Device info';

	/// en: '{kind}, {os}, Iperon {app}'
	String deviceValue({required Object kind, required Object os, required Object app}) => '${kind}, ${os}, Iperon ${app}';

	/// en: 'Phone'
	String get devicePhone => 'Phone';

	/// en: 'Tablet'
	String get deviceTablet => 'Tablet';

	/// en: 'Computer'
	String get deviceComputer => 'Computer';

	/// en: 'Model'
	String get deviceModel => 'Model';

	/// en: 'System'
	String get deviceSystem => 'System';

	/// en: 'App'
	String get deviceApp => 'App';

	/// en: 'Language'
	String get deviceLocale => 'Language';

	/// en: 'Emulator (not a physical device)'
	String get deviceEmulator => 'Emulator (not a physical device)';

	/// en: 'Fixed in version {version}'
	String fixedIn({required Object version}) => 'Fixed in version ${version}';

	/// en: 'Iperon Support'
	String get support => 'Iperon Support';

	/// en: 'You'
	String get you => 'You';

	/// en: 'Status changed to “{status}”'
	String statusChanged({required Object status}) => 'Status changed to “${status}”';

	/// en: 'Message to support'
	String get inputPlaceholder => 'Message to support';

	/// en: 'Send'
	String get send => 'Send';

	/// en: 'The ticket is closed. Support won't reply to it anymore — open a new one if needed.'
	String get finishedNote => 'The ticket is closed. Support won\'t reply to it anymore — open a new one if needed.';

	/// en: 'Close ticket'
	String get closeTicket => 'Close ticket';

	/// en: 'Close the ticket?'
	String get closeTitle => 'Close the ticket?';

	/// en: 'Support won't reply to this ticket anymore. This can't be undone.'
	String get closeMessage => 'Support won\'t reply to this ticket anymore. This can\'t be undone.';
}

// Path: screenTickets.error
class Translations$screenTickets$error$en {
	Translations$screenTickets$error$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Add a subject — up to {count} characters.'
	String subject({required Object count}) => 'Add a subject — up to ${count} characters.';

	/// en: 'Add a description — up to {count} characters.'
	String description({required Object count}) => 'Add a description — up to ${count} characters.';

	/// en: 'The message is too long — up to {count} characters.'
	String commentTooLong({required Object count}) => 'The message is too long — up to ${count} characters.';

	/// en: 'You can attach no more than {count} files.'
	String tooManyFiles({required Object count}) => 'You can attach no more than ${count} files.';

	/// en: 'A file over {size} MB can't be attached.'
	String fileTooLarge({required Object size}) => 'A file over ${size} MB can\'t be attached.';

	/// en: 'The file didn't upload. Check your connection and try again.'
	String get upload => 'The file didn\'t upload. Check your connection and try again.';

	/// en: 'The server didn't accept the ticket files. Please try again.'
	String get attachment => 'The server didn\'t accept the ticket files. Please try again.';

	/// en: 'The ticket is already closed — you can't message support about it.'
	String get closed => 'The ticket is already closed — you can\'t message support about it.';

	/// en: 'You have too many open tickets. Wait for a support reply or close the extra ones.'
	String get limit => 'You have too many open tickets. Wait for a support reply or close the extra ones.';

	/// en: 'The server rejected the ticket. Check the subject, description and attachments.'
	String get invalid => 'The server rejected the ticket. Check the subject, description and attachments.';

	/// en: 'Ticket not found.'
	String get notFound => 'Ticket not found.';

	/// en: 'Support tickets are temporarily disabled.'
	String get disabled => 'Support tickets are temporarily disabled.';

	/// en: 'Too many actions in a row. Try again in {time}.'
	String flood({required Object time}) => 'Too many actions in a row. Try again in ${time}.';

	/// en: 'Something went wrong. Please try again.'
	String get unknown => 'Something went wrong. Please try again.';

	/// en: 'The file didn't download. Check your connection and try again.'
	String get download => 'The file didn\'t download. Check your connection and try again.';
}

// Path: screenAuthBlocked.reasons
class Translations$screenAuthBlocked$reasons$en {
	Translations$screenAuthBlocked$reasons$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'spam'
	String get spam => 'spam';

	/// en: 'fraud'
	String get fraud => 'fraud';

	/// en: 'abuse and threats'
	String get abuse => 'abuse and threats';

	/// en: 'illegal content'
	String get illegal => 'illegal content';

	/// en: 'rules violation'
	String get rules => 'rules violation';
}

// Path: report.reasons
class Translations$report$reasons$en {
	Translations$report$reasons$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Spam'
	String get spam => 'Spam';

	/// en: 'Violence and threats'
	String get violence => 'Violence and threats';

	/// en: 'Pornography'
	String get pornography => 'Pornography';

	/// en: 'Child abuse'
	String get childAbuse => 'Child abuse';

	/// en: 'Drugs'
	String get drugs => 'Drugs';

	/// en: 'Someone else's personal data'
	String get personalData => 'Someone else\'s personal data';

	/// en: 'Fake or impersonation'
	String get fake => 'Fake or impersonation';

	/// en: 'Copyright infringement'
	String get copyright => 'Copyright infringement';

	/// en: 'Other'
	String get other => 'Other';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'common.mobilePhone' => 'Mobile phone number',
			'common.kContinue' => 'Continue',
			'common.ok' => 'OK',
			'common.cancel' => 'Cancel',
			'common.notNow' => 'Not now',
			'common.back' => 'Back',
			'common.save' => 'Save',
			'common.online' => 'Online',
			'common.done' => 'Done',
			'common.close' => 'Close',
			'common.error' => 'Error',
			'common.noConnectionTitle' => 'No internet connection',
			'common.noConnectionMessage' => 'Check your connection and try again.',
			'common.biometricAuthenticateReason' => 'Authenticate to unlock',
			'common.biometricPleaseEnterPasscode' => 'Please enter passcode',
			'common.edit' => 'Edit',
			'common.retry' => 'Try again',
			'componentsConnectionTitle.waitingForNetwork' => 'Waiting for network',
			'componentsConnectionTitle.connecting' => 'Connecting',
			'componentsConnectionTitle.updating' => 'Updating',
			'componentsCamera.unavailable' => 'Camera unavailable',
			'componentsCamera.accessDenied' => 'No access to camera',
			'componentsCamera.openSettings' => 'Open settings',
			'componentsCamera.photo' => 'Photo',
			'componentsCamera.video' => 'Video',
			'screenHome.contacts' => 'Contacts',
			'screenHome.calls' => 'Calls',
			'screenHome.chats' => _root.screenChats.chats,
			'screenHome.settings' => _root.screenSettings.settings,
			'split.selectChat' => 'Select a chat to start messaging',
			'split.selectContact' => 'Select a contact',
			'split.selectCall' => 'Select a call',
			'split.selectSection' => 'Select a settings section',
			'screenChats.chats' => 'Chats',
			'screenChats.notificationPermissionTitle' => 'Turn on notifications',
			'screenChats.notificationPermissionMessage' => 'Allow notifications to hear about new messages and contacts even when Iperon is in the background.',
			'screenChats.allowAccess' => 'Allow',
			'screenChats.allFolder' => 'All chats',
			'screenChats.search' => 'Search',
			'screenChats.empty' => 'No chats yet',
			'screenChats.emptyFolder' => 'No chats in this folder yet',
			'screenChats.emptyArchive' => 'Archive is empty',
			'screenChats.archive' => 'Archive',
			'screenChats.savedMessages' => 'Saved Messages',
			'screenChats.savedMessagesEmpty' => 'Your saved messages',
			'screenChats.draft' => 'Draft:',
			'screenChats.typing' => 'typing…',
			'screenChats.typingName' => ({required Object name}) => '${name} is typing…',
			'screenChats.recordingVoice' => 'recording audio…',
			'screenChats.recordingVoiceName' => ({required Object name}) => '${name} is recording audio…',
			'screenChats.recordingVideo' => 'recording a video message…',
			'screenChats.recordingVideoName' => ({required Object name}) => '${name} is recording a video message…',
			'screenChats.sendingPhoto' => 'sending a photo…',
			'screenChats.sendingPhotoName' => ({required Object name}) => '${name} is sending a photo…',
			'screenChats.sendingVideo' => 'sending a video…',
			'screenChats.sendingVideoName' => ({required Object name}) => '${name} is sending a video…',
			'screenChats.sendingFile' => 'sending a file…',
			'screenChats.sendingFileName' => ({required Object name}) => '${name} is sending a file…',
			'screenChats.typingTwo' => ({required Object first, required Object second}) => '${first} and ${second} are typing…',
			'screenChats.typingMany' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} person is typing…', other: '${n} people are typing…', ), 
			'screenChats.photo' => 'Photo',
			'screenChats.video' => 'Video',
			'screenChats.file' => 'File',
			'screenChats.voice' => 'Voice message',
			'screenChats.videoMessage' => 'Video message',
			'screenChats.videoMessageShape.circle' => 'Circle',
			'screenChats.videoMessageShape.roundedSquare' => 'Square',
			'screenChats.videoMessageShape.star' => 'Star',
			'screenChats.videoMessageShape.poop' => 'Christmas tree (maybe)',
			'screenChats.videoMessageShape.heart' => 'Heart',
			'screenChats.pin' => 'Pin',
			'screenChats.unpin' => 'Unpin',
			'screenChats.pinnedLimitTitle' => 'Too many pinned chats',
			'screenChats.pinnedLimitMessage' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'You can pin up to ${n} chat. Unpin one of your pinned chats to pin this one.', other: 'You can pin up to ${n} chats. Unpin one of your pinned chats to pin this one.', ), 
			'screenChats.markRead' => 'Mark as read',
			'screenChats.markUnread' => 'Mark as unread',
			'screenChats.mute' => 'Mute',
			'screenChats.unmute' => 'Unmute',
			'screenChats.muteTitle' => 'Mute Notifications',
			'screenChats.muteHour' => 'For 1 Hour',
			'screenChats.mute8Hours' => 'For 8 Hours',
			'screenChats.mute2Days' => 'For 2 Days',
			'screenChats.muteForever' => 'Forever',
			'screenChats.mutedUntil' => ({required Object time}) => 'until ${time}',
			'screenChats.toArchive' => 'Archive',
			'screenChats.fromArchive' => 'Unarchive',
			'screenChats.delete' => 'Delete',
			'screenChats.swipeRead' => 'Read',
			'screenChats.swipeUnread' => 'Unread',
			'screenChats.swipeMute' => 'Mute',
			'screenChats.swipeUnmute' => 'Unmute',
			'screenChats.swipeArchive' => 'Archive',
			'screenChats.swipeUnarchive' => 'Unarchive',
			'screenChats.deleteChatTitle' => 'Delete chat?',
			'screenChats.deleteChatMessage' => ({required Object title}) => 'Chat "${title}" will be removed from the list.',
			'screenChats.deleteChat' => 'Delete chat',
			'screenChats.scopeMe' => 'For me',
			'screenChats.scopeBoth' => 'For me and the other person',
			'screenChats.readAll' => 'Read all',
			'screenChats.readReactions' => 'Read reactions',
			'screenChats.deleteFolder' => 'Delete folder',
			'screenChats.deleteFolderTitle' => ({required Object title}) => 'Delete folder "${title}"?',
			'screenChats.deleteFolderMessage' => 'Chats in the folder are not deleted.',
			'screenChats.editFolder' => 'Edit folder',
			'screenChats.editFolders' => 'Edit folders',
			'screenChats.reorderFolders' => 'Reorder',
			'screenChats.replies' => 'Replies',
			'screenChats.repliesEmpty' => 'Replies to your comments and mentions of you in channel post comments will appear here.',
			'screenChats.repliesInComments' => ({required Object title}) => 'in comments to ${title}',
			'screenChats.repliesInCommentsUnknown' => 'in comments',
			'screenChatFolders.folders' => 'Folders',
			'screenChatFolders.intro' => 'Create folders for different groups of chats and quickly switch between them by swiping the list.',
			'screenChatFolders.myFolders' => 'My folders',
			'screenChatFolders.createFolder' => 'Create folder',
			'screenChatFolders.allChatsSubtitle' => 'All your chats',
			'screenChatFolders.reorderFooter' => ({required Object n}) => 'Drag a folder by ≡ to change the order. You can have up to ${n} folders including "All chats".',
			'screenChatFolders.limitReached' => ({required Object n}) => 'You have reached the limit of ${n} folders, including "All chats". Delete one to add a new one.',
			'screenChatFolders.recommended' => 'Recommended folders',
			'screenChatFolders.add' => 'Add',
			'screenChatFolders.chatsCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} chat', other: '${n} chats', ), 
			'screenChatFolders.noChats' => 'No chats',
			'screenChatFolders.presetUnread' => 'Unread',
			'screenChatFolders.presetUnreadAbout' => 'New messages from all chats',
			'screenChatFolders.presetPersonal' => 'Personal',
			'screenChatFolders.presetPersonalAbout' => 'Only messages from personal chats',
			'screenChatFolders.presetGroups' => 'Groups',
			'screenChatFolders.presetGroupsAbout' => 'Only messages from groups',
			'screenChatFolders.presetChannels' => 'Channels',
			'screenChatFolders.presetChannelsAbout' => 'Only messages from channels',
			'screenChatFolders.newFolder' => 'New folder',
			'screenChatFolders.editFolder' => 'Edit folder',
			'screenChatFolders.create' => 'Create',
			'screenChatFolders.name' => 'Folder name',
			'screenChatFolders.included' => 'Included chats',
			'screenChatFolders.includedFooter' => 'Choose chats and types of chats that will appear in this folder.',
			'screenChatFolders.addChats' => 'Add chats',
			'screenChatFolders.excluded' => 'Excluded chats',
			'screenChatFolders.excludedFooter' => 'Choose chats and types of chats that will never appear in this folder.',
			'screenChatFolders.excludeChats' => 'Exclude chats',
			'screenChatFolders.deleteFolder' => 'Delete folder',
			'screenChatFolders.chatTypes' => 'Chat types',
			'screenChatFolders.chats' => 'Chats',
			'screenChatFolders.contacts' => 'Contacts',
			'screenChatFolders.nonContacts' => 'Non-contacts',
			'screenChatFolders.groups' => 'Groups',
			'screenChatFolders.channels' => 'Channels',
			'screenChatFolders.communities' => 'Communities',
			'screenChatFolders.muted' => 'Muted',
			'screenChatFolders.read' => 'Read',
			'screenChatFolders.search' => 'Search',
			'screenChatFolders.nothingFound' => 'No chats found',
			'screenChatFolders.selected' => ({required Object n}) => 'Selected: ${n}',
			'screenChatFolders.nameRequired' => 'Enter a folder name.',
			'screenChatFolders.chatsRequired' => 'Add at least one chat or chat type to the folder.',
			'screenChatFolders.discardTitle' => 'Discard changes?',
			'screenChatFolders.discardMessage' => 'Your changes to the folder will be lost.',
			'screenChatFolders.discard' => 'Discard',
			'screenNewChat.title' => 'New Message',
			'screenNewChat.search' => 'Search',
			'screenNewChat.newGroup' => 'New Group',
			'screenNewChat.newChannel' => 'New Channel',
			'screenNewChat.newCommunity' => 'New Community',
			'screenNewChat.contacts' => 'Contacts',
			'screenNewChat.noContacts' => 'No contacts found',
			'screenNewChat.globalSearch' => 'Global search',
			'screenNewChat.globalSearchEmpty' => 'No one found',
			'screenNewChat.globalSearchOffline' => 'No connection — searching by @username and phone number is unavailable right now.',
			'screenNewChat.globalSearchFlood' => 'Too many requests. Try again later.',
			'screenNewChat.globalSearchGroups' => 'Groups',
			'screenNewChat.addMembers' => 'Add Members',
			'screenNewChat.next' => 'Next',
			'screenNewChat.selected' => ({required Object n}) => 'Selected: ${n}',
			'screenNewChat.noMembersHint' => 'You can create a group without members and invite them later.',
			'screenNewChat.addSubscribers' => 'Add subscribers',
			'screenNewChat.noSubscribersHint' => 'You can create the channel without subscribers and invite them later with a link.',
			'screenNewChat.groupTitle' => 'New Group',
			'screenNewChat.channelTitle' => 'New Channel',
			'screenNewChat.communityTitle' => 'New Community',
			'screenNewChat.create' => 'Create',
			'screenNewChat.groupName' => 'Group Name',
			'screenNewChat.channelName' => 'Channel Name',
			'screenNewChat.communityName' => 'Community Name',
			'screenNewChat.description' => 'Description',
			'screenNewChat.descriptionHint' => 'Optional',
			'screenNewChat.channelDescriptionFooter' => 'Tell subscribers what the channel is about.',
			'screenNewChat.groupDescriptionFooter' => 'Tell members what the group is about.',
			'screenNewChat.communityDescriptionFooter' => 'Tell people about your organization: what you do, address, opening hours. The community will have an announcements channel and topic groups.',
			'screenNewChat.members' => 'Members',
			'screenNewChat.setPhoto' => 'Set Photo',
			'screenNewChat.changePhoto' => 'Change Photo',
			'screenNewChat.removePhoto' => 'Remove Photo',
			'screenNewChat.cover' => 'Cover',
			'screenNewChat.setCover' => 'Choose Cover',
			'screenNewChat.changeCover' => 'Change Cover',
			'screenNewChat.removeCover' => 'Remove Cover',
			'screenNewChat.coverFooter' => 'The header background of the community page — e.g. a photo of your venue or storefront.',
			'screenNewChat.contactsHeader' => 'Contacts',
			'screenNewChat.phone' => 'Phone',
			'screenNewChat.address' => 'Address',
			'screenNewChat.latitude' => 'Latitude',
			'screenNewChat.latitudeHint' => '55.650088',
			'screenNewChat.longitude' => 'Longitude',
			'screenNewChat.longitudeHint' => '37.606609',
			'screenNewChat.coordinatesFooter' => 'Latitude and longitude are used to build a route in Yandex Maps and 2GIS. You can copy them in a maps app by holding the point.',
			'screenNewChat.coordinatesInvalid' => 'Enter both coordinates as numbers: latitude from −90 to 90, longitude from −180 to 180.',
			'screenNewChat.editPhoto' => 'Edit Photo',
			'screenNewChat.type' => 'Type',
			'screenNewChat.typePublic' => 'Public',
			'screenNewChat.typePrivate' => 'Private',
			'screenNewChat.channelPublicFooter' => 'Anyone can find a public channel in search and subscribe.',
			'screenNewChat.channelPrivateFooter' => 'Private channels can only be joined via an invite link.',
			'screenNewChat.groupPublicFooter' => 'Anyone can find a public group by its link and join it.',
			'screenNewChat.groupPrivateFooter' => 'Private groups can only be joined via an invite link.',
			'screenNewChat.communityPublicFooter' => 'Anyone can find a public community in search and join it.',
			'screenNewChat.communityPrivateFooter' => 'Private communities can only be joined via an invite link.',
			'screenNewChat.link' => 'Link',
			'screenNewChat.usernameHint' => 'name',
			'screenNewChat.usernameChecking' => 'Checking…',
			'screenNewChat.usernameAvailable' => 'This link is available.',
			'screenNewChat.usernameTaken' => 'This link is already taken.',
			'screenNewChat.usernameCheckFailed' => 'Couldn\'t check the link — no connection.',
			'screenNewChat.usernameInvalid' => '5–24 characters: Latin letters a–z, digits and _.',
			'screenNewChat.usernameEmpty' => 'Pick a link people will use to find it.',
			'screenNewChat.inviteLink' => 'Invite Link',
			'screenNewChat.inviteLinkFooter' => 'Anyone with this link can join. Tap to copy.',
			'screenNewChat.inviteLinkLater' => 'The invite link will appear once you save.',
			'screenNewChat.copied' => 'Link copied',
			'screenNewChat.commentsSwitch' => 'Comments',
			'screenNewChat.commentsFooter' => 'Subscribers can discuss each post in its comments.',
			'screenNewChat.commentsLimit' => 'Comment Period',
			'screenNewChat.commentsLimitFooter' => 'How long after publishing a post can be commented on — after that, comments are read-only. Applies to new posts.',
			'screenNewChat.commentsLimitOff' => 'No Limit',
			'screenNewChat.commentsLimitHours' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} hour', other: '${n} hours', ), 
			'screenNewChat.commentsLimitDays' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} day', other: '${n} days', ), 
			'screenNewChat.commentsLimitWeek' => '1 week',
			'screenNewChat.commentsLimitMonth' => '1 month',
			'screenNewChat.commentsLimitYear' => '1 year',
			'screenNewChat.commentsWho' => 'Who Can Comment',
			'screenNewChat.commentsWhoAll' => 'Everyone',
			'screenNewChat.commentsWhoSubscribers' => 'Subscribers',
			'screenNewChat.commentsMinSubscription' => 'Subscribed For At Least',
			'screenNewChat.commentsWhoFooter' => 'Non-subscribers can read comments but not write them. The subscription period protects against spam: a new subscriber can comment once the chosen time has passed.',
			'screenNewChat.newcomerMedia' => 'No Links or Media from Newcomers',
			'screenNewChat.newcomerMediaOff' => 'Off',
			'screenNewChat.newcomerMediaFooterGroup' => 'Members who joined less than the chosen time ago can send only text — no links, photos, videos, files, voice messages or polls — so spam bots can\'t advertise right away. Admins are not affected.',
			'screenNewChat.newcomerMediaFooterChannel' => 'Newcomers — non-subscribers or those who subscribed less than the chosen time ago — can comment with text only, no links, photos, videos, files, voice messages or polls.',
			'screenNewChat.signSwitch' => 'Sign Messages',
			'screenNewChat.signFooter' => 'With signatures, posts show the name of the admin who published them.',
			'screenNewChat.hideMembers' => 'Hide Members',
			'screenNewChat.hideSubscribers' => 'Hide Subscribers',
			'screenNewChat.hideMembersFooter' => 'Only admins will see the list.',
			'screenNewChat.noForwards' => 'Restrict Saving Content',
			'screenNewChat.noForwardsFooterGroup' => 'Members won\'t be able to forward messages from this group, copy text, save media or take screenshots.',
			'screenNewChat.noForwardsFooterChannel' => 'Subscribers won\'t be able to forward messages from this channel, copy text, save media or take screenshots.',
			'screenNewChat.historyHidden' => 'Hide History',
			'screenNewChat.historyHiddenFooter' => 'New members won\'t see messages sent before they joined.',
			'screenNewChat.historyShownFooter' => 'New members will see the whole message history.',
			'screenNewChat.joinHeader' => 'Joining',
			'screenNewChat.joinOpen' => 'Open',
			'screenNewChat.joinLink' => 'By Invite Link',
			'screenNewChat.joinRequest' => 'By Request',
			'screenNewChat.joinAdmins' => 'Added by Admins',
			'screenNewChat.joinOpenFooter' => 'Anyone can find it in search and join.',
			'screenNewChat.joinLinkFooter' => 'Only people with the invite link can join.',
			'screenNewChat.joinRequestFooter' => 'People with the invite link send a request; they join after an admin approves it.',
			'screenNewChat.joinAdminsFooter' => 'Nobody can join on their own — admins add members or invite them with links.',
			'screenNewChat.defaultRoleHeader' => 'New Members',
			'screenNewChat.roleReader' => 'Read Only',
			'screenNewChat.roleWriter' => 'Can Send Messages',
			'screenNewChat.roleReaderFooter' => 'New members can read but not send messages.',
			'screenNewChat.roleWriterFooter' => 'New members can read and send messages.',
			'screenNewChat.topicJoinOpen' => 'In One Tap',
			'screenNewChat.topicJoinRequest' => 'By Request',
			'screenNewChat.topicJoinOpenFooter' => 'Any community member can join in one tap.',
			'screenNewChat.topicJoinRequestFooter' => 'Closed topic: community members send a request and join once an admin approves it.',
			'screenNewChat.topicJoinHidden' => 'Hidden',
			'screenNewChat.topicJoinHiddenFooter' => 'Only its members and community admins can see the group. Members can\'t join on their own — admins add them.',
			'screenChatInvites.inviteLinks' => 'Invite Links',
			'screenChatInvites.joinRequests' => 'Join Requests',
			'screenChatInvites.primaryLink' => 'Primary Link',
			'screenChatInvites.publicLink' => 'Public Link',
			'screenChatInvites.publicLinkFooter' => 'The public link is changed in Edit. Additional links below work as invitations.',
			'screenChatInvites.primaryFooter' => 'Anyone with the link can join.',
			'screenChatInvites.primaryFooterChannel' => 'Anyone with the link can subscribe.',
			'screenChatInvites.primaryFooterRequest' => 'People with the link send a join request that an admin approves.',
			'screenChatInvites.adminsOnlyNote' => 'Members are currently added by admins only — directly or with the links below; members can\'t invite. Change the joining method in Edit.',
			'screenChatInvites.copy' => 'Copy',
			'screenChatInvites.share' => 'Share',
			'screenChatInvites.replace' => 'Replace Link',
			'screenChatInvites.replaceTitle' => 'Replace the link?',
			'screenChatInvites.replaceMessage' => 'The current link will stop working, and a new one will be created.',
			'screenChatInvites.copied' => 'Link copied',
			'screenChatInvites.createLink' => 'Create a New Link',
			'screenChatInvites.additionalHeader' => 'Additional Links',
			'screenChatInvites.additionalFooter' => 'Create links with an expiry date, a member limit or admin approval.',
			'screenChatInvites.revokedHeader' => 'Revoked Links',
			'screenChatInvites.deleteAllRevoked' => 'Delete All Revoked Links',
			'screenChatInvites.joined' => ({required Object n}) => 'Joined: ${n}',
			'screenChatInvites.left' => ({required Object n}) => '${n} left',
			'screenChatInvites.until' => ({required Object date}) => 'until ${date}',
			'screenChatInvites.expired' => 'expired',
			'screenChatInvites.exhausted' => 'limit reached',
			'screenChatInvites.approval' => 'by request',
			'screenChatInvites.edit' => 'Edit',
			'screenChatInvites.revoke' => 'Revoke',
			'screenChatInvites.revokeTitle' => 'Revoke the link?',
			'screenChatInvites.revokeMessage' => 'Nobody will be able to join via this link.',
			'screenChatInvites.delete' => 'Delete',
			'screenChatInvites.newLink' => 'New Link',
			'screenChatInvites.editLink' => 'Edit Link',
			'screenChatInvites.create' => 'Create',
			'screenChatInvites.name' => 'Link Name',
			'screenChatInvites.nameHint' => 'Optional',
			'screenChatInvites.nameFooter' => 'Only admins see the link name.',
			'screenChatInvites.approvalTitle' => 'Request Admin Approval',
			'screenChatInvites.approvalFooter' => 'People who follow the link send a request; an admin approves or declines it.',
			'screenChatInvites.expireHeader' => 'Expires',
			'screenChatInvites.expireNever' => 'Never',
			'screenChatInvites.expireHour' => 'In 1 hour',
			'screenChatInvites.expireDay' => 'In 1 day',
			'screenChatInvites.expireWeek' => 'In 1 week',
			'screenChatInvites.expireCurrent' => ({required Object date}) => 'Until ${date}',
			'screenChatInvites.limitHeader' => 'Member Limit',
			'screenChatInvites.limitNone' => 'No limit',
			'screenChatInvites.limitFooter' => 'How many people can join via this link.',
			'screenChatInvites.requestsEmpty' => 'No join requests',
			'screenChatInvites.requestsEmptyHint' => 'When someone asks to join, the request will appear here.',
			'screenChatInvites.requestsFailed' => 'Couldn\'t load requests',
			'screenChatInvites.requestsFailedHint' => 'Check your connection and try again.',
			'screenChatInvites.retry' => 'Retry',
			'screenChatInvites.deleteAllRevokedHint' => 'All revoked links are deleted at once.',
			'screenChatInvites.approve' => 'Accept',
			'screenChatInvites.decline' => 'Decline',
			'screenChatInvites.approveAll' => 'Accept All',
			'screenChatInvites.declineAll' => 'Decline All',
			'screenChatInvites.all' => 'All',
			'screenChatInvites.viaLink' => ({required Object title}) => 'via “${title}”',
			'screenChatInvites.requestsOffHint' => 'Requests come when joining is set to “By Request” or via links with admin approval.',
			'screenChatAdmins.admins' => 'Administrators',
			'screenChatAdmins.addAdmin' => 'Add Admin',
			'screenChatAdmins.adminsFooter' => 'Admins help manage the chat. Each admin\'s rights are set separately.',
			'screenChatAdmins.adminsFooterOfCommunity' => 'Community admins are also admins in all its groups and channels, with the same rights.',
			'screenChatAdmins.addModerator' => 'Add Moderator',
			'screenChatAdmins.promoteModerator' => 'Make Moderator',
			'screenChatAdmins.moderatorRights' => 'Moderator Rights',
			'screenChatAdmins.newModerator' => 'New Moderator',
			'screenChatAdmins.moderatorRankHint' => 'moderator',
			'screenChatAdmins.moderatorRightsFooter' => 'A moderator manages only this chat: they can restrict or remove members, but only community admins can ban from the community and appoint moderators.',
			'screenChatAdmins.dismissModerator' => 'Dismiss Moderator',
			'screenChatAdmins.dismissModeratorTitle' => ({required Object name}) => 'Dismiss ${name} as moderator?',
			'screenChatAdmins.dismissModeratorMessage' => 'They will stay in the chat without moderator rights.',
			'screenChatAdmins.adminsFooterCommunity' => 'The community owner and admins manage all its chats — their rights are changed in the community. Here you can appoint moderators of this chat only.',
			'screenChatAdmins.promote' => 'Make Admin',
			'screenChatAdmins.adminRights' => 'Admin Rights',
			'screenChatAdmins.newAdmin' => 'New Admin',
			'screenChatAdmins.rightsHeader' => 'What can this admin do?',
			'screenChatAdmins.rightsFooterLimited' => 'You can only grant the rights you have yourself.',
			'screenChatAdmins.changeInfo' => 'Change Info and Settings',
			'screenChatAdmins.postMessages' => 'Post Messages',
			'screenChatAdmins.editMessages' => 'Edit Others\' Posts',
			'screenChatAdmins.deleteMessages' => 'Delete Others\' Messages',
			'screenChatAdmins.banUsers' => 'Ban Users',
			'screenChatAdmins.inviteUsers' => 'Invite Users via Link',
			'screenChatAdmins.pinMessages' => 'Pin Messages',
			'screenChatAdmins.manageCalls' => 'Manage Voice Chats',
			'screenChatAdmins.anonymous' => 'Remain Anonymous',
			'screenChatAdmins.addAdmins' => 'Add New Admins',
			'screenChatAdmins.anonymousFooter' => 'An anonymous admin\'s messages are signed with the group name.',
			'screenChatAdmins.rankHeader' => 'Custom Title',
			'screenChatAdmins.rankHint' => 'admin',
			'screenChatAdmins.rankFooter' => 'Shown instead of “admin” in the member list and next to the name in messages.',
			'screenChatAdmins.ownRankTitle' => 'Your Title',
			'screenChatAdmins.ownRankMessage' => 'Shown instead of “owner” in the member list and next to your name in messages. Empty — “owner”.',
			'screenChatAdmins.ownRankHint' => 'owner',
			'screenChatAdmins.dismiss' => 'Dismiss Admin',
			'screenChatAdmins.dismissTitle' => ({required Object name}) => 'Dismiss ${name}?',
			'screenChatAdmins.dismissMessage' => 'They will stay in the chat without admin rights.',
			'screenChatAdmins.transfer' => 'Transfer Ownership',
			'screenChatAdmins.transferTitle' => ({required Object name}) => 'Transfer ownership to ${name}?',
			'screenChatAdmins.transferMessage' => ({required Object name}) => '${name} will become the owner and you will remain an admin with all rights. Only the new owner can undo this.',
			'screenChatAdmins.transferPasswordTitle' => 'Cloud password',
			'screenChatAdmins.transferPasswordMessage' => 'Enter your cloud password to transfer ownership.',
			'screenChatAdmins.passwordHint' => 'Password',
			'screenChatAdmins.cloudPasswordRequiredTitle' => 'Cloud password required',
			'screenChatAdmins.cloudPasswordRequiredMessage' => 'Ownership can only be transferred with a cloud password. Turn it on in privacy settings first.',
			'screenChatAdmins.cloudPasswordSetup' => 'Turn on',
			'screenChatAdmins.pickMember' => 'Choose a Member',
			'screenChatAdmins.noCandidates' => 'Nobody to promote — everyone is already an admin.',
			'screenPoll.newPoll' => 'New Poll',
			'screenPoll.question' => 'Question',
			'screenPoll.questionHint' => 'Ask a question',
			'screenPoll.options' => 'Answer Options',
			'screenPoll.optionHint' => 'Option',
			'screenPoll.addOption' => 'Add an Option',
			'screenPoll.optionsFooter' => 'You can add up to 10 options.',
			'screenPoll.quizOptionsFooter' => 'Tap the circle to mark the correct answer.',
			'screenPoll.settings' => 'Settings',
			'screenPoll.anonymous' => 'Anonymous Voting',
			'screenPoll.multiple' => 'Multiple Answers',
			'screenPoll.quiz' => 'Quiz Mode',
			'screenPoll.quizFooter' => 'A quiz has one correct answer. After answering, people see the explanation.',
			'screenPoll.channelFooter' => 'Voting in channels is always anonymous.',
			'screenPoll.explanation' => 'Explanation',
			'screenPoll.explanationHint' => 'Shown after answering (optional)',
			'screenPoll.create' => 'Create',
			'screenChat.today' => 'Today',
			'screenChat.yesterday' => 'Yesterday',
			'screenChat.online' => 'online',
			'screenChat.lastSeenRecently' => 'last seen recently',
			'screenChat.accountBlocked' => 'Account blocked',
			'screenChat.moderationBlocked' => 'blocked for violating the rules',
			'screenChat.moderationBlockedGroup' => 'Group blocked',
			'screenChat.moderationBlockedChannel' => 'Channel blocked',
			'screenChat.moderationBlockedText' => 'Iperon moderators blocked this chat for violating the rules. It can\'t be read, written to or joined.',
			'screenChat.members' => ({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${count} member', other: '${count} members', ), 
			'screenChat.subscribers' => ({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${count} subscriber', other: '${count} subscribers', ), 
			'screenChat.comments' => ({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${count} comment', other: '${count} comments', ), 
			'screenChat.leaveComment' => 'Leave a Comment',
			'screenChat.commentsTitle' => 'Comments',
			'screenChat.commentsClosed' => 'Comments are closed',
			'screenChat.commentsSubscribe' => 'Subscribe to Comment',
			'screenChat.commentsWaitUntil' => ({required Object time}) => 'You can comment from ${time}',
			'screenChat.newcomerTitle' => 'Text Only',
			'screenChat.newcomerWaitUntil' => ({required Object time}) => 'As a newcomer, you can send links, media, files and voice messages from ${time}.',
			'screenChat.newcomerSubscribe' => 'Only subscribers can send links, media, files and voice messages in comments.',
			'screenChat.closeComments' => 'Close Comments',
			'screenChat.openComments' => 'Open Comments',
			'screenChat.closeCommentsTitle' => 'Close comments?',
			'screenChat.closeCommentsMessage' => 'No one will be able to comment on this post anymore; existing comments will stay.',
			'screenChat.banCommenter' => 'Ban from Channel',
			'screenChat.banCommenterTitle' => ({required Object name}) => 'Ban ${name}?',
			'screenChat.banCommenterMessage' => 'They won\'t be able to comment on posts or subscribe to the channel until unbanned.',
			'screenChat.retry' => 'Retry',
			'screenChat.subscribe' => 'Subscribe',
			'screenChat.joinGroup' => 'Join Group',
			'screenChat.requestJoin' => 'Request to Join',
			'screenChat.requestSent' => 'Request Sent',
			'screenChat.linkInvalid' => 'This link is invalid or has expired.',
			'screenChat.userNotFound' => 'No user with this username.',
			'screenChat.poll' => 'Poll',
			'screenChat.callOutgoing' => 'Outgoing call',
			'screenChat.callIncoming' => 'Incoming call',
			'screenChat.callMissed' => 'Missed call',
			'screenChat.callCancelled' => 'Cancelled call',
			'screenChat.callDeclined' => 'Declined call',
			'screenChat.callBusy' => 'Line was busy',
			'screenChat.videoCallOutgoing' => 'Outgoing video call',
			'screenChat.videoCallIncoming' => 'Incoming video call',
			'screenChat.videoCallMissed' => 'Missed video call',
			'screenChat.videoCallCancelled' => 'Cancelled video call',
			'screenChat.videoCallDeclined' => 'Declined video call',
			'screenChat.quiz' => 'Quiz',
			'screenChat.anonymousPoll' => 'Anonymous Poll',
			'screenChat.publicPoll' => 'Public Poll',
			'screenChat.anonymousQuiz' => 'Anonymous Quiz',
			'screenChat.publicQuiz' => 'Quiz',
			'screenChat.votes' => ({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${count} vote', other: '${count} votes', ), 
			'screenChat.noVotes' => 'No votes yet',
			'screenChat.vote' => 'Vote',
			'screenChat.pollClosed' => 'Final results',
			'screenChat.retractVote' => 'Retract Vote',
			'screenChat.closePoll' => 'Stop Poll',
			'screenChat.closePollTitle' => 'Stop the poll?',
			'screenChat.closePollMessage' => 'Nobody will be able to vote anymore; everyone will see the results.',
			'screenChat.pollVoters' => 'Votes',
			'screenChat.reactionsList' => 'Reactions',
			'screenChat.reactionsListAll' => 'All',
			'screenChat.reactionsListEmpty' => 'No reactions',
			'screenChat.reactionsListOffline' => 'No connection — the list didn\'t load.',
			'screenChat.reactionsListFailed' => 'Couldn\'t load the list.',
			'screenChat.reactionsListRetry' => 'Retry',
			'screenChat.reactionMore' => 'More reactions',
			'screenChat.read' => 'Read',
			'screenChat.readAt' => ({required Object date}) => 'Read ${date}',
			'screenChat.readBy' => ({required Object count}) => 'Seen by ${count}',
			'screenChat.readByTitle' => 'Seen by',
			'screenChat.message' => 'Message',
			'screenChat.empty' => 'No messages yet',
			'screenChat.notFound' => 'Chat not found',
			'screenChat.reply' => 'Reply',
			'screenChat.quote' => 'Quote',
			'screenChat.replyQuoteTo' => ({required Object name}) => 'Quote · ${name}',
			'screenChat.copy' => 'Copy',
			'screenChat.copied' => 'Copied',
			'screenChat.copyText' => 'Copy Text',
			'screenChat.shareMedia' => 'Share',
			'screenChat.saveToGallery' => 'Save to Gallery',
			'screenChat.saveToFiles' => 'Save to Files',
			'screenChat.saveToDownloads' => 'Save to Downloads',
			'screenChat.savedToGallery' => 'Saved to Gallery',
			'screenChat.savedToDownloads' => 'Saved to Downloads',
			'screenChat.saveToFolder' => ({required Object folder}) => 'Save to “${folder}”',
			'screenChat.savedToFolder' => ({required Object folder}) => 'Saved to “${folder}”',
			'screenChat.mediaNotReady' => 'The file is still loading',
			'screenChat.noAppToOpen' => 'No app to open this file',
			'screenChat.showInFinder' => 'Show in Finder',
			'screenChat.showInFolder' => 'Show in folder',
			'screenChat.galleryDenied' => 'No access to the gallery — allow it in Settings',
			'screenChat.saveFailed' => 'Couldn\'t save',
			'screenChat.copyFailed' => 'Couldn\'t copy',
			'screenChat.pasteFailed' => 'Couldn\'t paste the photo, video or file',
			'screenChat.dropFiles' => 'Drop files here to send them',
			'screenChat.edit' => 'Edit',
			'screenChat.editing' => 'Editing',
			'screenChat.editMediaReplace' => 'The attachment will be replaced',
			'screenChat.editMediaAdd' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} attachment will be added', other: '${n} attachments will be added', ), 
			'screenChat.editMediaUploading' => ({required Object percent}) => 'Uploading… ${percent}%',
			'screenChat.editMediaAlbumHint' => 'Tap a photo or video above the input field to replace it',
			'screenChat.editMediaLimit' => ({required Object n}) => 'A message can have at most ${n} photos and videos',
			'screenChat.editMediaAlbumOnlyMedia' => 'An album item can only be replaced with a photo or video',
			'screenChat.editMediaReplaceItem' => 'Replace',
			'screenChat.editMediaUndo' => 'Undo replacement',
			_ => null,
		} ?? switch (path) {
			'screenChat.edited' => 'edited',
			'screenChat.delete' => 'Delete',
			'screenChat.deleteTitle' => 'Delete message?',
			'screenChat.deleteMessage' => 'The message will be deleted for everyone in the chat.',
			'screenChat.you' => 'You',
			'screenChat.mute' => 'Mute',
			'screenChat.unmute' => 'Unmute',
			'screenChat.photo' => _root.screenChats.photo,
			'screenChat.video' => _root.screenChats.video,
			'screenChat.file' => _root.screenChats.file,
			'screenChat.voice' => _root.screenChats.voice,
			'screenChat.videoMessage' => _root.screenChats.videoMessage,
			'screenChat.selected' => ({required Object n}) => 'Selected: ${n}',
			'screenChat.search' => 'Search',
			'screenChat.searchNoResults' => 'No results',
			'screenChat.searchLoading' => 'Searching…',
			'screenChat.searchOffline' => 'No connection — showing only messages on this device',
			'screenChat.unreadMessages' => 'Unread messages',
			'screenChat.select' => 'Select',
			'screenChat.videoCompressing' => 'Compressing video',
			'screenChat.pin' => 'Pin',
			'screenChat.unpin' => 'Unpin',
			'screenChat.pinnedTitle' => 'Pinned message',
			'screenChat.pinnedNumber' => ({required Object n}) => 'Pinned message #${n}',
			'screenChat.unpinTitle' => 'Unpin message?',
			'screenChat.pinTitle' => 'Pin message?',
			'screenChat.scopeForBoth' => 'For me and the other person',
			'screenChat.scopeForMe' => 'Only for me',
			'screenChat.emojiSearch' => 'Search emoji',
			'screenChat.emoji' => 'Emoji',
			'screenChat.keyboard' => 'Keyboard',
			'screenChat.pinnedServiceYou' => ({required Object text}) => 'You pinned «${text}»',
			'screenChat.pinnedServiceYouMessage' => 'You pinned a message',
			'screenChat.pinnedService' => ({required Object name, required Object text}) => '${name} pinned «${text}»',
			'screenChat.pinnedServiceMessage' => ({required Object name}) => '${name} pinned a message',
			'screenChat.pinnedList' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} pinned message', other: '${n} pinned messages', ), 
			'screenChat.pinnedAll' => 'All pinned messages',
			'screenChat.unpinAll' => 'Unpin all messages',
			'screenChat.unpinAllTitle' => 'Unpin all messages?',
			'screenChat.goToMessage' => 'Go to message',
			'screenChat.sendSilent' => 'Send without sound',
			'screenChat.sendLater' => 'Schedule message',
			'screenChat.slowMode' => 'Slow mode',
			'screenChat.slowModeWait' => ({required Object time}) => 'Slow mode is enabled in this chat. You can send your next message in ${time}.',
			'screenChat.floodTitle' => 'Too many requests',
			'screenChat.floodWait' => ({required Object time}) => 'You are sending messages too often. You can send the next one in ${time}.',
			'screenChat.floodNewChats' => ({required Object time}) => 'You are starting new chats too often. Try again in ${time}.',
			'screenChat.privacyRestricted' => 'You can\'t message this chat.',
			'screenChat.readOnly' => 'Read-only: you can\'t post in this group.',
			'screenChat.blockedNote' => 'You blocked this user',
			'screenChat.unblock' => 'Unblock',
			'screenChat.retrySend' => 'Send again',
			'screenChat.slowModeOneMessage' => 'In slow mode you can send only one message at a time.',
			'screenChat.scheduledTitle' => 'Scheduled messages',
			'screenChat.schedule' => 'Schedule',
			'screenChat.sendNow' => 'Send now',
			'screenChat.reschedule' => 'Reschedule',
			'screenChat.deleteScheduledTitle' => 'Delete scheduled message?',
			'screenChat.scheduledHint' => 'Scheduled messages',
			'screenChat.linkPreview' => 'Link preview',
			'screenChat.forward' => 'Forward',
			'screenChat.forwardTo' => 'Forward to…',
			'screenChat.forwardedFrom' => ({required Object name}) => 'Forwarded from ${name}',
			'screenChat.forwardHidden' => 'The account was hidden by the user',
			'screenChat.forwardedFromChannel' => ({required Object name}) => 'Forwarded from ${name}',
			'screenChat.forwardChannelUnavailable' => 'The channel is unavailable: you are not subscribed to it',
			'screenChat.forwardFrom' => ({required Object names}) => 'From: ${names}',
			'screenChat.forwardSenderHidden' => 'Sender name hidden',
			'screenChat.forwardHideSender' => 'Hide sender name',
			'screenChat.forwardShowSender' => 'Show sender name',
			'screenChat.forwardHideCaptions' => 'Hide captions',
			'screenChat.forwardShowCaptions' => 'Show captions',
			'screenChat.forwardChangeRecipient' => 'Change recipient',
			'screenChat.forwardOptions' => 'Forward options',
			'screenChat.savedToFavorites' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'Message saved to Saved Messages', other: 'Messages saved to Saved Messages', ), 
			'screenChat.forwardMessages' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'Forward ${n} message', other: 'Forward ${n} messages', ), 
			'screenChat.deleteSelectedTitle' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'Delete ${n} message?', other: 'Delete ${n} messages?', ), 
			'screenChat.deleteSelectedMessage' => 'Messages will be deleted for everyone in the chat.',
			'screenChat.deleteMessageSelf' => 'The message will be deleted from Saved Messages.',
			'screenChat.deleteSelectedMessageSelf' => 'The messages will be deleted from Saved Messages.',
			'screenChat.voiceSlideToCancel' => 'Slide to cancel',
			'screenChat.voiceHoldHint' => 'Hold to record',
			'screenChat.voiceDictateSpeak' => 'Speaking…',
			'screenChat.voiceDictateTarget' => 'Dictate as text instead of a voice message',
			'screenChat.voiceDictateTargetLabel' => 'Text',
			'screenChat.voiceDictateRelease' => 'Release for text',
			'screenChat.voiceDictateUnsupported' => 'Dictation is unavailable: this device has no on-device speech recognition for the app language.',
			'screenChat.voiceDictateFailed' => 'Speech recognition failed',
			'screenChat.voiceRecordFailed' => 'Could not record a voice message',
			'screenChat.voiceSendFailed' => 'The voice message was not sent',
			'screenChat.voicePreviewDelete' => 'Delete recording',
			'screenChat.voicePreviewPlay' => 'Listen',
			'screenChat.voicePreviewPause' => 'Pause',
			'screenChat.voicePreviewSend' => 'Send voice message',
			'screenChat.voiceSpeed' => 'Playback speed',
			'screenChat.micDeniedTitle' => 'No microphone access',
			'screenChat.micDeniedMessage' => 'Allow microphone access in Settings to record voice messages.',
			'screenChat.cameraDeniedTitle' => 'No camera access',
			'screenChat.cameraDeniedMessage' => 'Allow camera access in Settings to record video messages.',
			'screenChat.videoEditsLostTitle' => 'Video not sent',
			'screenChat.videoEditsLostMessage' => 'The edited video could not be processed. Try again, or send the video without the edits.',
			'screenChat.videoSendWithoutEdits' => 'Send without edits',
			'screenChat.videoUncompressedDecoder' => ({required Object codec}) => 'The video is sent uncompressed: this device has no \$${codec} decoder.',
			'screenChat.videoHevcExtension' => 'HEVC Video Extensions',
			'screenChat.videoHevcExtensionHint' => 'HEVC videos (usually from an iPhone) are processed on this device without compression. The HEVC decoder for Windows is the paid HEVC Video Extensions in the Microsoft Store (about \$1).',
			'screenChat.videoHevcOpenFailed' => 'Couldn’t open the extension page. Do it manually: Microsoft Store, “HEVC Video Extensions”.',
			'screenChat.videoUncompressedCompress' => 'The video is sent uncompressed: it could not be processed.',
			'screenChat.videoHoldHint' => 'Hold to record a video',
			'screenChat.videoRecordFailed' => 'Could not record the video message',
			'screenChat.videoSendFailed' => 'Video message not sent',
			'screenChat.videoPreparing' => 'Processing video…',
			'screenChat.videoShape' => 'Video shape',
			'screenChat.videoFlipCamera' => 'Flip camera',
			'screenChat.videoMute' => 'Mute',
			'screenChat.videoUnmute' => 'Unmute',
			'screenChat.videoPreviewDelete' => 'Delete video',
			'screenChat.videoPreviewSend' => 'Send video',
			'screenChat.openSettings' => 'Settings',
			'screenChat.hideWithSpoiler' => 'Hide with spoiler',
			'screenChat.removeSpoiler' => 'Remove spoiler',
			'screenChat.videoHdOn' => 'HD video: 1080p',
			'screenChat.videoHdOff' => 'Standard quality: 720p',
			'screenChat.videoSound' => 'Sound',
			'screenChat.videoMuted' => 'Muted',
			'screenChat.videoCover' => 'Cover',
			'screenChat.videoCoverSet' => 'Cover set',
			'screenChat.videoReset' => 'Reset',
			'screenChat.videoCrop' => 'Crop',
			'screenChat.videoRotate' => 'Rotate',
			'screenChat.videoAspectFree' => 'Free',
			'screenChat.videoAspectOriginal' => 'Original',
			'screenChat.videoAspectSquare' => 'Square',
			'screenChat.videoEditFailed' => 'Couldn\'t open the video',
			'screenChat.photoDraw' => 'Draw',
			'screenChat.photoUndo' => 'Undo',
			'screenChat.photoEditFailed' => 'Couldn\'t open the photo',
			'screenChat.format' => 'Formatting',
			'screenChat.formatBold' => 'Bold',
			'screenChat.formatItalic' => 'Italic',
			'screenChat.formatStrike' => 'Strikethrough',
			'screenChat.formatSpoiler' => 'Spoiler',
			'screenChat.formatCode' => 'Monospace',
			'screenChat.formatLink' => 'Link',
			'screenChat.formatQuote' => 'Quote',
			'screenChat.formatPlain' => 'Regular',
			'screenChat.formatUnderline' => 'Underline',
			'screenChat.formatPre' => 'Code Block',
			'screenChat.formatMention' => 'Mention',
			'screenChat.formatQuoteExpandable' => 'Collapsible Quote',
			'screenChat.textMenu.lookUp' => ({required Object text}) => 'Look Up “${text}”',
			'screenChat.textMenu.searchGoogle' => 'Search with Google',
			'screenChat.textMenu.cut' => 'Cut',
			'screenChat.textMenu.copy' => 'Copy',
			'screenChat.textMenu.paste' => 'Paste',
			'screenChat.textMenu.share' => 'Share',
			'screenChat.textMenu.spelling' => 'Spelling and Grammar',
			'screenChat.textMenu.checkNow' => 'Check Document Now',
			'screenChat.textMenu.learnSpelling' => 'Learn Spelling',
			'screenChat.textMenu.ignoreSpelling' => 'Ignore Spelling',
			'screenChat.textMenu.noGuesses' => 'No Guesses Found',
			'screenChat.textMenu.transformations' => 'Transformations',
			'screenChat.textMenu.upper' => 'Make Upper Case',
			'screenChat.textMenu.lower' => 'Make Lower Case',
			'screenChat.textMenu.capitalize' => 'Capitalize',
			'screenChat.textMenu.speech' => 'Speech',
			'screenChat.textMenu.startSpeaking' => 'Start Speaking',
			'screenChat.textMenu.stopSpeaking' => 'Stop Speaking',
			'screenChat.mentionPickTitle' => 'Mention',
			'screenChat.linkTitle' => 'Add link',
			'screenChat.linkAdd' => 'Add',
			'screenChat.uploadProgress' => ({required Object done, required Object total}) => '${done} of ${total}',
			'screenChat.kb' => 'KB',
			'screenChat.mb' => 'MB',
			'screenChat.gb' => 'GB',
			'screenChat.mediaCounter' => ({required Object current, required Object total}) => '${current} of ${total}',
			'screenChat.addCaption' => 'Add a caption…',
			'screenChat.send' => 'Send',
			'screenChat.attachMedia' => 'Photo or video',
			'screenSettings.settings' => 'Settings',
			'screenSettings.myProfile' => 'My profile',
			'screenSettings.devices' => _root.screenSettingsDevices.devices,
			'screenSettings.language' => 'Language',
			'screenSettings.appearance' => _root.screenSettingsAppearance.appearance,
			'screenSettings.folders' => _root.screenChatFolders.folders,
			'screenSettings.notifications' => _root.screenSettingsNotifications.notifications,
			'screenSettings.dataAndStorage' => _root.screenSettingsData.dataAndStorage,
			'screenSettings.privacyAndSecurity' => 'Privacy and security',
			'screenSettings.aboutApplication' => 'About the application',
			'screenSettings.ticketsMy' => 'Support',
			'screenSettings.licenses' => 'Licenses',
			'screenSettings.logs' => 'Logs',
			'screenSettings.logout' => 'Logout',
			'screenSettings.addAccount' => 'Add account',
			'screenSettings.accountsLimit' => ({required Object count}) => 'You can add up to ${count} accounts',
			'screenSettings.general' => 'General',
			'screenSettings.launchAtLogin' => 'Launch at login',
			'screenSettings.launchAtLoginApproval' => 'Allow Iperon in System Settings → General → Login Items',
			'screenSettings.launchAtLoginFailed' => ({required Object error}) => 'Couldn\'t change launch at login: ${error}',
			'screenSettings.trayOpen' => 'Open Iperon',
			'screenSettings.trayQuit' => 'Quit Iperon',
			'screenSettings.trayUpdates' => 'Check for Updates…',
			'screenSettings.accountSwitchCallActive' => 'Can\'t switch accounts during a call',
			'screenSettingsGeneral.checkUpdates' => 'Check for updates',
			'screenSettingsGeneral.updateAvailable' => ({required Object version}) => 'New version ${version} is available',
			'screenSettingsGeneral.upToDate' => 'You\'re on the latest version',
			'screenSettingsGeneral.updatesOff' => 'Updates are off in this build',
			'screenSettingsGeneral.calls' => 'Calls',
			'screenSettingsGeneral.noCamera' => 'No camera found',
			'screenSettingsGeneral.general' => 'General',
			'screenSettingsGeneral.sendMessage' => 'Send message',
			'screenSettingsGeneral.newLineShiftEnter' => 'Shift + Enter — new line',
			'screenSettingsGeneral.newLineEnter' => 'Enter — new line',
			'screenSettingsGeneral.microphone' => 'Microphone',
			'screenSettingsGeneral.camera' => 'Camera',
			'screenSettingsGeneral.systemDefault' => 'System default',
			'screenSettingsGeneral.microphoneNoAccess' => 'No access to the microphone',
			'screenSettingsGeneral.cameraNoAccess' => 'No access to the camera',
			'screenSettingsGeneral.allow' => 'Allow',
			'screenSettingsGeneral.openSettings' => 'Open settings',
			'screenSettingsGeneral.microphoneHint' => 'Used for voice messages and calls.',
			'screenSettingsGeneral.cameraHint' => 'Used for video calls. The camera is on only while this screen is open or during a call.',
			'screenSettingsGeneral.speaker' => 'Speaker',
			'screenSettingsGeneral.testSpeaker' => 'Test sound',
			'screenSettingsGeneral.speakerHint' => 'Call audio. The chosen device plays a short sound right away.',
			'screenSettingsNotifications.notifications' => 'Notifications and sounds',
			'screenSettingsNotifications.messageNotifications' => 'Message notifications',
			'screenSettingsNotifications.privateChats' => 'Private chats',
			'screenSettingsNotifications.groups' => 'Groups',
			'screenSettingsNotifications.channels' => 'Channels',
			'screenSettingsNotifications.on' => 'On',
			'screenSettingsNotifications.off' => 'Off',
			'screenSettingsNotifications.events' => 'Events',
			'screenSettingsNotifications.contactJoined' => 'Contact joined Iperon',
			'screenSettingsNotifications.missedCalls' => 'Missed calls',
			'screenSettingsNotifications.reactions' => 'Reactions',
			'screenSettingsNotifications.reactionsPrivate' => 'In private chats',
			'screenSettingsNotifications.reactionsGroups' => 'In groups',
			'screenSettingsNotifications.reactionsFrom' => 'Notify about reactions from',
			'screenSettingsNotifications.reactionsFromShort' => 'From',
			'screenSettingsNotifications.reactionsFromAll' => 'Everybody',
			'screenSettingsNotifications.reactionsFromContacts' => 'My contacts',
			'screenSettingsNotifications.reactionsNote' => 'Notifications about reactions to your messages. Reactions in channels are anonymous, so there are no notifications for them.',
			'screenSettingsNotifications.showNotifications' => 'Show notifications',
			'screenSettingsNotifications.messagePreview' => 'Message preview',
			'screenSettingsNotifications.sound' => 'Sound',
			'screenSettingsNotifications.messagePreviewNote' => 'Without a preview, notifications show only who sent the message.',
			'screenSettingsNotifications.settingsSyncNote' => 'Settings apply to all your devices.',
			'screenSettingsNotifications.permissionMissingTitle' => 'Notifications are turned off',
			'screenSettingsNotifications.permissionMissingMessage' => 'Iperon isn\'t allowed to show notifications on this device, so these settings won\'t take effect.',
			'screenSettingsNotifications.enable' => 'Turn on',
			'screenSettingsNotifications.loadError' => 'Couldn\'t load the settings',
			'screenSettingsNotifications.offlineNote' => 'No connection. You can change this once you\'re back online.',
			'screenSettingsNotifications.retry' => 'Retry',
			'screenSettingsData.dataAndStorage' => 'Data and storage',
			'screenSettingsData.usage' => 'Usage',
			'screenSettingsData.voiceMessages' => 'Voice messages',
			'screenSettingsData.voiceSpeed' => 'Voice message speed',
			'screenSettingsData.dictation' => 'Dictation in voice messages',
			'screenSettingsData.dictationNoteSpeech' => 'When turned on, the system asks for permission to recognize speech. Recognition stays on the device',
			'screenSettingsData.dictationNoteBridge' => 'The voice message is recorded together with its text. This needs an offline language in Speech Services by Google',
			'screenSettingsData.dictationNoteGesture' => 'Hold the microphone and drag to “Text” to dictate text instead of a voice message',
			'screenSettingsData.speechNoAccessTitle' => 'No access to speech recognition',
			'screenSettingsData.speechRestrictedTitle' => 'Speech recognition is restricted on this device',
			'screenSettingsData.storageUsage' => 'Storage usage',
			'screenSettingsData.networkUsage' => 'Network usage',
			'screenSettingsData.storageNote' => 'How much space chat files take on this device and how much data Iperon has used.',
			'screenSettingsData.downloads' => 'Downloads',
			'screenSettingsData.downloadsDir' => 'Download folder',
			'screenSettingsData.downloadsDefault' => 'Downloads/Iperon',
			'screenSettingsData.downloadsReset' => 'Default',
			'screenSettingsData.downloadsNote' => 'Files you save from chats go here, as well as files you open or show in Finder.',
			'screenSettingsData.downloadsNoteWindows' => 'Files you save from chats go here, as well as files you open or show in File Explorer.',
			'screenSettingsData.calculating' => 'Calculating…',
			'screenSettingsData.onDevice' => 'on this device',
			'screenSettingsData.photos' => 'Photos',
			'screenSettingsData.videos' => 'Videos',
			'screenSettingsData.files' => 'Files',
			'screenSettingsData.audio' => 'Music and voice',
			'screenSettingsData.other' => 'Avatars and other',
			'screenSettingsData.clearCache' => 'Clear cache',
			'screenSettingsData.clearCacheSize' => ({required Object size}) => 'Clear cache · ${size}',
			'screenSettingsData.clearCacheTitle' => 'Clear cache?',
			'screenSettingsData.clearCacheMessage' => 'Files will be removed from this device only. They stay in the Iperon cloud and can be downloaded again.',
			'screenSettingsData.clear' => 'Clear',
			'screenSettingsData.cacheNote' => 'Contact and group profile photos are kept.',
			'screenSettingsData.keepMedia' => 'Keep media',
			'screenSettingsData.keepMediaNote' => 'Files you haven\'t opened for longer than this will be removed from the device but stay in the cloud.',
			'screenSettingsData.days3' => '3 days',
			'screenSettingsData.week' => '1 week',
			'screenSettingsData.month' => '1 month',
			'screenSettingsData.forever' => 'Forever',
			'screenSettingsData.maxCache' => 'Maximum cache size',
			'screenSettingsData.maxCacheNote' => 'When the cache grows larger, the files you haven\'t opened the longest will be removed.',
			'screenSettingsData.unlimited' => '∞',
			'screenSettingsData.chats' => 'Chats',
			'screenSettingsData.otherChats' => 'Other chats',
			'screenSettingsData.clearChatTitle' => ({required Object title}) => 'Clear files of “${title}”?',
			'screenSettingsData.service' => 'Other',
			'screenSettingsData.database' => 'Database',
			'screenSettingsData.databaseNote' => 'The database holds messages, settings and unsent files and is never cleared. Animated emoji and temporary files will be downloaded or created again.',
			'screenSettingsData.emoji' => 'Animated emoji',
			'screenSettingsData.temp' => 'Temporary files',
			'screenSettingsData.empty' => 'No downloaded files',
			'screenSettingsData.mobile' => 'Mobile',
			'screenSettingsData.wifi' => 'Wi-Fi',
			'screenSettingsData.messages' => 'Messages',
			'screenSettingsData.calls' => 'Calls',
			'screenSettingsData.total' => 'Total',
			'screenSettingsData.sent' => 'Sent',
			'screenSettingsData.received' => 'Received',
			'screenSettingsData.resetStatistics' => 'Reset statistics',
			'screenSettingsData.resetTitle' => 'Reset statistics?',
			'screenSettingsData.resetMessage' => 'Mobile and Wi-Fi data counters will be set to zero.',
			'screenSettingsData.reset' => 'Reset',
			'screenSettingsData.since' => ({required Object date}) => 'Statistics since ${date}',
			'screenSettingsData.noTraffic' => 'No data used yet',
			'screenSettingsData.networkNote' => 'Iperon counts data itself, without connection headers, so your carrier may count slightly more.',
			'screenDeveloper.developer' => 'Developer',
			'screenDeveloper.logs' => _root.screenSettings.logs,
			'screenDeveloper.exportLogs' => 'Export logs',
			'screenDeveloper.callPreview' => 'Call screen preview',
			'screenDeveloper.accounts' => 'Accounts (development)',
			'screenDeveloper.accountsNew' => 'Add account',
			'screenDeveloper.accountsActive' => 'active',
			'screenDeveloper.accountsEmpty' => 'signed out',
			'screenDeveloper.accountsCallActive' => 'Can\'t switch accounts during a call',
			'screenDeveloper.chatsDemo' => 'Chats demo',
			'screenDeveloper.callsRelayOnly' => 'Calls via TURN only',
			'screenDeveloper.testPush' => 'Test notification',
			'screenDeveloper.testPushSent' => ({required Object apns, required Object fcm, required Object failed}) => 'Sent: APNs — ${apns}, FCM — ${fcm}, failed — ${failed}. Minimize the app or lock the screen to check background delivery.',
			'screenDeveloper.testPushNoTokens' => 'None of your devices has a push token. Make sure notifications are allowed and restart the app.',
			'screenDeveloper.testPushError' => ({required Object error}) => 'Failed to send: ${error}',
			'screenDeveloper.testPushEncrypted' => 'Test notification (encrypted)',
			'screenDeveloper.testPushQueued' => 'Queued on the server. Android shows "Encrypted test notification: decryption works"; iPhone shows "New notification" for now (iOS decryption comes later).',
			'screenDeveloper.serverConfig' => 'Refresh server settings',
			'screenDeveloper.serverConfigHint' => 'Flags from the admin panel («Settings»)',
			'screenDeveloper.serverConfigUpdated' => 'New settings applied.',
			'screenDeveloper.serverConfigUnchanged' => 'No changes — the settings are already up to date.',
			'screenDeveloper.serverConfigError' => 'Could not load the settings from the server.',
			'screenDeveloper.bootstrapConfig' => 'Refresh server addresses',
			'screenDeveloper.bootstrapConfigInfo' => ({required Object serial, required Object environment, required Object address}) => 'config.json #${serial} · ${environment} · ${address}',
			'screenDeveloper.bootstrapConfigUpdated' => 'New config.json applied. The server address changes when you switch accounts or restart the app.',
			'screenDeveloper.bootstrapConfigUnchanged' => 'No changes — config.json is already up to date.',
			'screenDeveloper.bootstrapConfigError' => 'Couldn\'t download config.json from any address.',
			'screenSettingsAppearance.appearance' => 'Appearance',
			'screenSettingsAppearance.colorTheme' => 'Color theme',
			'screenSettingsAppearance.colorThemeDefault' => 'Blue',
			'screenSettingsAppearance.colorThemeGreen' => 'Green',
			'screenSettingsAppearance.colorThemePurple' => 'Purple',
			'screenSettingsAppearance.colorThemeOrange' => 'Orange',
			'screenSettingsAppearance.darkMode' => 'Dark mode',
			'screenSettingsAppearance.darkModeSystem' => 'System',
			'screenSettingsAppearance.darkModeAlwaysOn' => 'Always on',
			'screenSettingsAppearance.darkModeDisabled' => 'Disabled',
			'screenSettingsAppearance.darkModeSystemDescription' => 'As in the device settings',
			'screenSettingsAppearance.darkModeAlwaysOnDescription' => 'Dark mode is always on',
			'screenSettingsAppearance.darkModeDisabledDescription' => 'Dark mode is disabled',
			'screenSettingsAppearance.blurOnInactive' => 'Blur on inactive',
			'screenSettingsAppearance.blurOnInactiveDescription' => 'The app appears blurry in the list of open apps',
			'screenSettingsAppearance.chatThemes' => 'Chat themes',
			'screenSettingsAppearance.quickReaction' => 'Quick reaction',
			'screenSettingsAppearance.quickReactionDescription' => 'Set by double-tapping a message',
			'screenChatInfo.message' => 'Message',
			'screenChatInfo.call' => 'Call',
			'screenChatInfo.video' => 'Video',
			'screenChatInfo.mute' => 'Mute',
			'screenChatInfo.unmute' => 'Unmute',
			'screenChatInfo.sound' => 'Sound',
			'screenChatInfo.search' => 'Search',
			'screenChatInfo.about' => 'Bio',
			'screenChatInfo.description' => 'Description',
			'screenChatInfo.username' => 'Username',
			'screenChatInfo.link' => 'Link',
			'screenChatInfo.tabMembers' => 'Members',
			'screenChatInfo.tabSubscribers' => 'Subscribers',
			'screenChatInfo.tabMedia' => 'Media',
			'screenChatInfo.tabFiles' => 'Files',
			'screenChatInfo.tabLinks' => 'Links',
			'screenChatInfo.tabVoice' => 'Voice',
			'screenChatInfo.emptyMedia' => 'Photos and videos from this chat will appear here',
			'screenChatInfo.emptyFiles' => 'Files from this chat will appear here',
			'screenChatInfo.emptyLinks' => 'Links from this chat will appear here',
			'screenChatInfo.emptyVoice' => 'Voice messages will appear here',
			'screenChatInfo.roleOwner' => 'owner',
			'screenChatInfo.roleAdmin' => 'admin',
			'screenChatInfo.roleReader' => 'read only',
			'screenChatInfo.roleCommunityOwner' => 'community owner',
			'screenChatInfo.roleCommunityAdmin' => 'community admin',
			'screenChatInfo.roleModerator' => 'moderator',
			'screenChatInfo.membersSearch' => 'Name or @username',
			'screenChatInfo.membersNotFound' => 'No one found',
			'screenChatInfo.membersSearchNote' => 'Names match admins, recently active members and your contacts; others by @username.',
			'screenChatInfo.membersHiddenNote' => 'Only admins can see the member list.',
			'screenChatInfo.communityDefaults' => 'Same as Community',
			'screenChatInfo.communityDefaultsOwn' => ({required Object list}) => 'Own: ${list}',
			'screenChatInfo.communityDefaultsTitle' => 'Restore community settings?',
			'screenChatInfo.communityDefaultsMessage' => 'New member rights, slow mode, reactions and newcomer limits will follow the community again and change along with it.',
			'screenChatInfo.communityDefaultsReset' => 'Restore',
			'screenChatInfo.inheritedDefaultRole' => 'new member rights',
			'screenChatInfo.inheritedSlowMode' => 'slow mode',
			'screenChatInfo.inheritedReactions' => 'reactions',
			'screenChatInfo.inheritedNewcomer' => 'newcomer limits',
			'screenChatInfo.you' => 'You',
			'screenChatInfo.addMembers' => 'Add Members',
			'screenChatInfo.add' => 'Add',
			'screenChatInfo.sendMessage' => 'Send Message',
			'screenChatInfo.allowWriting' => 'Allow Sending Messages',
			'screenChatInfo.makeReadOnly' => 'Make Read Only',
			'screenChatInfo.removeMember' => 'Remove',
			'screenChatInfo.removeMemberTitle' => ({required Object name}) => 'Remove ${name}?',
			'screenChatInfo.removeMemberMessage' => 'They can come back via an invite link.',
			'screenChatInfo.banMember' => 'Ban',
			'screenChatInfo.banMemberTitle' => ({required Object name}) => 'Ban ${name}?',
			'screenChatInfo.banMemberMessage' => 'They will be removed and won\'t be able to come back via invite links until unbanned.',
			'screenChatInfo.removeInCommunityMessage' => 'They will stay in the community and can join this chat again.',
			'screenChatInfo.banInCommunityTitle' => ({required Object name}) => 'Ban ${name} from the community?',
			'screenChatInfo.banInCommunityMessage' => 'They will be removed from the community and all its chats and won\'t be able to come back until unbanned.',
			'screenChatInfo.banned' => 'Banned',
			'screenChatInfo.bannedEmpty' => 'No banned users',
			'screenChatInfo.bannedFooter' => 'Banned users can\'t join via invite links. Adding them manually unbans them.',
			'screenChatInfo.bannedLoadFailed' => 'Couldn\'t load the list: no connection.',
			'screenChatInfo.unban' => 'Unban',
			'screenChatInfo.banUser' => 'Ban a User',
			'screenChatInfo.banUserPick' => 'Whom to Ban',
			'screenChatInfo.banUserEmpty' => 'Nobody to ban: no contacts or members that can be banned.',
			'screenChatInfo.banUserMessage' => 'They won\'t be able to join via links, requests or the public name. If they are in the group, they will be removed.',
			'screenChatInfo.reactions' => 'Reactions',
			'screenChatInfo.reactionsAll' => 'All reactions',
			'screenChatInfo.reactionsSome' => 'Some reactions',
			'screenChatInfo.reactionsNone' => 'No reactions',
			'screenChatInfo.reactionsAllShort' => 'All',
			'screenChatInfo.reactionsNoneShort' => 'Off',
			'screenChatInfo.reactionsFooter' => 'Which reactions members can add to messages. Existing reactions stay.',
			'screenChatInfo.reactionsPick' => 'Available reactions',
			'screenChatInfo.reactionsPickAdd' => 'Add',
			'screenChatInfo.reactionsPickLimit' => ({required Object n}) => 'Up to ${n} reactions can be allowed',
			'screenChatInfo.maxReactions' => 'Maximum reactions per post',
			'screenChatInfo.maxReactionsFooter' => 'How many different reactions a post can have, including already published posts. Once the limit is reached, only reactions already on the post can be added.',
			'screenChatInfo.slowMode' => 'Slow mode',
			'screenChatInfo.slowModeOff' => 'Off',
			'screenChatInfo.slowModeSeconds' => ({required Object n}) => '${n}s',
			'screenChatInfo.slowModeMinutes' => ({required Object n}) => '${n}m',
			'screenChatInfo.slowModeHours' => ({required Object n}) => '${n}h',
			'screenChatInfo.slowModeFooter' => 'Members will be able to send only one message per chosen interval. Admins are not limited.',
			'screenChatInfo.deleteChat' => 'Delete chat',
			'screenChatInfo.leaveGroup' => 'Leave group',
			'screenChatInfo.leaveChannel' => 'Leave channel',
			'screenChatInfo.leaveCommunity' => 'Leave community',
			'screenChatInfo.leaveShort' => 'Leave',
			'screenChatInfo.deleteChatTitle' => ({required Object name}) => 'Delete chat with ${name}?',
			'screenChatInfo.leaveGroupTitle' => ({required Object name}) => 'Leave «${name}»?',
			'screenChatInfo.deleteGroup' => 'Delete Group',
			'screenChatInfo.deleteChannel' => 'Delete Channel',
			'screenChatInfo.deleteCommunity' => 'Delete Community',
			'screenChatInfo.deleteShort' => 'Delete',
			'screenChatInfo.more' => 'More',
			'screenChatInfo.deleteInCommunityTitle' => ({required Object name}) => 'Delete «${name}»?',
			'screenChatInfo.deleteInCommunityMessage' => 'The chat will be deleted for all community members.',
			'screenChatInfo.deleteCommunityMessage' => 'The community will be deleted together with all its groups and channels.',
			'screenChatInfo.communityChats' => 'Chats',
			'screenChatInfo.communityChatsFooter' => 'Community members join groups and channels in one tap, closed topics by request.',
			'screenChatInfo.announcements' => 'Announcements',
			'screenChatInfo.closedTopic' => 'By request',
			'screenChatInfo.hiddenTopic' => 'Hidden',
			'screenChatInfo.createGroup' => 'Create Group',
			'screenChatInfo.createChannel' => 'Create Channel',
			'screenChatInfo.join' => 'Join',
			'screenChatInfo.requestPending' => 'Pending',
			'screenChatInfo.joinCommunity' => 'Join Community',
			'screenChatInfo.phone' => 'Phone',
			'screenChatInfo.address' => 'Address',
			'screenChatInfo.route' => 'Route',
			'screenChatInfo.routeYandex' => 'Yandex Maps',
			'screenChatInfo.route2gis' => '2GIS',
			'screenChatInfo.lastSeenMinutes' => ({required Object n}) => 'last seen ${n} min ago',
			'screenChatInfo.lastSeenAt' => ({required Object time}) => 'last seen at ${time}',
			'screenChatInfo.lastSeenYesterday' => ({required Object time}) => 'last seen yesterday at ${time}',
			'screenChatInfo.lastSeenDate' => ({required Object date}) => 'last seen ${date}',
			'screenChatThemes.title' => _root.screenSettingsAppearance.chatThemes,
			'screenChatThemes.pattern' => 'Pattern',
			'screenChatThemes.intensity' => 'Pattern intensity',
			'screenChatThemes.color' => 'Color',
			'screenChatThemes.footer' => 'The wallpaper is shown in all chats and in support conversations on this device and adapts to light and dark mode.',
			'screenChatThemes.previewName' => 'Anna',
			'screenChatThemes.previewIncoming' => 'Hi! How do you like the new wallpaper? 🎨',
			'screenChatThemes.previewOutgoing' => 'Looks great, I\'ll keep this one 😍',
			'screenChatThemes.patternChat' => 'Chat',
			'screenChatThemes.patternSpace' => 'Space',
			'screenChatThemes.patternNature' => 'Nature',
			'screenChatThemes.patternMusic' => 'Music',
			'screenChatThemes.patternGeometry' => 'Geometry',
			'screenChatThemes.patternFood' => 'Food',
			'screenSettingsDevices.devices' => 'Devices',
			'screenSettingsDevices.thisDevice' => 'This device',
			'screenSettingsDevices.deviceSessionListTileSubtitle' => ({required Object location, required Object updateAt}) => '${location} · ${updateAt}',
			'screenSettingsDevices.terminateAllOtherDeviceSessions' => 'Terminate all other sessions',
			'screenSettingsDevices.activeDeviceSession' => 'Active sessions',
			'screenSettingsDevices.terminateDeviceSession' => 'Terminate session',
			'screenSettingsDevices.areYouSureYouLogOutFromThisDevice' => 'Are you sure you want to log out from this device?',
			'screenSettingsDevices.cancel' => _root.common.cancel,
			'screenSettingsDevices.online' => _root.common.online,
			'screenSettingsDevices.terminate' => 'Terminate',
			'screenSettingsDevices.session' => 'Session',
			'screenSettingsDevices.device' => 'Device',
			'screenSettingsDevices.application' => 'Application',
			'screenSettingsDevices.version' => 'Version',
			'screenSettingsDevices.os' => 'OS',
			'screenSettingsDevices.connection' => 'Connection',
			'screenSettingsDevices.location' => 'Location',
			'screenSettingsDevices.firstLoginDate' => 'First login',
			'screenSettingsDevices.lastActivityDate' => 'Last activity',
			'screenSettingsDevices.unknownDate' => 'Unknown',
			_ => null,
		} ?? switch (path) {
			'screenSettingsDevices.acceptOnDevice' => 'Accept on this device',
			'screenSettingsDevices.newSecretChats' => 'New secret chats',
			'screenSettingsDevices.incomingCalls' => 'Incoming calls',
			'screenSettingsDevices.sessionNotFound' => 'This session has already been terminated',
			'screenSettingsDevices.changeNotConfirmed' => 'The server did not confirm the change. Check your connection and try again.',
			'screenTickets.title' => 'My tickets',
			'screenTickets.newTicket' => 'New ticket',
			'screenTickets.empty' => 'Report a bug or suggest an idea — support will reply here.',
			'screenTickets.loadFailed' => 'Couldn\'t load tickets',
			'screenTickets.retry' => 'Retry',
			'screenTickets.stale' => 'Couldn\'t update — showing saved tickets. Tap to retry.',
			'screenTickets.statusNew' => 'New',
			'screenTickets.statusInProgress' => 'In progress',
			'screenTickets.statusClosed' => 'Closed',
			'screenTickets.statusDone' => 'Done',
			'screenTickets.categoryBug' => 'Bug',
			'screenTickets.categoryFeature' => 'Suggestion',
			'screenTickets.categoryQuestion' => 'Question',
			'screenTickets.newAnswer' => 'New reply',
			'screenTickets.comments' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} comment', other: '${n} comments', ), 
			'screenTickets.wait.hours' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} hour', other: '${n} hours', ), 
			'screenTickets.wait.minutes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} minute', other: '${n} minutes', ), 
			'screenTickets.wait.seconds' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} second', other: '${n} seconds', ), 
			'screenTickets.create.title' => 'New ticket',
			'screenTickets.create.category' => 'Category',
			'screenTickets.create.subject' => 'Subject',
			'screenTickets.create.subjectPlaceholder' => 'In short: what happened',
			'screenTickets.create.description' => 'Description',
			'screenTickets.create.descriptionPlaceholder' => 'What you did, what you expected and what happened',
			'screenTickets.create.attachments' => 'Attachments',
			'screenTickets.create.attachmentsHint' => ({required Object count, required Object size}) => 'Up to ${count} files of ${size} MB each — screenshots, photos or any file.',
			'screenTickets.create.addAttachment' => 'Add file',
			'screenTickets.create.removeAttachment' => 'Remove file',
			'screenTickets.create.deviceCaption' => ({required Object device, required Object os, required Object version, required Object build}) => 'Device info is sent automatically: ${device}, ${os}, Iperon ${version} (${build}).',
			'screenTickets.create.send' => 'Submit ticket',
			'screenTickets.create.sending' => ({required Object percent}) => 'Sending… ${percent}%',
			'screenTickets.card.number' => 'Number',
			'screenTickets.card.copyNumber' => 'Copy ticket number',
			'screenTickets.card.numberCopied' => 'Ticket number copied',
			'screenTickets.card.created' => ({required Object date}) => 'Created ${date}',
			'screenTickets.card.category' => 'Category',
			'screenTickets.card.description' => 'Description',
			'screenTickets.card.attachments' => 'Attachments',
			'screenTickets.card.openFile' => 'Open',
			'screenTickets.card.downloading' => 'Downloading…',
			'screenTickets.card.device' => 'Device info',
			'screenTickets.card.deviceValue' => ({required Object kind, required Object os, required Object app}) => '${kind}, ${os}, Iperon ${app}',
			'screenTickets.card.devicePhone' => 'Phone',
			'screenTickets.card.deviceTablet' => 'Tablet',
			'screenTickets.card.deviceComputer' => 'Computer',
			'screenTickets.card.deviceModel' => 'Model',
			'screenTickets.card.deviceSystem' => 'System',
			'screenTickets.card.deviceApp' => 'App',
			'screenTickets.card.deviceLocale' => 'Language',
			'screenTickets.card.deviceEmulator' => 'Emulator (not a physical device)',
			'screenTickets.card.fixedIn' => ({required Object version}) => 'Fixed in version ${version}',
			'screenTickets.card.support' => 'Iperon Support',
			'screenTickets.card.you' => 'You',
			'screenTickets.card.statusChanged' => ({required Object status}) => 'Status changed to “${status}”',
			'screenTickets.card.inputPlaceholder' => 'Message to support',
			'screenTickets.card.send' => 'Send',
			'screenTickets.card.finishedNote' => 'The ticket is closed. Support won\'t reply to it anymore — open a new one if needed.',
			'screenTickets.card.closeTicket' => 'Close ticket',
			'screenTickets.card.closeTitle' => 'Close the ticket?',
			'screenTickets.card.closeMessage' => 'Support won\'t reply to this ticket anymore. This can\'t be undone.',
			'screenTickets.error.subject' => ({required Object count}) => 'Add a subject — up to ${count} characters.',
			'screenTickets.error.description' => ({required Object count}) => 'Add a description — up to ${count} characters.',
			'screenTickets.error.commentTooLong' => ({required Object count}) => 'The message is too long — up to ${count} characters.',
			'screenTickets.error.tooManyFiles' => ({required Object count}) => 'You can attach no more than ${count} files.',
			'screenTickets.error.fileTooLarge' => ({required Object size}) => 'A file over ${size} MB can\'t be attached.',
			'screenTickets.error.upload' => 'The file didn\'t upload. Check your connection and try again.',
			'screenTickets.error.attachment' => 'The server didn\'t accept the ticket files. Please try again.',
			'screenTickets.error.closed' => 'The ticket is already closed — you can\'t message support about it.',
			'screenTickets.error.limit' => 'You have too many open tickets. Wait for a support reply or close the extra ones.',
			'screenTickets.error.invalid' => 'The server rejected the ticket. Check the subject, description and attachments.',
			'screenTickets.error.notFound' => 'Ticket not found.',
			'screenTickets.error.disabled' => 'Support tickets are temporarily disabled.',
			'screenTickets.error.flood' => ({required Object time}) => 'Too many actions in a row. Try again in ${time}.',
			'screenTickets.error.unknown' => 'Something went wrong. Please try again.',
			'screenTickets.error.download' => 'The file didn\'t download. Check your connection and try again.',
			'screenSettingsAboutApplication.aboutApplication' => _root.screenSettings.aboutApplication,
			'screenSettingsAboutApplication.version' => ({required Object version, required Object build}) => 'Version ${version} (${build})',
			'screenSettingsAboutApplication.licenses' => 'Licenses',
			'screenSettingsAboutApplication.licensesCount' => ({required Object n}) => '${n} licenses',
			'screenSettingsAboutApplication.noLicenses' => 'No licenses found',
			'screenSettingsAboutApplication.appVersion' => 'App version',
			'screenSettingsAboutApplication.flutterVersion' => 'Flutter',
			'screenSettingsAboutApplication.dartVersion' => 'Dart',
			'screenSettingsLanguage.language' => 'Language',
			'screenSettingsPasscode.passcode' => 'Passcode',
			'screenSettingsPasscode.passcodeAndFaceID' => 'Passcode & Face ID',
			'screenSettingsPasscode.passcodeAndBiometric' => 'Passcode & Biometric',
			'screenSettingsPasscode.passcodeAndHello' => 'Passcode & Windows Hello',
			'screenSettingsPasscode.note' => 'Note: If you forget your passcode, you will need to reinstall the app',
			'screenSettingsPasscode.turnOn' => 'Turn passcode on',
			'screenSettingsPasscode.turnOff' => 'Turn passcode off',
			'screenSettingsPasscode.change' => 'Change passcode',
			'screenSettingsPasscode.autoLock' => 'Auto-Lock',
			'screenSettingsPasscode.faceIDUnlock' => 'Unlock with Face ID',
			'screenSettingsPasscode.biometricUnlock' => 'Unlock with biometric',
			'screenSettingsPasscode.helloUnlock' => 'Unlock with Windows Hello',
			'screenSettingsPasscode.autoLockOff' => 'Off',
			'screenSettingsPasscode.autoLockMinutes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'After ${n} minute', other: 'After ${n} minutes', ), 
			'screenSettingsPasscode.autoLockHours' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'After ${n} hour', other: 'After ${n} hours', ), 
			'screenSettingsPasscode.notificationContent' => 'Show names and text in notifications',
			'screenSettingsPasscode.notificationContentNote' => 'With a passcode, notifications hide the sender and the message text. Turn on to show them as without a passcode.',
			'screenSettingsPasscode.pleaseEnterPasscode' => 'Please enter passcode',
			'screenSettingsPasscode.cancel' => _root.common.cancel,
			'settingsPasscodeCreate.pleaseEnterNewPasscode' => 'Please enter new passcode',
			'settingsPasscodeCreate.pleaseEnterNewPasscodeAgain' => 'Please enter new passcode again',
			'settingsPasscodeCreate.cancel' => _root.common.cancel,
			'sessionsPrivacyAndSecurity.privacyAndSecurity' => 'Privacy and security',
			'sessionsPrivacyAndSecurity.passcodeAndFaceID' => 'Passcode & Face ID',
			'sessionsPrivacyAndSecurity.passcodeAndBiometric' => 'Passcode & Biometric',
			'sessionsPrivacyAndSecurity.passcodeAndHello' => 'Passcode & Windows Hello',
			'sessionsPrivacyAndSecurity.passcode' => 'Passcode',
			'sessionsPrivacyAndSecurity.cloudPassword' => 'Cloud password',
			'sessionsPrivacyAndSecurity.passkeys' => 'Passkeys',
			'sessionsPrivacyAndSecurity.whoCanCall' => 'Who can call me',
			'sessionsPrivacyAndSecurity.calls' => 'Calls',
			'sessionsPrivacyAndSecurity.callsEverybody' => 'Everybody',
			'sessionsPrivacyAndSecurity.callsContacts' => 'My contacts',
			'sessionsPrivacyAndSecurity.callsNobody' => 'Nobody',
			'sessionsPrivacyAndSecurity.callsLoadError' => 'Couldn\'t load the setting',
			'sessionsPrivacyAndSecurity.callsOfflineNote' => 'No connection. You can change this once you\'re back online.',
			'sessionsPrivacyAndSecurity.retry' => 'Retry',
			'sessionsPrivacyAndSecurity.exceptions' => 'Exceptions',
			'sessionsPrivacyAndSecurity.callsAlwaysAllow' => 'Always allow',
			'sessionsPrivacyAndSecurity.callsAlwaysDeny' => 'Always deny',
			'sessionsPrivacyAndSecurity.callsAllowEmpty' => 'No contacts registered on Iperon',
			'sessionsPrivacyAndSecurity.callsEncryption' => 'End-to-end encryption',
			'sessionsPrivacyAndSecurity.callsEncryptionNote' => 'Voice and video are encrypted on the participants\' devices — the server can\'t decrypt them. Works when both sides have end-to-end encryption on; otherwise the call goes without it.',
			'sessionsPrivacyAndSecurity.birthday' => 'Birthday',
			'sessionsPrivacyAndSecurity.birthdayPreviewHidden' => 'Birthday is hidden',
			'sessionsPrivacyAndSecurity.whoCanSeeBirthday' => 'Who can see my birthday',
			'sessionsPrivacyAndSecurity.hideBirthYear' => 'Hide birth year',
			'sessionsPrivacyAndSecurity.hideBirthYearNote' => 'Contacts will see only the day and month — no birth year or age.',
			'sessionsPrivacyAndSecurity.hideReadTime' => 'Hide read time',
			'sessionsPrivacyAndSecurity.hideReadTimeNote' => 'People who can\'t see your last seen won\'t know when you read their messages (the checkmarks stay). This works both ways: you won\'t see other people\'s read time either.',
			'sessionsPrivacyAndSecurity.aboutMe' => 'About me',
			'sessionsPrivacyAndSecurity.aboutMePreviewHidden' => 'About me is hidden',
			'sessionsPrivacyAndSecurity.aboutMePreviewSample' => 'I love mountains and good coffee ☕',
			'sessionsPrivacyAndSecurity.whoCanSeeAboutMe' => 'Who can see my About me',
			'sessionsPrivacyAndSecurity.lastSeen' => 'Last seen',
			'sessionsPrivacyAndSecurity.whoCanSeeLastSeen' => 'Who can see my last seen',
			'sessionsPrivacyAndSecurity.lastSeenPreviewAll' => 'How everyone sees you',
			'sessionsPrivacyAndSecurity.lastSeenPreviewContacts' => 'How your contacts see you',
			'sessionsPrivacyAndSecurity.lastSeenPreviewOthers' => 'How everyone else sees you',
			'sessionsPrivacyAndSecurity.lastSeenReciprocityNote' => 'If you choose Nobody, you won\'t see others\' last seen or online status either.',
			'sessionsPrivacyAndSecurity.messages' => 'Messages',
			'sessionsPrivacyAndSecurity.whoCanMessage' => 'Who can message me',
			'sessionsPrivacyAndSecurity.messagesReplyNote' => 'People you message first can always reply to you.',
			'sessionsPrivacyAndSecurity.forwards' => 'Forwarded messages',
			'sessionsPrivacyAndSecurity.whoCanLinkForwards' => 'Who can add a link to my account when forwarding my messages',
			'sessionsPrivacyAndSecurity.forwardsNote' => 'Everyone else will see only your name in "Forwarded from…", without a link to your profile.',
			'sessionsPrivacyAndSecurity.forwardsPreviewText' => 'Remind me, what time are we meeting tomorrow?',
			'sessionsPrivacyAndSecurity.groupInvites' => 'Groups & Channels',
			'sessionsPrivacyAndSecurity.whoCanAddToGroups' => 'Who can add me to groups and channels',
			'sessionsPrivacyAndSecurity.groupInvitesNote' => 'Everyone else won\'t be able to add you to a group or channel — you just won\'t be among its members or subscribers.',
			'sessionsPrivacyAndSecurity.phoneNumber' => 'Phone number',
			'sessionsPrivacyAndSecurity.whoCanSeePhoneNumber' => 'Who can see my phone number',
			'sessionsPrivacyAndSecurity.phoneNumberNote' => 'People who already have your number saved in their contacts will always see it.',
			'sessionsPrivacyAndSecurity.whoCanFindByPhone' => 'Who can find me by my number',
			'sessionsPrivacyAndSecurity.phoneNumberFindNote' => 'Others won\'t be able to find you by searching for your phone number.',
			'sessionsPrivacyAndSecurity.blocked' => 'Blocked Users',
			'sessionsPrivacyAndSecurity.blockedEmpty' => 'You haven\'t blocked anyone',
			'sessionsPrivacyAndSecurity.blockedNotFound' => 'No one found',
			'sessionsPrivacyAndSecurity.blockedNote' => 'Blocked users can\'t message or call you and can\'t see your last seen, photo, bio or birthday. You can also block someone from their profile.',
			'sessionsPrivacyAndSecurity.unblock' => 'Unblock',
			'sessionsPrivacyAndSecurity.unknownUser' => 'User',
			'sessionsPrivacyAndSecurity.blockUser' => 'Block user',
			'sessionsPrivacyAndSecurity.blockUserPick' => 'Select user',
			'sessionsPrivacyAndSecurity.blockUserEmpty' => 'No one to block yet: start a chat or add a contact',
			'cloudPassword.title' => 'Cloud password',
			'cloudPassword.description' => 'An additional password asked when signing in on a new device. Add an email so you can recover access if you forget it.',
			'cloudPassword.enterPasswordHint' => 'Enter your cloud password',
			'cloudPassword.unlockInfo' => 'Two-step verification is enabled. Your account is protected by an additional password.',
			'cloudPassword.setupEmailHint' => 'Add an email to recover access if you forget your cloud password.',
			'cloudPassword.setupPasswordHint' => 'Now set a cloud password. You\'ll be asked for it when signing in on a new device.',
			'cloudPassword.changePasswordHint' => 'Enter a new cloud password.',
			'cloudPassword.enableButton' => 'Enable',
			'cloudPassword.passwordPlaceholder' => 'Cloud password',
			'cloudPassword.continueButton' => 'Continue',
			'cloudPassword.next' => 'Next',
			'cloudPassword.forgotPassword' => 'Forgot password?',
			'cloudPassword.recoveryHint' => ({required Object email}) => 'We sent a recovery code to ${email}',
			'cloudPassword.recoveryEmailHint' => 'Enter the email linked to your account. If it matches, we\'ll send a recovery code to it.',
			'cloudPassword.codePlaceholder' => 'Code from email',
			'cloudPassword.newPasswordPlaceholder' => 'New password',
			'cloudPassword.repeatPasswordPlaceholder' => 'Repeat password',
			'cloudPassword.currentPasswordPlaceholder' => 'Current password',
			'cloudPassword.resetPassword' => 'Reset password',
			'cloudPassword.reset' => 'Reset',
			'cloudPassword.attemptsLeft' => ({required Object count}) => 'Attempts left: ${count}',
			'cloudPassword.attemptsLeftInline' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} attempt left', other: '${n} attempts left', ), 
			'cloudPassword.setPassword' => 'Set password',
			'cloudPassword.newPasswordTitle' => 'New password',
			'cloudPassword.newPasswordDescription' => 'Set a cloud password. You\'ll be asked for it when signing in on a new device.',
			'cloudPassword.changePassword' => 'Change password',
			'cloudPassword.email' => 'Email',
			'cloudPassword.emailPlaceholder' => 'Email',
			'cloudPassword.emailNotSet' => 'Not set',
			'cloudPassword.emailCodeSent' => 'We sent a verification code to your email.',
			'cloudPassword.verifyEmail' => 'Verify email',
			'cloudPassword.disable' => 'Disable password',
			'cloudPassword.loadError' => 'Couldn\'t load cloud password settings',
			'cloudPassword.retry' => 'Retry',
			'cloudPassword.emailRequired' => 'Enter an email',
			'cloudPassword.passwordRequired' => 'Enter a password',
			'cloudPassword.passwordTooShort' => 'Password must be at least 5 characters',
			'cloudPassword.codeRequired' => 'Enter the code',
			'cloudPassword.passwordsDoNotMatch' => 'Passwords don\'t match',
			'cloudPassword.wrongPassword' => 'Wrong password',
			'cloudPassword.tooManyAttempts' => 'Too many attempts. Please start again.',
			'cloudPassword.codeMismatch' => 'Wrong code',
			'cloudPassword.notSet' => 'Cloud password is not set',
			'cloudPassword.invalidEmail' => 'Invalid email',
			'cloudPassword.sessionExpired' => 'Session expired. Please start again.',
			'cloudPassword.handshakeExpired' => 'Password check was interrupted. Please try again.',
			'cloudPassword.unlockRequired' => 'Please confirm your cloud password again.',
			'cloudPassword.recoveryRequired' => 'Confirm the code from the email first.',
			'cloudPassword.invalidMessage' => 'Could not check the password. Please try again.',
			'screenMyProfile.myprofile' => 'My profile',
			'screenMyProfile.firstName' => 'First name',
			'screenMyProfile.lastName' => 'Last name',
			'screenMyProfile.aboutMe' => 'About me',
			'screenMyProfile.tellUsAboutYourself' => 'Tell us about yourself',
			'screenMyProfile.add' => 'Add',
			'screenMyProfile.birthDate' => 'Birth date',
			'screenMyProfile.username' => 'Username',
			'screenMyProfile.validationFirstNameMaxLength' => 'Must contain no more than 25 characters',
			'screenMyProfile.validationLastNameMaxLength' => 'Must contain no more than 25 characters',
			'screenMyProfile.validationAboutMeMaxLength' => 'Must contain no more than 140 characters',
			'screenMyProfile.cancel' => _root.common.cancel,
			'screenMyProfile.done' => _root.common.done,
			'screenMyProfile.edit' => _root.common.edit,
			'screenMyProfile.close' => _root.common.close,
			'screenMyProfile.error' => _root.common.error,
			'screenMyProfile.errorSavingProfile' => 'Saving profile',
			'screenMyProfile.errorSavingAvatar' => 'Saving avatar',
			'screenMyProfile.birthDayFormat' => ({required Object date}) => '${date}',
			'screenMyProfile.birthDayRemove' => 'Remove date birth',
			'screenMyProfile.editPhoto' => 'Edit photo',
			'screenMyProfile.emojiStatus' => 'Emoji status',
			'screenMyProfile.changeEmojiStatus' => 'Change emoji status',
			'screenMyProfile.setEmojiStatus' => 'Set status',
			'screenMyProfile.emojiStatusSearch' => 'Search emoji',
			'screenMyProfile.emojiStatusNotFound' => 'Nothing found',
			'screenMyProfile.emojiStatusCategoryPopular' => 'Popular',
			'screenMyProfile.emojiStatusCategorySmileys' => 'Smileys',
			'screenMyProfile.emojiStatusCategoryPeople' => 'People',
			'screenMyProfile.emojiStatusCategoryAnimals' => 'Animals & Nature',
			'screenMyProfile.emojiStatusCategoryFood' => 'Food & Drink',
			'screenMyProfile.emojiStatusCategoryActivities' => 'Activities',
			'screenMyProfile.emojiStatusCategoryTravel' => 'Travel & Places',
			'screenMyProfile.emojiStatusCategoryObjects' => 'Objects',
			'screenMyProfile.emojiStatusCategorySymbols' => 'Symbols',
			'screenMyProfile.removeEmojiStatus' => 'Remove status',
			'screenMyProfile.emojiStatusDuration' => 'Duration',
			'screenMyProfile.emojiStatusUnlimited' => 'No time limit',
			'screenMyProfile.emojiStatusHour' => '1 hour',
			'screenMyProfile.emojiStatusFourHours' => '4 hours',
			'screenMyProfile.emojiStatusEightHours' => '8 hours',
			'screenMyProfile.emojiStatusDay' => '1 day',
			'screenMyProfile.doNotDisturb' => 'Do Not Disturb',
			'screenMyProfile.doNotDisturbHint' => 'Notifications and incoming calls are muted until the status expires. Without a time limit, notifications stay enabled.',
			'screenMyProfile.emojiStatusUntil' => ({required Object emoji, required Object until}) => '${emoji} (until ${until})',
			'screenMyProfile.errorSavingStatus' => 'Couldn’t save emoji status',
			'screenMyProfile.emojiStatusInvalid' => 'Choose an emoji and a duration for Do Not Disturb',
			'screenMyProfile.takePhoto' => 'Take photo',
			'screenMyProfile.chooseFromGallery' => 'Choose from gallery',
			'screenMyProfile.chooseFile' => 'File',
			'screenMyProfile.pickDocument' => 'Choose file',
			'screenMyProfile.pickDocumentHint' => 'Documents, archives and any other files',
			'screenMyProfile.pickMediaAsFile' => 'Photo or video without compression',
			'screenMyProfile.pickMediaAsFileHint' => 'Sent as a file, in original quality',
			'screenMyProfile.chooseEmoji' => 'Emoji',
			'screenMyProfile.chooseLink' => 'Link',
			'screenMyProfile.galleryEmpty' => 'No photos',
			'screenMyProfile.galleryAccessDenied' => 'No access to photos',
			'screenMyProfile.galleryOpenSettings' => 'Open settings',
			'screenMyProfile.galleryManageAccess' => 'Manage access',
			'screenMyProfile.galleryExportFailed' => 'Couldn\'t load the item from the photo library. Check your connection and try again.',
			'screenMyProfile.mobilePhone' => 'Mobile phone',
			'screenMyProfile.number' => 'Number',
			'screenMyProfile.copy' => 'Copy',
			'screenMyProfile.copied' => 'Copied',
			'screenMyProfile.usernameHint' => 'username',
			'screenMyProfile.usernameDescription' => 'You can choose a username. Use 5–24 characters: lowercase Latin letters, digits and underscores',
			'screenMyProfile.usernameInvalid' => 'Username must contain 5–24 characters:\nlowercase Latin letters, digits and underscores',
			'screenMyProfile.usernameTaken' => 'This username is already taken',
			'screenMyProfile.errorSavingUsername' => 'Saving username',
			'screenProfile.copyLink' => 'Copy link',
			'screenProfile.callIperon' => 'Call via Iperon',
			'screenProfile.callCellular' => 'Call via mobile network',
			'screenProfile.profile' => 'Profile',
			'screenProfile.firstName' => _root.screenMyProfile.firstName,
			'screenProfile.lastName' => _root.screenMyProfile.lastName,
			'screenProfile.mobilePhone' => _root.screenMyProfile.mobilePhone,
			'screenProfile.username' => _root.screenMyProfile.username,
			'screenProfile.aboutMe' => _root.screenMyProfile.aboutMe,
			'screenProfile.birthDate' => _root.screenMyProfile.birthDate,
			'screenProfile.age' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} year', other: '${n} years', ), 
			'screenProfile.copy' => _root.screenMyProfile.copy,
			'screenProfile.hideProfile' => 'Hide profile',
			'screenProfile.block' => 'Block',
			'screenProfile.unblock' => 'Unblock',
			'screenProfile.blockTitle' => ({required Object name}) => 'Block ${name}?',
			'screenProfile.blockMessage' => 'They won\'t be able to message or call you or see your last seen, photo, bio or birthday. We won\'t tell them.',
			'screenProfile.blockedNote' => 'You blocked this user',
			'screenHideProfile.title' => 'Hide profile',
			'screenHideProfile.description' => 'The person disappears from your Contacts, Calls, and Chats on this device. To show them again, type “/passphrase” in search. The passphrase is stored only as a hash and never leaves the device.',
			'screenHideProfile.phrasePlaceholder' => 'Passphrase',
			'screenHideProfile.hideAction' => 'Hide',
			'screenHideProfile.resetAction' => 'Reset passphrase',
			'screenHideProfile.errorEmptyPhrase' => 'Enter a passphrase to hide the profile.',
			'screenContacts.title' => 'Contacts',
			'screenContacts.onIperon' => 'On Iperon',
			'screenContacts.onContacts' => 'On Contacts',
			'screenContacts.cloudContacts' => 'Cloud contacts',
			'screenContacts.invite' => 'Invite',
			'screenContacts.inviteAction' => 'Invite',
			'screenContacts.search' => 'Search',
			'screenContacts.permissionTitle' => 'Contacts access needed',
			'screenContacts.permissionMessage' => 'Allow access to your contacts to find friends already on Iperon. Your phone numbers are matched privately and never revealed to the server.',
			'screenContacts.allowAccess' => 'Allow access',
			'screenContacts.openSettings' => 'Open settings',
			'screenContacts.empty' => 'No contacts found',
			'screenContacts.searchingBook' => 'Looking for contacts in your address book…',
			'screenContacts.inviteMessage' => 'Let\'s chat on Iperon',
			'screenContacts.statusOnline' => 'online',
			'screenContacts.statusLastSeenRecently' => 'last seen recently',
			'screenContacts.statusLastSeen' => ({required Object date}) => 'last seen ${date}',
			'screenContacts.addByNumber' => 'Add by number',
			'screenContacts.addContact' => 'Add contact',
			'screenContacts.addByNumberHint' => 'Phone number',
			'screenContacts.addFirstName' => 'First name',
			'screenContacts.addLastName' => 'Last name',
			'screenContacts.add' => 'Add',
			'screenContacts.addInvalidNumber' => 'Invalid phone number',
			'screenContacts.addFailed' => 'Couldn’t add contact',
			'screenContacts.validationCloudLimitReached' => 'Cloud contacts limit reached',
			'screenContacts.addSyncHint' => 'This contact will be available on all your devices',
			'screenContacts.remove' => 'Remove',
			'screenContacts.removeTitle' => 'Remove contact?',
			'screenContacts.removeMessage' => 'They will no longer be able to call you unless your call privacy allows everyone.',
			'screenContacts.editContact' => 'Edit Contact',
			'screenContacts.addToContacts' => 'Add to Contacts',
			'screenContacts.removeContact' => 'Delete Contact',
			'screenContacts.removeFailed' => 'Couldn\'t delete the contact',
			'screenCalls.newCall' => 'New call',
			'screenCalls.clearHistory' => 'Clear call history',
			'screenCalls.groupAudio' => 'Group audio call',
			'screenCalls.groupVideo' => 'Group video call',
			'screenCalls.pickTitle' => 'Who to call',
			'screenCalls.pickSelected' => ({required Object n, required Object max}) => 'Selected: ${n} of ${max}',
			'screenCalls.pickCall' => 'Call',
			'screenCalls.title' => 'Calls',
			'screenCalls.empty' => 'Your calls will appear here',
			'screenCalls.emptyMissed' => 'No missed calls',
			'screenCalls.comingSoon' => 'Calls will arrive in the next update',
			'screenCalls.permissionTitle' => 'Microphone access needed',
			'screenCalls.permissionMessage' => 'Allow microphone access to make and receive calls on Iperon.',
			'screenCalls.notificationPermissionTitle' => 'Enable call notifications',
			'screenCalls.notificationPermissionMessage' => 'Allow notifications so you can see incoming calls even when Iperon is in the background.',
			'screenCalls.permissionsTitle' => 'Set up calls',
			'screenCalls.permissionsMessage' => 'Allow microphone and notifications so you can make calls and see incoming ones on Iperon.',
			'screenCalls.pipPermissionTitle' => 'Mini window during calls',
			'screenCalls.pipPermissionMessage' => 'Allow Picture-in-Picture so a video call keeps playing in a small window over your screen when you minimize Iperon.',
			'screenCalls.allowAccess' => 'Allow access',
			'screenCalls.openSettings' => 'Open settings',
			'screenCalls.search' => 'Search',
			'screenCalls.filterAll' => 'All',
			'screenCalls.filterMissed' => 'Missed',
			'screenCalls.incoming' => 'Incoming',
			'screenCalls.outgoing' => 'Outgoing',
			'screenCalls.missed' => 'Missed',
			'screenCalls.cancelled' => 'Cancelled',
			'screenCalls.durationSec' => ({required Object s}) => '${s} sec',
			'screenCalls.durationMin' => ({required Object m}) => '${m} min',
			'screenCalls.durationHour' => ({required Object h}) => '${h} h',
			'screenCalls.durationHourMin' => ({required Object h, required Object m}) => '${h} h ${m} min',
			'screenCalls.unknown' => 'Unknown',
			'screenCalls.delete' => 'Delete',
			'screenCalls.clear' => 'Clear',
			'screenCalls.clearTitle' => 'Clear call history?',
			'screenCalls.clearMessage' => 'All call records will be deleted. This cannot be undone.',
			'screenAuth.enterYourMobilePhoneNumber' => 'Enter your mobile phone number',
			'screenAuth.currentlyWeOnlySupportPhoneNumbersFromRussianMobileOperators' => 'Currently, we only support phone numbers from Russian mobile operators',
			'screenAuth.insertDebugPhone' => 'Insert debug phone',
			'screenAuth.callForFree' => 'Call for free',
			'screenAuth.weAreExpectingYourCallWithin' => ({required Object duration}) => 'We are expecting your call within ${duration}',
			'screenAuth.signInWith' => 'Sign in with',
			'screenAuth.signInWithVk' => 'Sign in with VK ID',
			'screenAuth.kContinue' => _root.common.kContinue,
			'screenAuth.invalidPhoneNumber' => 'Invalid phone number',
			'screenAuthModerationApplicationStore.verificationCodeMismatch' => 'Verification code mismatch',
			'screenAuthModerationApplicationStore.moderationApplicationStoreSessionNotFound' => 'Moderation application store session not found',
			'screenAuthModerationApplicationStore.invalidPublicSharedKey' => 'Invalid public shared key',
			'screenAuthModerationApplicationStore.invalidPublicSaltKey' => 'Invalid public salt key',
			'screenAuthModerationApplicationStore.enterTheCode' => 'Enter the code',
			'screenAuthModerationApplicationStore.sentConfirmationCodeToNumber' => ({required Object phoneNumber}) => 'We sent a confirmation code to the number ${phoneNumber}',
			'screenAuthModerationApplicationStore.signatureVerificationFailed' => 'Signature verification failed',
			'screenAuthModerationApplicationStore.serverKeyMismatch' => 'Couldn\'t verify the server. The connection may be intercepted — try another network.',
			'screenAuthCallpasswordConfirmation.weAreExpectingYourCallWithin' => ({required Object duration}) => 'We are expecting your call within ${duration}',
			'screenAuthCallpasswordConfirmation.confirmYourNumberDetail' => ({required Object confirmationPhoneNumberRu}) => 'Call ${confirmationPhoneNumberRu} from the phone number you provided and wait for the call to be disconnected.',
			'screenAuthCallpasswordConfirmation.callForFree' => 'Call for free',
			'screenAuthCallpasswordConfirmation.signatureVerificationFailed' => 'Signature verification failed',
			'screenAuthCallpasswordConfirmation.serverKeyMismatch' => 'Couldn\'t verify the server. The connection may be intercepted — try another network.',
			'inAppNotice.appName' => 'Iperon',
			'inAppNotice.newMessage' => 'New message',
			'grpcError.errorConnectingServer' => 'Error connecting to the server',
			'grpcError.unauthenticated' => 'Unauthenticated',
			'grpcError.unableConnectServer' => 'Unable to connect to the server',
			'grpcError.internalServerError' => 'Internal server error',
			'grpcError.unknownError' => 'Unknown error',
			'grpcError.accountAlreadyAdded' => 'This account is already added on this device',
			'dateTime.relativeDateTimeToday' => ({required Object time}) => 'today at ${time}',
			'dateTime.relativeDateTimeYesterday' => ({required Object time}) => 'yesterday at ${time}',
			'dateTime.relativeDateTimeOther' => ({required Object date, required Object time}) => '${date} at ${time}',
			'screenCall.addParticipant' => 'Add participant',
			'screenCall.addParticipantEmpty' => 'No one to add',
			'screenCall.inviteDeclined' => ({required Object name}) => '${name} declined the call',
			'screenCall.inviteBusy' => ({required Object name}) => '${name} is busy',
			'screenCall.inviteNoAnswer' => ({required Object name}) => '${name} didn\'t answer',
			'screenCall.inviteSomeone' => 'Invitee',
			'screenCall.groupInvite' => 'Group call',
			'screenCall.groupCallTitle' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} participant', other: '${n} participants', ), 
			'screenCall.you' => 'You',
			'screenCall.inviteRinging' => 'ringing…',
			'screenCall.fullTitle' => 'Call is full',
			'screenCall.fullMessage' => 'A call can have up to 8 participants.',
			'screenCall.title' => 'Call',
			'screenCall.returnToCall' => 'Tap to return to the call',
			'screenCall.collapseCard' => 'Collapse',
			'screenCall.bannerRinging' => 'Call',
			'screenCall.bannerActive' => 'In call',
			'screenCall.bannerLocalOnHold' => 'You\'re on another call',
			'screenCall.bannerOnHold' => 'On another call',
			'screenCall.bannerReconnecting' => 'Reconnecting…',
			'screenCall.incomingAudio' => 'Incoming call',
			'screenCall.incomingVideo' => 'Incoming video call',
			'screenCall.calling' => 'Calling…',
			'screenCall.connecting' => 'Connecting…',
			'screenCall.connectingAttempt' => ({required Object n, required Object total}) => 'Connecting… · attempt ${n}/${total}',
			'screenCall.talking' => 'In call',
			'screenCall.endedRejected' => 'Call declined',
			'screenCall.endedFailed' => 'Couldn’t connect',
			'screenCall.endedBusy' => 'Busy',
			'screenCall.endedNotAllowed' => 'Can’t call this user',
			'screenCall.notAllowedTitle' => 'Call not available',
			'screenCall.notAllowedMessage' => 'This user only accepts calls from their contacts. They need to add you before you can call them.',
			'screenCall.endedCallsDisabled' => 'User doesn’t accept calls',
			'screenCall.callsDisabledTitle' => 'User doesn’t accept calls',
			'screenCall.callsDisabledMessage' => 'Incoming calls are turned off on all of this user’s devices.',
			'screenCall.deviceBusyTitle' => 'You’re already on a call',
			'screenCall.deviceBusyMessage' => 'Your phone is busy with another call. End the current call before making a new one.',
			'screenCall.endedNoConnection' => 'No internet connection',
			'screenCall.endedUnavailable' => 'Subscriber unavailable',
			'screenCall.endedConnectionLost' => 'Connection lost',
			'screenCall.endedPeerNotJoined' => 'The caller didn’t join',
			'screenCall.endedAnsweredElsewhere' => 'Answered on another device',
			'screenCall.ended' => 'Call ended',
			'screenCall.decline' => 'Decline',
			'screenCall.accept' => 'Accept',
			'screenCall.hangup' => 'End',
			'screenCall.micOn' => 'Unmute',
			'screenCall.micOff' => 'Mute',
			'screenCall.speakerOn' => 'Speaker on',
			'screenCall.speakerOff' => 'Speaker off',
			'screenCall.audioOutput' => 'Speaker',
			'screenCall.audioOutputTitle' => 'Audio output',
			'screenCall.routeEarpiece' => 'Phone',
			'screenCall.routeSpeaker' => 'Speaker',
			'screenCall.routeWiredHeadset' => 'Headphones',
			'screenCall.routeBluetooth' => 'Bluetooth',
			'screenCall.routeHearingAid' => 'Hearing aid',
			'screenCall.routeCar' => 'Car',
			'screenCall.routeUnknown' => 'Other',
			'screenCall.routeUnavailable' => 'No audio outputs available',
			'screenCall.cameraOn' => 'Camera on',
			'screenCall.cameraOff' => 'Camera off',
			'screenCall.startVideo' => 'Video',
			'screenCall.switchCamera' => 'Flip camera',
			'screenCall.qualityPoor' => 'Poor connection',
			'screenCall.qualityGood' => 'Good connection',
			'screenCall.qualityExcellent' => 'Excellent connection',
			'screenCall.localOnHold' => 'You\'re on another call — they can\'t hear you',
			'screenCall.remoteMicMuted' => 'Their microphone is off',
			'screenCall.remoteOnHold' => 'They\'re on another call',
			'screenCall.reconnecting' => 'Reconnecting…',
			'screenCall.remoteReconnecting' => 'Waiting for them to reconnect…',
			'screenCall.encrypted' => 'End-to-end encrypted',
			'screenCall.notEncrypted' => 'Not end-to-end encrypted',
			'screenCall.verifyEmoji' => 'Compare these emoji with the other person',
			'screenCall.sharingPickTitle' => 'What would you like to share?',
			'screenCall.sharingPickScreens' => 'Screens',
			'screenCall.sharingPickWindows' => 'Windows',
			'screenCall.sharingPickShare' => ({required Object name}) => 'Share “${name}”',
			'screenCall.sharingPermissionTitle' => 'Screen recording isn’t allowed',
			'screenCall.sharingPermissionHint' => 'Allow screen recording in System Settings → Privacy & Security → Screen Recording. macOS will then ask you to reopen Iperon.',
			'screenCall.sharingPermissionSettings' => 'Open settings',
			'screenCall.sharingRestartHint' => 'Screen recording permission granted. Restart Iperon to share your screen in a call.',
			'screenCall.sharingNoSourcesTitle' => 'Couldn’t list screens and windows',
			'screenCall.sharingNoSourcesHint' => 'Try again. If it keeps failing, restart Iperon.',
			'screenCall.sharingFailed' => 'Couldn’t start screen sharing',
			'screenCall.sharingScreenTitle' => 'Screen sharing',
			'screenCall.more' => 'More',
			'screenCall.shareScreen' => 'Share screen',
			'screenCall.sharingCancel' => 'Cancel',
			'screenCall.stopSharing' => 'Stop sharing',
			'screenCall.sharingScreen' => 'You’re sharing your screen',
			_ => null,
		} ?? switch (path) {
			'screenCall.peerSharingScreen' => ({required Object name}) => '${name} is sharing their screen',
			'passkey.title' => 'Passkeys',
			'passkey.description' => 'Passkeys are stored securely in your password manager.',
			'passkey.add' => 'Add a passkey',
			'passkey.genericName' => 'Passkey',
			'passkey.created' => ({required Object date}) => 'Added ${date}',
			'passkey.lastUsed' => ({required Object date}) => 'Signed in ${date}',
			'passkey.alreadyOnThisDevice' => 'This account already has a passkey on this device. Add one on another device or in a different password manager.',
			'passkey.delete' => 'Delete',
			'passkey.deleteConfirmTitle' => 'Delete passkey?',
			'passkey.deleteConfirmMessage' => 'You won\'t be able to sign in with this passkey anymore.',
			'passkey.loadError' => 'Couldn\'t load passkeys',
			'passkey.retry' => 'Retry',
			'passkey.verificationFailed' => 'Couldn\'t verify the passkey. Please try again.',
			'passkey.ceremonyExpired' => 'The request expired. Please try again.',
			'passkey.unknownCredential' => 'This passkey isn\'t recognized.',
			'passkey.alreadyRegistered' => 'This passkey is already registered.',
			'passkey.notFound' => 'Passkey not found.',
			'yandex.failed' => 'Couldn\'t sign in with Yandex. Please try again.',
			'yandex.invalidToken' => 'Couldn\'t verify the Yandex sign-in. Please try again.',
			'yandex.phoneMissing' => 'Your Yandex ID has no phone number. Add one in Yandex ID or sign in with your phone number.',
			'yandex.invalidPhone' => 'The phone number in your Yandex ID can\'t be used to sign in. Sign in with your phone number.',
			'yandex.unavailable' => 'Yandex ID is unavailable right now. Please try again later.',
			'vk.failed' => 'Couldn\'t sign in with VK ID. Please try again.',
			'vk.invalidToken' => 'Couldn\'t verify the VK ID sign-in. Please try again.',
			'vk.phoneMissing' => 'VK ID didn\'t provide the account\'s phone number. Sign in with your phone number.',
			'vk.invalidPhone' => 'The phone number in your VK ID can\'t be used to sign in. Sign in with your phone number.',
			'vk.unavailable' => 'VK ID is unavailable right now. Please try again later.',
			'chatAction.createdYou' => ({required Object title}) => 'You created the group «${title}»',
			'chatAction.created' => ({required Object name, required Object title}) => '${name} created the group «${title}»',
			'chatAction.addedYou' => ({required Object names}) => 'You added ${names}',
			'chatAction.added' => ({required Object name, required Object names}) => '${name} added ${names}',
			'chatAction.joinedYou' => 'You joined the group',
			'chatAction.joined' => ({required Object name}) => '${name} joined the group',
			'chatAction.leftYou' => 'You left the group',
			'chatAction.left' => ({required Object name}) => '${name} left the group',
			'chatAction.removedYou' => ({required Object names}) => 'You removed ${names}',
			'chatAction.removed' => ({required Object name, required Object names}) => '${name} removed ${names}',
			'chatAction.titleYou' => ({required Object title}) => 'You changed the group name to «${title}»',
			'chatAction.title' => ({required Object name, required Object title}) => '${name} changed the group name to «${title}»',
			'chatAction.photoYou' => 'You changed the group photo',
			'chatAction.photo' => ({required Object name}) => '${name} changed the group photo',
			'chatAction.photoRemovedYou' => 'You removed the group photo',
			'chatAction.photoRemoved' => ({required Object name}) => '${name} removed the group photo',
			'chatAction.youObject' => 'you',
			'chatAction.restrictedTitle' => 'Not everyone was added',
			'chatAction.restricted' => ({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${count} person wasn\'t added: their privacy settings don\'t allow adding them to groups and channels.', other: '${count} people weren\'t added: their privacy settings don\'t allow adding them to groups and channels.', ), 
			'chatAction.deleteGroupMessage' => 'The group will be deleted for all members.',
			'chatAction.deleteChannelMessage' => 'The channel will be deleted for all subscribers.',
			'chatAction.failed' => 'Couldn\'t complete the action. Please try again.',
			'chatAction.titleInvalid' => 'The group name must be 1 to 128 characters.',
			'chatAction.groupsDisabled' => 'Groups are unavailable right now.',
			'chatAction.channelsDisabled' => 'Channels are unavailable right now.',
			'chatAction.channelCreated' => ({required Object title}) => 'Channel «${title}» created',
			'chatAction.channelTitle' => ({required Object title}) => 'Channel name changed to «${title}»',
			'chatAction.channelPhoto' => 'Channel photo updated',
			'chatAction.channelPhotoRemoved' => 'Channel photo removed',
			'chatAction.ownerYou' => ({required Object names}) => 'You transferred group ownership: ${names}',
			'chatAction.owner' => ({required Object name, required Object names}) => '${name} transferred group ownership: ${names}',
			'chatAction.rightsTooWide' => 'You can\'t grant rights you don\'t have.',
			'chatAction.rankInvalid' => 'The title must be 16 characters or fewer.',
			'chatAction.membersLimit' => 'The group has reached the member limit.',
			'chatAction.chatWriteForbidden' => 'You can only read this group.',
			'chatAction.chatBlocked' => 'This chat is blocked by moderation for violating the rules.',
			'chatAction.passwordInvalid' => 'Wrong cloud password.',
			'chatAction.permissionDenied' => 'You don\'t have permission for this action.',
			'chatAction.banned' => 'You are banned from this group.',
			'chatAction.groupsLimit' => 'You are already in the maximum number of groups.',
			'chatAction.linkInvalid' => 'This link is invalid or has expired.',
			'chatAction.linksLimit' => 'The invite link limit has been reached.',
			'chatAction.usernameTaken' => 'This link is already taken.',
			'chatAction.usernameInvalid' => 'The link must be 5–24 characters: Latin letters, digits and «_».',
			'chatAction.newcomerRestricted' => 'You joined this group recently: for now you can only send text without links or media.',
			'chatAction.slowModeWait' => 'Slow mode is on in this group — the message will be sent when the wait is over.',
			'chatAction.pollClosed' => 'This poll has already ended.',
			'chatAction.pollForward' => 'Polls can\'t be forwarded.',
			'chatAction.mediaInvalid' => 'Couldn\'t change the attachments: this combination or type of attachments isn\'t allowed in this message.',
			'chatAction.reactionsLimit' => 'This post already has the maximum number of different reactions. You can only add one that\'s already there.',
			'chatAction.subscribeRequired' => 'Subscribe to the channel to react and vote in polls.',
			'chatAction.commentsDisabled' => 'Comments are turned off for this post.',
			'chatAction.commentsClosed' => 'Comments on this post are closed — you can only read them.',
			'chatAction.commentsSubscribersOnly' => 'Only channel subscribers can comment.',
			'chatAction.commentsTooNew' => ({required Object time}) => 'You subscribed to the channel recently — you can comment from ${time}.',
			'chatTtl.title' => 'Auto-delete',
			'chatTtl.titleLong' => 'Auto-delete messages',
			'chatTtl.off' => 'Off',
			'chatTtl.turnOff' => 'Turn off',
			'chatTtl.other' => 'Other…',
			'chatTtl.customTitle' => 'Delete after',
			'chatTtl.done' => 'Done',
			'chatTtl.days' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} day', other: '${n} days', ), 
			'chatTtl.weeks' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} week', other: '${n} weeks', ), 
			'chatTtl.months' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} month', other: '${n} months', ), 
			'chatTtl.years' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} year', other: '${n} years', ), 
			'chatTtl.chatFooter' => 'New messages in this chat will be deleted for you and the other person after the selected time.',
			'chatTtl.defaultFooter' => 'In chats you start, new messages will be deleted after the selected time. Existing chats are not affected.',
			'chatTtl.serviceYou' => ({required Object period}) => 'You set messages to auto-delete in ${period}',
			'chatTtl.serviceYouOff' => 'You disabled auto-delete',
			'chatTtl.service' => ({required Object name, required Object period}) => '${name} set messages to auto-delete in ${period}',
			'chatTtl.serviceOff' => ({required Object name}) => '${name} disabled auto-delete',
			'chatTtl.restricted' => 'The other person has restricted who can message them, so auto-delete can\'t be changed.',
			'chatNoForwards.disable' => 'Disable sharing',
			'chatNoForwards.allow' => 'Enable sharing',
			'chatNoForwards.requestAllow' => 'Ask to enable sharing',
			'chatNoForwards.serviceYouOn' => 'You disabled copying and forwarding in this chat',
			'chatNoForwards.serviceYouOff' => 'You enabled copying and forwarding in this chat',
			'chatNoForwards.serviceOn' => ({required Object name}) => '${name} disabled copying and forwarding in this chat',
			'chatNoForwards.serviceOff' => ({required Object name}) => '${name} enabled copying and forwarding in this chat',
			'chatNoForwards.serviceYouRefused' => 'You declined the request to enable sharing',
			'chatNoForwards.serviceRefused' => ({required Object name}) => '${name} declined the request to enable sharing',
			'chatNoForwards.requestYou' => 'You asked to enable copying and forwarding',
			'chatNoForwards.request' => ({required Object name}) => '${name} asks to enable copying and forwarding',
			'chatNoForwards.accept' => 'Enable',
			'chatNoForwards.refuse' => 'Decline',
			'chatNoForwards.requestExpired' => 'This request is no longer valid.',
			'chatNoForwards.restricted' => 'Copying and forwarding are disabled in this chat.',
			'secretChat.start' => 'Start Secret Chat',
			'secretChat.title' => 'Secret Chat',
			'secretChat.waitingFor' => ({required Object name}) => 'Waiting for ${name} to get online…',
			'secretChat.waitingShort' => 'Waiting for the contact…',
			'secretChat.created' => 'Secret chat created',
			'secretChat.closed' => 'Secret chat closed',
			'secretChat.closedHint' => 'No new messages will arrive here. The history is kept only on this device.',
			'secretChat.deleteChatShort' => 'Delete chat',
			'secretChat.deleteClosedConfirm' => 'The history will be deleted from this device.',
			'secretChat.intro' => 'Messages in this chat use end-to-end encryption: only you and your contact can read them, the server can\'t. The chat exists only on this device — it isn\'t on your other devices and isn\'t stored in the cloud.',
			'secretChat.inputPlaceholder' => 'Secret message',
			'secretChat.encryptionKey' => 'Encryption Key',
			'secretChat.keyDescription' => ({required Object name}) => 'If these emoji match the ones ${name} sees, your chat is 100% end-to-end encrypted. Compare them in person or during a call.',
			'secretChat.keyNotReady' => 'The key will appear once your contact connects.',
			'secretChat.delete' => 'Delete Secret Chat',
			'secretChat.deleteConfirm' => 'The chat will be closed and deleted for you and your contact.',
			'secretChat.deleteMessage' => 'Delete for both',
			'secretChat.copy' => 'Copy',
			'secretChat.sendFailed' => 'Message not sent: the chat isn\'t ready yet.',
			'secretChat.errorPremiumRequired' => 'Secret chats are available with Premium.',
			'secretChat.errorPeerUnsupported' => 'Your contact has no device that supports secret chats. Ask them to update the app.',
			'secretChat.errorPeerDeclined' => 'Your contact doesn’t accept new secret chats.',
			'secretChat.errorDisabled' => 'Secret chats are unavailable right now.',
			'secretChat.errorFrozen' => 'Secret chats are temporarily paused.',
			'secretChat.errorPrivacyRestricted' => 'This person restricted who can message them.',
			'secretChat.errorFlood' => 'Too many requests. Try again later.',
			'secretChat.errorGeneric' => 'Couldn\'t start a secret chat.',
			'secretChat.ttl' => 'Self-destruct timer',
			'secretChat.ttlOff' => 'Off',
			'secretChat.ttlShortDays' => ({required Object n}) => '${n}d',
			'secretChat.ttlShortHours' => ({required Object n}) => '${n}h',
			'secretChat.ttlFooter' => 'New messages will be deleted for you and your contact this long after they are read.',
			'secretChat.ttlSeconds' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} second', other: '${n} seconds', ), 
			'secretChat.ttlMinutes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} minute', other: '${n} minutes', ), 
			'secretChat.ttlHours' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} hour', other: '${n} hours', ), 
			'secretChat.ttlDays' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} day', other: '${n} days', ), 
			'secretChat.ttlWeeks' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} week', other: '${n} weeks', ), 
			'secretChat.ttlServiceYou' => ({required Object period}) => 'You set the self-destruct timer to ${period}',
			'secretChat.ttlServiceYouOff' => 'You disabled the self-destruct timer',
			'secretChat.ttlService' => ({required Object name, required Object period}) => '${name} set the self-destruct timer to ${period}',
			'secretChat.ttlServiceOff' => ({required Object name}) => '${name} disabled the self-destruct timer',
			'secretChat.screenshotYou' => 'You took a screenshot',
			'secretChat.screenshot' => ({required Object name}) => '${name} took a screenshot',
			'systemNotice.subtitle' => 'Service notifications',
			'systemNotice.newLoginTitle' => 'New login',
			'systemNotice.newLogin' => 'Someone logged in to your account from a new device.',
			'systemNotice.device' => ({required Object value}) => 'Device: ${value}',
			'systemNotice.app' => ({required Object value}) => 'App: Iperon ${value}',
			'systemNotice.location' => ({required Object value}) => 'Location: ${value}',
			'systemNotice.ip' => ({required Object value}) => 'IP address: ${value}',
			'systemNotice.method' => ({required Object value}) => 'Login method: ${value}',
			'systemNotice.methodCallPassword' => 'phone call',
			'systemNotice.methodSms' => 'SMS',
			'systemNotice.methodPasskey' => 'passkey',
			'systemNotice.methodYandex' => 'Yandex ID',
			'systemNotice.methodVk' => 'VK ID',
			'systemNotice.notMeHint' => 'If this wasn\'t you, tap “Not me” to end that session, and turn on a cloud password.',
			'systemNotice.cloudPasswordSetTitle' => 'Cloud password enabled',
			'systemNotice.cloudPasswordSet' => 'A cloud password is now required to log in to your account on a new device.',
			'systemNotice.cloudPasswordChangedTitle' => 'Cloud password changed',
			'systemNotice.cloudPasswordChanged' => 'The cloud password of your account has been changed.',
			'systemNotice.cloudPasswordDisabledTitle' => 'Cloud password disabled',
			'systemNotice.cloudPasswordDisabled' => 'Two-step verification is off: a cloud password is no longer required to log in.',
			'systemNotice.cloudPasswordResetTitle' => 'Cloud password reset',
			'systemNotice.cloudPasswordReset' => 'Your cloud password was reset with a code from the email and set again.',
			'systemNotice.cloudPasswordWrongTitle' => 'Failed login attempt',
			'systemNotice.cloudPasswordWrong' => 'Someone confirmed a login to your account but entered a wrong cloud password. They were not logged in.',
			'systemNotice.cloudPasswordWrongHint' => 'If this wasn\'t you, someone knows your login code. Never share it and keep your cloud password on.',
			'systemNotice.recoveryEmailSetTitle' => 'Recovery email confirmed',
			'systemNotice.recoveryEmailSet' => ({required Object email}) => 'You can now reset your cloud password via ${email}.',
			'systemNotice.recoveryEmailSetNoEmail' => 'You can now reset your cloud password via email.',
			'systemNotice.passkeyAddedTitle' => 'Passkey added',
			'systemNotice.passkeyAdded' => ({required Object label}) => 'Passkey “${label}” was added to your account: it lets you log in without a phone call.',
			'systemNotice.passkeyAddedNoLabel' => 'A passkey was added to your account: it lets you log in without a phone call.',
			'systemNotice.passkeyRemovedTitle' => 'Passkey removed',
			'systemNotice.passkeyRemoved' => 'A passkey was removed from your account.',
			'systemNotice.unknown' => 'Service notification. Update the app to read it.',
			'systemNotice.devices' => 'Devices',
			'systemNotice.notMe' => 'Not me',
			'systemNotice.notMeTitle' => 'End this session?',
			'systemNotice.notMeMessage' => ({required Object device}) => '“${device}” will be logged out of your account.',
			'systemNotice.notMeMessageUnknown' => 'This device will be logged out of your account.',
			'systemNotice.terminate' => 'End session',
			'systemNotice.terminatedTitle' => 'Session ended',
			'systemNotice.terminatedMessage' => 'Turn on a cloud password: with it, nobody can log in on a new device, even with your login code.',
			'systemNotice.enableCloudPassword' => 'Turn on cloud password',
			'systemNotice.later' => 'Later',
			'systemNotice.terminateFailed' => 'Couldn\'t end the session. Please try again.',
			'authQr.title' => 'Log in to Iperon',
			'authQr.step1' => 'Open Iperon on your phone',
			'authQr.step2' => 'Go to Settings → Devices → Link a device',
			'authQr.step3' => 'Point your phone at this QR code',
			'authQr.completing' => 'Logging in…',
			'authQr.retry' => 'Retry',
			'authQr.phoneLogin' => 'Log in with phone number (debug)',
			'deviceLink.linkDevice' => 'Link a device',
			'deviceLink.hint' => 'Open Iperon on your computer and point the camera at the QR code',
			'deviceLink.confirmTitle' => 'Log in on this device?',
			'deviceLink.confirmMessage' => 'Confirm only if this is your computer and you opened Iperon on it yourself.',
			'deviceLink.confirm' => 'Log in',
			'deviceLink.linked' => 'Device linked',
			'deviceLink.invalidCode' => 'This is not an Iperon login QR code',
			'deviceLink.cameraDenied' => 'No camera access. Allow it in settings.',
			'qrLogin.expired' => 'The QR code has expired — scan a new one on your computer',
			'auth.accountBlocked' => 'Account blocked',
			'appUpdate.title' => 'Update the app',
			'appUpdate.text' => 'This version of Iperon is out of date and no longer supported. Install the new one to continue.',
			'appUpdate.button' => 'Update',
			'appUpdate.version' => ({required Object current, required Object minimal}) => 'Installed ${current}, ${minimal} or newer is required.',
			'appUpdate.bannerTitle' => ({required Object version}) => 'Version ${version} is available',
			'appUpdate.bannerText' => 'Install the new version of Iperon with fixes and new features.',
			'appUpdate.downloading' => ({required Object percent}) => 'Downloading the update… ${percent}%',
			'appUpdate.mobileTitle' => 'Download over mobile data?',
			'appUpdate.mobileText' => ({required Object size}) => 'The update is about ${size} MB. You can wait for Wi-Fi.',
			'appUpdate.mobileDownload' => 'Download',
			'appUpdate.permissionTitle' => 'Allow installing updates',
			'appUpdate.permissionText' => 'To update Iperon right from the app, Android will ask for permission. In settings, turn on «Allow from this source» and come back.',
			'appUpdate.failed' => 'Couldn\'t install the update',
			'appUpdate.openInBrowser' => 'In browser',
			'screenAuthBlocked.title' => 'Account blocked',
			'screenAuthBlocked.text' => 'You can\'t sign in to this account right now: it has been blocked for violating the Iperon rules.',
			'screenAuthBlocked.reason' => ({required Object reason}) => 'Reason: ${reason}',
			'screenAuthBlocked.until' => ({required Object date}) => 'The block lasts until ${date}.',
			'screenAuthBlocked.forever' => 'The block is permanent.',
			'screenAuthBlocked.support' => 'If you think this is a mistake, contact support:',
			'screenAuthBlocked.back' => 'Back',
			'screenAuthBlocked.reasons.spam' => 'spam',
			'screenAuthBlocked.reasons.fraud' => 'fraud',
			'screenAuthBlocked.reasons.abuse' => 'abuse and threats',
			'screenAuthBlocked.reasons.illegal' => 'illegal content',
			'screenAuthBlocked.reasons.rules' => 'rules violation',
			'report.title' => 'Report',
			'report.question' => 'What\'s wrong? Moderators will see the reason and comment; the reported person won\'t know who reported them.',
			'report.comment' => 'Comment (optional)',
			'report.send' => 'Send',
			'report.thanks' => 'Thank you! Moderators will review the report.',
			'report.offline' => 'No connection — the report was not sent.',
			'report.flood' => 'Too many reports in a row. Please try later.',
			'report.failed' => 'Could not send the report. Please try again.',
			'report.reasons.spam' => 'Spam',
			'report.reasons.violence' => 'Violence and threats',
			'report.reasons.pornography' => 'Pornography',
			'report.reasons.childAbuse' => 'Child abuse',
			'report.reasons.drugs' => 'Drugs',
			'report.reasons.personalData' => 'Someone else\'s personal data',
			'report.reasons.fake' => 'Fake or impersonation',
			'report.reasons.copyright' => 'Copyright infringement',
			'report.reasons.other' => 'Other',
			'accountDeletion.title' => 'Account deletion',
			'accountDeletion.autoDeleteTitle' => 'Delete account if inactive',
			'accountDeletion.autoDeleteShortTitle' => 'Delete account after',
			'accountDeletion.autoDeleteDescription' => 'If you do not open Iperon during the selected period, your account and personal data will be deleted. Messages will remain with your contacts.',
			'accountDeletion.months' => ({required Object count}) => '${count} months',
			'accountDeletion.warning' => 'Your account will be deleted after 7 days. You can cancel until deletion starts. Your profile, contacts, settings, cloud password and secret chats will be deleted. Messages in regular chats will remain with your contacts.',
			'accountDeletion.phonePlaceholder' => 'Full phone number',
			'accountDeletion.passwordPlaceholder' => 'Cloud password (if enabled)',
			'accountDeletion.confirm' => 'Delete my account in 7 days',
			'accountDeletion.cancel' => 'Cancel account deletion',
			'accountDeletion.scheduled' => ({required Object date, required Object remaining}) => 'Account deletion is scheduled for ${date} (${remaining}).',
			'accountDeletion.remaining' => ({required Object parts}) => '${parts} left',
			'accountDeletion.remainingDays' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} day', other: '${n} days', ), 
			'accountDeletion.remainingHours' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} hour', other: '${n} hours', ), 
			'accountDeletion.remainingMinutes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} minute', other: '${n} minutes', ), 
			'accountDeletion.requestError' => 'Could not complete the operation. Check the network and cloud password.',
			'accountDeletion.keep' => 'Keep account',
			'accountDeletion.scheduledNotice' => ({required Object date}) => 'Your account is scheduled for deletion on ${date}. You can cancel until deletion starts.',
			'accountDeletion.cancelledNotice' => 'Account deletion has been cancelled.',
			'accountDeletion.autoWarningNotice' => ({required Object date}) => 'Your account will be deleted due to inactivity on ${date}.',
			'accountDeletion.autoExtendedNotice' => ({required Object date}) => 'Account auto-deletion has been moved to ${date}.',
			'accountDeletion.deletedAccount' => 'Deleted account',
			_ => null,
		};
	}
}
