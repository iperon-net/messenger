import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart' hide ConnectionState;
import 'package:messenger/constants.dart';

import '../../cubit.dart';
import '../../i18n/translations.g.dart';
import '../../models.dart' show DeviceSessionsModel;
import '../../split_layout.dart';
import '../../themes.dart';
import 'device_os.dart';
import 'settings_device_session_common.dart';

/// Экран «Сеанс», Material-вариант (план 41-device-session-accept); общая
/// логика и поведение — как в [SettingsDeviceSessionCupertino].
class SettingsDeviceSessionMaterial extends StatelessWidget {
  const SettingsDeviceSessionMaterial({super.key, required this.sessionHex});

  /// hex id сессии из маршрута (`/settings/device_sessions/:id`).
  final String sessionHex;

  Future<void> _terminate(BuildContext context, DeviceSessionsModel session) async {
    final t = context.t.screenSettingsDevices;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(t.terminateDeviceSession),
        content: Text(t.areYouSureYouLogOutFromThisDevice),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(t.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: Text(t.terminateDeviceSession),
          ),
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

  Widget _sectionHeader(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(fontSize: AppFontSizes.caption, color: Theme.of(context).colorScheme.primary),
    ),
  );

  Widget _row(BuildContext context, String label, String value) => LayoutBuilder(
    // Ширина от своей панели, а не от окна: на планшете панель уже.
    builder: (context, constraints) => ListTile(
      title: Text(label),
      // Значение справа серым, в одну строку; длинное (место, дата) обрезается,
      // а не выталкивает строку или подпись.
      trailing: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.45),
        child: Text(
          value,
          textAlign: TextAlign.right,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: AppFontSizes.body, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenSettingsDevices;
    return BlocConsumer<SettingsDeviceSessionsCubit, SettingsDeviceSessionsState>(
      listenWhen: (previous, current) => previous.error != current.error,
      listener: (context, state) {
        if (state.error.isEmpty) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t[state.error])));
      },
      builder: (context, state) {
        final session = deviceSessionByHex(state.deviceSessions, sessionHex);
        final busy = state.requestStatus == Status.loading;
        return Scaffold(
          appBar: AppBar(
            // На широком окне экран — корень правой панели: список слева,
            // кнопка «назад» не нужна.
            automaticallyImplyLeading: !context.isSplitPaneRoot,
            title: Text(t.session),
            actions: [
              if (busy)
                const Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
                ),
            ],
          ),
          // Сессия из кэша видна сразу, offline тоже; свежий снимок придёт
          // push-ем. Пока её нет — ждём ответа либо показываем статус соединения.
          body: SafeArea(child: session != null ? _body(context, state, session) : _missing(context, state)),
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
      final secondary = TextStyle(fontSize: AppFontSizes.body, color: Theme.of(context).colorScheme.onSurfaceVariant);
      return switch (deviceSessionMissing(synced: state.synced, connection: status)) {
        // Пришёл снимок, а сессии в нём нет — её завершили с другого устройства.
        DeviceSessionMissing.notFound => Center(child: Text(context.t.screenSettingsDevices.sessionNotFound, style: secondary)),
        DeviceSessionMissing.syncing => const Center(child: CircularProgressIndicator()),
        DeviceSessionMissing.offline => switch (status) {
          ConnectionStatusModel.waitingForNetwork => Center(child: Text(label, style: secondary)),
          _ => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                const CircularProgressIndicator(),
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
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      children: [
        const SizedBox(height: 24),
        Column(
          spacing: 8,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: deviceOsColor(session.os), borderRadius: BorderRadius.circular(16)),
              child: Center(child: FaIcon(deviceOsIcon(session.os), size: 28, color: Colors.white)),
            ),
            Text(session.deviceModel, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
            Text(
              details.lastActivity,
              style: TextStyle(fontSize: AppFontSizes.body, color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        _sectionHeader(context, t.device),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _row(context, t.application, details.application),
              _row(context, t.version, details.version),
              _row(context, t.os, details.os),
            ],
          ),
        ),
        _sectionHeader(context, t.connection),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _row(context, t.location, details.location),
              _row(context, t.firstLoginDate, details.firstLogin),
              _row(context, t.lastActivityDate, details.lastActivity),
            ],
          ),
        ),
        _sectionHeader(context, t.acceptOnDevice),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // На время запроса переключатель заблокирован: значение в
              // состоянии не подменяем — его принесёт снимок с сервера.
              if (deviceSessionAcceptsSecretChats(session))
                SwitchListTile(
                  title: Text(t.newSecretChats),
                  value: !session.secretChatsDisabled,
                  onChanged: busy
                      ? null
                      : (value) => context.read<SettingsDeviceSessionsCubit>().update(session.sessionID, secretChatsDisabled: !value),
                ),
              SwitchListTile(
                title: Text(t.incomingCalls),
                value: !session.callsDisabled,
                onChanged: busy
                    ? null
                    : (value) => context.read<SettingsDeviceSessionsCubit>().update(session.sessionID, callsDisabled: !value),
              ),
            ],
          ),
        ),
        if (!session.isCurrent) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
              onPressed: busy ? null : () => _terminate(context, session),
              child: Text(t.terminateDeviceSession),
            ),
          ),
        ],
      ],
    );
  }
}
