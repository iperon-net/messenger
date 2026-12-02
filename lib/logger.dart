import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:talker/talker.dart';
import 'package:talker_bloc_logger/talker_bloc_logger.dart';

import 'logger_file.dart';

class RepositoriesLog extends TalkerLog {
  RepositoriesLog(String super.message);

  /// Log title
  static String get getTitle => 'repositories';

  /// Log key
  static String get getKey => 'repositories_log_key';

  /// Log color
  static AnsiPen get getPen => AnsiPen()..blue();

  @override
  String get title => getTitle;

  @override
  String get key => getKey;

  @override
  AnsiPen get pen => getPen;
}

class GrpcErrorLog extends TalkerLog {
  GrpcErrorLog(String super.message);

  /// Log title
  static String get getTitle => 'grpc error';

  /// Log key
  static String get getKey => 'grpc_error_log_key';

  /// Log color
  static AnsiPen get getPen => AnsiPen()..blue();

  @override
  String get title => getTitle;

  @override
  String get key => getKey;

  @override
  AnsiPen get pen => getPen;
}

class Logger {
  final _talker = Talker();

  /// Персистентный файловый лог с ротацией (см. [FileLogger]). Экспорт логов из
  /// меню «Разработчик» читает его, чтобы доставать журнал прошлой сессии.
  final FileLogger fileLogger = FileLogger();

  Logger() {
    _talker.configure(
      settings: TalkerSettings(
        enabled: true,
        useHistory: true,
        // Подробные логи LiveKit (FINE) объёмны — держим больше истории, чтобы
        // диагностика звонка целиком помещалась в экспорт логов (см.
        // attachLiveKitLogging / экран «Разработчик»).
        maxHistoryItems: 5000,
        useConsoleLogs: true,
        timeFormat: TimeFormat.timeAndSeconds,
      ),
      logger: TalkerLogger(settings: TalkerLoggerSettings(enableColors: Platform.isIOS ? false : true, maxLineWidth: 120)),
      // Дублируем каждую запись в файловый лог. Наблюдатель ставится сразу, а
      // сам файл открывается асинхронно в [initialization]; строки, попавшие в
      // лог до открытия, буферизуются и сбросятся первым flush.
      observer: FileLogObserver(fileLogger, timeFormat: TimeFormat.timeAndSeconds),
    );

    Bloc.observer = TalkerBlocObserver(
      settings: TalkerBlocLoggerSettings(
        enabled: kDebugMode,
        printEventFullData: false,
        printStateFullData: true,
        printChanges: true,
        printClosings: false,
        printCreations: false,
        printEvents: false,
        printTransitions: false,
      ),
      talker: _talker,
    );

    _talker.info("logger initialization");
  }

  /// Асинхронная инициализация: открывает файловый лог. Используется в DI
  /// (`registerSingletonAsync`), чтобы к моменту готовности `Logger` файл уже
  /// был открыт.
  static Future<Logger> initialization() async {
    final logger = Logger();
    await logger.fileLogger.open();
    return logger;
  }

  void logCustom(TalkerLog log) {
    _talker.logCustom(log);
  }

  Talker get talker => _talker;

  /// Журнал приложения текстом: файловый лог (переживает перезапуск — попадают
  /// и логи прошлой сессии, например до краша), а если он пуст (сразу после
  /// установки) — in-memory история за сессию. Один источник для «Экспорт
  /// логов» («Разработчик») и журнала обращения в поддержку.
  Future<String> logText() async {
    final text = await fileLogger.readAll();
    if (text.isNotEmpty) return text;

    final history = StringBuffer();
    for (final data in _talker.history) {
      history.writeln(data.generateTextMessage());
    }
    return history.toString();
  }

  void debug(dynamic message) {
    if (kDebugMode) _talker.debug(message);
  }

  void warning(dynamic message) {
    _talker.warning(message);
  }

  void info(dynamic message) {
    _talker.info(message);
  }

  void error(dynamic message) {
    _talker.error(message);
  }

  void critical(dynamic message) {
    _talker.critical(message);
  }

  void handle(Object exception, [StackTrace? stackTrace, dynamic msg]) {
    _talker.handle(exception, stackTrace, msg);
  }
}
