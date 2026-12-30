import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../components/share_origin.dart';
import '../../di.dart';
import '../../logger.dart';

/// Собирает журнал (наши call/CallKit-хлебные-крошки + подробные логи LiveKit,
/// заведённые через [attachLiveKitLogging]) в текстовый файл и открывает
/// системное share-меню — чтобы вытащить логи с устройства (AirDrop, почта,
/// «Файлы» и т.п.). Используется обоими экранами «Разработчик».
///
/// Источник — [Logger.logText]: персистентный файловый лог с историей прошлой
/// сессии (например, до краша), а на случай пустого файла (сразу после
/// установки) — in-memory история talker.
Future<void> exportDeviceLogs() async {
  final logger = getIt.get<Logger>();

  final dir = await getTemporaryDirectory();
  final stamp = DateTime.now().toIso8601String().replaceAll(':', '-');
  final file = await File(p.join(dir.path, 'iperon_logs_$stamp.txt')).create(recursive: true);
  await file.writeAsString(await logger.logText());

  await SharePlus.instance.share(ShareParams(files: <XFile>[XFile(file.path)], subject: 'Iperon logs', sharePositionOrigin: shareOrigin()));
}
