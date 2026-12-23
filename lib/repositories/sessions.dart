part of 'repositories.dart';

class Sessions {
  final Logger logger;
  final SqliteDatabase db;

  /// Индекс аккаунтов в `device.db`: вход и выход отражаются и в нём.
  final Accounts accounts;

  Sessions({required this.logger, required this.db, required this.accounts});

  Future<void> deleteAndCreate({
    required List<int> userID,
    required List<int> session,
    required List<int> sessionID,
    required List<int> sharedKey,
    required List<int> sharedSalt,
    required DateTime createAt,
  }) async {
    await db.writeTransaction((txn) async {
      await txn.execute("DELETE FROM sessions WHERE userID = ?;", [userID]);
      await txn.execute(
        "INSERT INTO sessions (sessionID, userID, session, sharedKey, salt, isActive, createAt) VALUES(?, ?, ?, ?, ?, 1, ?);",
        [sessionID, userID, session, sharedKey, sharedSalt, createAt.millisecondsSinceEpoch],
      );
    });
    // Номер пишет Users.createOrUpdate перед созданием сессии.
    final user = await db.getOptional("SELECT phoneNumber FROM users WHERE userID = ?;", [userID]);
    await accounts.activate(
      userID: userID,
      phoneNumber: user?['phoneNumber'] as String? ?? '',
      // Сервер, к которому подключён аккаунт (без get_it — тесты).
      environment: getIt.isRegistered<Settings>() ? getIt.get<Settings>().environment : BootstrapConfig.defaultEnvironment,
    );
  }

  Future<models.Session> getActive() async {
    // Единственное чтение строки сессии (device.sessionOf открывает этим же
    // getActive базу неактивного аккаунта): newEpoch/keyCreateAt — срок
    // пересоздания, createAt — время ключа от входа.
    final sqlSession = await db.execute(
      "SELECT sessionID, userID, session, sharedKey, salt, isActive, createAt, keyEpoch, keyCreateAt FROM sessions WHERE isActive = 1;",
    );
    if (sqlSession.isEmpty) return models.Session();
    return models.SessionMapper.fromMap(sqlSession.first);
  }

  /// rotateKey — пересоздание ключа сессии (SessionKeyRotate): одной
  /// транзакцией записывает новый ключ, эпоху и время создания. Вызывается
  /// после успешного обмена с сервером; сам ключ на сервере активирует первый
  /// конверт новой эпохи — до него клиент шлёт конверты прежним ключом.
  Future<void> rotateKey({
    required List<int> sessionID,
    required List<int> sharedKey,
    required List<int> sharedSalt,
    required int keyEpoch,
    required DateTime keyCreateAt,
  }) async {
    await db.writeTransaction((txn) async {
      await txn.execute("UPDATE sessions SET sharedKey = ?, salt = ?, keyEpoch = ?, keyCreateAt = ? WHERE sessionID = ?;", [
        sharedKey,
        sharedSalt,
        keyEpoch,
        keyCreateAt.millisecondsSinceEpoch,
        sessionID,
      ]);
    });
  }

  Future<void> deleteActive() async {
    await db.writeTransaction((txn) async {
      // await txn.execute("UPDATE settingsDevice SET passcode = NULL;");
      await txn.execute("DELETE FROM sessions WHERE isActive = 1;");
    });
    await accounts.removeActive();
  }
}
