import 'dart:async';
import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:messenger/i18n/translations.g.dart';

import '../../api.dart';
import '../../auth.dart';
import '../../constants.dart';
import '../../di.dart';
import '../../logger.dart';
import '../../protobuf.dart';
import '../../repositories/repositories.dart';
import '../../cdn.dart';
import '../../chats/media_prepare.dart' show avatarThumbhash;
import '../../utils.dart';
import '../../models.dart' as models;
import 'settings_my_profile_state.dart';

class SettingsMyProfileCubit extends Cubit<SettingsMyProfileState> {
  SettingsMyProfileCubit() : super(SettingsMyProfileState());

  final logger = getIt.get<Logger>();
  final api = getIt.get<API>();
  final auth = getIt.get<Auth>();
  final utils = getIt.get<Utils>();
  final repositories = getIt.get<Repositories>();
  final cdnManager = getIt.get<CDNManager>();

  StreamSubscription<Uint8List>? _subscription;

  Future<void> initialization({required AppLocale locale}) async {
    emit(state.copyWith(status: Status.loading));

    // Subscription
    _subscription = api.on(MessageType.MY_PROFILE).listen((payload) async {
      if (isClosed) return;

      final response = MyProfile_Response.fromBuffer(payload);

      emit(
        state.copyWith(
          firstName: response.firstName,
          lastName: response.lastName,
          aboutMe: response.aboutMe,
          username: response.username,
          emojiStatus: models.EmojiStatus.fromProto(response.hasEmojiStatus() ? response.emojiStatus : null),
        ),
      );

      // username приходит в этом же MY_PROFILE-сообщении (в т.ч. после
      // MY_PROFILE_USERNAME_UPDATE, который сервер публикует обратно) — кэшируем
      // локально, чтобы показать без сети при следующем открытии профиля.
      await repositories.myProfile.updateUsername(userID: auth.session.userID, username: response.username);
      if (isClosed) return;

      if (response.hasBirthDate()) {
        emit(state.copyWith(birthDate: response.birthDate.toDateTime(toLocal: true)));
      }

      // Аватар приходит как ссылка на CDN — качаем ciphertext, расшифровываем
      // локально (download отдаёт файл plaintext из кэша) и показываем в профиле.
      // Первый показ может стоить сети, дальше — cache-hit без сети.
      if (response.hasAvatar()) {
        try {
          final file = await cdnManager.download(cdn: models.CDN.fromProto(response.avatar), persistent: true);
          if (isClosed) return;
          emit(state.copyWith(avatarBytes: await file.readAsBytes()));
        } catch (error, stackTrace) {
          logger.handle(error, stackTrace);
        }
      }
    });

    final myProfileFuture = repositories.myProfile.getByUserID(userID: auth.session.userID);
    final userFuture = repositories.users.getBySession(session: auth.session);

    final myProfile = await myProfileFuture;
    final user = await userFuture;

    final phoneNormalization = utils.phoneNormalization(phoneNumber: user.phoneNumber);
    emit(
      state.copyWith(
        status: Status.success,
        locale: locale,
        phoneNumber: phoneNormalization.international,
        firstName: myProfile.fistName,
        lastName: myProfile.lastName,
        birthDate: myProfile.birthDate,
        aboutMe: myProfile.aboutMe,
        username: myProfile.username,
        emojiStatus: myProfile.status,
        boringAvatarHash: phoneNormalization.international,
      ),
    );

    if (isClosed) return;
    unawaited(api.sendEncoded(MessageType.MY_PROFILE, MyProfile_Request().writeToBuffer()));

    // Аватар из кэша: если профиль уже привязан к CDN и расшифрованный файл
    // лежит на диске — показываем сразу, без сети. Актуальную версию всё равно
    // принесёт MY_PROFILE-стрим выше (и при необходимости перезапишет показанное),
    // но здесь пользователь видит аватар мгновенно на cache-hit.
    final avatarCdnID = myProfile.avatarCdnID;
    if (avatarCdnID != null && avatarCdnID.isNotEmpty) {
      try {
        final file = await cdnManager.cachedFile(Uint8List.fromList(avatarCdnID));
        if (isClosed) return;
        if (file != null) {
          emit(state.copyWith(avatarBytes: await file.readAsBytes()));
        }
      } catch (error, stackTrace) {
        logger.handle(error, stackTrace);
      }
    }

    // emit(state.copyWith(locale: locate, phoneNumber: "+7 909 160 00 44"));
  }

  /// Перечитывает профиль из локальной БД и обновляет state.
  ///
  /// Экран профиля остаётся смонтированным, пока открыт экран редактирования,
  /// поэтому [initialization] после возврата повторно не вызывается. Экран
  /// правки дёргает этот метод по возвращении, чтобы показать только что
  /// сохранённые значения (БД уже обновлена в `SettingsMyProfileEditCubit`).
  Future<void> reload() async {
    final myProfile = await repositories.myProfile.getByUserID(userID: auth.session.userID);
    if (isClosed) return;

    emit(
      state.copyWith(
        firstName: myProfile.fistName,
        lastName: myProfile.lastName,
        birthDate: myProfile.birthDate,
        aboutMe: myProfile.aboutMe,
        username: myProfile.username,
        emojiStatus: myProfile.status,
      ),
    );
  }

  Future<bool> setEmojiStatus(models.EmojiStatus status) async {
    emit(state.copyWith(error: '', networkStatus: Status.loading));
    if (!await utils.hasNetwork()) {
      emit(state.copyWith(error: 'common.noConnectionMessage', networkStatus: Status.initialization));
      return false;
    }
    final result = await api.unaryEncoded(
      MessageType.MY_PROFILE_STATUS_UPDATE,
      MyProfileStatusUpdate_Request(emojiStatus: status.toProto()).writeToBuffer(),
    );
    if (isClosed) return false;
    if (result.status == APIStatus.error) {
      emit(
        state.copyWith(
          error: result.error.isNotEmpty ? result.error : 'screenMyProfile.errorSavingStatus',
          networkStatus: Status.initialization,
        ),
      );
      return false;
    }
    await repositories.myProfile.setEmojiStatus(userID: auth.session.userID, status: status);
    if (!isClosed) emit(state.copyWith(emojiStatus: status, networkStatus: Status.success));
    return true;
  }

  /// Сохраняет обрезанный аватар как локальный превью и заливает его на
  /// сервер через [CDNManager] (этапы 1+2 — см.
  /// `docs/plans/client-media-upload-stage-1-2.md`). Привязка полученного
  /// `cdn_id` к профилю — отдельная, ещё не реализованная серверная задача
  /// (см. `shimmying-tumbling-owl.md`), поэтому пока просто логируем `CDN`.
  Future<void> setAvatar(Uint8List bytes) async {
    if (isClosed) return;

    emit(state.copyWith(error: "", avatarBytes: bytes));

    late models.CDN cdn;

    try {
      cdn = await cdnManager.uploadBytes(
        bytes: bytes,
        folder: 'avatars',
        contentType: 'image/jpeg',
        kind: CdnKind.CDN_KIND_AVATAR,
        extension: 'jpg',
        onProgress: (sent, total) {
          logger.debug('upload progress: $sent / $total');
        },
      );
    } catch (error, stackTrace) {
      logger.handle(error, stackTrace);
      if (isClosed) return;
      // Локальный превью (avatarBytes) уже показан выше — не откатываем его
      // из-за сбоя сети: пользователь продолжает видеть выбранную картинку,
      // просто получает сигнал, что сохранение на сервере не удалось.
      emit(state.copyWith(error: "screenMyProfile.errorSavingAvatar"));
      return;
    }

    // Размытое превью для тех, кто ещё не скачал картинку (едет в PROFILE).
    final thumbhash = await avatarThumbhash(bytes);
    final status = await api.unaryEncoded(
      MessageType.MY_PROFILE_AVATAR_UPDATE,
      MyProfileAvatarUpdate_Request(cdnID: cdn.cdnID, thumbhash: thumbhash).writeToBuffer(),
    );
    if (isClosed) return;

    if (status.status == APIStatus.error) {
      emit(state.copyWith(error: "screenMyProfile.errorSavingAvatar"));
      return;
    }

    await repositories.myProfile.updateAvatarByCdnID(userID: auth.session.userID, cdnID: cdn.cdnID);
  }

  /// Выход из аккаунта. Логика перенесена из `SettingsCubit.terminate()`.
  Future<void> terminate() async {
    // Снимаем текущую сессию на сервере unary-вызовом (не через стрим): unary
    // живёт в собственном request-контексте на канале, поэтому закрытие стрима
    // в auth.logout() его не отменяет — на сервере terminate доходит до конца
    // (через стрим сервер падал с "context canceled"). Запрос шифруется
    // сессионным ключом, который auth.logout() ниже обнулит, поэтому запускаем
    // его синхронно ДО logout: crypto.encode успевает прочитать текущую сессию.
    // Не ждём ответа — локальный выход не должен зависеть от сети/сервера.
    final terminateOnServer = api.unaryEncoded(
      MessageType.DEVICE_SESSIONS_TERMINATE,
      DeviceSessionsTerminate_Request(sessionID: [auth.session.sessionID]).writeToBuffer(),
    );
    unawaited(
      terminateOnServer
          .then((status) {
            if (status.status == APIStatus.error) {
              logger.warning('device session terminate on logout failed: $status');
            }
          })
          .catchError((Object error, StackTrace stackTrace) {
            logger.handle(error, stackTrace);
          }),
    );

    // Локальный выход сразу: auth.logout() чистит сессию в памяти и БД и через
    // notifyListeners() уводит go_router на /auth, не дожидаясь сервера и не
    // завися от состояния стрима.
    await auth.logout();
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
