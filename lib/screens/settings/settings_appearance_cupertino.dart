import 'package:go_router/go_router.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import '../../split_layout.dart';
import '../../themes.dart';

import '../../components.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../components/chats/reaction_emoji_picker.dart';
import '../../cubit.dart';
import '../../i18n/translations.g.dart';
import '../../models/constants.dart';
import '../chats/chat_cupertino.dart';
import 'settings_chat_themes_common.dart';
import 'settings_color_theme_common.dart';

class SettingsAppearanceCupertino extends StatefulWidget {
  const SettingsAppearanceCupertino({super.key});

  @override
  State<SettingsAppearanceCupertino> createState() => _SettingsAppearanceCupertino();
}

class _SettingsAppearanceCupertino extends State<SettingsAppearanceCupertino> {
  /// «Быстрая реакция»: любой эмодзи — лист (план 14-reactions-any-emoji);
  /// текущая подсвечена.
  Future<void> _pickQuickReaction(BuildContext context, String current) async {
    final t = context.t.screenSettingsAppearance;
    final emoji = await showReactionEmojiPicker(
      context,
      selected: {current},
      header: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              t.quickReaction,
              style: TextStyle(
                fontSize: AppFontSizes.value,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.label.resolveFrom(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              t.quickReactionDescription,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: AppFontSizes.caption, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
            ),
          ],
        ),
      ),
    );
    if (emoji != null && emoji != current && context.mounted) await context.read<CommonCubit>().setQuickReaction(emoji);
  }

  /// Цвета миниатюры темы — как у пузырей окна чата (`ChatCupertino.bubbleStyle`):
  /// в светлой теме исходящие — акцент, в тёмной — `primaryContainer` seed-схемы;
  /// входящие — нейтраль, тонированная тоном темы.
  static ColorThemeSwatch _swatch(ColorThemeModel colorTheme, {required bool dark}) {
    final base = ThemesCupertino.base(colorTheme).color;
    final scheme = dark ? ThemesCupertino.darkScheme(base) : ThemesCupertino.lightScheme(base);
    return ColorThemeSwatch(
      accent: dark ? scheme.primary : base,
      outgoing: dark ? scheme.primaryContainer : base,
      incoming: ThemesCupertino.chatIncomingOf(base, dark: dark),
    );
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget additionalInfo = FaIcon(
      FontAwesomeIcons.solidCircleCheck,
      size: 18,
      color: CupertinoDynamicColor.resolve(
        CupertinoDynamicColor.withBrightness(
          color: CupertinoTheme.of(context).primaryColor,
          darkColor: CupertinoTheme.of(context).primaryColor,
        ),
        context,
      ),
    );

    return BlocConsumer<SettingsAppearanceCubit, SettingsAppearanceState>(
      listenWhen: (previousState, currentState) =>
          previousState.colorTheme != currentState.colorTheme ||
          previousState.darkMode != currentState.darkMode ||
          previousState.isBlurOnInactive != currentState.isBlurOnInactive,
      listener: (context, state) async {
        final commonCubit = context.read<CommonCubit>();
        await commonCubit.setColorTheme(colorTheme: state.colorTheme);
        await commonCubit.setDarkMode(darkMode: state.darkMode);
        await commonCubit.setIsBlurOnInactive(isBlurOnInactive: state.isBlurOnInactive);
      },
      builder: (context, state) {
        return CupertinoPageScaffold(
          backgroundColor: ThemesCupertino.groupedBackground,
          navigationBar: AppCupertinoNavigationBar(
            child: CupertinoNavigationBar(
              // iPad: корень правой панели — без «назад», список слева.
              automaticallyImplyLeading: !context.isSplitPaneRoot,
              previousPageTitle: '',
              automaticBackgroundVisibility: false,
              backgroundColor: ThemesCupertino.groupedBackground,
              middle: Text(context.t.screenSettingsAppearance.appearance),
            ),
          ),
          child: SafeArea(
            child: ListView(
              children: [
                // Цветовая тема — как «Темы для чатов»: живое превью и лента
                // миниатюр. Применяется сразу, превью перерисуется с новой темой.
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Text(
                    context.t.screenSettingsAppearance.colorTheme.toUpperCase(),
                    style: TextStyle(fontSize: AppFontSizes.caption, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
                  ),
                ),
                BlocBuilder<CommonCubit, CommonState>(
                  buildWhen: (previous, current) =>
                      previous.settingsDevice.chatWallpaper != current.settingsDevice.chatWallpaper ||
                      previous.settingsDevice.chatWallpaperColor != current.settingsDevice.chatWallpaperColor ||
                      previous.settingsDevice.chatWallpaperIntensity != current.settingsDevice.chatWallpaperIntensity,
                  builder: (context, common) {
                    final pattern = chatWallpaperPatternOf(common.settingsDevice.chatWallpaper);
                    final color = common.settingsDevice.chatWallpaperColor;
                    final intensity = common.settingsDevice.chatWallpaperIntensity;
                    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: ChatThemePreview(
                            pattern: pattern,
                            colorIndex: color,
                            intensity: intensity,
                            dark: dark,
                            style: ChatCupertino.bubbleStyle(context),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ColorThemeStrip(
                          selected: state.colorTheme,
                          swatchOf: (colorTheme) => _swatch(colorTheme, dark: dark),
                          pattern: pattern,
                          colorIndex: color,
                          intensity: intensity,
                          dark: dark,
                          labelStyle: TextStyle(fontSize: 12, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
                          onSelected: (value) => context.read<SettingsAppearanceCubit>().setColorTheme(colorTheme: value),
                        ),
                      ],
                    );
                  },
                ),

                CupertinoListSection.insetGrouped(
                  backgroundColor: ThemesCupertino.groupedBackground.resolveFrom(context),
                  decoration: BoxDecoration(
                    color: ThemesCupertino.groupedCard.resolveFrom(context),
                    borderRadius: const BorderRadius.all(Radius.circular(10)),
                  ),
                  header: Text(
                    context.t.screenSettingsAppearance.darkMode.toUpperCase(),
                    style: TextStyle(fontSize: AppFontSizes.caption, fontWeight: FontWeight.normal),
                  ),
                  children: [
                    CupertinoListTile(
                      title: Text(context.t.screenSettingsAppearance.darkModeSystem),
                      subtitle: Text(context.t.screenSettingsAppearance.darkModeSystemDescription),
                      onTap: () async => await context.read<SettingsAppearanceCubit>().setDarkMode(darkMode: DarkModeModel.system),
                      additionalInfo: state.darkMode == DarkModeModel.system ? additionalInfo : null,
                    ),
                    CupertinoListTile(
                      title: Text(context.t.screenSettingsAppearance.darkModeAlwaysOn),
                      subtitle: Text(context.t.screenSettingsAppearance.darkModeAlwaysOnDescription),
                      onTap: () async => await context.read<SettingsAppearanceCubit>().setDarkMode(darkMode: DarkModeModel.alwaysOn),
                      additionalInfo: state.darkMode == DarkModeModel.alwaysOn ? additionalInfo : null,
                    ),
                    CupertinoListTile(
                      title: Text(context.t.screenSettingsAppearance.darkModeDisabled),
                      subtitle: Text(context.t.screenSettingsAppearance.darkModeDisabledDescription),
                      onTap: () async => await context.read<SettingsAppearanceCubit>().setDarkMode(darkMode: DarkModeModel.disabled),
                      additionalInfo: state.darkMode == DarkModeModel.disabled ? additionalInfo : null,
                    ),
                  ],
                ),
                // Обои окна чата — отдельный экран с превью.
                CupertinoListSection.insetGrouped(
                  backgroundColor: ThemesCupertino.groupedBackground.resolveFrom(context),
                  decoration: BoxDecoration(
                    color: ThemesCupertino.groupedCard.resolveFrom(context),
                    borderRadius: const BorderRadius.all(Radius.circular(10)),
                  ),
                  children: [
                    CupertinoListTile(
                      title: Text(context.t.screenSettingsAppearance.chatThemes),
                      trailing: const CupertinoListTileChevron(),
                      onTap: () => context.push('/settings/appearance/chat_themes'),
                    ),
                    BlocBuilder<CommonCubit, CommonState>(
                      buildWhen: (previous, current) => previous.settingsDevice.quickReaction != current.settingsDevice.quickReaction,
                      builder: (context, common) => CupertinoListTile(
                        title: Text(context.t.screenSettingsAppearance.quickReaction),
                        additionalInfo: Text(common.settingsDevice.quickReaction, style: const TextStyle(fontSize: 20)),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => _pickQuickReaction(context, common.settingsDevice.quickReaction),
                      ),
                    ),
                  ],
                ),
                CupertinoListSection.insetGrouped(
                  backgroundColor: ThemesCupertino.groupedBackground.resolveFrom(context),
                  decoration: BoxDecoration(
                    color: ThemesCupertino.groupedCard.resolveFrom(context),
                    borderRadius: const BorderRadius.all(Radius.circular(10)),
                  ),
                  footer: Padding(
                    padding: const EdgeInsets.only(left: 13),
                    child: Text(
                      context.t.screenSettingsAppearance.blurOnInactiveDescription,
                      style: TextStyle(fontSize: AppFontSizes.caption, fontWeight: FontWeight.normal),
                    ),
                  ),
                  children: [
                    CupertinoListTile(
                      title: Text(context.t.screenSettingsAppearance.blurOnInactive),
                      onTap: () async => await context.read<SettingsAppearanceCubit>().setDarkMode(darkMode: DarkModeModel.disabled),
                      trailing: CupertinoSwitch(
                        value: state.isBlurOnInactive,
                        onChanged: (bool value) async =>
                            await context.read<SettingsAppearanceCubit>().setIsBlurOnInactive(isBlurOnInactive: value),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
