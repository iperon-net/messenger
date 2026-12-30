import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../chats/media_files.dart';
import '../../components/chats/voice_rate.dart';
import '../../cubit.dart';
import '../../device_performance.dart';
import '../../split_layout.dart';
import '../../components.dart';
import '../../i18n/translations.g.dart';
import '../../platform.dart';
import '../../themes.dart';
import 'settings_data_common.dart';

/// «Данные и память»: «Использование памяти» и «Использование трафика».
class SettingsDataMaterial extends StatelessWidget {
  const SettingsDataMaterial({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenSettingsData;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: !context.isSplitPaneRoot, title: Text(t.dataAndStorage)),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      body: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Text(
                t.usage,
                style: TextStyle(fontSize: AppFontSizes.caption, color: muted),
              ),
            ),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  MaterialListTileIcon(
                    title: Text(t.storageUsage),
                    color: const Color(0xFF34C759),
                    icon: FontAwesomeIcons.chartPie,
                    onTab: () async => context.push('/settings/data/storage'),
                    isTrailing: true,
                  ),
                  MaterialListTileIcon(
                    title: Text(t.networkUsage),
                    color: const Color(0xFF007AFF),
                    icon: FontAwesomeIcons.chartSimple,
                    onTab: () async => context.push('/settings/data/network'),
                    isTrailing: true,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
              child: Text(
                t.storageNote,
                style: TextStyle(fontSize: AppFontSizes.caption, color: muted),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Text(
                t.voiceMessages,
                style: TextStyle(fontSize: AppFontSizes.caption, color: muted),
              ),
            ),
            // Условия показа переключателя диктовки (серверный флаг, сервис
            // распознавания) могут измениться, пока настройки открыты (план 31).
            DictationConditionsBuilder(
              builder: (context) => Card(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: [
                    const _VoiceSpeedTile(),
                    // Диктовка включается вручную (план 31): телефон, серверный флаг, на Android — сервис распознавания.
                    if (dictationSettingShown()) ...[
                      const Divider(height: 1),
                      DictationTileMaterial(android: Platform.isAndroid, sdk: DevicePerformance.instance.speechCapability.sdk),
                    ],
                  ],
                ),
              ),
            ),
            // Папка для загрузок — на десктопе (Windows: план 39, шаг 8).
            if (AppPlatform.isDesktop) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                child: Text(
                  t.downloads,
                  style: TextStyle(fontSize: AppFontSizes.caption, color: muted),
                ),
              ),
              const Card(margin: EdgeInsets.symmetric(horizontal: 12), child: _DownloadsDirTile()),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                child: Text(
                  Platform.isWindows ? t.downloadsNoteWindows : t.downloadsNote,
                  style: TextStyle(fontSize: AppFontSizes.caption, color: muted),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// «Скорость голосовых»: стартовая скорость новых голосовых
/// (docs/plans/08-voice-playback-speed.md). Скорость, выбранная бейджем на
/// ходу, сюда не попадает. Выбор — нижний лист (Android) / меню у курсора
/// (десктоп).
class _VoiceSpeedTile extends StatelessWidget {
  const _VoiceSpeedTile();

  @override
  Widget build(BuildContext context) {
    final rate = context.select<CommonCubit, double>((cubit) => cubit.state.settingsDevice.voicePlaybackRate);
    return MaterialListTileIcon(
      title: Text(context.t.screenSettingsData.voiceSpeed),
      color: const Color(0xFFFF9500),
      icon: FontAwesomeIcons.gaugeHigh,
      additionalInfo: Text(voiceRateLabel(rate, locale: Localizations.maybeLocaleOf(context)?.toLanguageTag())),
      onTab: () async {
        final value = await pickVoiceRateMaterial(context, rate);
        if (value != null && context.mounted) await context.read<CommonCubit>().setVoicePlaybackRate(value);
      },
    );
  }
}

/// Десктоп: «Папка для загрузок» — путь (на macOS домашняя папка — «~», на
/// Windows путь показываем целиком: «~» там не в ходу), тап — выбрать другую,
/// ↺ — вернуть «Загрузки/Iperon».
class _DownloadsDirTile extends StatelessWidget {
  const _DownloadsDirTile();

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenSettingsData;
    final dir = context.select<CommonCubit, String>((cubit) => cubit.state.settingsDevice.downloadsDir);
    final home = Platform.environment['HOME'] ?? '';
    final shown = dir.isEmpty
        ? t.downloadsDefault
        : AppPlatform.isMacOS && home.isNotEmpty && dir.startsWith('$home/')
        ? '~${dir.substring(home.length)}'
        : dir;
    return ListTile(
      title: Text(t.downloadsDir),
      subtitle: Text(shown, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: dir.isEmpty
          ? null
          : IconButton(
              tooltip: t.downloadsReset,
              icon: const Icon(Icons.restart_alt),
              onPressed: () => context.read<CommonCubit>().setDownloadsDir(''),
            ),
      onTap: () async {
        final cubit = context.read<CommonCubit>();
        final picked = await FilePicker.pickDirectory(
          dialogTitle: t.downloadsDir,
          initialDirectory: dir.isNotEmpty ? dir : await MediaFiles.defaultDownloadsDir(),
        );
        if (picked == null) return;
        // macOS отдаёт file-URI директории; toFilePath оставляет разделитель на
        // конце — храним путь без него. Корень диска («C:\») не трогаем: без
        // обратного слэша это другой путь.
        var path = picked.toFilePath();
        if (path.length > 3 && (path.endsWith('/') || path.endsWith(r'\'))) path = path.substring(0, path.length - 1);
        if (path.isNotEmpty) await cubit.setDownloadsDir(path);
      },
    );
  }
}

/// «Диктовка в голосовых сообщениях» (план 31): включение на iOS спрашивает
/// разрешение на распознавание речи; под строкой — подпись по платформе, а без
/// доступа — «Нет доступа» и «Разрешить» / «Открыть настройки».
class DictationTileMaterial extends DictationTile {
  const DictationTileMaterial({super.key, required super.android, required super.sdk, super.permission});

  @override
  State<DictationTileMaterial> createState() => _DictationTileMaterialState();
}

class _DictationTileMaterialState extends DictationTileState<DictationTileMaterial> {
  @override
  Widget build(BuildContext context) {
    final t = context.t.screenSettingsData;
    final Widget subtitle;
    if (restricted) {
      subtitle = Text(t.speechRestrictedTitle);
    } else if (blocked) {
      subtitle = Row(
        children: [
          Expanded(child: Text(t.speechNoAccessTitle)),
          TextButton(onPressed: () => unawaited(allow()), child: Text(allowLabel(context))),
        ],
      );
    } else {
      subtitle = Text(note(context));
    }
    return SwitchListTile(title: Text(t.dictation), subtitle: subtitle, value: enabled, onChanged: (value) => unawaited(turn(value)));
  }
}
