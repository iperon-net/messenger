import 'dart:async';
import 'dart:io' show Platform;

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../chats/voice_player.dart';
import '../../i18n/translations.g.dart';
import '../../platform.dart';
import '../../themes/typography.dart';
import '../actions_sheet_material.dart' show showActionsMaterial;

/// Подпись скорости: «1×», «1,25×», «2,5×» — разделитель дробной части по
/// локали, как в «3,4 МБ» (в Telegram всегда точка: «1.5X»). [locale] — тег
/// языка; null — умолчание Intl.
String voiceRateLabel(double rate, {String? locale}) => '${NumberFormat('0.##', locale).format(rate)}×';

/// iOS: пункты выпадающего меню у бейджа скорости (`CupertinoMenuAnchor`):
/// весь список, галочка у текущей. Выбор применяется сразу.
List<c.CupertinoMenuItem> voiceRateMenuCupertino(BuildContext context, double current, ValueChanged<double> onSelected) {
  final locale = Localizations.maybeLocaleOf(context)?.toLanguageTag();
  return [
    for (final rate in VoicePlayer.voicePlaybackRates)
      c.CupertinoMenuItem(
        trailing: current == rate ? const Icon(c.CupertinoIcons.checkmark) : null,
        onPressed: () {
          if (rate != current) onSelected(rate);
        },
        child: Text(voiceRateLabel(rate, locale: locale)),
      ),
  ];
}

/// Android и десктоп: выбор скорости — шторка снизу / меню у курсора
/// (`showActionsMaterial`), галочка у текущей. `null` — закрыли.
Future<double?> pickVoiceRateMaterial(BuildContext context, double current) {
  final t = context.t;
  final locale = Localizations.maybeLocaleOf(context)?.toLanguageTag();
  return showActionsMaterial<double>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(t.screenChat.voiceSpeed, style: m.Theme.of(sheetContext).textTheme.titleMedium),
          ),
          for (final rate in VoicePlayer.voicePlaybackRates)
            m.ListTile(
              title: Text(voiceRateLabel(rate, locale: locale)),
              trailing: rate == current ? const m.Icon(m.Icons.check) : null,
              onTap: () => Navigator.of(sheetContext).pop(rate),
            ),
        ],
      ),
    ),
  );
}

/// Бейдж скорости в пузыре голосового (docs/plans/08-voice-playback-speed.md):
/// тап — следующая по кругу (с тактикой); iOS — долгий тап открывает меню у
/// бейджа, Android — шторку, десктоп — меню у курсора (долгий тап и правая
/// кнопка). Видимость решает пузырь: на текущем голосовом всегда, на
/// остальных — только при скорости ≠ 1×.
class VoiceRateBadge extends StatelessWidget {
  final double rate;
  final Color color;

  /// Стиль времени строки пузыря; размер и вес бейдж переопределяет, цвет
  /// заменяет на [color].
  final TextStyle style;

  const VoiceRateBadge({super.key, required this.rate, required this.color, required this.style});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final locale = Localizations.maybeLocaleOf(context)?.toLanguageTag();
    final label = voiceRateLabel(rate, locale: locale);
    final player = VoicePlayer.instance;

    void cycle() {
      HapticFeedback.selectionClick();
      unawaited(player.setRate(player.nextRate()));
    }

    Future<void> pickSheet() async {
      final value = await pickVoiceRateMaterial(context, rate);
      if (value != null) unawaited(player.setRate(value));
    }

    final Widget badge = Semantics(
      button: true,
      label: t.screenChat.voiceSpeed,
      value: label,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
        child: Text(
          label,
          style: style.copyWith(fontSize: AppFontSizes.badge, fontWeight: FontWeight.w600, color: color),
        ),
      ),
    );

    if (Platform.isIOS) {
      return c.CupertinoMenuAnchor(
        consumeOutsideTaps: true,
        menuChildren: voiceRateMenuCupertino(context, rate, (value) => unawaited(player.setRate(value))),
        builder: (menuContext, controller, child) => GestureDetector(onTap: cycle, child: badge),
      );
    }
    return GestureDetector(onTap: cycle, onLongPress: pickSheet, onSecondaryTap: AppPlatform.isDesktop ? pickSheet : null, child: badge);
  }
}
