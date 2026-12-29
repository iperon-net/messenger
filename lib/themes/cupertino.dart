import 'package:cupertino_ui/cupertino_ui.dart';
// flutter_screen_lock ждёт `ButtonStyle`/`WidgetStatePropertyAll` именно из
// flutter/material — одноимённые типы material_ui несовместимы. flutter/material
// deprecated с 3.50, но пока flutter_screen_lock не перейдёт на material_ui,
// нужен именно он.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_screen_lock/flutter_screen_lock.dart';

import '../models/constants.dart';
import 'chat_bubble.dart';

class ThemesCupertino {
  static const CupertinoDynamicColor appBackground = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF1B263B),
  );

  /// Фон сгруппированных экранов (настройки, чаты). В светлой теме совпадает с
  /// системным `systemGroupedBackground`, в тёмной вместо чёрного использует
  /// фирменный `#1b263b`.
  static const CupertinoDynamicColor groupedBackground = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFF2F2F7),
    darkColor: Color(0xFF1B263B),
  );

  /// Фон карточек сгруппированных секций (`CupertinoListSection`/`FormSection`).
  /// В светлой теме — белый (как системный `secondarySystemGroupedBackground`),
  /// в тёмной — оттенок светлее фона `groupedBackground`, чтобы карточки читались.
  static const CupertinoDynamicColor groupedCard = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF27364D),
  );

  /// Фон нижнего таб-бара. В тёмной теме — темнее фона экранов
  /// (`groupedBackground`), чтобы меню визуально отделялось от контента.
  /// Альфа < 255 включает эффект размытия (blur) под баром.
  static const CupertinoDynamicColor tabBarBackground = CupertinoDynamicColor.withBrightness(
    color: Color(0xE6F9F9F9),
    darkColor: Color(0xE612192A),
  );

  CupertinoDynamicColor get blueScheme => const CupertinoDynamicColor.withBrightnessAndContrast(
    debugLabel: 'blue',
    color: Color.fromARGB(255, 56, 96, 143),
    darkColor: Color.fromARGB(255, 56, 96, 143),
    highContrastColor: Color.fromARGB(255, 0, 64, 221),
    darkHighContrastColor: Color.fromARGB(255, 64, 156, 255),
  );

  CupertinoDynamicColor get green => const CupertinoDynamicColor.withBrightnessAndContrast(
    debugLabel: 'systemGreen',
    color: Color.fromARGB(255, 36, 138, 61),
    darkColor: Color.fromARGB(255, 36, 138, 69),
    highContrastColor: Color.fromARGB(255, 36, 138, 61),
    darkHighContrastColor: Color.fromARGB(255, 48, 219, 91),
  );

  CupertinoDynamicColor get orange => const CupertinoDynamicColor.withBrightnessAndContrast(
    debugLabel: 'systemOrange',
    color: Color.fromARGB(255, 204, 120, 0), // Темный оранжевый (базовый)
    darkColor: Color.fromARGB(255, 230, 150, 30), // Ярче для темной темы
    highContrastColor: Color.fromARGB(255, 180, 80, 0), // Еще темнее для контраста
    darkHighContrastColor: Color.fromARGB(255, 255, 170, 60), // Яркий для темной + контраст
  );

  /// Базовый цвет оформления [colorTheme] (из него [accent] строит
  /// `primaryColor` приложения; им же красятся превью «Цветовой темы»).
  static CupertinoDynamicColor base(ColorThemeModel colorTheme) {
    final themes = ThemesCupertino();
    return switch (colorTheme) {
      ColorThemeModel.blue => themes.blueScheme,
      ColorThemeModel.green => themes.green,
      ColorThemeModel.purple => CupertinoColors.systemPurple,
      ColorThemeModel.orange => themes.orange,
    };
  }

  /// Фон экрана блокировки (`ScreenLock`): в светлой теме — системный
  /// `systemGroupedBackground`, в тёмной — фирменный `scaffoldBackgroundColor`.
  static Color screenLockBackground(BuildContext context) {
    final isDark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    return isDark
        ? Color.lerp(Color.fromARGB(255, 56, 96, 143), CupertinoColors.darkBackgroundGray, 0.6)!
        : Color.lerp(
            CupertinoDynamicColor.resolve(CupertinoTheme.of(context).primaryColor, context),
            CupertinoColors.darkBackgroundGray,
            0.3,
          )!;
  }

  /// Фон экрана звонка: оттенок акцентного `primaryColor` темы — в тёмной теме
  /// притемнённый почти до чёрного, в светлой — чистый акцентный цвет (без
  /// осветления). За счёт того, что берётся `primaryColor`, фон меняется вместе
  /// с выбранным оформлением (синий/зелёный/фиолетовый/оранжевый). По духу — как
  /// [screenLockBackground], но собственный для экрана звонка.
  static Color callBackground(BuildContext context) {
    final isDark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    return isDark
        ? Color.lerp(Color.fromARGB(255, 56, 96, 143), CupertinoColors.darkBackgroundGray, 0.6)!
        : Color.lerp(
            CupertinoDynamicColor.resolve(CupertinoTheme.of(context).primaryColor, context),
            CupertinoColors.darkBackgroundGray,
            0.3,
          )!;
  }

  /// Общая конфигурация клавиатуры `ScreenLock`: фон кнопок — тот же
  /// `scaffoldBackgroundColor`, но чуть другим оттенком (светлее фона в тёмной
  /// теме, темнее — в светлой), цифры окрашены в `primaryColor` темы.
  static KeyPadConfig screenLockKeyPad(BuildContext context) {
    final isDark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    // final scaffoldColor = CupertinoDynamicColor.resolve(CupertinoTheme.of(context).scaffoldBackgroundColor, context);
    // final keyPadColor = Color.lerp(scaffoldColor, isDark ? CupertinoColors.extraLightBackgroundGray : CupertinoColors.black, 0.6)!;

    return KeyPadConfig(
      buttonConfig: KeyPadButtonConfig(
        buttonStyle: ButtonStyle(
          side: WidgetStatePropertyAll(
            BorderSide(color: CupertinoDynamicColor.resolve(CupertinoColors.lightBackgroundGray, context), width: 0.5),
          ),
          shape: const WidgetStatePropertyAll(CircleBorder()),
        ),
        backgroundColor: isDark ? Color.fromARGB(255, 56, 96, 143).withAlpha(40) : CupertinoTheme.of(context).primaryColor.withAlpha(40),
      ),
      // buttonConfig: KeyPadButtonConfig(backgroundColor: keyPadColor, foregroundColor: CupertinoTheme.of(context).primaryColor),
    );
  }

  /// Цвет иконки/цифр `ScreenLock` (например, иконки биометрии): в светлой теме —
  /// `primaryColor`, в тёмной — `systemGroupedBackground`.
  static Color screenLockForeground(BuildContext context) => CupertinoDynamicColor.withBrightness(
    color: CupertinoTheme.of(context).primaryColor,
    darkColor: CupertinoColors.systemGroupedBackground,
  ).resolveFrom(context);

  /// Biometric icon
  static Color screenLockBiometricIcon(BuildContext context) => CupertinoDynamicColor.withBrightness(
    color: CupertinoColors.systemGroupedBackground,
    darkColor: CupertinoColors.systemGroupedBackground,
  ).resolveFrom(context);

  /// Цвет кнопок-действий навбара (`leading`/`trailing`): в светлой теме —
  /// акцентный `primaryColor`, в тёмной — белый.
  ///
  /// Дублирует поведение [AppCupertinoNavigationBar], но задаётся прямо на
  /// тексте кнопки, а не через локальный [CupertinoTheme]. Это важно из-за
  /// hero-перехода навбара (`transitionBetweenRoutes`): при переходе между
  /// экранами `leading`/`trailing` переносятся по `GlobalKey` в overlay поверх
  /// страницы, где теряют локальную тему навбара и заново читают ambient
  /// `primaryColor` (синий) — кнопки на миг синеют. Явно вшитый в текст цвет
  /// переживает этот перенос.
  static Color navActionColor(BuildContext context) => CupertinoDynamicColor.withBrightness(
    color: CupertinoTheme.of(context).primaryColor,
    darkColor: CupertinoColors.white,
  ).resolveFrom(context);

  /// Цвет действий в теле экрана (текстовые кнопки, строки-действия, ссылки):
  /// как у навбара — акцент в светлой теме, белый в тёмной (синий на чёрном
  /// в приложении не используется). Галочки выбора и заливки кнопок остаются
  /// акцентными.
  static Color actionColor(BuildContext context) => navActionColor(context);

  // --- Акцент: светлая тема — цвет iOS как был, тёмная — из Material ---
  //
  // В тёмной теме прежний акцент (тёмно-синий `#38608F` и т. п.) почти не
  // виден на фоне `#1B263B`. Android берёт тона из `ColorScheme.fromSeed`, где
  // тёмный `primary` — светлый пастельный тон того же цвета; iOS теперь
  // использует его же. Светлая тема не меняется. Действия (навбар, строки-
  // действия) в тёмной теме по-прежнему белые — см. [navActionColor].
  //
  // Всё, что заливается акцентом, рисует содержимое цветом [onAccent]: белым в
  // светлой теме и тёмным `onPrimary` в тёмной (белое на пастели не читается).

  /// Тёмная seed-схема (как у Material-темы Android). Кэш — по seed.
  static final _darkSchemes = <int, ColorScheme>{};

  static ColorScheme darkScheme(Color seed) =>
      _darkSchemes.putIfAbsent(seed.toARGB32(), () => ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark));

  /// Светлая seed-схема (для входящих пузырей, см. [chatIncomingOf]). Кэш — по seed.
  static final _lightSchemes = <int, ColorScheme>{};

  static ColorScheme lightScheme(Color seed) =>
      _lightSchemes.putIfAbsent(seed.toARGB32(), () => ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light));

  /// `primaryColor` темы из цвета оформления [base] (его светлый вариант — seed,
  /// как у [ThemesMaterial.seed]).
  static CupertinoDynamicColor accent(CupertinoDynamicColor base) {
    final dark = darkScheme(base.color).primary;
    return CupertinoDynamicColor.withBrightnessAndContrast(
      color: base.color,
      darkColor: dark,
      highContrastColor: base.highContrastColor,
      darkHighContrastColor: dark,
    );
  }

  /// `primaryContrastingColor` темы — содержимое поверх заливки акцентом
  /// (`CupertinoButton.filled` и наши бейджи/кружки).
  static CupertinoDynamicColor accentContrasting(CupertinoDynamicColor base) =>
      CupertinoDynamicColor.withBrightness(color: CupertinoColors.white, darkColor: darkScheme(base.color).onPrimary);

  /// Цвет текста/значков поверх заливки акцентом (бейджи, кружки выбора,
  /// значки на акцентном фоне).
  static Color onAccent(BuildContext context) => CupertinoTheme.of(context).primaryContrastingColor;

  static ColorScheme? _chatScheme(BuildContext context) {
    if (CupertinoTheme.brightnessOf(context) != Brightness.dark) return null;
    final primary = CupertinoTheme.of(context).primaryColor;
    return darkScheme(primary is CupertinoDynamicColor ? primary.color : primary);
  }

  /// Ссылки во входящих пузырях: акцент темы (в тёмной — светлый тон).
  static Color chatAccent(BuildContext context) => CupertinoTheme.of(context).primaryColor;

  /// Заливка исходящих пузырей: светлая тема — акцент, тёмная —
  /// `primaryContainer` (как на Android).
  static Color chatOutgoing(BuildContext context) => _chatScheme(context)?.primaryContainer ?? CupertinoTheme.of(context).primaryColor;

  /// Текст в исходящих пузырях: белый на акценте / `onPrimaryContainer`.
  static Color chatOnOutgoing(BuildContext context) => _chatScheme(context)?.onPrimaryContainer ?? CupertinoColors.white;

  /// Ссылки в исходящих пузырях: белые на акценте / светлый акцент в тёмной.
  static Color chatOutgoingLink(BuildContext context) => _chatScheme(context)?.primary ?? CupertinoColors.white;

  /// Мета в пузырях (время, просмотры) — в тёмной теме как на Android.
  static Color chatMeta(BuildContext context) =>
      _chatScheme(context)?.onSurfaceVariant ?? CupertinoColors.secondaryLabel.resolveFrom(context);

  /// Заливка входящих пузырей: нейтральная подложка (iOS `#262628` / белый),
  /// тонированная долей `primaryContainer` seed-схемы темы текущей яркости —
  /// входящие следуют за цветовой темой, оставаясь тише исходящих
  /// (см. `ChatBubbleColors`).
  static Color chatIncoming(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final primary = CupertinoTheme.of(context).primaryColor;
    return chatIncomingOf(primary is CupertinoDynamicColor ? primary.color : primary, dark: dark);
  }

  /// То же для миниатюр «Цветовой темы» — по базовому цвету темы [base],
  /// без живого контекста.
  static Color chatIncomingOf(Color base, {required bool dark}) {
    final scheme = dark ? darkScheme(base) : lightScheme(base);
    return ChatBubbleColors.incoming(
      neutral: ChatBubbleColors.iosNeutral(dark: dark),
      primaryContainer: scheme.primaryContainer,
      dark: dark,
    );
  }

  /// Полная конфигурация `ScreenLockConfig` с общим фоном.
  static ScreenLockConfig screenLockConfig(BuildContext context) =>
      ScreenLockConfig.defaultConfig.copyWith(backgroundColor: screenLockBackground(context));
}
