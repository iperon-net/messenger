import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:messenger/constants.dart';

import '../../split_layout.dart';
import '../../themes.dart';

import '../../components.dart';

import '../../cubit.dart';
import '../../models.dart' show osWithVersion;
import '../../extensions/date_time_extensions.dart';
import '../../i18n/translations.g.dart';
import 'device_link_cupertino.dart';
import 'device_os.dart';
import 'settings_device_session_common.dart' show deviceSessionRoute;

class SettingsDeviceSessionsCupertino extends StatefulWidget {
  const SettingsDeviceSessionsCupertino({super.key});

  @override
  State<SettingsDeviceSessionsCupertino> createState() => _SettingsDeviceSessionsCupertino();
}

class _SettingsDeviceSessionsCupertino extends State<SettingsDeviceSessionsCupertino> {
  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SettingsDeviceSessionsCubit, SettingsDeviceSessionsState>(
      listenWhen: (previous, current) => previous.error != current.error,
      listener: (context, state) {
        if (state.error.isEmpty) return;
        showCupertinoDialog<void>(
          context: context,
          builder: (BuildContext context) => CupertinoAlertDialog(
            title: Text(context.t.screenMyProfile.error),
            content: Text(context.t[state.error]),
            actions: <CupertinoDialogAction>[
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () => Navigator.pop(context),
                child: Text(context.t.screenMyProfile.close),
              ),
            ],
          ),
        );
      },
      builder: (context, state) {
        final currentSessions = state.deviceSessions.where((data) => data.isCurrent);
        final currentSession = currentSessions.isEmpty ? null : currentSessions.first;

        return CupertinoPageScaffold(
          backgroundColor: ThemesCupertino.groupedBackground,
          navigationBar: AppCupertinoNavigationBar(
            child: CupertinoNavigationBar(
              // iPad: корень правой панели — без «назад», список слева.
              automaticallyImplyLeading: !context.isSplitPaneRoot,
              previousPageTitle: '',
              automaticBackgroundVisibility: false,
              backgroundColor: ThemesCupertino.groupedBackground,
              middle: Text(context.t.screenSettingsDevices.devices),
              trailing: state.requestStatus == Status.loading ? CupertinoActivityIndicator() : null,
            ),
          ),
          child: SafeArea(
            child: currentSession == null
                ? const Center(child: CupertinoActivityIndicator())
                : ListView(
                    children: [
                      CupertinoListSection.insetGrouped(
                        backgroundColor: ThemesCupertino.groupedBackground.resolveFrom(context),
                        decoration: BoxDecoration(
                          color: ThemesCupertino.groupedCard.resolveFrom(context),
                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                        ),
                        header: Text(
                          context.t.screenSettingsDevices.thisDevice.toUpperCase(),
                          style: TextStyle(fontSize: AppFontSizes.caption, fontWeight: FontWeight.normal),
                        ),
                        children: [
                          // Нажатие на устройство — экран «Сеанс» (план 41).
                          CupertinoListTile(
                            padding: EdgeInsets.all(10),
                            onTap: () => openFromList(context, deviceSessionRoute(currentSession)),
                            leading: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(color: deviceOsColor(currentSession.os), borderRadius: BorderRadius.circular(8)),
                              child: Center(child: FaIcon(deviceOsIcon(currentSession.os), size: 18, color: Color(0xFFFFFFFF))),
                            ),
                            title: Column(
                              spacing: 4,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(currentSession.deviceModel),
                                Text(
                                  osWithVersion(currentSession.os, currentSession.osVersion),
                                  style: TextStyle(fontSize: AppFontSizes.body),
                                ),
                              ],
                            ),
                            subtitle: Text(
                              context.t.screenSettingsDevices.deviceSessionListTileSubtitle(
                                location: LocaleSettings.currentLocale == AppLocale.ru
                                    ? currentSession.locationRussian
                                    : currentSession.locationEnglish,
                                updateAt: context.t.screenSettingsDevices.online.toLowerCase(),
                              ),
                            ),
                          ),

                          if (state.deviceSessions.isNotEmpty && state.deviceSessions.any((data) => data.isCurrent == false)) ...[
                            CupertinoListTile(
                              padding: EdgeInsets.all(10),
                              leading: FaIcon(FontAwesomeIcons.hand, size: 18, color: Color(0xFFF40000)),
                              title: Text(
                                context.t.screenSettingsDevices.terminateAllOtherDeviceSessions,
                                style: TextStyle(fontWeight: FontWeight.normal, color: CupertinoColors.destructiveRed),
                              ),
                              onTap: () async => await context.read<SettingsDeviceSessionsCubit>().terminate(
                                state.deviceSessions.where((data) => data.isCurrent == false).map((data) => data.sessionID).toList(),
                              ),
                            ),
                          ],
                        ],
                      ),

                      // Вход на компьютере по QR (как в Telegram).
                      CupertinoListSection.insetGrouped(
                        backgroundColor: ThemesCupertino.groupedBackground.resolveFrom(context),
                        decoration: BoxDecoration(
                          color: ThemesCupertino.groupedCard.resolveFrom(context),
                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                        ),
                        children: [
                          CupertinoListTile(
                            padding: const EdgeInsets.all(10),
                            leading: Icon(CupertinoIcons.qrcode_viewfinder, color: CupertinoTheme.of(context).primaryColor),
                            title: Text(
                              context.t.deviceLink.linkDevice,
                              style: TextStyle(fontWeight: FontWeight.normal, color: CupertinoTheme.of(context).primaryColor),
                            ),
                            onTap: () => DeviceLinkCupertino.open(context),
                          ),
                        ],
                      ),

                      if (state.deviceSessions.any((data) => data.isCurrent == false))
                        CupertinoListSection.insetGrouped(
                          backgroundColor: ThemesCupertino.groupedBackground.resolveFrom(context),
                          decoration: BoxDecoration(
                            color: ThemesCupertino.groupedCard.resolveFrom(context),
                            borderRadius: const BorderRadius.all(Radius.circular(10)),
                          ),
                          header: Text(
                            context.t.screenSettingsDevices.activeDeviceSession.toUpperCase(),
                            style: TextStyle(fontSize: AppFontSizes.caption, fontWeight: FontWeight.normal),
                          ),
                          children: [
                            for (final deviceSession
                                in (state.deviceSessions.where((data) => data.isCurrent == false).toList()
                                  ..sort((a, b) => b.updateAt.compareTo(a.updateAt)))) ...[
                              Slidable(
                                key: ValueKey(deviceSession.sessionID),
                                groupTag: 'device-sessions',
                                endActionPane: ActionPane(
                                  motion: const ScrollMotion(),
                                  extentRatio: 0.2,
                                  dismissible: DismissiblePane(
                                    closeOnCancel: true,
                                    confirmDismiss: () async {
                                      final result = await showCupertinoDialog<bool>(
                                        context: context,
                                        builder: (BuildContext context) => CupertinoAlertDialog(
                                          title: Text(context.t.screenSettingsDevices.terminateDeviceSession),
                                          content: Text(context.t.screenSettingsDevices.areYouSureYouLogOutFromThisDevice),
                                          actions: <CupertinoDialogAction>[
                                            CupertinoDialogAction(
                                              onPressed: () => Navigator.pop(context, true),
                                              isDestructiveAction: true,
                                              child: Text(context.t.screenSettingsDevices.terminateDeviceSession),
                                            ),
                                            CupertinoDialogAction(
                                              child: Text(context.t.screenSettingsDevices.cancel),
                                              onPressed: () => Navigator.pop(context, false),
                                            ),
                                          ],
                                        ),
                                      );
                                      return result ?? false;
                                    },
                                    onDismissed: () async =>
                                        await context.read<SettingsDeviceSessionsCubit>().terminate([deviceSession.sessionID]),
                                  ),
                                  children: [
                                    CustomSlidableAction(
                                      onPressed: (context) {},
                                      backgroundColor: CupertinoColors.systemRed,
                                      foregroundColor: CupertinoColors.white,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        spacing: 2,
                                        children: [
                                          FaIcon(FontAwesomeIcons.circleXmark, size: 20, color: CupertinoColors.white),
                                          Text(
                                            context.t.screenSettingsDevices.terminate,
                                            style: TextStyle(fontSize: AppFontSizes.badge, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                child: CupertinoListTile(
                                  padding: EdgeInsets.all(10),
                                  onTap: () => openFromList(context, deviceSessionRoute(deviceSession)),
                                  leading: Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: deviceOsColor(deviceSession.os),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(child: FaIcon(deviceOsIcon(deviceSession.os), size: 18, color: Color(0xFFFFFFFF))),
                                  ),
                                  title: Column(
                                    spacing: 4,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(deviceSession.deviceModel),
                                      Text(
                                        osWithVersion(deviceSession.os, deviceSession.osVersion),
                                        style: TextStyle(fontSize: AppFontSizes.body),
                                      ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    context.t.screenSettingsDevices.deviceSessionListTileSubtitle(
                                      location: LocaleSettings.currentLocale == AppLocale.ru
                                          ? deviceSession.locationRussian
                                          : deviceSession.locationEnglish,
                                      updateAt: deviceSession.updateAt.relativeFormat(context.t),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
