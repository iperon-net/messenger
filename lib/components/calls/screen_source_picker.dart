import 'dart:async';
import 'dart:typed_data' show Uint8List;

import 'package:flutter_webrtc/flutter_webrtc.dart' show DesktopCapturerSource, SourceType;
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/translations.g.dart';

/// Выбор источника демонстрации на десктопе (план 27): экраны и окна с
/// превью. Возвращает id выбранного источника; `null` — закрыт без выбора.
/// Оформлен в теме приложения — `ScreenSelectDialog` из SDK жёстко светлый и в
/// тёмной теме чужой.
Future<String?> showScreenSourcePicker(BuildContext context, List<DesktopCapturerSource> sources) {
  return showDialog<String>(
    context: context,
    builder: (context) => ScreenSourcePicker(sources: sources),
  );
}

/// Диалог выбора источника. Открыт для widget-теста.
class ScreenSourcePicker extends StatelessWidget {
  final List<DesktopCapturerSource> sources;

  const ScreenSourcePicker({super.key, required this.sources});

  static const _width = 760.0;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenCall;
    final screens = sources.where((source) => source.type == SourceType.Screen).toList();
    final windows = sources.where((source) => source.type == SourceType.Window).toList();

    return Dialog(
      child: SizedBox(
        width: _width,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 12, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(t.sharingPickTitle, style: Theme.of(context).textTheme.titleLarge)),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).cancelButtonLabel,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const HugeIcon(icon: HugeIcons.strokeRoundedCancel01),
                  ),
                ],
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (screens.isNotEmpty) _section(context, t.sharingPickScreens, screens),
                      if (windows.isNotEmpty) _section(context, t.sharingPickWindows, windows, top: screens.isNotEmpty ? 20 : 0),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Раздел («Экраны» или «Окна») — подпись и плитки источника. [top] — отступ
  /// сверху, когда раздел идёт после первого.
  Widget _section(BuildContext context, String title, List<DesktopCapturerSource> sources, {double top = 0}) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              // Плитки — целым числом в ряду (от двух до четырёх): ширина каждой
              // добирается до края, последняя не обрезается.
              const preferred = 200.0;
              final tile = preferred + 2 * _SourceTile.padding;
              final columns = ((constraints.maxWidth + _gap) ~/ (tile + _gap)).clamp(2, 4);
              final width = ((constraints.maxWidth - _gap * (columns - 1)) / columns - 2 * _SourceTile.padding).clamp(0.0, preferred * 2);
              return Wrap(
                spacing: _gap,
                runSpacing: _gap,
                children: [
                  for (final source in sources)
                    _SourceTile(key: ValueKey(source.id), source: source, width: width, onTap: () => Navigator.of(context).pop(source.id)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Плитка источника: превью (эскиз из плагина) и название. Тап — показать.
class _SourceTile extends StatefulWidget {
  final DesktopCapturerSource source;

  /// Ширина превью (плитка шире на свои отступы).
  final double width;
  final VoidCallback onTap;

  const _SourceTile({super.key, required this.source, required this.width, required this.onTap});

  // Отступ плитки вокруг превью — в расчёт ширины ряда.
  static const padding = 8.0;

  @override
  State<_SourceTile> createState() => _SourceTileState();
}

class _SourceTileState extends State<_SourceTile> {
  // macOS отдаёт список источников без картинок: эскизы плагин снимает позже и
  // присылает событиями самого источника — слушаем их, как и смену названия.
  final _subscriptions = <StreamSubscription>[];
  Uint8List? _thumbnail;
  late String _name = widget.source.name;

  @override
  void initState() {
    super.initState();
    _thumbnail = widget.source.thumbnail;
    _subscriptions.add(widget.source.onThumbnailChanged.stream.listen((thumbnail) => setState(() => _thumbnail = thumbnail)));
    _subscriptions.add(widget.source.onNameChanged.stream.listen((name) => setState(() => _name = name)));
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screen = widget.source.type == SourceType.Screen;
    final placeholder = _Placeholder(icon: screen ? HugeIcons.strokeRoundedMonitor : HugeIcons.strokeRoundedAppWindow);
    final thumbnail = _thumbnail;
    final preview = SizedBox(
      width: widget.width,
      height: widget.width * 9 / 16,
      child: thumbnail == null || thumbnail.isEmpty
          ? placeholder
          : Image.memory(thumbnail, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => placeholder),
    );

    return Tooltip(
      message: context.t.screenCall.sharingPickShare(name: _name),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(_SourceTile.padding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: ClipRRect(borderRadius: BorderRadius.circular(9), child: preview),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: widget.width,
                child: Text(_name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Пока эскиза нет (плагин ещё не снял) или он не декодировался — силуэт
/// источника на нейтральном фоне.
class _Placeholder extends StatelessWidget {
  final List<List<dynamic>> icon;

  const _Placeholder({required this.icon});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: HugeIcon(icon: icon, size: 32, color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}
