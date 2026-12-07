import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_multi_formatter/flutter_multi_formatter.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:messenger/utils.dart';

import '../../components/readable_width.dart';
import '../../components.dart';
import '../../constants.dart';
import '../../cubit.dart';
import '../../di.dart';
import '../../i18n/translations.g.dart';
import '../../logger.dart';
import '../../settings.dart';
import '../../accounts.dart';

class AuthCupertinoScreen extends StatefulWidget {
  const AuthCupertinoScreen({super.key});

  @override
  State<AuthCupertinoScreen> createState() => _AuthCupertinoScreen();
}

class _AuthCupertinoScreen extends State<AuthCupertinoScreen> {
  final logger = getIt.get<Logger>();
  final settings = getIt.get<Settings>();
  final utils = getIt.get<Utils>();

  final formKey = GlobalKey<FormState>();
  final phoneNumberController = TextEditingController();
  final phoneNumberFocus = FocusNode();
  String? serverError;

  _SignInProvider? signInBusy;

  /// Вход открыт из «Добавить аккаунт»: есть вошедший аккаунт, куда можно
  /// вернуться («Отмена»).
  bool _canReturn = false;

  /// Вход через VK ID: показываем кнопку, только если в сборку вшит client_id
  /// VK (на macOS плагина нет). Узнаём один раз при появлении экрана.
  bool _vkAvailable = false;

  /// Вход по ключу доступа, через Яндекс ID или VK ID: нативный промпт/окно →
  /// навигация при успехе, диалог при ошибке. Отмена (пустой результат) ничего
  /// не показывает. Пока идёт один вход, все кнопки заблокированы.
  Future<void> _onSignIn(_SignInProvider provider) async {
    if (signInBusy != null) return;
    setState(() => signInBusy = provider);
    final cubit = context.read<AuthCubit>();
    final result = switch (provider) {
      _SignInProvider.passkey => await cubit.passkeySignIn(),
      _SignInProvider.yandex => await cubit.yandexSignIn(),
      _SignInProvider.vk => await cubit.vkSignIn(),
    };
    if (!mounted) return;
    setState(() => signInBusy = null);

    if (result.redirectURI.isNotEmpty) {
      context.go(result.redirectURI);
      return;
    }
    if (result.error.isNotEmpty) {
      final String message;
      try {
        message = context.t[result.error];
      } catch (_) {
        showCupertinoDialogMessage(context.t.grpcError.unknownError);
        return;
      }
      showCupertinoDialogMessage(message);
    }
  }

  void showCupertinoDialogMessage(String message) {
    showCupertinoDialog(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        content: Text(message),
        actions: [CupertinoDialogAction(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(dialogContext.t.common.ok))],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    unawaited(
      returnAccount().then((id) {
        if (mounted && id != null) setState(() => _canReturn = true);
      }),
    );
    unawaited(
      context.read<AuthCubit>().vkSignInAvailable().then((available) {
        if (mounted && available) setState(() => _vkAvailable = true);
      }),
    );
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  @override
  void dispose() {
    phoneNumberController.clear();
    phoneNumberController.dispose();
    phoneNumberFocus.dispose();

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.error.isNotEmpty) {
          try {
            serverError = context.t[state.error];
          } catch (e) {
            serverError = context.t.grpcError.unknownError;
          }
          formKey.currentState?.validate();
        } else if (state.status == Status.success && state.redirectURI.isNotEmpty) {
          context.go(state.redirectURI.toString());
        }
      },
      builder: (context, state) {
        return CupertinoPageScaffold(
          navigationBar: _canReturn
              ? CupertinoNavigationBar(
                  automaticBackgroundVisibility: false,
                  border: null,
                  backgroundColor: const Color(0x00000000),
                  leading: NavBarButtonCupertino(NavBarAction.cancel, label: context.t.common.cancel, onPressed: cancelAddAccount),
                )
              : null,
          child: Form(
            key: formKey,
            child: ReadableWidth(
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(25, 10, 25, 50),
                  child: Column(
                    spacing: 20,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SizedBox(height: 30, width: double.infinity),
                              SvgPicture.asset(
                                CupertinoTheme.brightnessOf(context) == Brightness.light
                                    ? 'assets/images/logo_light.svg'
                                    : 'assets/images/logo_dark.svg',
                              ),
                              SizedBox(height: 30, width: double.infinity),
                              Container(
                                padding: const EdgeInsets.fromLTRB(0, 1, 0, 1),
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: const CupertinoDynamicColor.withBrightness(
                                        color: Color(0x1F000000),
                                        darkColor: Color(0x3DFFFFFF),
                                      ).resolveFrom(context),
                                    ),
                                    bottom: BorderSide(
                                      color: const CupertinoDynamicColor.withBrightness(
                                        color: Color(0x1F000000),
                                        darkColor: Color(0x3DFFFFFF),
                                      ).resolveFrom(context),
                                    ),
                                  ),
                                ),
                                child: CupertinoTextFormFieldRow(
                                  controller: phoneNumberController,
                                  focusNode: phoneNumberFocus,
                                  autocorrect: true,
                                  keyboardType: TextInputType.phone,
                                  prefix: Padding(padding: EdgeInsets.fromLTRB(0, 0, 10, 0), child: Icon(CupertinoIcons.phone)),
                                  inputFormatters: [PhoneInputFormatter()],
                                  autofillHints: const [AutofillHints.telephoneNumber],
                                  // Кнопка «Готово» на клавиатуре срабатывает как «Продолжить».
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: [Status.success, Status.initialization].contains(state.status)
                                      ? (_) async {
                                          serverError = null;
                                          if (formKey.currentState!.validate()) {
                                            await context.read<AuthCubit>().onPressed(phoneNumberController.text);
                                          }
                                        }
                                      : null,
                                  placeholder: context.t.common.mobilePhone,
                                  validator: (value) {
                                    final error = switch (context.read<AuthCubit>().validatePhoneNumber(value)) {
                                      PhoneValidationError.empty => context.t.screenAuth.enterYourMobilePhoneNumber,
                                      PhoneValidationError.notAllowRegion =>
                                        context.t.screenAuth.currentlyWeOnlySupportPhoneNumbersFromRussianMobileOperators,
                                      null => null,
                                    };
                                    return error ?? serverError;
                                  },
                                ),
                              ),

                              if (kDebugMode) ...[
                                SizedBox(height: 30),
                                FilledButton.tonal(
                                  child: Text(t.screenAuth.insertDebugPhone),
                                  onPressed: () {
                                    phoneNumberController.text = utils
                                        .phoneNormalization(phoneNumber: settings.debugPhoneNumber)
                                        .international;
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      SizedBox(
                        width: MediaQuery.of(context).size.width,
                        child: CupertinoButton.filled(
                          disabledColor: Color.fromARGB(255, 56, 96, 143),
                          onPressed: [Status.success, Status.initialization].contains(state.status)
                              ? () async {
                                  serverError = null;
                                  if (formKey.currentState!.validate()) {
                                    await context.read<AuthCubit>().onPressed(phoneNumberController.text);
                                  }
                                }
                              : null,
                          child: [Status.success, Status.initialization].contains(state.status)
                              ? Text(context.t.screenAuth.kContinue)
                              : CupertinoActivityIndicator(color: Color(0xffffffff)),
                        ),
                      ),
                      DividerTextWidget(text: context.t.screenAuth.signInWith),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 30,
                        children: [
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: signInBusy != null ? null : () => _onSignIn(_SignInProvider.yandex),
                            child: SizedBox(
                              width: 42,
                              height: 42,
                              child: signInBusy == _SignInProvider.yandex
                                  ? Container(
                                      decoration: BoxDecoration(color: const Color(0xFFFC3F1D), borderRadius: BorderRadius.circular(8)),
                                      child: const Center(child: CupertinoActivityIndicator(color: Color(0xffffffff))),
                                    )
                                  : SvgPicture.asset('assets/images/yandex_id.svg', width: 42, height: 42),
                            ),
                          ),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: signInBusy != null ? null : () => _onSignIn(_SignInProvider.passkey),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(8)),
                              child: Center(
                                child: signInBusy == _SignInProvider.passkey
                                    ? const CupertinoActivityIndicator(color: Color(0xffffffff))
                                    : SvgPicture.asset(
                                        'assets/icons/passkey.svg',
                                        width: 28,
                                        theme: const SvgTheme(currentColor: Colors.white),
                                      ),
                              ),
                            ),
                          ),
                          if (_vkAvailable)
                            Semantics(
                              button: true,
                              label: context.t.screenAuth.signInWithVk,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: signInBusy != null ? null : () => _onSignIn(_SignInProvider.vk),
                                child: SizedBox(
                                  width: 42,
                                  height: 42,
                                  child: signInBusy == _SignInProvider.vk
                                      ? Container(
                                          decoration: BoxDecoration(color: const Color(0xFF0077FF), borderRadius: BorderRadius.circular(8)),
                                          child: const Center(child: CupertinoActivityIndicator(color: Color(0xffffffff))),
                                        )
                                      : SvgPicture.asset('assets/images/vk_id.svg', width: 42, height: 42),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

enum _SignInProvider { passkey, yandex, vk }
