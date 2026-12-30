import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/crash_reports.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/repositories/repositories.dart';
import 'package:sqlite_async/sqlite_async.dart';

// device.db: перенос settingsDevice и активного аккаунта из базы аккаунта,
// индекс accounts при входе и выходе.
void main() {
  late Directory dir;
  late SqliteDatabase account;
  late SqliteDatabase device;

  final user = List<int>.filled(12, 7);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('device_db');
    account = SqliteDatabase(path: '${dir.path}/iperon.db');
    device = SqliteDatabase(path: '${dir.path}/device.db');
    // Как в базе аккаунта до device.db (урезано до нужного).
    await account.execute('''
      CREATE TABLE settingsDevice (
        locale TEXT NULL,
        darkMode TEXT NOT NULL,
        passcode BLOB NULL,
        quickReaction TEXT NOT NULL DEFAULT '❤️'
      );
    ''');
    await account.execute("INSERT INTO settingsDevice (locale, darkMode, passcode, quickReaction) VALUES ('ru', 'dark', x'0102', '🔥');");
    await account.execute('CREATE TABLE users (userID TEXT PRIMARY KEY, phoneNumber TEXT NOT NULL);');
    await account.execute('''
      CREATE TABLE sessions (
        sessionID BLOB NOT NULL, session BLOB NOT NULL, userID BLOB NOT NULL,
        sharedKey BLOB NOT NULL, salt BLOB NOT NULL, isActive INTEGER NOT NULL DEFAULT 0, createAt INTEGER NOT NULL,
        keyEpoch INTEGER NOT NULL DEFAULT 0, keyCreateAt INTEGER NOT NULL DEFAULT 0
      );
    ''');
  });

  tearDown(() async {
    await account.close();
    await device.close();
    await dir.delete(recursive: true);
  });

  const slot = '00112233445566778899aabbccddeeff';
  Future<void> migrate() => DeviceDatabase.migrations(account: account, accountID: slot).migrate(device);

  test('settingsDevice переносится со схемой и значениями', () async {
    await migrate();
    final row = await device.get('SELECT * FROM settingsDevice;');
    expect(row['locale'], 'ru');
    expect(row['darkMode'], 'dark');
    expect(row['passcode'], [1, 2]);
    expect(row['quickReaction'], '🔥');
    // Схема та же — с умолчаниями.
    await device.execute("INSERT INTO settingsDevice (darkMode) VALUES ('light');");
    expect((await device.get("SELECT quickReaction FROM settingsDevice WHERE darkMode = 'light';"))['quickReaction'], '❤️');
  });

  test('без сессии — слот без пользователя', () async {
    await migrate();
    final active = await Accounts(logger: Logger(), db: device).active();
    expect(active?.accountID, slot);
    expect(active?.userID, isEmpty);
  });

  test('активная сессия становится активным аккаунтом', () async {
    await account.execute("INSERT INTO users (userID, phoneNumber) VALUES (?, '79990000001');", [user]);
    await account.execute(
      'INSERT INTO sessions (sessionID, session, userID, sharedKey, salt, isActive, createAt) VALUES (x\'01\', x\'02\', ?, x\'03\', x\'04\', 1, 1000);',
      [user],
    );
    await migrate();
    final active = await Accounts(logger: Logger(), db: device).active();
    expect(active?.userID, user);
    expect(active?.phoneNumber, '79990000001');
    expect(active?.accountID, slot);
    expect(await DeviceDatabase.activeAccountID(device), slot);
  });

  test('ensureActive заводит слот и делает активным только его', () async {
    await migrate();
    final accounts = Accounts(logger: Logger(), db: device);
    await accounts.ensureActive('ffff');
    expect((await accounts.active())?.accountID, 'ffff');
    await accounts.ensureActive(slot);
    expect((await accounts.active())?.accountID, slot);
    expect((await device.get('SELECT COUNT(*) AS n FROM accounts WHERE isActive = 1;'))['n'], 1);
  });

  test('повторный запуск миграций ничего не дублирует', () async {
    await migrate();
    await migrate();
    expect((await device.get('SELECT COUNT(*) AS n FROM settingsDevice;'))['n'], 1);
  });

  test('вход и выход ведут индекс через Sessions', () async {
    await migrate();
    final accounts = Accounts(logger: Logger(), db: device);
    final sessions = Sessions(logger: Logger(), db: account, accounts: accounts);
    await account.execute("INSERT INTO users (userID, phoneNumber) VALUES (?, '79990000002');", [user]);

    await sessions.deleteAndCreate(userID: user, session: [1], sessionID: [2], sharedKey: [3], sharedSalt: [4], createAt: DateTime(2026));
    final first = await accounts.active();
    expect(first?.phoneNumber, '79990000002');

    // Повторный вход тем же пользователем — тот же accountID.
    await sessions.deleteAndCreate(userID: user, session: [5], sessionID: [6], sharedKey: [7], sharedSalt: [8], createAt: DateTime(2026));
    expect((await accounts.active())?.accountID, first?.accountID);

    // Выход: пользователь снят, слот (и папка) остаются.
    await sessions.deleteActive();
    final out = await accounts.active();
    expect(out?.accountID, first?.accountID);
    expect(out?.userID, isEmpty);
  });

  test('слот: имя, аватар и номер для списка, удаление', () async {
    await migrate();
    final accounts = Accounts(logger: Logger(), db: device);
    await accounts.setProfile(accountID: slot, name: 'Костя', avatarPath: '/a.jpg', phoneNumber: '79990000002');
    final listed = (await accounts.all()).single;
    expect(listed.name, 'Костя');
    expect(listed.avatarPath, '/a.jpg');
    expect(listed.phoneNumber, '79990000002');

    final other = await accounts.createSlot();
    expect((await accounts.all()).map((a) => a.accountID), [slot, other]);
    expect((await accounts.all()).last.active, isFalse);
    await accounts.remove(other);
    expect((await accounts.all()).map((a) => a.accountID), [slot]);
  });

  // Миграция 10 пишет вошедшим «staging», миграция 15 переименовывает ярлык в
  // «production» (окружения staging больше нет, ключ ведёт на тот же прод).
  test('окружение: вошедшие до миграций — production, новый слот — по умолчанию до входа', () async {
    await account.execute("INSERT INTO users (userID, phoneNumber) VALUES (?, '79990000001');", [user]);
    await account.execute(
      'INSERT INTO sessions (sessionID, session, userID, sharedKey, salt, isActive, createAt) VALUES (x\'01\', x\'02\', ?, x\'03\', x\'04\', 1, 1000);',
      [user],
    );
    await migrate();
    final accounts = Accounts(logger: Logger(), db: device);
    expect((await accounts.all()).single.environment, 'production');

    final empty = await accounts.createSlot();
    expect((await accounts.all()).last.environment, '');
    expect(await accounts.environmentOf(empty), 'production');

    // Вход закрепляет сервер, на котором вошли; выбранный в «Разработчике» не меняется.
    await accounts.ensureActive(empty);
    await accounts.activate(userID: [1], phoneNumber: '79990000003', environment: 'production');
    expect(await accounts.environmentOf(empty), 'production');
    final chosen = await accounts.createSlot(environment: 'staging');
    await accounts.ensureActive(chosen);
    await accounts.activate(userID: [2], phoneNumber: '79990000004', environment: 'production');
    expect(await accounts.environmentOf(chosen), 'staging');
  });

  // Сбои до device.db копятся в памяти и переезжают в неё при attach; хранится
  // не больше CrashReports.maxStored — старые вытесняются.
  test('crashReports: сбои до базы и предел хранения', () async {
    await migrate();
    final reports = CrashReports.instance;
    addTearDown(reports.detach);

    reports.detach();
    reports.record(StateError('early'), StackTrace.fromString('#0 main'), reason: 'startup');
    await reports.attach(device);
    final row = await device.get('SELECT * FROM crashReports;');
    expect(row['error'], 'Bad state: early');
    expect(row['stack'], '#0 main');
    expect(row['reason'], 'startup');
    expect(row['fatal'], 0);

    reports.detach();
    for (var i = 0; i < CrashReports.maxStored + 5; i++) {
      reports.record(StateError('crash $i'), null, fatal: true);
    }
    await reports.attach(device);
    final count = await device.get('SELECT count(*) AS n FROM crashReports;');
    expect(count['n'], CrashReports.maxStored);
    // Из 105 в памяти держится 100 первых, вместе с ранним — 101 → ранний вытеснен.
    expect((await device.getOptional("SELECT id FROM crashReports WHERE error = 'Bad state: early';")), isNull);
  });

  // Незавершённая сессия звонка-пароля (docs/plans/06-callpassword-reconnect.md):
  // запись переживает «рестарт» (новый экземпляр читает базу) и чистится.
  test('pendingCallPassword: запись, перечитывание и очистка', () async {
    await migrate();
    final pending = PendingCallPassword(logger: Logger(), db: device);
    expect(pending.session, isNull);

    await pending.set(callPasswordSession: 'ab01', confirmationPhoneNumber: '+7 *** ***-**-44', timeout: 120);
    expect(pending.session?.callPasswordSession, 'ab01');
    expect(pending.session?.confirmationPhoneNumber, '+7 *** ***-**-44');
    expect(pending.session?.timeout, 120);
    expect(PendingCallPassword.remainingSeconds(pending.session!), greaterThan(0));

    // «Рестарт»: свежий экземпляр читает запись из базы.
    final reloaded = PendingCallPassword(logger: Logger(), db: device);
    await reloaded.load();
    expect(reloaded.session?.callPasswordSession, 'ab01');

    await pending.clear();
    expect(pending.session, isNull);
    final afterClear = PendingCallPassword(logger: Logger(), db: device);
    await afterClear.load();
    expect(afterClear.session, isNull);
  });

  test('pendingCallPassword: повторная заявка заменяет запись', () async {
    await migrate();
    final pending = PendingCallPassword(logger: Logger(), db: device);
    await pending.set(callPasswordSession: '01', confirmationPhoneNumber: '+7 900', timeout: 60);
    await pending.set(callPasswordSession: '02', confirmationPhoneNumber: '+7 901', timeout: 90);

    final rows = await device.getAll('SELECT * FROM pendingCallPassword;');
    expect(rows, hasLength(1));
    final reloaded = PendingCallPassword(logger: Logger(), db: device);
    await reloaded.load();
    expect(reloaded.session?.callPasswordSession, '02');
    expect(reloaded.session?.timeout, 90);
  });

  test('pendingCallPassword: остаток вычисляется от момента записи', () async {
    final fresh = (
      callPasswordSession: 'ab',
      confirmationPhoneNumber: '+7 900',
      timeout: 60,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    expect(PendingCallPassword.remainingSeconds(fresh), inInclusiveRange(55, 60));

    final expired = (
      callPasswordSession: 'ab',
      confirmationPhoneNumber: '+7 900',
      timeout: 60,
      createdAt: DateTime.now().millisecondsSinceEpoch - 90 * 1000,
    );
    expect(PendingCallPassword.remainingSeconds(expired), lessThanOrEqualTo(0));
  });

  // Скорость прослушивания голосовых (docs/plans/08-voice-playback-speed.md):
  // миграция 12, запись и чтение, модель прижимает неизвестное значение.
  test('voicePlaybackRate: миграция 12 даёт колонку с умолчанием 1.0', () async {
    await migrate();
    await device.execute("INSERT INTO settingsDevice (darkMode) VALUES ('light');");
    final row = await device.get("SELECT voicePlaybackRate FROM settingsDevice WHERE darkMode = 'light';");
    expect(row['voicePlaybackRate'], 1.0);
  });

  test('voicePlaybackRate: запись и чтение через SettingsDevice', () async {
    await migrate();
    final settings = SettingsDevice(logger: Logger(), db: device);
    expect((await settings.getAll()).voicePlaybackRate, 1.0);
    await settings.setVoicePlaybackRate(2.5);
    expect((await settings.getAll()).voicePlaybackRate, 2.5);
  });

  test('voicePlaybackRate: модель — нет колонки 1×, неизвестное прижимается', () {
    expect(models.SettingsDeviceModel.fromSqlite({}).voicePlaybackRate, 1.0);
    expect(models.SettingsDeviceModel.fromSqlite({'voicePlaybackRate': 2.37}).voicePlaybackRate, 2.5);
    expect(models.SettingsDeviceModel.fromSqlite({'voicePlaybackRate': 1.5}).voicePlaybackRate, 1.5);
    expect(models.SettingsDeviceModel.fromSqlite({'voicePlaybackRate': 9}).voicePlaybackRate, 3.0);
  });

  // Диктовка в голосовых сообщениях (docs/plans/31-dictation-setting.md):
  // миграция 13, по умолчанию выключена, запись и чтение.
  test('voiceDictation: миграция 13 даёт колонку с умолчанием 0', () async {
    await migrate();
    await device.execute("INSERT INTO settingsDevice (darkMode) VALUES ('light');");
    final row = await device.get("SELECT voiceDictation FROM settingsDevice WHERE darkMode = 'light';");
    expect(row['voiceDictation'], 0);
  });

  test('voiceDictation: запись и чтение через SettingsDevice', () async {
    await migrate();
    final settings = SettingsDevice(logger: Logger(), db: device);
    expect((await settings.getAll()).voiceDictation, isFalse);
    await settings.setVoiceDictation(true);
    expect((await settings.getAll()).voiceDictation, isTrue);
    await settings.setVoiceDictation(false);
    expect((await settings.getAll()).voiceDictation, isFalse);
  });

  test('voiceDictation: модель — нет колонки выключено, 1 — включено', () {
    expect(models.SettingsDeviceModel.fromSqlite({}).voiceDictation, isFalse);
    expect(models.SettingsDeviceModel.fromSqlite({'voiceDictation': 0}).voiceDictation, isFalse);
    expect(models.SettingsDeviceModel.fromSqlite({'voiceDictation': 1}).voiceDictation, isTrue);
  });

  // Форма видео-сообщения (docs/plans/32-video-messages.md): миграция 14, по
  // умолчанию круг, запись и чтение, неизвестное читается кругом.
  test('videoMessageShape: миграция 14 даёт колонку с умолчанием circle', () async {
    await migrate();
    await device.execute("INSERT INTO settingsDevice (darkMode) VALUES ('light');");
    final row = await device.get("SELECT videoMessageShape FROM settingsDevice WHERE darkMode = 'light';");
    expect(row['videoMessageShape'], 'circle');
  });

  test('videoMessageShape: запись и чтение через SettingsDevice', () async {
    await migrate();
    final settings = SettingsDevice(logger: Logger(), db: device);
    expect((await settings.getAll()).videoMessageShape, models.VideoMessageShape.circle);
    await settings.setVideoMessageShape(models.VideoMessageShape.star);
    expect((await settings.getAll()).videoMessageShape, models.VideoMessageShape.star);
    await settings.setVideoMessageShape(models.VideoMessageShape.roundedSquare);
    expect((await settings.getAll()).videoMessageShape, models.VideoMessageShape.roundedSquare);
  });

  test('videoMessageShape: модель — нет колонки круг, неизвестное — круг', () {
    expect(models.SettingsDeviceModel.fromSqlite({}).videoMessageShape, models.VideoMessageShape.circle);
    expect(models.SettingsDeviceModel.fromSqlite({'videoMessageShape': ''}).videoMessageShape, models.VideoMessageShape.circle);
    expect(models.SettingsDeviceModel.fromSqlite({'videoMessageShape': 'star'}).videoMessageShape, models.VideoMessageShape.star);
    expect(models.SettingsDeviceModel.fromSqlite({'videoMessageShape': 'hexagon'}).videoMessageShape, models.VideoMessageShape.circle);
  });

  group('каталоги данных устройства', () {
    late Directory root;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('device_dirs');
    });

    tearDown(() => root.delete(recursive: true));

    test('debug десктопа — подпапка debug, заведённая с нуля', () async {
      final dirs = await DeviceRepositories.dataDirectories(
        support: '${root.path}/support',
        cache: '${root.path}/cache',
        debugDesktop: true,
      );

      expect(dirs.support, '${root.path}/support/debug');
      expect(dirs.cache, '${root.path}/cache/debug');
      // path_provider заводит только корень приложения, sqlite3.open — ничего:
      // без этих каталогов чистый старт debug падал бы на открытии device.db.
      expect(await FileSystemEntity.isDirectory(dirs.support), isTrue);
      expect(await FileSystemEntity.isDirectory(dirs.cache), isTrue);
    });

    test('release и мобильные — сами каталоги поддержки и кэша', () async {
      final dirs = await DeviceRepositories.dataDirectories(
        support: '${root.path}/support',
        cache: '${root.path}/cache',
        debugDesktop: false,
      );

      expect(dirs.support, '${root.path}/support');
      expect(dirs.cache, '${root.path}/cache');
      expect(await FileSystemEntity.isDirectory(dirs.support), isTrue);
      expect(await FileSystemEntity.isDirectory(dirs.cache), isTrue);
    });

    test('повторный запуск не трогает существующие данные', () async {
      final support = '${root.path}/support/debug';
      await Directory(support).create(recursive: true);
      final database = await File('$support/device.db').writeAsString('SQLite format 3');

      await DeviceRepositories.dataDirectories(support: '${root.path}/support', cache: '${root.path}/cache', debugDesktop: true);
      await DeviceRepositories.dataDirectories(support: '${root.path}/support', cache: '${root.path}/cache', debugDesktop: true);

      expect(await database.readAsString(), 'SQLite format 3');
    });
  });
}
