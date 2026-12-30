import 'package:cupertino_ui/cupertino_ui.dart' hide ConnectionState;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:messenger/constants.dart';

import '../../components.dart';
import '../../cubit.dart';
import '../../i18n/translations.g.dart';
import '../../models.dart' show DeviceSessionsModel;
import '../../split_layout.dart';
import '../../themes.dart';
import 'device_os.dart';
import 'settings_device_session_common.dart';

/// Экран «Сеанс» (план 41-device-session-accept), как в Telegram: сведения об
/// устройстве и подключении, «Принимать на этом устройстве» (новые секретные
/// чаты, входящие звонки), «Завершить сеанс». Данные — кэш SQLite (видны
/// сразу и offline), свежий снимок — push `DEVICE_SESSIONS` после каждой
/// смены: он же приходит и соседним устройствам.
class SettingsDeviceSessionCupertino extends StatelessWidget {
  const SettingsDeviceSessionCupertino({super.key, required this.sessionHex});

  /// hex id сессии из маршрута (`/settings/device_sessions/:id`).
  final String sessionHex;

  Future<void> _terminate(BuildContext context, DeviceSessionsModel session) async {
    final t = context.t.screenSettingsDevices;
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => CupertinoAlertDialog(
        title: Text(t.terminateDeviceSession),
        content: Text(t.areYouSureYouLogOutFromThisDevice),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(dialogContext, true),
            isDestructiveAction: true,
            child: Text(t.terminateDeviceSession),
          ),
          CupertinoDialogAction(child: Text(t.cancel), onPressed: () => Navigator.pop(dialogContext, false)),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final cubit = context.read<SettingsDeviceSessionsCubit>();
    await cubit.terminate([session.sessionID]);
    // Ошибку покажет слушатель; после успеха сессии нет — закрываем экран
    // (в правой панели планшета он корневой — остаётся «Сеанс уже завершён»).
    // isCurrent: если за время запроса поверх открылся другой маршрут, pop
    // снял бы его, а не этот экран.
    if (cubit.state.error.isEmpty && context.mounted && ModalRoute.of(context)?.isCurrent == true && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Widget _row(BuildContext context, String label, String value) => LayoutBuilder(
    // Ширина от своей панели, а не от окна: на планшете панель уже.
    builder: (context, constraints) => CupertinoListTile(
      title: Text(label),
      // Значение справа серым, в одну строку; длинное (место, дата) обрезается,
      // а не выталкивает строку или подпись.
      additionalInfo: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.45),
        child: Text(value, textAlign: TextAlign.right, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ),
  );

  Widget _switchTile(
    BuildContext context,
    String title, {
    required bool value,
    required bool busy,
    required ValueChanged<bool> onChanged,
  }) => CupertinoListTile(
    // На время запроса переключатель заблокирован: значение в состоянии не
    // подменяем — его принесёт снимок с сервера.
    title: Text(title),
    trailing: CupertinoSwitch(value: value, onChanged: busy ? null : onChanged),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenSettingsDevices;
    return BlocConsumer<SettingsDeviceSessionsCubit, SettingsDeviceSessionsState>(
      listenWhen: (previous, current) => previous.error != current.error,
      listener: (context, state) {
        if (state.error.isEmpty) return;
        showCupertinoDialog<void>(
          context: context,
          builder: (BuildContext dialogContext) => CupertinoAlertDialog(
            title: Text(dialogContext.t.screenMyProfile.error),
            content: Text(dialogContext.t[state.error]),
            actions: <CupertinoDialogAction>[
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(dialogContext.t.screenMyProfile.close),
              ),
            ],
          ),
        );
      },
      builder: (context, state) {
        final session = deviceSessionByHex(state.deviceSessions, sessionHex);
        final busy = state.requestStatus == Status.loading;
        return CupertinoPageScaffold(
          backgroundColor: ThemesCupertino.groupedBackground,
          navigationBar: AppCupertinoNavigationBar(
            child: CupertinoNavigationBar(
              // На широком окне экран — корень правой панели: список слева,
              // кнопка «назад» не нужна.
              automaticallyImplyLeading: !context.isSplitPaneRoot,
              previousPageTitle: '',
              automaticBackgroundVisibility: false,
              backgroundColor: ThemesCupertino.groupedBackground,
              middle: Text(t.session),
              trailing: busy ? const CupertinoActivityIndicator() : null,
            ),
          ),
          // Сессия из кэша видна сразу, offline тоже; свежий снимок придёт
          // push-ем. Пока её нет — ждём ответа либо показываем статус соединения.
          child: SafeArea(child: session != null ? _body(context, state, session) : _missing(context, state)),
        );
      },
    );
  }

  Widget _missing(BuildContext context, SettingsDeviceSessionsState state) => BlocBuilder<ConnectionCubit, ConnectionState>(
    buildWhen: (previous, current) => previous.connection != current.connection,
    builder: (context, connection) {
      final status = connection.connection;
      final label = switch (status) {
        ConnectionStatusModel.waitingForNetwork => context.t.componentsConnectionTitle.waitingForNetwork,
        _ => context.t.componentsConnectionTitle.connecting,
      };
      final secondary = TextStyle(fontSize: AppFontSizes.body, color: CupertinoColors.secondaryLabel);
      return switch (deviceSessionMissing(synced: state.synced, connection: status)) {
        // Пришёл снимок, а сессии в нём нет — её завершили с другого устройства.
        DeviceSessionMissing.notFound => Center(child: Text(context.t.screenSettingsDevices.sessionNotFound, style: secondary)),
        DeviceSessionMissing.syncing => const Center(child: CupertinoActivityIndicator()),
        DeviceSessionMissing.offline => switch (status) {
          ConnectionStatusModel.waitingForNetwork => Center(child: Text(label, style: secondary)),
          _ => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                const CupertinoActivityIndicator(),
                Text(label, style: secondary),
              ],
            ),
          ),
        },
      };
    },
  );

  Widget _body(BuildContext context, SettingsDeviceSessionsState state, DeviceSessionsModel session) {
    final t = context.t.screenSettingsDevices;
    final details = DeviceSessionDetails.of(session, context.t);
    final busy = state.requestStatus == Status.loading;
    final caption = TextStyle(fontSize: AppFontSizes.caption, fontWeight: FontWeight.normal);
    BoxDecoration card(BuildContext context) =>
        BoxDecoration(color: ThemesCupertino.groupedCard.resolveFrom(context), borderRadius: const BorderRadius.all(Radius.circular(10)));
    Color sectionBackground(BuildContext context) => ThemesCupertino.groupedBackground.resolveFrom(context);

    return ListView(
      children: [
        const SizedBox(height: 20),
        Center(
          child: Column(
            spacing: 8,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: deviceOsColor(session.os), borderRadius: BorderRadius.circular(16)),
                child: Center(child: FaIcon(deviceOsIcon(session.os), size: 28, color: ThemesCupertino.onAccent(context))),
              ),
              Text(
                session.deviceModel,
                style: const TextStyle(fontSize: AppFontSizes.value, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              Text(
                details.lastActivity,
                style: TextStyle(fontSize: AppFontSizes.body, color: CupertinoColors.secondaryLabel),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        CupertinoListSection.insetGrouped(
          backgroundColor: sectionBackground(context),
          decoration: card(context),
          header: Text(t.device.toUpperCase(), style: caption),
          children: [
            _row(context, t.application, details.application),
            _row(context, t.version, details.version),
            _row(context, t.os, details.os),
          ],
        ),
        CupertinoListSection.insetGrouped(
          backgroundColor: sectionBackground(context),
          decoration: card(context),
          header: Text(t.connection.toUpperCase(), style: caption),
          children: [
            _row(context, t.location, details.location),
            _row(context, t.firstLoginDate, details.firstLogin),
            _row(context, t.lastActivityDate, details.lastActivity),
          ],
        ),
        CupertinoListSection.insetGrouped(
          backgroundColor: sectionBackground(context),
          decoration: card(context),
          header: Text(t.acceptOnDevice.toUpperCase(), style: caption),
          children: [
            if (deviceSessionAcceptsSecretChats(session))
              _switchTile(
                context,
                t.newSecretChats,
                value: !session.secretChatsDisabled,
                busy: busy,
                onChanged: (value) => context.read<SettingsDeviceSessionsCubit>().update(session.sessionID, secretChatsDisabled: !value),
              ),
            _switchTile(
              context,
              t.incomingCalls,
              value: !session.callsDisabled,
              busy: busy,
              onChanged: (value) => context.read<SettingsDeviceSessionsCubit>().update(session.sessionID, callsDisabled: !value),
            ),
          ],
        ),
        if (!session.isCurrent) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: CupertinoButton.filled(
              color: CupertinoColors.systemRed,
              onPressed: busy ? null : () => _terminate(context, session),
              child: Text(t.terminateDeviceSession, style: TextStyle(color: ThemesCupertino.onAccent(context))),
            ),
          ),
        ],
      ],
    );
  }
}
