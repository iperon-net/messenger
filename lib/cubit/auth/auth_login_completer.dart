import 'dart:typed_data';

import 'package:grpc/grpc.dart';

import '../../accounts.dart';
import '../../api.dart';
import '../../auth.dart';
import '../../crypto/session_key.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../repositories/repositories.dart';
import '../../utils.dart';
import '../../protobuf.dart';

/// Ответ сервера на вход в аккаунт, заблокированный модерацией
/// (PermissionDenied; подробности — в трейлере, см. [accountBlockedURI]).
const accountBlockedError = "auth.accountBlocked";

/// Экран «Аккаунт заблокирован» с подробностями из трейлера ответа:
/// `iperon-block-reason` (категория), `iperon-block-until` (unix-секунды; нет —
/// навсегда), `iperon-support` (контакт поддержки).
String accountBlockedURI(Map<String, String> trailers) {
  final query = <String, String>{
    if ((trailers["iperon-block-reason"] ?? "").isNotEmpty) "reason": trailers["iperon-block-reason"]!,
    if ((trailers["iperon-block-until"] ?? "").isNotEmpty) "until": trailers["iperon-block-until"]!,
    if ((trailers["iperon-support"] ?? "").isNotEmpty) "support": trailers["iperon-support"]!,
  };

  return Uri(path: "/auth/blocked", queryParameters: query.isEmpty ? null : query).toString();
}

/// Итог завершения входа: непустой [redirectURI] — куда перейти (`/chats` при
/// успехе, `/auth` при фатальной ошибке); непустой [error] — i18n-ключ ошибки для
/// показа. Пустая строка = «не задано» (совпадает с семантикой полей state).
typedef AuthLoginCompletionResult = ({String error, String redirectURI});

/// Общая финальная последовательность входа: META_DATA_INFO → AUTH_CONFIRMATION →
/// проверка подписей ML-DSA → расшифровка ключей ML-KEM → запись сессии в SQLite →
/// [Auth.refresh]. Обмен ключом — общий с пересозданием ключа сессии
/// ([sessionServerPublicKey], [generateSessionKeyPairs],
/// [completeSessionKeyExchange]); специфичные для входа шаги (запрос
/// AUTH_CONFIRMATION с устройством, обработка блокировки модерацией) — здесь.
///
/// Никогда не бросает: любые ошибки (в т.ч. сбой записи в SQLite) возвращаются как
/// [AuthLoginCompletionResult], т.к. вызывается в т.ч. из onData-колбэка стрима,
/// где необработанное исключение уронило бы приложение.
class AuthLoginCompleter {
  final logger = getIt.get<Logger>();
  final utils = getIt.get<Utils>();
  final api = getIt.get<API>();
  final repositories = getIt.get<Repositories>();

  Future<AuthLoginCompletionResult> complete(List<int> confirmationSession) async {
    final Uint8List serverPublicKey;
    final SessionKeyPairs pairs;
    try {
      serverPublicKey = await sessionServerPublicKey();
      pairs = generateSessionKeyPairs();
    } on SessionKeyExchangeError catch (error) {
      return (error: error.error, redirectURI: "");
    } on ServerKeyMismatchError {
      return (error: 'screenAuthCallpasswordConfirmation.serverKeyMismatch', redirectURI: "");
    }

    final packageInfo = await utils.packageInfo();
    final deviceInfo = await utils.deviceInfo();
    // Стабильный id установки: по (userID, deviceId) сервер заменяет прежнюю
    // сессию этого устройства, а не копит дубли (лишние call-пуши на один токен).
    // Сбой хранилища или чтения слотов — ошибка на /auth, а не исключение
    // наружу: контракт класса — не бросает (вызывается из колбэка стрима).
    final String deviceID;
    final List<Uint8List> otherAccounts;
    try {
      deviceID = await utils.deviceID();
      otherAccounts = await signedInUserIDs();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace, "login completer: device info failed");
      return (error: "grpcError.internalServerError", redirectURI: Uri.parse("/auth").toString());
    }

    final messageAuthConfirmationRequest = Message(
      messageType: MessageType.AUTH_CONFIRMATION,
      message: AuthConfirmation_Request(
        confirmationSession: confirmationSession,
        publicKeySharedKey: pairs.publicKeySharedKey,
        publicKeySalt: pairs.publicKeySalt,
        deviceModel: deviceInfo.deviceModel,
        os: deviceInfo.osCode,
        osVersion: deviceInfo.osVersion,
        appVersion: packageInfo.appVersion,
        appBuildNumber: packageInfo.appBuildNumber,
        deviceId: deviceID,
        signedInUserIDs: otherAccounts,
      ).writeToBuffer(),
    );

    late Message messageAuthConfirmationResponse;
    final authConfirmationGrpcError = await api.call(() async {
      messageAuthConfirmationResponse = await api.client.unary(messageAuthConfirmationRequest);
    });

    if (authConfirmationGrpcError.status == APIStatus.error && authConfirmationGrpcError.error == accountBlockedError) {
      return (error: "", redirectURI: accountBlockedURI(authConfirmationGrpcError.trailers));
    }
    if (authConfirmationGrpcError.status == APIStatus.error && authConfirmationGrpcError.statusCode == StatusCode.invalidArgument) {
      return (error: authConfirmationGrpcError.error, redirectURI: Uri.parse("/auth").toString());
    } else if (authConfirmationGrpcError.status == APIStatus.error) {
      return (error: authConfirmationGrpcError.error, redirectURI: "");
    }

    final authConfirmationResponse = AuthConfirmation_Response.fromBuffer(messageAuthConfirmationResponse.message);

    // Расшифровка ключей: подписи ML-DSA и декапсуляция ML-KEM — общий шаг 3.
    final List<int> sharedKey;
    final List<int> sharedSalt;
    try {
      (sharedKey: sharedKey, sharedSalt: sharedSalt) = completeSessionKeyExchange(
        serverPublicKey: serverPublicKey,
        pairs: pairs,
        ciphertextSharedKey: authConfirmationResponse.ciphertextSharedKey,
        signatureSharedKey: authConfirmationResponse.signatureSharedKey,
        ciphertextSalt: authConfirmationResponse.ciphertextSalt,
        signatureSalt: authConfirmationResponse.signatureSalt,
      );
    } on SessionKeySignatureError {
      return (error: 'screenAuthCallpasswordConfirmation.signatureVerificationFailed', redirectURI: "");
    }

    // Персистентность сессии обёрнута в try/catch: вызывается в т.ч. из
    // onData-колбэка стрима, поэтому любое исключение (например, сбой записи в
    // SQLite) улетело бы необработанным в PlatformDispatcher.onError и уронило бы
    // приложение как fatal. Вместо этого возвращаем ошибку и уводим на /auth.
    try {
      // Create or update user
      await repositories.users.createOrUpdate(userID: authConfirmationResponse.userID, phoneNumber: authConfirmationResponse.phoneNumber);

      await repositories.sessions.deleteAndCreate(
        session: authConfirmationResponse.session,
        sessionID: authConfirmationResponse.sessionID,
        userID: authConfirmationResponse.userID,
        sharedKey: sharedKey,
        sharedSalt: sharedSalt,
        createAt: DateTime.now(),
      );

      await getIt.get<Auth>().refresh();
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace, "login completer: persist session failed");
      return (error: "grpcError.internalServerError", redirectURI: Uri.parse("/auth").toString());
    }

    return (error: "", redirectURI: Uri.parse("/chats").toString());
  }
}
