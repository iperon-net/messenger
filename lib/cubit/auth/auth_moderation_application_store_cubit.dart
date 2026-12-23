import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:grpc/grpc.dart';

import '../../api.dart';
import '../../constants.dart';
import '../../crypto/session_key.dart';
import '../../di.dart';
import '../../logger.dart';

import '../../utils.dart';
import '../../repositories.dart';
import '../../auth.dart';
import '../../protobuf.dart';

import 'auth_moderation_application_store_state.dart';

class AuthModerationApplicationStoreCubit extends Cubit<AuthModerationApplicationStoreState> {
  AuthModerationApplicationStoreCubit() : super(AuthModerationApplicationStoreState());

  final logger = getIt.get<Logger>();
  final utils = getIt.get<Utils>();
  final api = getIt.get<API>();
  final repositories = getIt.get<Repositories>();

  Future<void> initialization({required String phoneNumber, required String moderationApplicationStoreSession}) async {
    emit(state.copyWith(status: Status.loading));

    // Insert code initialization

    emit(
      state.copyWith(
        status: Status.success,
        phoneNumber: phoneNumber,
        moderationApplicationStoreSession: utils.hexToBytes(moderationApplicationStoreSession),
      ),
    );
  }

  Future<void> onCompleted({required String verificationCode}) async {
    final packageInfo = await utils.packageInfo();
    final deviceInfo = await utils.deviceInfo();
    final deviceID = await utils.deviceID();

    // Обмен ключом — общий с входом и пересозданием (session_key.dart).
    final Uint8List serverPublicKey;
    final SessionKeyPairs pairs;
    try {
      serverPublicKey = await sessionServerPublicKey();
      pairs = generateSessionKeyPairs();
    } on SessionKeyExchangeError catch (error) {
      emit(state.copyWith(status: Status.success, error: error.error));
      return;
    } on ServerKeyMismatchError {
      emit(state.copyWith(status: Status.success, error: 'screenAuthModerationApplicationStore.serverKeyMismatch'));
      return;
    }

    //
    final messageAuthModerationApplicationStoreConfirmationRequest = Message(
      messageType: MessageType.AUTH_MODERATION_APPLICATION_STORE_CONFIRMATION,
      message: AuthModerationApplicationStoreConfirmation_Request(
        verificationCode: verificationCode.toString(),
        moderationApplicationStoreSession: state.moderationApplicationStoreSession,
      ).writeToBuffer(),
    );

    late Message messageAuthModerationApplicationStoreConfirmationResponse;
    final authModerationApplicationStoreConfirmationGrpcError = await api.call(() async {
      messageAuthModerationApplicationStoreConfirmationResponse = await api.client.unary(
        messageAuthModerationApplicationStoreConfirmationRequest,
      );
    });

    if (authModerationApplicationStoreConfirmationGrpcError.status == APIStatus.error &&
        authModerationApplicationStoreConfirmationGrpcError.statusCode == StatusCode.invalidArgument) {
      emit(
        state.copyWith(
          status: Status.success,
          error: authModerationApplicationStoreConfirmationGrpcError.error,
          redirectURI: Uri.parse("/auth").toString(),
        ),
      );
      return;
    } else if (authModerationApplicationStoreConfirmationGrpcError.status == APIStatus.error) {
      emit(state.copyWith(status: Status.success, error: authModerationApplicationStoreConfirmationGrpcError.error));
      return;
    }

    //
    final authModerationApplicationStoreConfirmationResponse = AuthModerationApplicationStoreConfirmation_Response.fromBuffer(
      messageAuthModerationApplicationStoreConfirmationResponse.message,
    );

    // Двухшаговая проверка: если у аккаунта включён облачный пароль, вход здесь не
    // завершаем — уводим на экран ввода пароля, передав confirmationSession (hex).
    // Завершение произойдёт там общим AuthLoginCompleter (как в call-password flow).
    if (authModerationApplicationStoreConfirmationResponse.hasTwoStepVerification) {
      final confirmationSessionHex = utils.bytesToHex(
        Uint8List.fromList(authModerationApplicationStoreConfirmationResponse.confirmationSession),
      );
      emit(
        state.copyWith(
          status: Status.success,
          error: "",
          redirectURI: Uri.parse("/auth/cloud_password?confirmationSession=$confirmationSessionHex").toString(),
        ),
      );
      return;
    }

    final messageAuthConfirmationRequest = Message(
      messageType: MessageType.AUTH_CONFIRMATION,
      message: AuthConfirmation_Request(
        confirmationSession: authModerationApplicationStoreConfirmationResponse.confirmationSession,
        publicKeySharedKey: pairs.publicKeySharedKey,
        publicKeySalt: pairs.publicKeySalt,
        deviceModel: deviceInfo.deviceModel,
        os: deviceInfo.osCode,
        osVersion: deviceInfo.osVersion,
        appVersion: packageInfo.appVersion,
        appBuildNumber: packageInfo.appBuildNumber,
        deviceId: deviceID,
      ).writeToBuffer(),
    );

    late Message messageAuthConfirmationResponse;
    final authConfirmationGrpcError = await api.call(() async {
      messageAuthConfirmationResponse = await api.client.unary(messageAuthConfirmationRequest);
    });

    if (authConfirmationGrpcError.status == APIStatus.error && authConfirmationGrpcError.statusCode == StatusCode.invalidArgument) {
      logger.debug(authConfirmationGrpcError.error);
      emit(state.copyWith(status: Status.success, error: authConfirmationGrpcError.error, redirectURI: Uri.parse("/auth").toString()));
      return;
    } else if (authConfirmationGrpcError.status == APIStatus.error) {
      emit(state.copyWith(status: Status.success, error: authConfirmationGrpcError.error));
      return;
    }

    final authConfirmationResponse = AuthConfirmation_Response.fromBuffer(messageAuthConfirmationResponse.message);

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
      emit(state.copyWith(status: Status.success, error: 'screenAuthModerationApplicationStore.signatureVerificationFailed'));
      return;
    }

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

    emit(state.copyWith(status: Status.success, error: ""));
    return;
  }
}
