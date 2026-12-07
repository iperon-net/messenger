import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:messenger/cubit.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/repositories/repositories.dart';
import 'package:messenger/screens/chats/chat_actions_material.dart';
import 'package:messenger/utils.dart';

/// Кубиту чатов нужны только его методы — здесь они не вызываются.
final class _NoUtils implements Utils {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

final class _NoRepositories implements Repositories {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  setUpAll(() async {
    await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  setUp(() {
    getIt.registerSingleton<Logger>(Logger());
    getIt.registerSingleton<Utils>(_NoUtils());
    getIt.registerSingleton<Repositories>(_NoRepositories());
  });
  tearDown(getIt.reset);

  final chat = models.Chat(id: 'chat', type: models.ChatType.group, title: 'Группа');

  // Строка чата с удержанием — лист действий; как в списке чатов, его открывает
  // контекст строки. [withRow] — строка ещё в списке.
  Widget host(ChatsCubit cubit, {required bool withRow}) => TranslationProvider(
    child: MaterialApp(
      home: Scaffold(
        body: BlocProvider.value(
          value: cubit,
          child: ListView(
            children: [
              if (withRow)
                Builder(
                  builder: (rowContext) =>
                      ListTile(title: const Text('Строка'), onLongPress: () => showChatActionsMaterial(rowContext, chat)),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  testWidgets('строку убрали при открытом листе действий: следующий лист не открывается', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final cubit = ChatsCubit();
    final t = LocaleSettings.instance.currentTranslations.screenChats;
    await tester.pumpWidget(host(cubit, withRow: true));
    await tester.longPress(find.text('Строка'));
    await tester.pumpAndSettle();
    expect(find.text(t.mute), findsOneWidget);

    // Чат удалили с другого устройства: строки в списке больше нет, лист
    // (маршрут навигатора) ещё открыт.
    await tester.pumpWidget(host(cubit, withRow: false));
    await tester.pump();
    expect(find.text('Строка'), findsNothing);

    // «Заглушить» после закрытия листа открывает выбор срока — контекстом
    // строки.
    await tester.tap(find.text(t.mute));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(t.muteTitle), findsNothing);
  });
}
