import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../components.dart' show formatBytes;
import '../../cubit.dart';
import '../../device_performance.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../platform.dart';
import '../../settings.dart';
import '../../i18n/translations.g.dart';
import '../../models.dart' as models;

// Общее для «Данных и памяти» (Cupertino и Material): подписи, цвета
// категорий и кольцевая диаграмма.

/// Цвета категорий памяти (системная палитра iOS — одинаково на обеих
/// платформах, как в Telegram).
Color storageCategoryColor(models.StorageCategory category) => switch (category) {
  models.StorageCategory.photos => const Color(0xFF007AFF),
  models.StorageCategory.videos => const Color(0xFFAF52DE),
  models.StorageCategory.files => const Color(0xFF34C759),
  models.StorageCategory.audio => const Color(0xFFFF9500),
  models.StorageCategory.other => const Color(0xFF5AC8FA),
};

/// Цвет «Прочего» на диаграмме памяти (база, эмодзи, временные).
const storageServiceColor = Color(0xFF8E8E93);

String storageCategoryTitle(Translations t, models.StorageCategory category) => switch (category) {
  models.StorageCategory.photos => t.screenSettingsData.photos,
  models.StorageCategory.videos => t.screenSettingsData.videos,
  models.StorageCategory.files => t.screenSettingsData.files,
  models.StorageCategory.audio => t.screenSettingsData.audio,
  models.StorageCategory.other => t.screenSettingsData.other,
};

Color trafficCategoryColor(models.TrafficCategory category) => switch (category) {
  models.TrafficCategory.messages => const Color(0xFF007AFF),
  models.TrafficCategory.photos => const Color(0xFF5AC8FA),
  models.TrafficCategory.videos => const Color(0xFFAF52DE),
  models.TrafficCategory.files => const Color(0xFF34C759),
  models.TrafficCategory.audio => const Color(0xFFFF9500),
  models.TrafficCategory.calls => const Color(0xFFFF2D55),
  models.TrafficCategory.other => const Color(0xFF8E8E93),
};

String trafficCategoryTitle(Translations t, models.TrafficCategory category) => switch (category) {
  models.TrafficCategory.messages => t.screenSettingsData.messages,
  models.TrafficCategory.photos => t.screenSettingsData.photos,
  models.TrafficCategory.videos => t.screenSettingsData.videos,
  models.TrafficCategory.files => t.screenSettingsData.files,
  models.TrafficCategory.audio => t.screenSettingsData.audio,
  models.TrafficCategory.calls => t.screenSettingsData.calls,
  models.TrafficCategory.other => t.screenSettingsData.service,
};

String networkTitle(Translations t, models.NetworkKind network) => switch (network) {
  models.NetworkKind.mobile => t.screenSettingsData.mobile,
  models.NetworkKind.wifi => t.screenSettingsData.wifi,
};

/// «Хранить медиа»: 3 дня / 1 неделя / 1 месяц / всегда.
String keepMediaLabel(Translations t, int days) => switch (days) {
  3 => t.screenSettingsData.days3,
  7 => t.screenSettingsData.week,
  30 => t.screenSettingsData.month,
  _ => t.screenSettingsData.forever,
};

/// Предел кэша: «5 ГБ» / «∞» (без ограничений; варианты — целые гигабайты).
String maxCacheLabel(BuildContext context, int mb) =>
    mb == 0 ? context.t.screenSettingsData.unlimited : '${mb ~/ 1024} ${context.t.screenChat.gb}';

/// «↑ 1,2 МБ · ↓ 34 МБ».
String trafficCounterText(BuildContext context, models.TrafficCounter counter) =>
    '↑ ${formatBytes(context, counter.sent)}  ·  ↓ ${formatBytes(context, counter.received)}';

/// «Статистика с 26 октября 2026 г.».
String trafficSinceText(BuildContext context, DateTime since) {
  final locale = Localizations.maybeLocaleOf(context)?.toLanguageTag();
  return context.t.screenSettingsData.since(date: DateFormat.yMMMMd(locale).format(since.toLocal()));
}

/// Сегмент [UsageDonut].
typedef UsageSegment = ({int value, Color color});

/// Кольцевая диаграмма с подписью в центре (как в «Использовании памяти»
/// Telegram). Нет данных — серое кольцо.
class UsageDonut extends StatelessWidget {
  final List<UsageSegment> segments;
  final Widget center;
  final Color emptyColor;
  final double size;

  const UsageDonut({super.key, required this.segments, required this.center, required this.emptyColor, this.size = 180});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DonutPainter(segments: segments, emptyColor: emptyColor),
        child: Center(
          child: Padding(padding: EdgeInsets.all(size * 0.16), child: center),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<UsageSegment> segments;
  final Color emptyColor;

  _DonutPainter({required this.segments, required this.emptyColor});

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.11;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    final total = segments.fold(0, (sum, s) => sum + s.value);
    if (total <= 0) {
      canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = emptyColor);
      return;
    }
    // Крошечные доли всё равно видны (не меньше [minSweep]), зазор между
    // сегментами — [gap].
    final visible = [
      for (final s in segments)
        if (s.value > 0) s,
    ];
    const gap = 0.035;
    const minSweep = 0.04;
    final available = 2 * math.pi - (visible.length > 1 ? gap * visible.length : 0);
    final sweeps = [for (final s in visible) math.max(minSweep, available * s.value / total)];
    final scale = available / sweeps.fold(0.0, (a, b) => a + b);
    var start = -math.pi / 2;
    for (final (i, s) in visible.indexed) {
      final sweep = sweeps[i] * scale;
      canvas.drawArc(rect, start, sweep, false, paint..color = s.color);
      start += sweep + (visible.length > 1 ? gap : 0);
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.segments != segments || old.emptyColor != emptyColor;
}

/// Цветная точка категории в строке списка.
class UsageDot extends StatelessWidget {
  final Color color;

  const UsageDot(this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Сегменты диаграммы памяти: типы кэша и «Прочее» (база, эмодзи, временные).
List<UsageSegment> storageSegments(models.StorageReport report) => [
  for (final category in models.StorageCategory.values) (value: report.byCategory[category] ?? 0, color: storageCategoryColor(category)),
  (value: report.database + report.emoji + report.temp, color: storageServiceColor),
];

/// Сегменты диаграммы трафика.
List<UsageSegment> trafficSegments(Map<models.TrafficCategory, models.TrafficCounter> usage) => [
  for (final category in models.TrafficCategory.values) (value: usage[category]?.total ?? 0, color: trafficCategoryColor(category)),
];

// «Голосовые сообщения»: «Скорость голосовых» и переключатель «Диктовка в
// голосовых сообщениях» (docs/plans/31-dictation-setting.md) — общее для
// Cupertino и Material.

/// Android 13 (API 33): с него распознавателю отдают звук самой записи —
/// голосовое записывается вместе с текстом; старше — только жест «Текст» плана 28.
const androidVoiceWithTextSdk = 33;

/// Показывать ли переключатель «Диктовка в голосовых сообщениях»: только на
/// телефоне и только при включённом серверном флаге (он — главный выключатель);
/// на Android — когда в устройстве есть сервис распознавания речи: без него не
/// работает ни запись с текстом, ни жест «Текст».
bool dictationSettingAvailable({
  required bool mobile,
  required bool serverFlag,
  required bool android,
  required SpeechCapability capability,
}) => mobile && serverFlag && (!android || capability.recognizer);

/// Показывается ли переключатель на этом устройстве сейчас (для экранов).
bool dictationSettingShown() {
  final capability = DevicePerformance.instance.speechCapability;
  return dictationSettingAvailable(
    mobile: AppPlatform.isMobile,
    serverFlag: getIt.get<Settings>().voiceDictationEnabled,
    android: Platform.isAndroid,
    capability: capability,
  );
}

/// Подпись под переключателем: iOS — про право, Android 13 и новее — про
/// офлайн-язык, старше — про жест «Текст».
String dictationNote(Translations t, {required bool android, required int sdk}) => !android
    ? t.screenSettingsData.dictationNoteSpeech
    : sdk >= androidVoiceWithTextSdk
    ? t.screenSettingsData.dictationNoteBridge
    : t.screenSettingsData.dictationNoteGesture;

/// Доступ к распознаванию речи на устройстве.
enum SpeechAccess {
  /// Ещё не узнали (или проверка сорвалась — тогда включение спросит само).
  checking,

  granted,
  denied,

  /// Система больше не спросит — только настройки.
  permanentlyDenied,

  /// Ограничено системой (Screen Time, MDM): ни запрос, ни настройки не помогут.
  restricted,
}

/// Право на распознавание речи для переключателя. На iOS — системное
/// разрешение, на Android его нет (микрофон и так спрашивается при нажатии).
abstract interface class DictationSpeechPermission {
  /// Дано ли сейчас.
  Future<bool> granted();

  /// Спросить систему; `true` — дано.
  Future<bool> request();

  /// Отказано окончательно: система больше не спросит — только настройки.
  Future<bool> permanentlyDenied();

  /// Ограничено системой: ни запрос, ни настройки ничего не изменят.
  Future<bool> restricted();

  /// Системные настройки приложения; `false` — открыть не вышло.
  Future<bool> openSettings();
}

class PermissionHandlerSpeechPermission implements DictationSpeechPermission {
  const PermissionHandlerSpeechPermission();

  @override
  Future<bool> granted() async => await Permission.speech.status == PermissionStatus.granted;

  @override
  Future<bool> request() async => await Permission.speech.request() == PermissionStatus.granted;

  @override
  Future<bool> permanentlyDenied() async => (await Permission.speech.status).isPermanentlyDenied;

  @override
  Future<bool> restricted() async => await Permission.speech.status == PermissionStatus.restricted;

  @override
  Future<bool> openSettings() => openAppSettings();
}

/// Перестраивает [builder], когда меняются условия показа переключателя:
/// серверный флаг (`Settings`) и, на Android, сервис распознавания
/// (`DevicePerformance`) — например, его поставили, пока настройки открыты.
class DictationConditionsBuilder extends StatelessWidget {
  const DictationConditionsBuilder({required this.builder, super.key});

  final Widget Function(BuildContext context) builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([getIt.get<Settings>(), DevicePerformance.instance]),
    builder: (context, _) => builder(context),
  );
}

/// Логика переключателя: значение пишет кубит ([setEnabled]), а на iOS включение
/// сначала спрашивает право — не дано, остаётся выключенной.
class DictationSetting {
  DictationSetting({required this.permission, required this.setEnabled, required this.android});

  final DictationSpeechPermission permission;
  final Future<void> Function(bool value) setEnabled;

  /// Android: права нет, доступ всегда дан.
  final bool android;

  SpeechAccess access = SpeechAccess.checking;
  bool _busy = false;

  /// Счётчик проверок и запросов права: ответ проверки, начатой раньше запроса
  /// или более новой проверки, устарел и не применяется.
  int _generation = 0;

  /// Права нет — под строкой «Нет доступа» и что делать.
  bool get blocked => access == SpeechAccess.denied || access == SpeechAccess.permanentlyDenied;

  /// Ограничено системой — только сообщение, без кнопок.
  bool get restricted => access == SpeechAccess.restricted;

  /// Узнаёт доступ: при открытии экрана и по возвращении из системы. Пока идёт
  /// запрос права — не мешает: доступ узнаёт сам запрос.
  Future<void> loadAccess() async {
    if (_busy) return;
    await _readAccess();
  }

  Future<void> _readAccess() async {
    if (android) {
      access = SpeechAccess.granted;
      return;
    }
    final generation = ++_generation;
    SpeechAccess read;
    try {
      read = await permission.granted()
          ? SpeechAccess.granted
          : await permission.restricted()
          ? SpeechAccess.restricted
          : await permission.permanentlyDenied()
          ? SpeechAccess.permanentlyDenied
          : SpeechAccess.denied;
    } catch (error, stackTrace) {
      // Проверка сорвалась — доступ остаётся неизвестным: включение спросит
      // систему само, а не включится молча (иначе диалог права выскочил бы в чате).
      getIt.get<Logger>().handle(error, stackTrace);
      read = SpeechAccess.checking;
    }
    if (generation == _generation) access = read;
  }

  /// Переключили. Выключение права не касается; включение на iOS без права
  /// спрашивает систему и без разрешения остаётся выключенным.
  Future<void> turn(bool value) async {
    if (_busy) return;
    if (!value || android) return setEnabled(value);
    if (access == SpeechAccess.restricted) return; // системе не спросить
    if (access != SpeechAccess.granted && !await _request()) return;
    await setEnabled(true);
  }

  /// «Разрешить» (спросить ещё раз; дали — включаем) или «Открыть настройки».
  Future<void> allow() async {
    if (access == SpeechAccess.restricted) return; // системе не спросить
    if (access == SpeechAccess.permanentlyDenied) {
      if (!await permission.openSettings()) getIt.get<Logger>().warning('dictation: could not open the app settings');
      return;
    }
    if (await _request()) await setEnabled(true);
  }

  /// Спрашивает право. Ответ системы «дано» — считаем данным, не дожидаясь
  /// повторной проверки (возврат из системы при закрытии диалога приходит
  /// раньше неё и может прочитать старое); иначе узнаём, окончательный ли отказ.
  Future<bool> _request() async {
    if (_busy) return false;
    _busy = true;
    _generation++; // проверки, начатые до запроса, отменены — их ответ устареет
    try {
      if (await permission.request()) {
        access = SpeechAccess.granted;
        return true;
      }
      await _readAccess();
      return false;
    } finally {
      _busy = false;
    }
  }
}

/// Строка-переключатель «Диктовка в голосовых сообщениях»: общая часть для
/// Cupertino и Material. [android] — права не спрашиваем; [sdk] — для подписи;
/// [permission] — доступ к распознаванию речи (тесты подменяют).
abstract class DictationTile extends StatefulWidget {
  const DictationTile({super.key, required this.android, required this.sdk, this.permission});

  final bool android;
  final int sdk;
  final DictationSpeechPermission? permission;
}

abstract class DictationTileState<T extends DictationTile> extends State<T> with WidgetsBindingObserver {
  late final DictationSetting dictation;

  // Кубит берём один раз: строку могли убрать, пока открыт системный диалог
  // права (например, вышли из учётной записи), — контекст после этого недействителен.
  late final CommonCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = context.read<CommonCubit>();
    dictation = DictationSetting(
      permission: widget.permission ?? const PermissionHandlerSpeechPermission(),
      setEnabled: _cubit.setVoiceDictation,
      android: widget.android,
    );
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadAccess());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Вернулись из системных настроек — доступ могли дать там.
    if (state == AppLifecycleState.resumed) unawaited(_loadAccess());
  }

  Future<void> _loadAccess() async {
    await dictation.loadAccess();
    if (mounted) setState(() {});
  }

  /// Включена ли диктовка (настройка устройства). Только из build.
  bool get enabled => context.select<CommonCubit, bool>((cubit) => cubit.state.settingsDevice.voiceDictation);

  String note(BuildContext context) => dictationNote(context.t, android: widget.android, sdk: widget.sdk);

  /// Права нет: под строкой сообщение, а не подпись.
  bool get blocked => dictation.blocked;

  /// Ограничено системой: сообщение без кнопок.
  bool get restricted => dictation.restricted;

  /// Под «Нет доступа»: окончательно отказано — только системные настройки.
  String allowLabel(BuildContext context) => dictation.access == SpeechAccess.permanentlyDenied
      ? context.t.screenSettingsGeneral.openSettings
      : context.t.screenSettingsGeneral.allow;

  /// Действие переключателя. Сбой (плагин права не ответил, не записалась
  /// настройка) — в лог, строка остаётся как была.
  Future<void> _act(Future<void> Function() action) async {
    try {
      await action();
    } catch (error, stackTrace) {
      getIt.get<Logger>().handle(error, stackTrace);
    }
    if (mounted) setState(() {});
  }

  Future<void> turn(bool value) => _act(() => dictation.turn(value));

  Future<void> allow() => _act(dictation.allow);
}
