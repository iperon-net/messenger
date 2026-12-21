// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'settings_device.dart';

class SettingsDeviceModelMapper extends ClassMapperBase<SettingsDeviceModel> {
  SettingsDeviceModelMapper._();

  static SettingsDeviceModelMapper? _instance;
  static SettingsDeviceModelMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = SettingsDeviceModelMapper._());
      DarkModeModelMapper.ensureInitialized();
      ColorThemeModelMapper.ensureInitialized();
      VideoMessageShapeMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'SettingsDeviceModel';

  static AppLocale? _$locale(SettingsDeviceModel v) => v.locale;
  static const Field<SettingsDeviceModel, AppLocale> _f$locale = Field(
    'locale',
    _$locale,
    opt: true,
  );
  static DarkModeModel _$darkMode(SettingsDeviceModel v) => v.darkMode;
  static const Field<SettingsDeviceModel, DarkModeModel> _f$darkMode = Field(
    'darkMode',
    _$darkMode,
    opt: true,
    def: DarkModeModel.system,
  );
  static ColorThemeModel _$colorTheme(SettingsDeviceModel v) => v.colorTheme;
  static const Field<SettingsDeviceModel, ColorThemeModel> _f$colorTheme =
      Field('colorTheme', _$colorTheme, opt: true, def: ColorThemeModel.blue);
  static bool _$isBlurOnInactive(SettingsDeviceModel v) => v.isBlurOnInactive;
  static const Field<SettingsDeviceModel, bool> _f$isBlurOnInactive = Field(
    'isBlurOnInactive',
    _$isBlurOnInactive,
    opt: true,
    def: false,
  );
  static List<int> _$passcode(SettingsDeviceModel v) => v.passcode;
  static const Field<SettingsDeviceModel, List<int>> _f$passcode = Field(
    'passcode',
    _$passcode,
    opt: true,
    def: const [],
  );
  static bool _$passcodeBiometric(SettingsDeviceModel v) => v.passcodeBiometric;
  static const Field<SettingsDeviceModel, bool> _f$passcodeBiometric = Field(
    'passcodeBiometric',
    _$passcodeBiometric,
    opt: true,
    def: false,
  );
  static int _$passcodeAutoLock(SettingsDeviceModel v) => v.passcodeAutoLock;
  static const Field<SettingsDeviceModel, int> _f$passcodeAutoLock = Field(
    'passcodeAutoLock',
    _$passcodeAutoLock,
    opt: true,
    def: 0,
  );
  static bool _$passcodeForceLocked(SettingsDeviceModel v) =>
      v.passcodeForceLocked;
  static const Field<SettingsDeviceModel, bool> _f$passcodeForceLocked = Field(
    'passcodeForceLocked',
    _$passcodeForceLocked,
    opt: true,
    def: false,
  );
  static int _$passcodeBackgroundedAt(SettingsDeviceModel v) =>
      v.passcodeBackgroundedAt;
  static const Field<SettingsDeviceModel, int> _f$passcodeBackgroundedAt =
      Field(
        'passcodeBackgroundedAt',
        _$passcodeBackgroundedAt,
        opt: true,
        def: 0,
      );
  static bool _$passcodeNotificationContent(SettingsDeviceModel v) =>
      v.passcodeNotificationContent;
  static const Field<SettingsDeviceModel, bool> _f$passcodeNotificationContent =
      Field(
        'passcodeNotificationContent',
        _$passcodeNotificationContent,
        opt: true,
        def: false,
      );
  static bool _$chatsDemo(SettingsDeviceModel v) => v.chatsDemo;
  static const Field<SettingsDeviceModel, bool> _f$chatsDemo = Field(
    'chatsDemo',
    _$chatsDemo,
    opt: true,
    def: false,
  );
  static bool _$chatsGroups(SettingsDeviceModel v) => v.chatsGroups;
  static const Field<SettingsDeviceModel, bool> _f$chatsGroups = Field(
    'chatsGroups',
    _$chatsGroups,
    opt: true,
    def: false,
  );
  static bool _$chatsChannels(SettingsDeviceModel v) => v.chatsChannels;
  static const Field<SettingsDeviceModel, bool> _f$chatsChannels = Field(
    'chatsChannels',
    _$chatsChannels,
    opt: true,
    def: false,
  );
  static String _$chatWallpaper(SettingsDeviceModel v) => v.chatWallpaper;
  static const Field<SettingsDeviceModel, String> _f$chatWallpaper = Field(
    'chatWallpaper',
    _$chatWallpaper,
    opt: true,
    def: 'chat',
  );
  static int _$chatWallpaperColor(SettingsDeviceModel v) =>
      v.chatWallpaperColor;
  static const Field<SettingsDeviceModel, int> _f$chatWallpaperColor = Field(
    'chatWallpaperColor',
    _$chatWallpaperColor,
    opt: true,
    def: 0,
  );
  static int _$chatWallpaperIntensity(SettingsDeviceModel v) =>
      v.chatWallpaperIntensity;
  static const Field<SettingsDeviceModel, int> _f$chatWallpaperIntensity =
      Field(
        'chatWallpaperIntensity',
        _$chatWallpaperIntensity,
        opt: true,
        def: 40,
      );
  static String _$quickReaction(SettingsDeviceModel v) => v.quickReaction;
  static const Field<SettingsDeviceModel, String> _f$quickReaction = Field(
    'quickReaction',
    _$quickReaction,
    opt: true,
    def: '❤️',
  );
  static double _$voicePlaybackRate(SettingsDeviceModel v) =>
      v.voicePlaybackRate;
  static const Field<SettingsDeviceModel, double> _f$voicePlaybackRate = Field(
    'voicePlaybackRate',
    _$voicePlaybackRate,
    opt: true,
    def: 1.0,
  );
  static bool _$callsE2ee(SettingsDeviceModel v) => v.callsE2ee;
  static const Field<SettingsDeviceModel, bool> _f$callsE2ee = Field(
    'callsE2ee',
    _$callsE2ee,
    opt: true,
    def: true,
  );
  static bool _$sendWithModifierEnter(SettingsDeviceModel v) =>
      v.sendWithModifierEnter;
  static const Field<SettingsDeviceModel, bool> _f$sendWithModifierEnter =
      Field(
        'sendWithModifierEnter',
        _$sendWithModifierEnter,
        opt: true,
        def: false,
      );
  static bool _$voiceDictation(SettingsDeviceModel v) => v.voiceDictation;
  static const Field<SettingsDeviceModel, bool> _f$voiceDictation = Field(
    'voiceDictation',
    _$voiceDictation,
    opt: true,
    def: false,
  );
  static VideoMessageShape _$videoMessageShape(SettingsDeviceModel v) =>
      v.videoMessageShape;
  static const Field<SettingsDeviceModel, VideoMessageShape>
  _f$videoMessageShape = Field(
    'videoMessageShape',
    _$videoMessageShape,
    opt: true,
    def: VideoMessageShape.circle,
  );
  static String _$microphoneId(SettingsDeviceModel v) => v.microphoneId;
  static const Field<SettingsDeviceModel, String> _f$microphoneId = Field(
    'microphoneId',
    _$microphoneId,
    opt: true,
    def: '',
  );
  static String _$microphoneName(SettingsDeviceModel v) => v.microphoneName;
  static const Field<SettingsDeviceModel, String> _f$microphoneName = Field(
    'microphoneName',
    _$microphoneName,
    opt: true,
    def: '',
  );
  static String _$cameraId(SettingsDeviceModel v) => v.cameraId;
  static const Field<SettingsDeviceModel, String> _f$cameraId = Field(
    'cameraId',
    _$cameraId,
    opt: true,
    def: '',
  );
  static String _$cameraName(SettingsDeviceModel v) => v.cameraName;
  static const Field<SettingsDeviceModel, String> _f$cameraName = Field(
    'cameraName',
    _$cameraName,
    opt: true,
    def: '',
  );
  static String _$speakerId(SettingsDeviceModel v) => v.speakerId;
  static const Field<SettingsDeviceModel, String> _f$speakerId = Field(
    'speakerId',
    _$speakerId,
    opt: true,
    def: '',
  );
  static String _$speakerName(SettingsDeviceModel v) => v.speakerName;
  static const Field<SettingsDeviceModel, String> _f$speakerName = Field(
    'speakerName',
    _$speakerName,
    opt: true,
    def: '',
  );
  static String _$downloadsDir(SettingsDeviceModel v) => v.downloadsDir;
  static const Field<SettingsDeviceModel, String> _f$downloadsDir = Field(
    'downloadsDir',
    _$downloadsDir,
    opt: true,
    def: '',
  );

  @override
  final MappableFields<SettingsDeviceModel> fields = const {
    #locale: _f$locale,
    #darkMode: _f$darkMode,
    #colorTheme: _f$colorTheme,
    #isBlurOnInactive: _f$isBlurOnInactive,
    #passcode: _f$passcode,
    #passcodeBiometric: _f$passcodeBiometric,
    #passcodeAutoLock: _f$passcodeAutoLock,
    #passcodeForceLocked: _f$passcodeForceLocked,
    #passcodeBackgroundedAt: _f$passcodeBackgroundedAt,
    #passcodeNotificationContent: _f$passcodeNotificationContent,
    #chatsDemo: _f$chatsDemo,
    #chatsGroups: _f$chatsGroups,
    #chatsChannels: _f$chatsChannels,
    #chatWallpaper: _f$chatWallpaper,
    #chatWallpaperColor: _f$chatWallpaperColor,
    #chatWallpaperIntensity: _f$chatWallpaperIntensity,
    #quickReaction: _f$quickReaction,
    #voicePlaybackRate: _f$voicePlaybackRate,
    #callsE2ee: _f$callsE2ee,
    #sendWithModifierEnter: _f$sendWithModifierEnter,
    #voiceDictation: _f$voiceDictation,
    #videoMessageShape: _f$videoMessageShape,
    #microphoneId: _f$microphoneId,
    #microphoneName: _f$microphoneName,
    #cameraId: _f$cameraId,
    #cameraName: _f$cameraName,
    #speakerId: _f$speakerId,
    #speakerName: _f$speakerName,
    #downloadsDir: _f$downloadsDir,
  };

  static SettingsDeviceModel _instantiate(DecodingData data) {
    return SettingsDeviceModel(
      locale: data.dec(_f$locale),
      darkMode: data.dec(_f$darkMode),
      colorTheme: data.dec(_f$colorTheme),
      isBlurOnInactive: data.dec(_f$isBlurOnInactive),
      passcode: data.dec(_f$passcode),
      passcodeBiometric: data.dec(_f$passcodeBiometric),
      passcodeAutoLock: data.dec(_f$passcodeAutoLock),
      passcodeForceLocked: data.dec(_f$passcodeForceLocked),
      passcodeBackgroundedAt: data.dec(_f$passcodeBackgroundedAt),
      passcodeNotificationContent: data.dec(_f$passcodeNotificationContent),
      chatsDemo: data.dec(_f$chatsDemo),
      chatsGroups: data.dec(_f$chatsGroups),
      chatsChannels: data.dec(_f$chatsChannels),
      chatWallpaper: data.dec(_f$chatWallpaper),
      chatWallpaperColor: data.dec(_f$chatWallpaperColor),
      chatWallpaperIntensity: data.dec(_f$chatWallpaperIntensity),
      quickReaction: data.dec(_f$quickReaction),
      voicePlaybackRate: data.dec(_f$voicePlaybackRate),
      callsE2ee: data.dec(_f$callsE2ee),
      sendWithModifierEnter: data.dec(_f$sendWithModifierEnter),
      voiceDictation: data.dec(_f$voiceDictation),
      videoMessageShape: data.dec(_f$videoMessageShape),
      microphoneId: data.dec(_f$microphoneId),
      microphoneName: data.dec(_f$microphoneName),
      cameraId: data.dec(_f$cameraId),
      cameraName: data.dec(_f$cameraName),
      speakerId: data.dec(_f$speakerId),
      speakerName: data.dec(_f$speakerName),
      downloadsDir: data.dec(_f$downloadsDir),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static SettingsDeviceModel fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<SettingsDeviceModel>(map);
  }

  static SettingsDeviceModel fromJson(String json) {
    return ensureInitialized().decodeJson<SettingsDeviceModel>(json);
  }
}

mixin SettingsDeviceModelMappable {
  String toJson() {
    return SettingsDeviceModelMapper.ensureInitialized()
        .encodeJson<SettingsDeviceModel>(this as SettingsDeviceModel);
  }

  Map<String, dynamic> toMap() {
    return SettingsDeviceModelMapper.ensureInitialized()
        .encodeMap<SettingsDeviceModel>(this as SettingsDeviceModel);
  }

  SettingsDeviceModelCopyWith<
    SettingsDeviceModel,
    SettingsDeviceModel,
    SettingsDeviceModel
  >
  get copyWith =>
      _SettingsDeviceModelCopyWithImpl<
        SettingsDeviceModel,
        SettingsDeviceModel
      >(this as SettingsDeviceModel, $identity, $identity);
  @override
  String toString() {
    return SettingsDeviceModelMapper.ensureInitialized().stringifyValue(
      this as SettingsDeviceModel,
    );
  }

  @override
  bool operator ==(Object other) {
    return SettingsDeviceModelMapper.ensureInitialized().equalsValue(
      this as SettingsDeviceModel,
      other,
    );
  }

  @override
  int get hashCode {
    return SettingsDeviceModelMapper.ensureInitialized().hashValue(
      this as SettingsDeviceModel,
    );
  }
}

extension SettingsDeviceModelValueCopy<$R, $Out>
    on ObjectCopyWith<$R, SettingsDeviceModel, $Out> {
  SettingsDeviceModelCopyWith<$R, SettingsDeviceModel, $Out>
  get $asSettingsDeviceModel => $base.as(
    (v, t, t2) => _SettingsDeviceModelCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class SettingsDeviceModelCopyWith<
  $R,
  $In extends SettingsDeviceModel,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get passcode;
  $R call({
    AppLocale? locale,
    DarkModeModel? darkMode,
    ColorThemeModel? colorTheme,
    bool? isBlurOnInactive,
    List<int>? passcode,
    bool? passcodeBiometric,
    int? passcodeAutoLock,
    bool? passcodeForceLocked,
    int? passcodeBackgroundedAt,
    bool? passcodeNotificationContent,
    bool? chatsDemo,
    bool? chatsGroups,
    bool? chatsChannels,
    String? chatWallpaper,
    int? chatWallpaperColor,
    int? chatWallpaperIntensity,
    String? quickReaction,
    double? voicePlaybackRate,
    bool? callsE2ee,
    bool? sendWithModifierEnter,
    bool? voiceDictation,
    VideoMessageShape? videoMessageShape,
    String? microphoneId,
    String? microphoneName,
    String? cameraId,
    String? cameraName,
    String? speakerId,
    String? speakerName,
    String? downloadsDir,
  });
  SettingsDeviceModelCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _SettingsDeviceModelCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, SettingsDeviceModel, $Out>
    implements SettingsDeviceModelCopyWith<$R, SettingsDeviceModel, $Out> {
  _SettingsDeviceModelCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<SettingsDeviceModel> $mapper =
      SettingsDeviceModelMapper.ensureInitialized();
  @override
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get passcode =>
      ListCopyWith(
        $value.passcode,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(passcode: v),
      );
  @override
  $R call({
    Object? locale = $none,
    DarkModeModel? darkMode,
    ColorThemeModel? colorTheme,
    bool? isBlurOnInactive,
    List<int>? passcode,
    bool? passcodeBiometric,
    int? passcodeAutoLock,
    bool? passcodeForceLocked,
    int? passcodeBackgroundedAt,
    bool? passcodeNotificationContent,
    bool? chatsDemo,
    bool? chatsGroups,
    bool? chatsChannels,
    String? chatWallpaper,
    int? chatWallpaperColor,
    int? chatWallpaperIntensity,
    String? quickReaction,
    double? voicePlaybackRate,
    bool? callsE2ee,
    bool? sendWithModifierEnter,
    bool? voiceDictation,
    VideoMessageShape? videoMessageShape,
    String? microphoneId,
    String? microphoneName,
    String? cameraId,
    String? cameraName,
    String? speakerId,
    String? speakerName,
    String? downloadsDir,
  }) => $apply(
    FieldCopyWithData({
      if (locale != $none) #locale: locale,
      if (darkMode != null) #darkMode: darkMode,
      if (colorTheme != null) #colorTheme: colorTheme,
      if (isBlurOnInactive != null) #isBlurOnInactive: isBlurOnInactive,
      if (passcode != null) #passcode: passcode,
      if (passcodeBiometric != null) #passcodeBiometric: passcodeBiometric,
      if (passcodeAutoLock != null) #passcodeAutoLock: passcodeAutoLock,
      if (passcodeForceLocked != null)
        #passcodeForceLocked: passcodeForceLocked,
      if (passcodeBackgroundedAt != null)
        #passcodeBackgroundedAt: passcodeBackgroundedAt,
      if (passcodeNotificationContent != null)
        #passcodeNotificationContent: passcodeNotificationContent,
      if (chatsDemo != null) #chatsDemo: chatsDemo,
      if (chatsGroups != null) #chatsGroups: chatsGroups,
      if (chatsChannels != null) #chatsChannels: chatsChannels,
      if (chatWallpaper != null) #chatWallpaper: chatWallpaper,
      if (chatWallpaperColor != null) #chatWallpaperColor: chatWallpaperColor,
      if (chatWallpaperIntensity != null)
        #chatWallpaperIntensity: chatWallpaperIntensity,
      if (quickReaction != null) #quickReaction: quickReaction,
      if (voicePlaybackRate != null) #voicePlaybackRate: voicePlaybackRate,
      if (callsE2ee != null) #callsE2ee: callsE2ee,
      if (sendWithModifierEnter != null)
        #sendWithModifierEnter: sendWithModifierEnter,
      if (voiceDictation != null) #voiceDictation: voiceDictation,
      if (videoMessageShape != null) #videoMessageShape: videoMessageShape,
      if (microphoneId != null) #microphoneId: microphoneId,
      if (microphoneName != null) #microphoneName: microphoneName,
      if (cameraId != null) #cameraId: cameraId,
      if (cameraName != null) #cameraName: cameraName,
      if (speakerId != null) #speakerId: speakerId,
      if (speakerName != null) #speakerName: speakerName,
      if (downloadsDir != null) #downloadsDir: downloadsDir,
    }),
  );
  @override
  SettingsDeviceModel $make(CopyWithData data) => SettingsDeviceModel(
    locale: data.get(#locale, or: $value.locale),
    darkMode: data.get(#darkMode, or: $value.darkMode),
    colorTheme: data.get(#colorTheme, or: $value.colorTheme),
    isBlurOnInactive: data.get(#isBlurOnInactive, or: $value.isBlurOnInactive),
    passcode: data.get(#passcode, or: $value.passcode),
    passcodeBiometric: data.get(
      #passcodeBiometric,
      or: $value.passcodeBiometric,
    ),
    passcodeAutoLock: data.get(#passcodeAutoLock, or: $value.passcodeAutoLock),
    passcodeForceLocked: data.get(
      #passcodeForceLocked,
      or: $value.passcodeForceLocked,
    ),
    passcodeBackgroundedAt: data.get(
      #passcodeBackgroundedAt,
      or: $value.passcodeBackgroundedAt,
    ),
    passcodeNotificationContent: data.get(
      #passcodeNotificationContent,
      or: $value.passcodeNotificationContent,
    ),
    chatsDemo: data.get(#chatsDemo, or: $value.chatsDemo),
    chatsGroups: data.get(#chatsGroups, or: $value.chatsGroups),
    chatsChannels: data.get(#chatsChannels, or: $value.chatsChannels),
    chatWallpaper: data.get(#chatWallpaper, or: $value.chatWallpaper),
    chatWallpaperColor: data.get(
      #chatWallpaperColor,
      or: $value.chatWallpaperColor,
    ),
    chatWallpaperIntensity: data.get(
      #chatWallpaperIntensity,
      or: $value.chatWallpaperIntensity,
    ),
    quickReaction: data.get(#quickReaction, or: $value.quickReaction),
    voicePlaybackRate: data.get(
      #voicePlaybackRate,
      or: $value.voicePlaybackRate,
    ),
    callsE2ee: data.get(#callsE2ee, or: $value.callsE2ee),
    sendWithModifierEnter: data.get(
      #sendWithModifierEnter,
      or: $value.sendWithModifierEnter,
    ),
    voiceDictation: data.get(#voiceDictation, or: $value.voiceDictation),
    videoMessageShape: data.get(
      #videoMessageShape,
      or: $value.videoMessageShape,
    ),
    microphoneId: data.get(#microphoneId, or: $value.microphoneId),
    microphoneName: data.get(#microphoneName, or: $value.microphoneName),
    cameraId: data.get(#cameraId, or: $value.cameraId),
    cameraName: data.get(#cameraName, or: $value.cameraName),
    speakerId: data.get(#speakerId, or: $value.speakerId),
    speakerName: data.get(#speakerName, or: $value.speakerName),
    downloadsDir: data.get(#downloadsDir, or: $value.downloadsDir),
  );

  @override
  SettingsDeviceModelCopyWith<$R2, SettingsDeviceModel, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _SettingsDeviceModelCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

