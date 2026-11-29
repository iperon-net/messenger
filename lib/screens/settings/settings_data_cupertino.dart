import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../split_layout.dart';
import '../../components.dart';
import '../../components/chats/voice_rate.dart';
import '../../cubit.dart';
import '../../i18n/translations.g.dart';
import '../../themes.dart';

/// «Данные и память»: «Использование памяти» и «Использование трафика».
class SettingsDataCupertino extends StatelessWidget {
  const SettingsDataCupertino({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenSettingsData;
    return CupertinoPageScaffold(
      backgroundColor: ThemesCupertino.groupedBackground,
      navigationBar: AppCupertinoNavigationBar(
        child: CupertinoNavigationBar(
          // iPad: корень правой панели — без «назад», список слева.
          automaticallyImplyLeading: !context.isSplitPaneRoot,
          previousPageTitle: '',
          automaticBackgroundVisibility: false,
          backgroundColor: ThemesCupertino.groupedBackground,
          middle: Text(t.dataAndStorage),
        ),
      ),
      child: SafeArea(
        child: ListView(
          children: [
            CupertinoListSection.insetGrouped(
              header: Text(
                t.usage,
                style: TextStyle(fontSize: AppFontSizes.base, fontWeight: FontWeight.normal),
              ),
              footer: Padding(
                padding: const EdgeInsets.only(left: 13, right: 13),
                child: Text(t.storageNote, style: TextStyle(fontSize: AppFontSizes.caption)),
              ),
              backgroundColor: ThemesCupertino.groupedBackground.resolveFrom(context),
              decoration: BoxDecoration(
                color: ThemesCupertino.groupedCard.resolveFrom(context),
                borderRadius: const BorderRadius.all(Radius.circular(10)),
              ),
              children: [
                CupertinoListTileIcon(
                  title: Text(t.storageUsage),
                  color: const Color(0xFF34C759),
                  icon: FontAwesomeIcons.chartPie,
                  onTab: () async => context.push('/settings/data/storage'),
                  isTrailing: true,
                ),
                CupertinoListTileIcon(
                  title: Text(t.networkUsage),
                  color: const Color(0xFF007AFF),
                  icon: FontAwesomeIcons.chartSimple,
                  onTab: () async => context.push('/settings/data/network'),
                  isTrailing: true,
                ),
              ],
            ),
            CupertinoListSection.insetGrouped(
              header: Text(
                t.playback,
                style: TextStyle(fontSize: AppFontSizes.base, fontWeight: FontWeight.normal),
              ),
              backgroundColor: ThemesCupertino.groupedBackground.resolveFrom(context),
              decoration: BoxDecoration(
                color: ThemesCupertino.groupedCard.resolveFrom(context),
                borderRadius: const BorderRadius.all(Radius.circular(10)),
              ),
              children: [const _VoiceSpeedTile()],
            ),
          ],
        ),
      ),
    );
  }
}

/// «Скорость голосовых»: стартовая скорость новых голосовых
/// (docs/plans/08-voice-playback-speed.md). Скорость, выбранная бейджем на
/// ходу, сюда не попадает. Выбор — меню у строки.
class _VoiceSpeedTile extends StatelessWidget {
  const _VoiceSpeedTile();

  @override
  Widget build(BuildContext context) {
    final rate = context.select<CommonCubit, double>((cubit) => cubit.state.settingsDevice.voicePlaybackRate);
    return CupertinoMenuAnchor(
      consumeOutsideTaps: true,
      menuChildren: voiceRateMenuCupertino(context, rate, (value) => context.read<CommonCubit>().setVoicePlaybackRate(value)),
      builder: (menuContext, controller, child) => CupertinoListTileIcon(
        title: Text(menuContext.t.screenSettingsData.voiceSpeed),
        color: const Color(0xFFFF9500),
        icon: FontAwesomeIcons.gaugeHigh,
        additionalInfo: Text(voiceRateLabel(rate, locale: Localizations.maybeLocaleOf(context)?.toLanguageTag())),
        onTab: () async {
          if (controller.isOpen) {
            controller.close();
          } else {
            controller.open();
          }
        },
      ),
    );
  }
}
