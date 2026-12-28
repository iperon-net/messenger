import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as material_ui;
import 'package:messenger/app_cupertino.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:talker_flutter/talker_flutter.dart';

// Экран логов (talker_flutter ≥ 5.4) собран на material_ui. В Material-корне
// его делегаты ставит сам MaterialApp, а в Cupertino-корне — только список
// [appCupertinoLocalizationsDelegates]: без material_ui-версии
// MaterialLocalizations поле поиска и кнопка «назад» падают («No
// MaterialLocalizations found»), в release — серые плашки вместо экрана.
void main() {
  testWidgets('TalkerScreen строится с делегатами локализации Cupertino-корня', (tester) async {
    final talker = Talker(settings: TalkerSettings(useHistory: true, useConsoleLogs: false));
    talker.info('info log');
    talker.error('error log');
    final navigator = GlobalKey<NavigatorState>();

    // Ошибки сборки собираем сами, а не роняем тест на первой же: в сообщении
    // ниже видны все. Обработчик возвращаем до конца тела теста — binding
    // проверяет это раньше, чем выполнятся tearDown.
    final errors = <Object>[];
    final onError = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details.exception);
    try {
      await tester.pumpWidget(
        CupertinoApp(
          navigatorKey: navigator,
          locale: const Locale('ru'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: appCupertinoLocalizationsDelegates,
          home: const SizedBox.shrink(),
        ),
      );
      // Отдельный маршрут — чтобы шапка показала кнопку «назад».
      navigator.currentState!.push(CupertinoPageRoute<void>(builder: (_) => TalkerScreen(talker: talker)));
      await tester.pumpAndSettle();
    } finally {
      FlutterError.onError = onError;
    }

    expect(errors, isEmpty, reason: errors.map((e) => e.toString()).join('\n'));
    expect(find.byType(ErrorWidget), findsNothing);
    expect(find.byType(material_ui.BackButton), findsOneWidget);
    expect(find.byType(material_ui.TextField), findsOneWidget);
  });
}
