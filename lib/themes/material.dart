import 'package:material_ui/material_ui.dart';
import 'package:flutter_screen_lock/flutter_screen_lock.dart';
// flutter_screen_lock ждёт `ButtonStyle`/`WidgetStatePropertyAll`/`BorderSide`
// именно из flutter/material — одноимённые типы material_ui несовместимы. Тянем
// их под префиксом, чтобы не конфликтовать с material_ui в остальном файле.
// flutter/material deprecated с 3.50, но пока flutter_screen_lock не перейдёт
// на material_ui, нужен именно он.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as fm show ButtonStyle, WidgetStatePropertyAll, CircleBorder, BorderSide;

import '../models.dart';
import 'chat_bubble.dart';
import 'typography.dart';

/// Material-темы приложения (Android). Собираются из выбранного пользователем
/// [ColorThemeModel] через `ColorScheme.fromSeed`, аналогично тому, как
/// [ThemesCupertino] задаёт `primaryColor`. Значения seed-цветов подобраны в
/// тон Cupertino-палитре, чтобы обе платформы выглядели как одно приложение.
class ThemesMaterial {
  /// Seed-цвет для каждой цветовой темы. Совпадает с базовыми цветами
  /// [ThemesCupertino] (blue `#38608F`, green, orange) плюс системный фиолетовый.
  static Color seed(ColorThemeModel colorTheme) {
    switch (colorTheme) {
      case ColorThemeModel.green:
        return const Color.fromARGB(255, 36, 138, 61);
      case ColorThemeModel.purple:
        return const Color.fromARGB(255, 175, 82, 222);
      case ColorThemeModel.orange:
        return const Color.fromARGB(255, 204, 120, 0);
      case ColorThemeModel.blue:
        return const Color.fromARGB(255, 56, 96, 143);
    }
  }

  // Палитра поверхностей перенесена 1:1 из [ThemesCupertino], чтобы Android
  // выглядел так же, как iOS. По умолчанию `ColorScheme.fromSeed` в тёмной теме
  // даёт почти чёрные, слегка тонированные seed-цветом поверхности — здесь они
  // заменяются фирменными сине-графитовыми тонами.

  /// Фон сгруппированных экранов (страница, на которой «плавают» карточки).
  /// Cupertino `groupedBackground`: светлая `#F2F2F7`, тёмная `#1B263B`.
  static const Color _groupedBackgroundLight = Color(0xFFF2F2F7);
  static const Color _groupedBackgroundDark = Color(0xFF1B263B);

  /// Фон карточек секций (`Card`/`_group`). Cupertino `groupedCard`:
  /// светлая — белый, тёмная — оттенок светлее фона, чтобы карточки читались.
  static const Color _cardLight = Color(0xFFFFFFFF);
  static const Color _cardDark = Color(0xFF27364D);

  /// Фон нижнего нав-бара. Cupertino `tabBarBackground` (без альфа-блюра):
  /// светлая `#F9F9F9`, тёмная `#12192A` — темнее фона экранов, чтобы меню
  /// визуально отделялось от контента.
  static const Color _navBarLight = Color(0xFFF9F9F9);
  static const Color _navBarDark = Color(0xFF12192A);

  ThemeData theme({required ColorThemeModel colorTheme, required Brightness brightness, double baseFontSize = AppFontSizes.base}) {
    final isDark = brightness == Brightness.dark;

    // Размеры темы считаются как коэффициент семантической роли к базе
    // ([AppFontSizes]), поэтому `baseFontSize` пропорционально масштабирует
    // всю типографику (задел под пользовательскую настройку размера текста).
    final listTitleSize = baseFontSize * (AppFontSizes.listTitle / AppFontSizes.base);
    final appBarTitleSize = baseFontSize * (AppFontSizes.appBarTitle / AppFontSizes.base);

    final grouped = isDark ? _groupedBackgroundDark : _groupedBackgroundLight;
    final card = isDark ? _cardDark : _cardLight;
    final navBar = isDark ? _navBarDark : _navBarLight;

    // Базовую схему по-прежнему генерируем из seed (даёт согласованные
    // primary/secondary/error и правильные `on*`-цвета текста под яркость),
    // но все surface-токены заменяем на фирменную двухтоновую палитру:
    //   • `surface*` варианты-контейнеры → фон страницы (`grouped`);
    //   • `surface`/`surfaceBright`/`surfaceContainerLowest` → карточки (`card`).
    // Экраны берут фон по-разному (`surfaceContainer`, `surfaceContainerLow`,
    // `surfaceDim`), поэтому все «контейнерные» тона указывают на один `grouped`.
    final colorScheme = ColorScheme.fromSeed(seedColor: seed(colorTheme), brightness: brightness).copyWith(
      surface: card,
      surfaceBright: card,
      surfaceContainerLowest: card,
      surfaceContainerLow: grouped,
      surfaceContainer: grouped,
      surfaceContainerHigh: grouped,
      surfaceContainerHighest: grouped,
      surfaceDim: grouped,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: grouped,
      // Нижний нав-бар (`HomeMaterial`) — отдельный, более тёмный тон таб-бара.
      // Плоский, без тонирования по elevation, как бар Cupertino.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBar,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primary.withAlpha(40),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.primary,
        // `onSurface` инвертируется под brightness: тёмный текст в светлой теме,
        // светлый — в тёмной. `scrim` был всегда чёрным → невидим в тёмной теме.
        titleTextStyle: TextStyle(fontSize: listTitleSize, color: colorScheme.onSurface),
        // Компактные плитки настроек: меньше вертикальные отступы → ниже боксы.
        minVerticalPadding: 10,
      ),
      // AppBar — в тон карточек (`card`), плоский: без тонирования по elevation
      // при скролле, как навбар Cupertino.
      appBarTheme: AppBarTheme(
        titleTextStyle: TextStyle(fontSize: appBarTitleSize, color: colorScheme.onSurface),
        centerTitle: true,
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      // Форма скруглённых групп-«карточек» (см. `_group` на экранах настроек).
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
      ),
      radioTheme: RadioThemeData(visualDensity: const VisualDensity(horizontal: VisualDensity.minimumDensity)),
      // Выпадающее меню выбора (`MaterialInlineDropdown` на экранах настроек):
      // скруглённая карточка в тон секций, без тонирования по elevation, шрифт
      // пунктов — семантическая роль `listTitle` (как заголовки плиток).
      popupMenuTheme: PopupMenuThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: listTitleSize, color: colorScheme.onSurface)),
      ),
      // Меню `MenuAnchor` (строки профиля): как `popupMenuTheme` — скруглённая
      // карточка в тон секций, пункты шрифтом `listTitle`.
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(card),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(3),
          shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14)))),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 8)),
        ),
      ),
      menuButtonTheme: MenuButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(TextStyle(fontSize: listTitleSize)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16)),
          minimumSize: const WidgetStatePropertyAll(Size(180, 48)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: colorScheme.primary,
          disabledForegroundColor: Colors.white,
          disabledBackgroundColor: colorScheme.primary,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isCollapsed: false,
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10.0)),
          borderSide: BorderSide(width: .3, color: colorScheme.primary.withAlpha(100)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10.0)),
          borderSide: BorderSide(width: .3, color: colorScheme.primary.withAlpha(100)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10.0)),
          borderSide: BorderSide(width: .3, color: colorScheme.primary.withAlpha(100)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10.0)),
          borderSide: BorderSide(width: .3, color: colorScheme.primary.withAlpha(100)),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10.0)),
          borderSide: BorderSide(width: .3, color: colorScheme.primary.withAlpha(100)),
        ),
        labelStyle: TextStyle(color: colorScheme.primary.withAlpha(100)),
        // isDense: true,
        contentPadding: EdgeInsets.all(12),
      ),
    );
  }

  // --- Пузыри чата ---

  /// Заливка входящих пузырей: нейтральная подложка (тёмная —
  /// `surfaceContainerHigh` схемы, светлая — белый), тонированная долей
  /// `primaryContainer` — входящие следуют за цветовой темой, оставаясь тише
  /// исходящих (см. `ChatBubbleColors`). Material-аналог
  /// [ThemesCupertino.chatIncoming].
  static Color chatIncoming(ColorScheme scheme, {required bool dark}) => ChatBubbleColors.incoming(
    neutral: dark ? scheme.surfaceContainerHigh : const Color(0xFFFFFFFF),
    primaryContainer: scheme.primaryContainer,
    dark: dark,
  );

  // --- Экран блокировки (`ScreenLock`) ---
  // Material-аналоги хелперов [ThemesCupertino] для `flutter_screen_lock`.
  // Читают тему через `Theme.of(context)`, а не `CupertinoTheme`, но повторяют
  // ту же визуальную логику, чтобы код-пароль на Android и iOS выглядел одинаково.

  /// Фон экрана блокировки: в светлой теме — притемнённый `primary`, в тёмной —
  /// фирменный синий, сдвинутый к почти-чёрному. Совпадает по духу с
  /// [ThemesCupertino.screenLockBackground].
  static Color screenLockBackground(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const nearBlack = Color(0xFF1C1C1E);
    return isDark
        ? Color.lerp(const Color.fromARGB(255, 56, 96, 143), nearBlack, 0.6)!
        : Color.lerp(theme.colorScheme.primary, nearBlack, 0.3)!;
  }

  /// Фон экрана звонка: оттенок `primary` текущей темы — в тёмной теме
  /// притемнённый почти до чёрного, в светлой — чистый акцентный цвет (без
  /// осветления). Зависит от выбранного оформления. Material-аналог
  /// [ThemesCupertino.callBackground].
  static Color callBackground(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const nearBlack = Color(0xFF1C1C1E);
    return isDark
        ? Color.lerp(const Color.fromARGB(255, 56, 96, 143), nearBlack, 0.6)!
        : Color.lerp(theme.colorScheme.primary, nearBlack, 0.3)!;
  }

  /// Конфигурация клавиатуры: круглые кнопки с тонкой рамкой и полупрозрачной
  /// заливкой `primary` — как [ThemesCupertino.screenLockKeyPad].
  static KeyPadConfig screenLockKeyPad(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return KeyPadConfig(
      buttonConfig: KeyPadButtonConfig(
        buttonStyle: fm.ButtonStyle(
          side: fm.WidgetStatePropertyAll(fm.BorderSide(color: Colors.white.withAlpha(60), width: 0.5)),
          shape: const fm.WidgetStatePropertyAll(fm.CircleBorder()),
        ),
        backgroundColor: isDark ? const Color.fromARGB(255, 56, 96, 143).withAlpha(40) : theme.colorScheme.primary.withAlpha(40),
      ),
    );
  }

  /// Полная конфигурация `ScreenLockConfig` с общим фоном.
  static ScreenLockConfig screenLockConfig(BuildContext context) =>
      ScreenLockConfig.defaultConfig.copyWith(backgroundColor: screenLockBackground(context));
}
