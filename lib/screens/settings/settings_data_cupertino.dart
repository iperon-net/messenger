import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../split_layout.dart';
import '../../components.dart';
import '../../components/chats/voice_rate.dart';
import '../../cubit.dart';
import '../../device_performance.dart';
import '../../i18n/translations.g.dart';
import '../../themes.dart';
import 'settings_data_common.dart';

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
            // Условия показа диктовки (серверный флаг, сервис распознавания)
            // могут измениться, пока настройки открыты (план 31).
            DictationConditionsBuilder(
              builder: (context) => CupertinoListSection.insetGrouped(
                header: Text(
                  t.voiceMessages,
                  style: TextStyle(fontSize: AppFontSizes.base, fontWeight: FontWeight.normal),
                ),
                backgroundColor: ThemesCupertino.groupedBackground.resolveFrom(context),
                decoration: BoxDecoration(
                  color: ThemesCupertino.groupedCard.resolveFrom(context),
                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                ),
                children: [
                  const _VoiceSpeedTile(),
                  // Диктовка включается вручную (план 31): телефон, серверный флаг, на Android — сервис распознавания.
                  if (dictationSettingShown())
                    DictationTileCupertino(android: Platform.isAndroid, sdk: DevicePerformance.instance.speechCapability.sdk),
                ],
              ),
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

/// «Диктовка в голосовых сообщениях» (план 31): включение на iOS спрашивает
/// разрешение на распознавание речи; под строкой — подпись по платформе, а без
/// доступа — «Нет доступа» и «Разрешить» / «Открыть настройки».
class DictationTileCupertino extends DictationTile {
  const DictationTileCupertino({super.key, required super.android, required super.sdk, super.permission});

  @override
  State<DictationTileCupertino> createState() => _DictationTileCupertinoState();
}

class _DictationTileCupertinoState extends DictationTileState<DictationTileCupertino> {
  @override
  Widget build(BuildContext context) {
    final t = context.t.screenSettingsData;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final Widget subtitle;
    if (restricted) {
      subtitle = _multiline(t.speechRestrictedTitle);
    } else if (blocked) {
      subtitle = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _multiline(t.speechNoAccessTitle),
          CupertinoButton(
            minimumSize: Size.zero,
            padding: EdgeInsets.zero,
            onPressed: () => unawaited(allow()),
            child: Text(allowLabel(context)),
          ),
        ],
      );
    } else {
      subtitle = _multiline(note(context), style: TextStyle(color: secondary));
    }
    // Отступы как у строки с иконкой (`CupertinoListTileIcon`): текст — вровень
    // с иконкой строки выше и не прижат к её линии. По умолчанию строка без
    // иконки даёт 20 слева и ничего сверху.
    return CupertinoListTile(
      padding: const EdgeInsets.all(10),
      title: _multiline(t.dictation),
      subtitle: subtitle,
      trailing: CupertinoSwitch(value: enabled, onChanged: (value) => unawaited(turn(value))),
    );
  }
}

/// Текст без ограничения одной строкой: `CupertinoListTile` режет название и
/// подпись до неё, а подписи переключателя длинные и зависят от языка и
/// размера шрифта системы. `null` наследует одну строку строки списка — поэтому
/// число, заведомо больше любого текста.
Widget _multiline(String text, {TextStyle? style}) => DefaultTextStyle.merge(
  maxLines: 100,
  overflow: TextOverflow.ellipsis,
  child: Text(text, style: style),
);
