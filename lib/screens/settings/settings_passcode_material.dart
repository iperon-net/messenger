import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screen_lock/flutter_screen_lock.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../../components.dart';
import '../../i18n/translations.g.dart';
import '../../cubit.dart';
import '../../themes.dart';

class SettingsPasscodeMaterial extends StatefulWidget {
  const SettingsPasscodeMaterial({super.key});

  @override
  State<SettingsPasscodeMaterial> createState() => _SettingsPasscodeMaterial();
}

class _SettingsPasscodeMaterial extends State<SettingsPasscodeMaterial> {
  final formKey = GlobalKey<FormState>();
  final pinInputController = PinInputController();

  String _autoLockLabel(BuildContext context, int seconds) {
    if (seconds == 0) return context.t.screenSettingsPasscode.autoLockOff;
    if (seconds < 3600) {
      return context.t.screenSettingsPasscode.autoLockMinutes(n: seconds ~/ 60);
    }
    return context.t.screenSettingsPasscode.autoLockHours(n: seconds ~/ 3600);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SettingsPasscodeCubit, SettingsPasscodeState>(
      listenWhen: (previousState, currentState) =>
          !listEquals(previousState.passcode, currentState.passcode) ||
          previousState.isBiometric != currentState.isBiometric ||
          previousState.autoLockSeconds != currentState.autoLockSeconds,
      listener: (context, state) async {
        final commonCubit = context.read<CommonCubit>();
        await commonCubit.setPasscode(passcode: state.passcode);
        await commonCubit.setPasscodeBiometric(biometric: state.isBiometric);
        await commonCubit.setPasscodeAutoLockSeconds(seconds: state.autoLockSeconds);
      },
      builder: (context, state) {
        // Если passcode установлен, но ещё не разблокирован — показываем ScreenLock.
        if (state.passcode.isNotEmpty && !state.unlocked) {
          return ScreenLock(
            correctString: '0000',
            onValidate: (input) => context.read<SettingsPasscodeCubit>().verifyPasscode(input),
            onUnlocked: () {},
            onCancelled: () => context.go("/settings/privacy_and_security"),
            keyPadConfig: ThemesMaterial.screenLockKeyPad(context),
            config: ThemesMaterial.screenLockConfig(context),
            useBlur: false,
            title: Text(context.t.screenSettingsPasscode.pleaseEnterPasscode),
            cancelButton: Text(context.t.screenSettingsPasscode.cancel),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: state.isBiometricAvailable
                // Windows: PIN, лицо или отпечаток — всё это Windows Hello.
                ? Text(
                    Platform.isWindows
                        ? context.t.screenSettingsPasscode.passcodeAndHello
                        : context.t.screenSettingsPasscode.passcodeAndBiometric,
                  )
                : Text(context.t.screenSettingsPasscode.passcode),
          ),
          body: SafeArea(
            child: ListView(
              children: [
                if (state.passcode.isNotEmpty) ...[
                  Card(
                    margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                    child: Column(
                      children: [
                        MaterialListTileIcon(
                          title: Text(context.t.screenSettingsPasscode.turnOff),
                          color: const Color(0xFFFF3B30),
                          icon: FontAwesomeIcons.lockOpen,
                          onTab: () async => context.read<SettingsPasscodeCubit>().turnOff(),
                        ),
                        MaterialListTileIcon(
                          title: Text(context.t.screenSettingsPasscode.change),
                          color: const Color(0xFF007AFF),
                          icon: FontAwesomeIcons.key,
                          isTrailing: true,
                          onTab: () async {
                            final cubit = context.read<SettingsPasscodeCubit>();
                            final created = await context.push<bool>("/settings/privacy_and_security/passcode/create");
                            await cubit.initialization();
                            if (created == true) cubit.setUnlocked(true);
                          },
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                    child: Text(
                      context.t.screenSettingsPasscode.note,
                      style: TextStyle(fontSize: AppFontSizes.caption, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ),
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      children: [
                        MaterialListTileIcon(
                          title: Text(context.t.screenSettingsPasscode.autoLock),
                          color: const Color(0xFFFF9500),
                          icon: FontAwesomeIcons.clock,
                          onTab: null,
                          trailing: MaterialInlineDropdown<int>(
                            value: state.autoLockSeconds,
                            items: const [0, 60, 300, 3600, 18000],
                            labelBuilder: (seconds) => _autoLockLabel(context, seconds),
                            onSelected: (seconds) async => await context.read<SettingsPasscodeCubit>().setAutoLock(seconds: seconds),
                          ),
                        ),
                        if (state.isBiometricAvailable)
                          MaterialListTileIcon(
                            title: Text(
                              Platform.isWindows
                                  ? context.t.screenSettingsPasscode.helloUnlock
                                  : context.t.screenSettingsPasscode.biometricUnlock,
                            ),
                            color: const Color(0xFF5856D6),
                            icon: FontAwesomeIcons.fingerprint,
                            onTab: null,
                            trailing: Switch(
                              value: state.isBiometric,
                              onChanged: (bool value) async => await context.read<SettingsPasscodeCubit>().setBiometric(biometric: value),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Card(
                    margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: MaterialListTileIcon(
                      title: Text(context.t.screenSettingsPasscode.notificationContent),
                      color: const Color(0xFFFF3B30),
                      icon: FontAwesomeIcons.solidBell,
                      onTab: null,
                      trailing: Switch(
                        value: context.select((CommonCubit cubit) => cubit.state.settingsDevice.passcodeNotificationContent),
                        onChanged: (bool value) async => await context.read<CommonCubit>().setPasscodeNotificationContent(value: value),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                    child: Text(
                      context.t.screenSettingsPasscode.notificationContentNote,
                      style: TextStyle(fontSize: AppFontSizes.caption, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ),
                ] else ...[
                  Card(
                    margin: const EdgeInsets.all(12),
                    child: MaterialListTileIcon(
                      title: Text(context.t.screenSettingsPasscode.turnOn),
                      color: const Color(0xFF41CA22),
                      icon: FontAwesomeIcons.lock,
                      isTrailing: true,
                      onTab: () async {
                        final cubit = context.read<SettingsPasscodeCubit>();
                        final created = await context.push<bool>("/settings/privacy_and_security/passcode/create");
                        await cubit.initialization();
                        if (created == true) cubit.setUnlocked(true);
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
