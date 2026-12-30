import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart' as timestamp;
import 'package:sqlite_async/sqlite_async.dart';
import 'package:sqlite_async/native.dart';

import '../account_scope.dart';
import '../bootstrap/bootstrap_config.dart';
import '../di.dart';
import '../i18n/translations.g.dart';
import '../logger.dart';
import '../platform.dart';
import '../settings.dart';
import '../models.dart' as models;
import '../protobuf/protos/chats_v1.pb.dart' as pb;
import '../protobuf/protos/tickets_v1.pb.dart' as tickets;
import '../chats/chats_mapping.dart' show mergeComments, mergePollResults, mergeSharedReactions;
import '../chats/message_search.dart';

part "cache.dart";
part "settings_device.dart";
part "users.dart";
part "sessions.dart";
part "device_sessions.dart";
part "my_profile.dart";
part "profiles.dart";
part "contacts.dart";
part "uploads.dart";
part "downloads.dart";
part "call_logs.dart";
part "hidden_profiles.dart";
part "privacy_settings.dart";
part "notify_settings.dart";
part "chats.dart";
part "secret_chats.dart";
part "spoiler_reveals.dart";
part "tickets.dart";
part "device.dart";
part "client_config.dart";
part "bootstrap_config.dart";
part "pending_call_password.dart";
part "account_files.dart";
part "data_usage.dart";

base class _AppSqliteOpenFactory extends NativeSqliteOpenFactory {
  final String? password;

  _AppSqliteOpenFactory({required super.path, this.password});

  @override
  List<String> pragmaStatements(SqliteOpenOptions options) {
    // PRAGMA key должен идти первым — до любого обращения к БД.
    // foreign_keys задаётся для каждого соединения пула отдельно,
    // так как это connection-scoped настройка.
    return [
      if (password != null) "PRAGMA key = '${password!.replaceAll("'", "''")}'",
      ...super.pragmaStatements(options),
      "PRAGMA foreign_keys = ON",
    ];
  }
}

class Repositories {
  final logger = getIt.get<Logger>();
  final settings = getIt.get<Settings>();

  late SqliteDatabase db;

  late SettingsDevice settingsDevice;
  late Accounts accounts;

  /// Папки активного аккаунта (база, неотправленное, кэш скачанного).
  late AccountFiles accountFiles;
  late Users users;
  late Sessions sessions;
  late DeviceSessions deviceSessions;
  late Cache cache;
  late MyProfile myProfile;
  late Profiles profiles;
  late Contacts contacts;
  late Uploads uploads;
  late Downloads downloads;
  late CallLogs callLogs;
  late HiddenProfiles hiddenProfiles;
  late PrivacySettings privacySettings;
  late NotifySettings notifySettings;
  late ChatsRepository chats;
  late SecretChatsRepository secretChats;
  late SpoilerRevealsRepository spoilerReveals;
  late TicketsRepository tickets;
  late DataUsageRepository dataUsage;

  /// База и файлы аккаунта [accountID]; общая часть — [device].
  static Future<Repositories> initialization({required DeviceRepositories device, required String accountID}) async {
    final repositories = Repositories._();
    await repositories._initialization(device: device, accountID: accountID);
    return repositories;
  }

  Repositories._();

  Future<void> _initialization({required DeviceRepositories device, required String accountID}) async {
    accountFiles = AccountFiles(supportDir: device.supportDir, cacheRoot: device.cacheRoot, accountID: accountID);
    await accountFiles.dataDir.create(recursive: true);
    var databasePath = accountFiles.databasePath(settings.databaseName);
    // Перенос не удался (или ещё идёт в другом isolate) — работаем со старой
    // базой, а не с новой пустой: иначе вход пропал бы.
    final legacyDatabasePath = p.join(device.supportDir, settings.databaseName);
    if (!await File(databasePath).exists() && await File(legacyDatabasePath).exists()) {
      logger.warning('account files: database is still at the legacy path');
      databasePath = legacyDatabasePath;
    }
    logger.logCustom(RepositoriesLog("databasePath = $databasePath"));

    db = await device.openAccountDatabase(accountID, databasePath);
    await accountMigrations().migrate(db);
    final moved = device.takeMovedFiles(accountID);
    if (moved.isNotEmpty) await AccountFilesMigration.rewritePaths(db, moved);
    settingsDevice = device.settingsDevice;
    accounts = device.accounts;
    AccountScope.current.files = (data: accountFiles.dataDir, cache: accountFiles.cacheDir);
    users = Users(logger: logger, db: db);
    sessions = Sessions(logger: logger, db: db, accounts: accounts);
    deviceSessions = DeviceSessions(logger: logger, db: db);
    cache = Cache(logger: logger, db: db);
    myProfile = MyProfile(logger: logger, db: db);
    profiles = Profiles(logger: logger, db: db);
    contacts = Contacts(logger: logger, db: db);
    uploads = Uploads(logger: logger, db: db);
    downloads = Downloads(logger: logger, db: db);
    callLogs = CallLogs(logger: logger, db: db);
    hiddenProfiles = HiddenProfiles(logger: logger, db: db);
    privacySettings = PrivacySettings(logger: logger, db: db);
    notifySettings = NotifySettings(logger: logger, db: db);
    chats = ChatsRepository(logger: logger, db: db);
    secretChats = SecretChatsRepository(logger: logger, db: db);
    spoilerReveals = SpoilerRevealsRepository(logger: logger, db: db);
    tickets = TicketsRepository(logger: logger, db: db);
    dataUsage = DataUsageRepository(logger: logger, db: db);
  }

  /// Закрыть базу аккаунта (переключение аккаунта); `device.db` общая и
  /// остаётся открытой.
  Future<void> close() => db.close();

  /// Миграции базы аккаунта (`iperon.db`). Никогда не правим существующую —
  /// только следующий номер.
  static SqliteMigrations accountMigrations() {
    final migrations = SqliteMigrations();
    migrations.add(
      SqliteMigration(1, (tx) async {
        await tx.execute("""
        CREATE TABLE settingsDevice (
          locale TEXT NULL,
          darkMode TEXT NOT NULL,
          colorTheme TEXT NOT NULL,
          isBlurOnInactive INTEGER NOT NULL,
          passcode BLOB NULL,
          passcodeBiometric INTEGER NULL,
          passcodeAutoLock INTEGER NULL,
          passcodeForceLocked INTEGER NOT NULL DEFAULT 0,
          passcodeBackgroundedAt INTEGER NOT NULL DEFAULT 0,
          isContactBannerDisabled INTEGER NOT NULL,
          isNotificationBannerDisabled INTEGER NOT NULL
        );
      """);

        await tx.execute("""
        CREATE TABLE uploads (
          localID TEXT PRIMARY KEY,
          uploadID TEXT NULL,
          filePath TEXT NOT NULL,
          fileSize INTEGER NOT NULL,
          fileKey BLOB NOT NULL,
          hkdfSalt BLOB NOT NULL,
          folder TEXT NOT NULL,
          contentType TEXT NOT NULL,
          createdAt INTEGER NOT NULL
        );
      """);

        await tx.execute("""
        CREATE TABLE downloads (
          cdnID BLOB PRIMARY KEY,
          url TEXT NOT NULL,
          tmpPath TEXT NOT NULL,
          targetPath TEXT NULL,
          encryptionKey BLOB NOT NULL,
          hkdfSalt BLOB NOT NULL,
          contentType TEXT NOT NULL,
          hashSumEncrypted BLOB NOT NULL,
          cipherSize INTEGER NULL,
          receivedBytes INTEGER NOT NULL DEFAULT 0,
          status TEXT NOT NULL,
          createdAt INTEGER NOT NULL
        );
      """);

        await tx.execute("""
        INSERT INTO settingsDevice
          (locale, darkMode, colorTheme, isBlurOnInactive,
            isContactBannerDisabled, isNotificationBannerDisabled)
        VALUES
          (NULL, 'system', 'blue', 0, 0, 0)
      """);

        await tx.execute("""
        CREATE TABLE users (
          userID TEXT PRIMARY KEY,
          phoneNumber TEXT NOT NULL
        );
      """);

        await tx.execute("""
        CREATE TABLE myProfile (
          myProfileID INTEGER PRIMARY KEY,
          userID BLOB NOT NULL UNIQUE,
          username TEXT NULL,
          fistName TEXT NULL,
          lastName TEXT NULL,
          birthDate TEXT NULL,
          aboutMe TEXT NULL,
          avatarCdnID BLOB NULL,
          FOREIGN KEY (avatarCdnID) REFERENCES downloads(cdnID) ON DELETE CASCADE ON UPDATE CASCADE,
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);

        await tx.execute("""
        CREATE TABLE sessions (
          sessionID BLOB NOT NULL,
          session BLOB NOT NULL,
          userID BLOB NOT NULL,
          sharedKey BLOB NOT NULL,
          salt BLOB NOT NULL,
          isActive INTEGER NOT NULL DEFAULT 0,
          createAt INTEGER NOT NULL,
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);

        await tx.execute("""
        CREATE TABLE cache (
          key TEXT NOT NULL,
          value BLOB NOT NULL,
          ttl INTEGER NOT NULL DEFAULT 0,
          userID BLOB NOT NULL,
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE,
          CONSTRAINT unique_userId_key UNIQUE (userID, key)
        );
      """);

        await tx.execute("""
        CREATE TABLE deviceSessions (
          sessionID BLOB NOT NULL,
          userID BLOB NOT NULL,
          deviceModel TEXT NOT NULL,
          os INTEGER NOT NULL,
          osVersion TEXT NOT NULL,
          appVersion TEXT NOT NULL,
          appBuildNumber TEXT NOT NULL,
          locationRussian TEXT NOT NULL,
          locationEnglish TEXT NOT NULL,
          updateAt INTEGER NOT NULL,
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);

        await tx.execute("""
        CREATE TABLE profiles (
          profileID INTEGER PRIMARY KEY,
          userID BLOB NOT NULL UNIQUE,
          username TEXT NULL,
          fistName TEXT NULL,
          lastName TEXT NULL,
          birthDate TEXT NULL,
          aboutMe TEXT NULL,
          phoneNumber TEXT NULL,
          avatarCdnID BLOB NULL,
          FOREIGN KEY (avatarCdnID) REFERENCES downloads(cdnID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);

        await tx.execute("""
        CREATE INDEX idx_profiles_username ON profiles(username);
      """);
      }),
    );

    migrations.add(
      SqliteMigration(2, (tx) async {
        // Кэш совпадений приватного поиска контактов: номер из телефонной книги
        // (e164) ↔ userID зарегистрированного пользователя. Наполняется после
        // OPRF-раунда Match; см. lib/cubit/contacts/.
        await tx.execute("""
        CREATE TABLE contacts (
          phoneE164 TEXT PRIMARY KEY,
          userID BLOB NOT NULL,
          updatedAt INTEGER NOT NULL
        );
      """);
      }),
    );

    migrations.add(
      SqliteMigration(3, (tx) async {
        // Расширяем кэш до полного снимка телефонной книги: помимо совпадений
        // (userID != null) храним и записи для приглашения (userID == null) с
        // именем и номером — чтобы при следующем открытии экрана мгновенно
        // показать оба списка целиком, ещё до чтения книги и OPRF-поиска.
        // SQLite не умеет снять NOT NULL через ALTER, поэтому пересоздаём таблицу.
        await tx.execute("""
        CREATE TABLE contacts_new (
          phoneE164 TEXT PRIMARY KEY,
          displayName TEXT NOT NULL DEFAULT '',
          phone TEXT NOT NULL DEFAULT '',
          userID BLOB,
          updatedAt INTEGER NOT NULL
        );
      """);
        await tx.execute("""
        INSERT INTO contacts_new (phoneE164, userID, updatedAt)
        SELECT phoneE164, userID, updatedAt FROM contacts;
      """);
        await tx.execute("DROP TABLE contacts;");
        await tx.execute("ALTER TABLE contacts_new RENAME TO contacts;");
      }),
    );

    migrations.add(
      SqliteMigration(4, (tx) async {
        // Облачные контакты (синхронизируемые между устройствами) живут в том же
        // снимке, помеченные isCloud=1: их источник истины — сервер (CONTACTS_LIST
        // + CONTACTS_UPDATED), а не телефонная книга. oprf хранится для облачных,
        // чтобы сопоставлять входящее удаление (CONTACTS_UPDATED.removedOprf) с
        // локальной записью после холодного старта.
        await tx.execute("ALTER TABLE contacts ADD COLUMN isCloud INTEGER NOT NULL DEFAULT 0;");
        await tx.execute("ALTER TABLE contacts ADD COLUMN oprf BLOB;");
      }),
    );

    migrations.add(
      SqliteMigration(5, (tx) async {
        // Кэш last-seen контакта (epoch-millis). Свойство пользователя (userID),
        // поэтому живёт в profiles рядом с avatarCdnID, а не в contacts (там строки
        // пересоздаются на каждом OPRF-проходе). Нужен для показа даты последнего
        // визита на cold-start / без сети, пока не пришёл снимок присутствия.
        await tx.execute("ALTER TABLE profiles ADD COLUMN lastSeenAt INTEGER NULL;");
      }),
    );

    migrations.add(
      SqliteMigration(6, (tx) async {
        // Локальный журнал звонков: пишется при завершении звонка (сервер историю
        // не хранит), читается вкладкой «Звонки». direction — 'incoming'/'outgoing'
        // (имя enum CallDirection), missed/video — 0/1, createdAt — epoch-millis.
        await tx.execute("""
        CREATE TABLE callLogs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          callID TEXT NOT NULL,
          userID BLOB NOT NULL,
          displayName TEXT NOT NULL DEFAULT '',
          direction TEXT NOT NULL,
          video INTEGER NOT NULL DEFAULT 0,
          missed INTEGER NOT NULL DEFAULT 0,
          durationSeconds INTEGER NOT NULL DEFAULT 0,
          createdAt INTEGER NOT NULL
        );
      """);
        await tx.execute("CREATE INDEX idx_callLogs_createdAt ON callLogs(createdAt);");
      }),
    );

    migrations.add(
      SqliteMigration(7, (tx) async {
        // Флаг «владелец скрыл год рождения» из Profile.hide_birth_year: birthDate
        // тогда приходит с обнулённым годом (sentinel), и профиль показывает
        // только день и месяц, без возраста. Кэшируем рядом с самим birthDate,
        // чтобы корректно рисовать дату рождения и offline / на cold-start.
        await tx.execute("ALTER TABLE profiles ADD COLUMN hideBirthYear INTEGER NOT NULL DEFAULT 0;");
      }),
    );

    migrations.add(
      SqliteMigration(8, (tx) async {
        // Локально скрытые профили: пользователь прячет собеседника из своих
        // списков (Контакты/Звонки/в будущем Чаты) на этом устройстве. Хранение
        // по userID (а не по contacts.phoneE164), потому что скрыть можно и того,
        // кого нет в адресной книге — только в журнале звонков. Показать скрытого
        // снова можно, введя в поиске «/код-фразу»: сверяем sha256 введённой фразы
        // с phraseHash. Код-фраза своя на каждый профиль (см. HiddenProfiles).
        // Необратимый хеш — самой фразы нигде не храним.
        await tx.execute("""
        CREATE TABLE hiddenProfiles (
          userID BLOB PRIMARY KEY,
          phraseHash TEXT NOT NULL,
          createdAt INTEGER NOT NULL
        );
      """);
      }),
    );

    migrations.add(
      SqliteMigration(9, (tx) async {
        // Локальный тумблер сквозного шифрования звонков (per-device). По
        // умолчанию включено (1). Колонку завели ещё в первой версии E2EE
        // (0.0.230), фичу тогда сворачивали, теперь она снова читается
        // (см. Calls._setupCallE2ee).
        await tx.execute("ALTER TABLE settingsDevice ADD COLUMN callsE2ee INTEGER NOT NULL DEFAULT 1;");
      }),
    );

    migrations.add(
      SqliteMigration(10, (tx) async {
        // Настройки приватности («кто может звонить / видеть день рождения / „О
        // себе“ / последнее посещение» + скрытие года). Кэш read-only отражения
        // серверной настройки: приходит через стрим (push при смене на другом
        // устройстве или ответ на запрос), пишется централизованно в
        // API._handleMessage, читается offline. Весь ответ PrivacySettings_Response
        // храним одним BLOB на пользователя — у настройки repeated-bytes списки
        // исключений (allow/deny × 4 канала), колоночная раскладка неудобна.
        await tx.execute("""
        CREATE TABLE privacySettings (
          userID BLOB PRIMARY KEY,
          payload BLOB NOT NULL,
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);
      }),
    );

    migrations.add(
      SqliteMigration(11, (tx) async {
        // Настройки уведомлений (личные / группы / каналы, «Новые контакты»,
        // «Пропущенные звонки») — общие для всех устройств, применяет сервер.
        // Кэш read-only отражения, как privacySettings: весь
        // NotifySettings_Response одним BLOB на пользователя, пишется в
        // API._handleMessage, читается offline.
        await tx.execute("""
        CREATE TABLE notifySettings (
          userID BLOB PRIMARY KEY,
          payload BLOB NOT NULL,
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);
      }),
    );

    migrations.add(
      SqliteMigration(12, (tx) async {
        // Флаг UX-демо чатов (экран «Разработчик»): вкладка «Чаты» показывает
        // фейковые чаты и папки из ChatsDemoDataSource. Локальная настройка
        // устройства, на сервер не уходит.
        await tx.execute("ALTER TABLE settingsDevice ADD COLUMN chatsDemo INTEGER NOT NULL DEFAULT 0;");
      }),
    );

    migrations.add(
      SqliteMigration(13, (tx) async {
        // «Темы для чатов» (Настройки → Оформление): узор обоев (id SVG из
        // assets/wallpapers, 'none' — без узора) и индекс цвета. Локально.
        await tx.execute("ALTER TABLE settingsDevice ADD COLUMN chatWallpaper TEXT NOT NULL DEFAULT 'chat';");
        await tx.execute("ALTER TABLE settingsDevice ADD COLUMN chatWallpaperColor INTEGER NOT NULL DEFAULT 0;");
      }),
    );

    migrations.add(
      SqliteMigration(14, (tx) async {
        // «Темы для чатов»: интенсивность (видимость) узора обоев, 0–100 %. Локально.
        await tx.execute("ALTER TABLE settingsDevice ADD COLUMN chatWallpaperIntensity INTEGER NOT NULL DEFAULT 40;");
      }),
    );

    migrations.add(
      SqliteMigration(15, (tx) async {
        // «Быстрая реакция» (Настройки → Оформление): эмодзи двойного тапа по
        // сообщению. Пока локально; позже — в профиль (синхронно между устройствами).
        await tx.execute("ALTER TABLE settingsDevice ADD COLUMN quickReaction TEXT NOT NULL DEFAULT '❤️';");
      }),
    );

    migrations.add(
      SqliteMigration(16, (tx) async {
        // Чаты, первый срез — личные (и «Избранное»). Локальная копия серверного
        // состояния (см. ChatsRemoteDataSource / ChatsSync): видно offline,
        // догоняется по журналу обновлений (pts). Всё — по userID, чтобы на
        // одном устройстве не смешивались аккаунты.
        //
        // chatDialogs — мой диалог: собеседник, последнее сообщение (целиком,
        // сериализованный ChatMessage — список рисуется без истории), до какого
        // messageID прочитано мной / собеседником, счётчик и настройки. draft —
        // только локально (на сервер не уходит).
        await tx.execute("""
        CREATE TABLE chatDialogs (
          userID BLOB NOT NULL,
          chatID BLOB NOT NULL,
          type INTEGER NOT NULL DEFAULT 0,
          peerUserID BLOB NULL,
          topMessageID INTEGER NOT NULL DEFAULT 0,
          topMessageDate INTEGER NOT NULL DEFAULT 0,
          topMessage BLOB NULL,
          readInboxMaxID INTEGER NOT NULL DEFAULT 0,
          readOutboxMaxID INTEGER NOT NULL DEFAULT 0,
          unreadCount INTEGER NOT NULL DEFAULT 0,
          pinned INTEGER NOT NULL DEFAULT 0,
          archived INTEGER NOT NULL DEFAULT 0,
          markedUnread INTEGER NOT NULL DEFAULT 0,
          mutedUntil INTEGER NOT NULL DEFAULT 0,
          draft TEXT NOT NULL DEFAULT '',
          createdAt INTEGER NOT NULL DEFAULT 0,
          PRIMARY KEY (userID, chatID),
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);
        await tx.execute("CREATE INDEX idx_chatDialogs_peer ON chatDialogs(userID, peerUserID);");

        // chatMessages — кэш истории. Открыты те же поля, что и на сервере;
        // содержимое — сериализованный MessageContent одним BLOB. Первичный ключ
        // (userID, chatID, messageID) — он же индекс для страниц истории.
        await tx.execute("""
        CREATE TABLE chatMessages (
          userID BLOB NOT NULL,
          chatID BLOB NOT NULL,
          messageID INTEGER NOT NULL,
          fromUserID BLOB NOT NULL,
          date INTEGER NOT NULL,
          editDate INTEGER NOT NULL DEFAULT 0,
          randomID INTEGER NOT NULL DEFAULT 0,
          mediaUnread INTEGER NOT NULL DEFAULT 0,
          silent INTEGER NOT NULL DEFAULT 0,
          content BLOB NOT NULL,
          PRIMARY KEY (userID, chatID, messageID),
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);

        // chatOutbox — ещё не дошедшие до сервера (offline / обрыв): уходят при
        // переподключении, randomID делает повтор идемпотентным. chatID пуст —
        // чата ещё нет, адресуем peerUserID. failed — сервер отклонил (не
        // транзиентная ошибка), повторно не шлём.
        await tx.execute("""
        CREATE TABLE chatOutbox (
          userID BLOB NOT NULL,
          randomID INTEGER NOT NULL,
          chatID BLOB NULL,
          peerUserID BLOB NULL,
          content BLOB NOT NULL,
          silent INTEGER NOT NULL DEFAULT 0,
          failed INTEGER NOT NULL DEFAULT 0,
          createdAt INTEGER NOT NULL,
          PRIMARY KEY (userID, randomID),
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);

        // chatUpdatesState — последний применённый pts журнала обновлений.
        await tx.execute("""
        CREATE TABLE chatUpdatesState (
          userID BLOB PRIMARY KEY,
          pts INTEGER NOT NULL,
          date INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);
      }),
    );

    migrations.add(
      SqliteMigration(17, (tx) async {
        // Фича-флаг «Серверные чаты» (экран «Разработчик»): вкладка «Чаты»
        // работает с сервером (ChatsRemoteDataSource + ChatsSync). Выключен —
        // синхронизации нет, список пуст (если не включено демо). Локально.
        await tx.execute("ALTER TABLE settingsDevice ADD COLUMN chatsServer INTEGER NOT NULL DEFAULT 0;");
      }),
    );

    migrations.add(
      SqliteMigration(18, (tx) async {
        // Локальный поиск по сообщениям (сервер не ищет — содержимое
        // зашифровано). searchText — текст и имена файлов из content (BLOB
        // protobuf, триггеры его не разберут — заполняет репозиторий при
        // записи). chatMessagesFts — FTS5 с внешним содержимым (сама таблица
        // chatMessages по rowid), триггеры держат индекс в синхроне при любых
        // вставках/правках/удалениях (в т.ч. удалении диалога целиком).
        await tx.execute("ALTER TABLE chatMessages ADD COLUMN searchText TEXT NOT NULL DEFAULT '';");
        for (final row in await tx.getAll('SELECT rowid, content FROM chatMessages;')) {
          final text = messageSearchText(pb.MessageContent.fromBuffer(row['content'] as List<int>));
          if (text.isNotEmpty) await tx.execute('UPDATE chatMessages SET searchText = ? WHERE rowid = ?;', [text, row['rowid']]);
        }
        for (final statement in chatMessagesFtsSchema) {
          await tx.execute(statement);
        }
        await tx.execute("INSERT INTO chatMessagesFts(chatMessagesFts) VALUES ('rebuild');");
      }),
    );
    migrations.add(
      SqliteMigration(19, (tx) async {
        // Вложения неотправленных сообщений: локальные копии файлов (JSON
        // `OutboxMedia`, по элементу на content.media — пути относительно
        // каталога outbox, см. lib/chats/chats_media.dart). Загруженные на CDN
        // помечаются cdnID прямо в content — докачка продолжается с
        // незагруженных.
        await tx.execute("ALTER TABLE chatOutbox ADD COLUMN media TEXT NOT NULL DEFAULT '';");
      }),
    );
    migrations.add(
      SqliteMigration(20, (tx) async {
        // Журнал звонков наполняется и из служебных сообщений «звонок» (сервер,
        // см. ChatsRepository.upsertMessage) — сопоставление по callID.
        // hidden — удалён во вкладке «Звонки»: строка остаётся, чтобы то же
        // сообщение (история чата перекачалась) не вернуло её.
        await tx.execute("ALTER TABLE callLogs ADD COLUMN hidden INTEGER NOT NULL DEFAULT 0;");
        await tx.execute("CREATE INDEX idx_callLogs_callID ON callLogs(callID);");
      }),
    );

    migrations.add(
      SqliteMigration(21, (tx) async {
        // chatPinned — мои закреплённые сообщения чата (плашка над лентой и
        // экран «Закреплённые»): message — сериализованный ChatMessage целиком,
        // т.к. закреплённое может быть старше скачанной истории (её кэш
        // непрерывен, «островков» в нём нет). Источник — Messages.Pinned при
        // открытии чата и Update.pinnedMessages.
        await tx.execute("""
        CREATE TABLE chatPinned (
          userID BLOB NOT NULL,
          chatID BLOB NOT NULL,
          messageID INTEGER NOT NULL,
          message BLOB NOT NULL,
          PRIMARY KEY (userID, chatID, messageID),
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);
      }),
    );

    migrations.add(
      SqliteMigration(22, (tx) async {
        // Реакции на сообщения: chatMessages.reactions — сериализованный
        // MessageReactions с сервера (кто, чем, когда; NULL — нет).
        // chatPendingReactions — мой новый набор реакций, ещё не принятый
        // сервером (offline / обрыв): лента показывает его поверх серверных и
        // уходит при подключении (как outbox). emojis — через '\n', пусто —
        // снять все.
        await tx.execute('ALTER TABLE chatMessages ADD COLUMN reactions BLOB NULL;');
        await tx.execute("""
        CREATE TABLE chatPendingReactions (
          userID BLOB NOT NULL,
          chatID BLOB NOT NULL,
          messageID INTEGER NOT NULL,
          emojis TEXT NOT NULL,
          createdAt INTEGER NOT NULL,
          PRIMARY KEY (userID, chatID, messageID),
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);
      }),
    );

    migrations.add(
      SqliteMigration(23, (tx) async {
        // Непрочитанные реакции на мои сообщения (как в Telegram):
        // chatDialogs.unreadReactions — счётчик сервера (бейдж ❤️),
        // chatMessages.reactionsUnread — на моём сообщении есть реакции,
        // которых я не видел (кнопка ❤️ в окне чата ведёт к ним).
        await tx.execute('ALTER TABLE chatDialogs ADD COLUMN unreadReactions INTEGER NOT NULL DEFAULT 0;');
        await tx.execute('ALTER TABLE chatMessages ADD COLUMN reactionsUnread INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(24, (tx) async {
        // Пересылка: исходное сообщение (чат + messageID) — на сервер уходит
        // ссылка на него, content в outbox — только превью для ленты.
        await tx.execute('ALTER TABLE chatOutbox ADD COLUMN forwardChatID BLOB NULL;');
        await tx.execute('ALTER TABLE chatOutbox ADD COLUMN forwardMessageID INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(25, (tx) async {
        // Черновик синхронизируется между устройствами: draftPending — мой
        // черновик ещё не на сервере (без сети / не успели) — серверный его
        // не перезаписывает, уйдёт при подключении.
        await tx.execute('ALTER TABLE chatDialogs ADD COLUMN draftPending INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(26, (tx) async {
        // Папки чатов — снимок с сервера (сериализованный `ChatFolders`),
        // один на пользователя: видны без сети. Нет строки — ещё не
        // загружали (запросим при подключении).
        await tx.execute("""
        CREATE TABLE chatFolders (
          userID BLOB PRIMARY KEY,
          folders BLOB NOT NULL,
          version INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);
      }),
    );

    migrations.add(
      SqliteMigration(27, (tx) async {
        // Отложенные сообщения: chatScheduled — мои, принятые сервером
        // (сериализованный `ScheduledMessage`); chatOutbox.scheduleDate — ещё
        // не принятые (без сети), уйдут на сервер отложенными.
        await tx.execute("""
        CREATE TABLE chatScheduled (
          userID BLOB NOT NULL,
          chatID BLOB NOT NULL,
          scheduledID INTEGER NOT NULL,
          date INTEGER NOT NULL,
          message BLOB NOT NULL,
          PRIMARY KEY (userID, chatID, scheduledID),
          FOREIGN KEY (userID) REFERENCES users(userID) ON DELETE CASCADE ON UPDATE CASCADE
        );
      """);
        await tx.execute('ALTER TABLE chatOutbox ADD COLUMN scheduleDate INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(28, (tx) async {
        // Сверка истории после долгого офлайна: журнал на сервере обрезан
        // (`tooLong`) — кэш истории не стирается, а помечается: сообщения
        // чата с messageID < historyStaleBelow не сверены с сервером (могли
        // удалить / изменить, выше них могла быть дыра). Сверяются страницами
        // при открытии чата и докачке; 0 — всё сверено.
        await tx.execute('ALTER TABLE chatDialogs ADD COLUMN historyStaleBelow INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(29, (tx) async {
        // chatPinned.shared — закреплено у всех участников (личный: у обоих),
        // 0 — только у меня (контурная булавка, открепление без выбора).
        // Прежние строки — как общие; при открытии чата Messages.Pinned
        // присылает точное значение.
        await tx.execute('ALTER TABLE chatPinned ADD COLUMN shared INTEGER NOT NULL DEFAULT 1;');
      }),
    );

    migrations.add(
      SqliteMigration(30, (tx) async {
        // Автоудаление (ChatMessage.ttlPeriod): chatMessages.expireAt — когда
        // сообщение удалить у себя самим (unix millis; 0 — никогда), по нему
        // ChatsSync.sweepExpired; chatDialogs.ttlPeriod — таймер чата
        // (секунды; 0 — выключен).
        await tx.execute('ALTER TABLE chatMessages ADD COLUMN expireAt INTEGER NOT NULL DEFAULT 0;');
        await tx.execute('CREATE INDEX idx_chatMessages_expireAt ON chatMessages(userID, expireAt) WHERE expireAt > 0;');
        await tx.execute('ALTER TABLE chatDialogs ADD COLUMN ttlPeriod INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(31, (tx) async {
        // Защита содержимого (Dialog.noForwards / noForwardsMine): 0 —
        // выключена, 1 — включил я, 2 — собеседник.
        await tx.execute('ALTER TABLE chatDialogs ADD COLUMN noForwards INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(32, (tx) async {
        // Секретные чаты (E2EE, чат = пара устройств): чаты, переписка, outbox
        // зашифрованных конвертов и номер события очереди устройства (qts).
        // Схема — в SecretChatsRepository.schema. myProfile.isPremium — из
        // MY_PROFILE (создавать секретные чаты может только Premium).
        for (final statement in SecretChatsRepository.schema) {
          await tx.execute(statement);
        }
        await tx.execute('ALTER TABLE myProfile ADD COLUMN isPremium INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(33, (tx) async {
        // Вложения секретных чатов: тип / SecretMedia / локальный файл
        // сообщения, файлы конверта outbox, очередь загрузок
        // (SecretChatsRepository.schemaMedia).
        for (final statement in SecretChatsRepository.schemaMedia) {
          await tx.execute(statement);
        }
      }),
    );

    migrations.add(
      SqliteMigration(34, (tx) async {
        // Таймер самоуничтожения секретных чатов: таймер чата, таймер / срок
        // сообщения, «уведомить» у конверта (SecretChatsRepository.schemaTimer).
        for (final statement in SecretChatsRepository.schemaTimer) {
          await tx.execute(statement);
        }
      }),
    );

    migrations.add(
      SqliteMigration(35, (tx) async {
        // Группы (срез 3.1, docs/plans/chats-groups.md): флаг «Группы» на
        // экране «Разработчик», сведения о группе (ChatInfo BLOB, моя роль,
        // pts журнала ЧАТА) и кэш известных участников. Диалог группы — в
        // chatDialogs (type = 1, peerUserID NULL).
        await tx.execute('ALTER TABLE settingsDevice ADD COLUMN chatsGroups INTEGER NOT NULL DEFAULT 0;');
        await tx.execute('''
          CREATE TABLE chatGroups (
            userID BLOB NOT NULL,
            chatID BLOB NOT NULL,
            info BLOB NOT NULL,
            role INTEGER NOT NULL DEFAULT 0,
            pts INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (userID, chatID)
          );
        ''');
        await tx.execute('''
          CREATE TABLE chatGroupMembers (
            userID BLOB NOT NULL,
            chatID BLOB NOT NULL,
            memberUserID BLOB NOT NULL,
            role INTEGER NOT NULL DEFAULT 0,
            joinedAt INTEGER NOT NULL DEFAULT 0,
            inviterUserID BLOB,
            PRIMARY KEY (userID, chatID, memberUserID)
          );
        ''');
      }),
    );

    migrations.add(
      SqliteMigration(36, (tx) async {
        // Роли и права в группах (подэтап 3.2): мои права админа и звание
        // (Dialog.rights / rank) и то же у известных участников
        // (ChatMember.rights / rank / promotedByUserID). Права — BLOB
        // `ChatAdminRights`, пусто — нет.
        await tx.execute('ALTER TABLE chatGroups ADD COLUMN rights BLOB;');
        await tx.execute("ALTER TABLE chatGroups ADD COLUMN rank TEXT NOT NULL DEFAULT '';");
        await tx.execute('ALTER TABLE chatGroupMembers ADD COLUMN rights BLOB;');
        await tx.execute("ALTER TABLE chatGroupMembers ADD COLUMN rank TEXT NOT NULL DEFAULT '';");
        await tx.execute('ALTER TABLE chatGroupMembers ADD COLUMN promotedByUserID BLOB;');
      }),
    );

    migrations.add(
      SqliteMigration(37, (tx) async {
        // Вступление в группы (подэтап 3.3): владельцу и админам с правом
        // приглашать — основная ссылка-приглашение (Dialog.inviteCode) и число
        // ждущих заявок (Dialog.pendingRequests / Update.joinRequests); кэш
        // ссылок-приглашений группы (ChatInviteLink BLOB) — видны и без сети.
        await tx.execute("ALTER TABLE chatGroups ADD COLUMN inviteCode TEXT NOT NULL DEFAULT '';");
        await tx.execute('ALTER TABLE chatGroups ADD COLUMN pendingRequests INTEGER NOT NULL DEFAULT 0;');
        await tx.execute('''
          CREATE TABLE chatInviteLinks (
            userID BLOB NOT NULL,
            chatID BLOB NOT NULL,
            code TEXT NOT NULL,
            link BLOB NOT NULL,
            PRIMARY KEY (userID, chatID, code)
          );
        ''');
      }),
    );

    migrations.add(
      SqliteMigration(38, (tx) async {
        // Сообщения в группе (подэтап 3.4): непрочитанные упоминания меня —
        // счётчик сервера (Dialog.unreadMentionsCount, бейдж «@») и сами
        // сообщения (chatMentions: Update.mentions может прийти раньше
        // сообщения, поэтому не флагом в chatMessages); итоги опроса глазами
        // меня (PollResults BLOB); медленный режим и дата вступления в группу
        // (Dialog.slowModeUntil / joinedAt, unix millis).
        await tx.execute('ALTER TABLE chatDialogs ADD COLUMN unreadMentions INTEGER NOT NULL DEFAULT 0;');
        await tx.execute('ALTER TABLE chatMessages ADD COLUMN poll BLOB NULL;');
        await tx.execute('ALTER TABLE chatGroups ADD COLUMN slowModeUntil INTEGER NOT NULL DEFAULT 0;');
        await tx.execute('ALTER TABLE chatGroups ADD COLUMN joinedAt INTEGER NOT NULL DEFAULT 0;');
        await tx.execute(ChatsRepository.mentionsSchema);
      }),
    );

    migrations.add(
      SqliteMigration(39, (tx) async {
        // Поиск по сообщениям на сервере (подэтап 3.6): найденное сервером
        // старое сообщение кладётся в кэш (его находит и локальный FTS5), но
        // в ленту не попадает, пока до него не дойдёт непрерывная история
        // (страница истории снимает флаг) — иначе в ленте висел бы островок
        // за дырой. См. ChatsRepository.applySearchHits.
        await tx.execute('ALTER TABLE chatMessages ADD COLUMN searchHit INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(40, (tx) async {
        // «Имя и текст в уведомлениях» при код-пароле (по умолчанию скрыты).
        await tx.execute('ALTER TABLE settingsDevice ADD COLUMN passcodeNotificationContent INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(41, (tx) async {
        // Журнал звонков — по аккаунту (ownerID), как чаты: после смены аккаунта
        // на устройстве не видно звонков прежнего. Старые строки относим к
        // аккаунту, у которого собеседник есть в диалогах (активный — первым),
        // иначе к активному; без сессии — ни к кому (не видны).
        await tx.execute("ALTER TABLE callLogs ADD COLUMN ownerID BLOB NOT NULL DEFAULT X'';");
        await tx.execute('''
          UPDATE callLogs SET ownerID = COALESCE(
            (SELECT d.userID FROM chatDialogs d WHERE d.peerUserID = callLogs.userID
              ORDER BY d.userID = (SELECT userID FROM sessions WHERE isActive = 1 LIMIT 1) DESC LIMIT 1),
            (SELECT userID FROM sessions WHERE isActive = 1 LIMIT 1),
            X''
          );
        ''');
        await tx.execute('CREATE INDEX idx_callLogs_owner ON callLogs(ownerID, createdAt);');
      }),
    );

    migrations.add(
      SqliteMigration(42, (tx) async {
        // Скрытые профили — тоже по аккаунту (ownerID): скрытое одним аккаунтом
        // не прячется у другого на том же устройстве. Старые строки — активному
        // аккаунту (без сессии — ни к кому).
        await tx.execute('''
          CREATE TABLE hiddenProfiles_new (
            ownerID BLOB NOT NULL,
            userID BLOB NOT NULL,
            phraseHash TEXT NOT NULL,
            createdAt INTEGER NOT NULL,
            PRIMARY KEY (ownerID, userID)
          );
        ''');
        await tx.execute('''
          INSERT INTO hiddenProfiles_new (ownerID, userID, phraseHash, createdAt)
          SELECT COALESCE((SELECT userID FROM sessions WHERE isActive = 1 LIMIT 1), X''), userID, phraseHash, createdAt
          FROM hiddenProfiles;
        ''');
        await tx.execute('DROP TABLE hiddenProfiles;');
        await tx.execute('ALTER TABLE hiddenProfiles_new RENAME TO hiddenProfiles;');
      }),
    );

    migrations.add(
      SqliteMigration(43, (tx) async {
        // Каналы (срез 4.1, docs/plans/chats-channels.md): флаг «Каналы» на
        // экране «Разработчик». Сведения о канале — в той же chatGroups (тип —
        // в ChatInfo), диалог — в chatDialogs (type = 2).
        await tx.execute('ALTER TABLE settingsDevice ADD COLUMN chatsChannels INTEGER NOT NULL DEFAULT 0;');
        // Пост канала: подпись автора и «мой пост» (ChatMessage.postOut —
        // глазами запросившего; общее обновление журнала его не несёт, поэтому
        // однажды узнанное не сбрасывается).
        await tx.execute("ALTER TABLE chatMessages ADD COLUMN authorSignature TEXT NOT NULL DEFAULT '';");
        await tx.execute('ALTER TABLE chatMessages ADD COLUMN postOut INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(44, (tx) async {
        // Просмотры постов канала (подэтап 4.2, docs/plans/chats-channels.md):
        // число (ChatMessage.views; свежее — Messages.GetViews, в журнал не
        // пишется) и «я уже учтён» (GetViews с increment ушёл — повторно после
        // перезапуска не шлём).
        await tx.execute('ALTER TABLE chatMessages ADD COLUMN views INTEGER NOT NULL DEFAULT 0;');
        await tx.execute('ALTER TABLE chatMessages ADD COLUMN viewed INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(45, (tx) async {
        // Комментарии к постам канала (подэтап 4.3, docs/plans/chats-channels.md):
        // у поста — `MessageComments` BLOB (число, последние комментаторы, срок,
        // ветка, мои readMaxID / maxID). Ветка — скрытый чат (type = 4 в
        // chatDialogs, ChatInfo ветки и её pts — в chatGroups, сообщения — в
        // chatMessages под её chatID); chatThreads — какая ветка у поста
        // (открыть её снова без сети, тап по пушу).
        await tx.execute('ALTER TABLE chatMessages ADD COLUMN comments BLOB NULL;');
        await tx.execute(ChatsRepository.threadsSchema);
        await tx.execute('CREATE INDEX idx_chatThreads_thread ON chatThreads(userID, threadChatID);');
      }),
    );

    migrations.add(
      SqliteMigration(46, (tx) async {
        // Публичный канал без подписки (подэтап 4.4, docs/plans/chats-channels.md):
        // его кэш — как у канала (диалог + chatGroups) с ролью NONE; browsedAt —
        // когда окно открывали последний раз (чистка кэша — `pruneBrowsed`).
        await tx.execute('ALTER TABLE chatGroups ADD COLUMN browsedAt INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(47, (tx) async {
        // «Ответы» (подэтап 4.6, docs/plans/chats-channels.md): ответы на мои
        // комментарии и упоминания меня в ветках, их состояние (readMaxID,
        // непрочитанные, курсор страниц) и сведения каналов / веток для
        // подписей «в комментариях к …».
        await tx.execute(ChatsRepository.repliesSchema);
        await tx.execute('CREATE INDEX idx_chatReplies_message ON chatReplies(userID, threadChatID, messageID);');
        await tx.execute(ChatsRepository.repliesStateSchema);
        await tx.execute(ChatsRepository.repliesChatsSchema);
      }),
    );

    migrations.add(
      SqliteMigration(48, (tx) async {
        // ThumbHash аватара (размытое превью из PROFILE): пишется сразу, ещё до
        // скачивания картинки — в отличие от avatarCdnID, который привязывается
        // только к скачанному файлу (FK на downloads).
        await tx.execute("ALTER TABLE profiles ADD COLUMN avatarThumbhash TEXT NOT NULL DEFAULT '';");
      }),
    );

    migrations.add(
      SqliteMigration(49, (tx) async {
        // Раскрытые спойлеры (фото, видео, текст) — по аккаунту: раскрытое
        // остаётся раскрытым после выхода из чата и перезапуска.
        await tx.execute("""
          CREATE TABLE spoilerReveals (
            ownerID BLOB NOT NULL,
            key TEXT NOT NULL,
            createdAt INTEGER NOT NULL,
            PRIMARY KEY (ownerID, key)
          );
        """);
        await tx.execute('CREATE INDEX idx_spoilerReveals_createdAt ON spoilerReveals(ownerID, createdAt);');
      }),
    );

    migrations.add(
      SqliteMigration(50, (tx) async {
        // chatReplies.read: сборки, собранные до коммита «Ответов», создали
        // таблицу миграцией 47 без этой колонки — тогда каждая пачка
        // обновлений с ответом падала и журнал вставал (не доходили, например,
        // «прочитано»). Колонку добавляем, только если её нет.
        final columns = await tx.getAll('PRAGMA table_info(chatReplies);');
        if (!columns.any((c) => c['name'] == 'read')) {
          await tx.execute('ALTER TABLE chatReplies ADD COLUMN read INTEGER NOT NULL DEFAULT 0;');
        }
      }),
    );

    migrations.add(
      SqliteMigration(51, (tx) async {
        // «Данные и память»: у файла кэша — чат, из которого он скачан
        // (разбивка по чатам; '' — ещё не знаем, '~' — не из сообщений), и
        // когда его открывали последний раз (автоочистка «Хранить медиа» и
        // предел размера кэша). Счётчики трафика — по сети и категории.
        await tx.execute("ALTER TABLE downloads ADD COLUMN chatID TEXT NOT NULL DEFAULT '';");
        await tx.execute('ALTER TABLE downloads ADD COLUMN accessedAt INTEGER NOT NULL DEFAULT 0;');
        await tx.execute('UPDATE downloads SET accessedAt = createdAt;');
        await tx.execute(DataUsageRepository.networkUsageSchema);
        await tx.execute(DataUsageRepository.settingsSchema);
      }),
    );

    migrations.add(
      SqliteMigration(52, (tx) async {
        // Аккаунт собеседника заблокирован модерацией (Profile.accountBlocked):
        // «Аккаунт заблокирован» вместо статуса, писать нельзя.
        await tx.execute('ALTER TABLE profiles ADD COLUMN accountBlocked INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(53, (tx) async {
        for (final table in ['myProfile', 'profiles']) {
          await tx.execute("ALTER TABLE $table ADD COLUMN emojiStatus TEXT NOT NULL DEFAULT '';");
          await tx.execute('ALTER TABLE $table ADD COLUMN emojiStatusExpiresAt INTEGER NULL;');
          await tx.execute('ALTER TABLE $table ADD COLUMN emojiStatusDoNotDisturb INTEGER NOT NULL DEFAULT 0;');
        }
      }),
    );

    migrations.add(
      SqliteMigration(54, (tx) async {
        // План 01-contacts-loading, шаг 5: запросы «контакт по userID» (имена в
        // звонках/чатах, привязка OPRF-рёбер, namesByUserID) раньше сканировали
        // всю таблицу — phoneE164-ключ им не помогает.
        await tx.execute('CREATE INDEX contacts_userID ON contacts(userID);');
      }),
    );

    migrations.add(
      SqliteMigration(55, (tx) async {
        // План 07-avatar-persistent-storage: аватары лежат в non-purgeable
        // каталоге аккаунта (avatars/) — система чистит кэш, а аватары должны
        // переживать чистку.
        await tx.execute('ALTER TABLE downloads ADD COLUMN persistent INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(56, (tx) async {
        // План 15-feedback-tickets: обращения в поддержку. Колонки списка —
        // открытыми полями, полная карточка — BLOB `ticket` (NULL, пока не
        // получена), переписка — по строке на комментарий. readAt — локальная
        // отметка «пользователь открыл карточку» (непрочитанный ответ
        // поддержки ⇔ supportActivityAt > readAt).
        await tx.execute("""
        CREATE TABLE tickets (
          id TEXT PRIMARY KEY,
          number TEXT NOT NULL,
          status INTEGER NOT NULL,
          category INTEGER NOT NULL,
          subject TEXT NOT NULL,
          commentsCount INTEGER NOT NULL DEFAULT 0,
          hasLog INTEGER NOT NULL DEFAULT 0,
          createdAt INTEGER NOT NULL,
          updatedAt INTEGER NOT NULL,
          supportActivityAt INTEGER NOT NULL DEFAULT 0,
          readAt INTEGER NOT NULL DEFAULT 0,
          ticket BLOB NULL
        );
      """);
        await tx.execute("""
        CREATE TABLE ticketComments (
          id TEXT PRIMARY KEY,
          ticketID TEXT NOT NULL REFERENCES tickets(id) ON DELETE CASCADE,
          byAdmin INTEGER NOT NULL,
          createdAt INTEGER NOT NULL,
          comment BLOB NOT NULL
        );
      """);
        await tx.execute('CREATE INDEX ticketComments_ticketID ON ticketComments(ticketID);');
      }),
    );

    migrations.add(
      SqliteMigration(57, (tx) async {
        // План 33-session-key-rotation: пересоздание ключа сессии. keyEpoch —
        // номер эпохи (0 — ключ от входа, +1 на каждое пересоздание; выше 0 —
        // заголовки конвертов версии 2), keyCreateAt — время создания
        // текущего ключа (эпоха-миллисекунды; 0 — ключ от входа, время берётся
        // из createAt). Срок пересоздания считается по нему.
        await tx.execute('ALTER TABLE sessions ADD COLUMN keyEpoch INTEGER NOT NULL DEFAULT 0;');
        await tx.execute('ALTER TABLE sessions ADD COLUMN keyCreateAt INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    migrations.add(
      SqliteMigration(58, (tx) async {
        // План 34-call-mic-journal (IPR-7Q82Q1): chatID записи журнала звонков —
        // для бэкфилла peer при резолве диалога (исходящие MISSED-записи
        // сохранялись с пустым userID и не показывались в журнале, если у
        // диалога на устройстве не был заполнен peerUserID). У старых строк
        // пусто — дозаполняется при sync-обновлении записи. Частичный индекс —
        // под бэкфилл и поиск неразрешённых строк (третье ревью №10).
        await tx.execute('ALTER TABLE callLogs ADD COLUMN chatID BLOB NULL;');
        await tx.execute("CREATE INDEX idx_callLogs_unresolved ON callLogs(ownerID, chatID) WHERE length(userID) = 0;");
      }),
    );

    migrations.add(
      SqliteMigration(59, (tx) async {
        // План 41-device-session-accept: экран «Сеанс» — дата первого входа и
        // «Принимать на этом устройстве» (выключены ли на сессии новые секретные
        // чаты и входящие звонки). Снимок сервера; у старых строк дата 0
        // (неизвестна), флаги 0 (принимает) — до следующего DEVICE_SESSIONS.
        await tx.execute('ALTER TABLE deviceSessions ADD COLUMN createdAt INTEGER NOT NULL DEFAULT 0;');
        await tx.execute('ALTER TABLE deviceSessions ADD COLUMN secretChatsDisabled INTEGER NOT NULL DEFAULT 0;');
        await tx.execute('ALTER TABLE deviceSessions ADD COLUMN callsDisabled INTEGER NOT NULL DEFAULT 0;');
      }),
    );

    return migrations;
  }
}
