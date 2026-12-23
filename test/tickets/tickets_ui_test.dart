import 'dart:async';
import 'dart:io';
import 'dart:math' show max;
import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter/rendering.dart' show RenderBox;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/widgets.dart'
    show
        Border,
        BoxDecoration,
        BuildContext,
        Builder,
        Color,
        DecoratedBox,
        Element,
        EditableText,
        Icon,
        IconTheme,
        Image,
        Offset,
        SizedBox,
        Scrollable,
        ScrollableState,
        SingleChildScrollView,
        ScrollPosition,
        Size,
        Widget;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' show StatusCode;
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart' as m;
import 'package:messenger/api.dart';
import 'package:messenger/components/cupertino_list_tile_icon.dart';
import 'package:messenger/components/chats/message_bubble.dart' show ChatPill;
import 'package:messenger/components/chats/chat_wallpaper.dart';
import 'package:messenger/components/material_list_tile_icon.dart';
import 'package:messenger/components/nav_bar_button_cupertino.dart';
import 'package:messenger/cubit.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart';
import 'package:messenger/protobuf/protos/tickets_v1.pb.dart';
import 'package:messenger/screens/chats/chat_cupertino.dart';
import 'package:messenger/screens/chats/chat_material.dart';
import 'package:messenger/screens/settings/settings_ticket_bubble.dart';
import 'package:messenger/protobuf/protos/v1.pb.dart' show MessageType;
import 'package:messenger/repositories/repositories.dart';
import 'package:messenger/screens/settings/settings_ticket_create_cupertino.dart';
import 'package:messenger/screens/settings/settings_ticket_create_material.dart';
import 'package:messenger/screens/settings/settings_ticket_cupertino.dart';
import 'package:messenger/screens/settings/settings_ticket_material.dart';
import 'package:messenger/screens/settings/settings_tickets_common.dart';
import 'package:messenger/screens/settings/settings_tickets_cupertino.dart';
import 'package:messenger/screens/settings/settings_tickets_material.dart';
import 'package:messenger/settings.dart';
import 'package:messenger/tickets/ticket_error.dart';
import 'package:messenger/themes.dart';
import 'package:messenger/tickets/ticket_files.dart';
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart';
import 'package:sqlite_async/sqlite_async.dart';

import '../support/fake_api.dart';
import 'support.dart';

/// Держит ответ на комментарий, пока тест не отпустит [hold], — отправка «висит».
final class _GatedApi extends FakeApi {
  Completer<void>? hold;

  @override
  Future<(APICallStatus, Uint8List?)> unaryEncodedWithResponse(
    MessageType type,
    Uint8List payload, {
    Duration? timeout,
    Session? session,
  }) async {
    final result = await super.unaryEncodedWithResponse(type, payload, timeout: timeout);
    final gate = hold;
    if (type == MessageType.TICKET_COMMENT_ADD && gate != null) await gate.future;
    return result;
  }
}

// Экраны обращений (план 15), оба варианта: секция в настройках, список из
// кэша без сети, форма (проверка, блокировка без сети), карточка (ввод только
// на открытом, закрытие с подтверждением).
void main() {
  late Translations t;

  setUpAll(() async {
    await initializeDateFormatting('ru');
    t = await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  final first = Uint8List.fromList(List.filled(12, 1));
  final adminComment = Uint8List.fromList(List.filled(12, 0xa2));
  final adminComment2 = Uint8List.fromList(List.filled(12, 0xa3));

  const offline = APICallStatus(status: APIStatus.error, statusCode: StatusCode.unavailable, error: 'grpcError.unableConnectServer');

  Future<void> pump(WidgetTester tester, Widget child, {required bool material}) => tester.pumpWidget(
    TranslationProvider(
      child: material ? m.MaterialApp(home: child) : c.CupertinoApp(home: child),
    ),
  );

  Finder button(NavBarAction action) => find.byWidgetPredicate((widget) => widget is NavBarButtonCupertino && widget.action == action);

  errorDesignTests(() => t);
  attachmentHelperTests();

  group('секция «Обратная связь»', () {
    late FakeSettings settings;

    setUp(() async {
      await getIt.reset();
      settings = FakeSettings();
      getIt.registerSingleton<Settings>(settings);
    });

    tearDown(() async {
      await getIt.reset();
    });

    for (final material in [false, true]) {
      final platform = material ? 'Material' : 'Cupertino';

      testWidgets('$platform: «Служба поддержки» с бейджем; скрыта, когда обращения выключены', (tester) async {
        await pump(
          tester,
          material ? const SettingsTicketsSectionMaterial(unread: 3) : const SettingsTicketsSectionCupertino(unread: 3),
          material: material,
        );

        expect(find.text(t.screenSettings.ticketsMy), findsOneWidget);
        expect(find.text('3'), findsOneWidget, reason: 'бейдж непрочитанных');
        // Плитки «Экспорт логов» в меню нет: журнал уходит с обращением.
        expect(find.byType(material ? MaterialListTileIcon : CupertinoListTileIcon), findsOneWidget);

        // Сервер выключил обращения — секция исчезает без перезапуска экрана.
        settings.disabled = true;
        settings.notifyListeners();
        await tester.pump();
        expect(find.text(t.screenSettings.ticketsMy), findsNothing);
      });
    }
  });

  group('список', () {
    late Directory dir;
    late SqliteDatabase db;
    late TicketRepositories repositories;
    late FakeApi api;
    late TicketsCubit cubit;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('tickets_ui_list');
      db = SqliteDatabase(path: '${dir.path}/iperon.db');
      await Repositories.accountMigrations().migrate(db);
      repositories = TicketRepositories(db);
      api = FakeApi();
      await getIt.reset();
      getIt.registerSingleton<Logger>(Logger());
      getIt.registerSingleton<API>(api);
      getIt.registerSingleton<Repositories>(repositories);
    });

    tearDown(() async {
      await cubit.close();
      await api.dispose();
      await db.close();
      await dir.delete(recursive: true);
      await getIt.reset();
    });

    for (final material in [false, true]) {
      final platform = material ? 'Material' : 'Cupertino';

      testWidgets('$platform: кэш остаётся без сети — тема, номер, статус', (tester) async {
        api.enqueueUnaryResult(MessageType.TICKETS, offline);
        // Кэш и инициализация (настоящая БД) — вне fake async зоны виджет-теста.
        await tester.runAsync(() async {
          await repositories.tickets.upsertItems([item(first, subject: 'Тема из кэша')]);
          cubit = TicketsCubit();
          await cubit.initialization();
        });

        await pump(
          tester,
          BlocProvider.value(value: cubit, child: material ? const SettingsTicketsMaterial() : const SettingsTicketsCupertino()),
          material: material,
        );

        expect(find.text('Тема из кэша'), findsOneWidget);
        expect(find.textContaining('IPR-K7M2Q9'), findsOneWidget, reason: 'номер в подписи строки');
        expect(find.text(t.screenTickets.statusNew), findsOneWidget);
        expect(find.text(t.screenTickets.stale), findsOneWidget, reason: 'обновить не удалось — заметка над кэшем');
        expect(api.unaryCalls.single.type, MessageType.TICKETS);
      });

      testWidgets('$platform: счётчик комментариев — круглый бейдж одной высоты для одной и двух цифр', (tester) async {
        api.enqueueUnaryResult(MessageType.TICKETS, offline);
        await tester.runAsync(() async {
          await repositories.tickets.upsertItems([
            item(first, subject: 'Один ответ', commentsCount: 1),
            item(adminComment, subject: 'Двенадцать ответов', commentsCount: 12),
          ]);
          cubit = TicketsCubit();
          await cubit.initialization();
        });

        await pump(
          tester,
          BlocProvider.value(value: cubit, child: material ? const SettingsTicketsMaterial() : const SettingsTicketsCupertino()),
          material: material,
        );

        final badge = material ? TicketCommentsBadgeMaterial : TicketCommentsBadgeCupertino;
        Size sizeOf(String count) => tester.getSize(
          find.ancestor(
            of: find.descendant(of: find.byType(badge), matching: find.text(count)),
            matching: find.byType(badge),
          ),
        );
        double textWidth(String count) => tester.getSize(find.descendant(of: find.byType(badge), matching: find.text(count))).width;

        // Круг не ниже стороны бейджа и не шире текста с полями; в `trailing`
        // строки место по вертикали отдано целиком — бейдж не должен растягиваться.
        final side = material ? 22.0 : 20.0;
        for (final count in ['1', '12']) {
          final size = sizeOf(count);
          expect(size.height, side, reason: 'высота бейджа «$count»');
          expect(size.width, max<double>(side, textWidth(count) + 12), reason: 'ширина бейджа «$count»');
        }
      });

      testWidgets('$platform: пусто и сервер не ответил — «Повторить» и «Новое обращение»; повтор загружает список', (tester) async {
        api.enqueueUnaryResult(MessageType.TICKETS, offline);
        await tester.runAsync(() async {
          cubit = TicketsCubit();
          await cubit.initialization();
        });
        expect(cubit.state.failed, isTrue);

        await pump(
          tester,
          BlocProvider.value(value: cubit, child: material ? const SettingsTicketsMaterial() : const SettingsTicketsCupertino()),
          material: material,
        );

        expect(find.text(t.screenTickets.loadFailed), findsOneWidget);
        expect(find.text(t.screenTickets.retry), findsOneWidget);
        expect(find.text(t.screenTickets.newTicket), findsOneWidget);

        // Повтор — новый запрос к серверу, ответ пишется в кэш (настоящая БД):
        // тап — вне fake async зоны виджет-теста.
        api.enqueueUnaryResponse(MessageType.TICKETS, Tickets_Response(items: [item(first)]).writeToBuffer());
        await tester.runAsync(() async {
          await tester.tap(find.text(t.screenTickets.retry));
          await until(() => cubit.state.items.isNotEmpty && !cubit.state.refreshing);
        });
        await tester.pumpAndSettle();

        expect(api.unaryCalls, hasLength(2));
        expect(api.unaryCalls.last.type, MessageType.TICKETS);
        expect(find.text(t.screenTickets.loadFailed), findsNothing);
        expect(find.text(t.screenTickets.stale), findsNothing);
        expect(find.textContaining('IPR-K7M2Q9'), findsOneWidget);
      });
    }
  });

  group('форма', () {
    late Directory dir;
    late SqliteDatabase db;
    late TicketRepositories repositories;
    late FakeApi api;
    late FakeUtils utils;
    late FakeUploadSource uploads;
    late TicketCreateCubit cubit;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('tickets_ui_form');
      db = SqliteDatabase(path: '${dir.path}/iperon.db');
      await Repositories.accountMigrations().migrate(db);
      repositories = TicketRepositories(db);
      api = FakeApi();
      utils = FakeUtils();
      uploads = FakeUploadSource(tempDir: dir);
      await getIt.reset();
      getIt.registerSingleton<Logger>(Logger());
      cubit = TicketCreateCubit(api: api, repositories: repositories, logger: getIt.get<Logger>(), utils: utils, uploads: uploads);
      await cubit.initialization(locale: 'ru');
    });

    tearDown(() async {
      await cubit.close();
      await api.dispose();
      await db.close();
      await dir.delete(recursive: true);
      await getIt.reset();
    });

    for (final material in [false, true]) {
      final platform = material ? 'Material' : 'Cupertino';

      Future<void> fill(WidgetTester tester, {String subject = '', String description = ''}) async {
        final fields = material ? find.byType(m.TextFormField) : find.byType(c.CupertinoTextFormFieldRow);
        await tester.enterText(fields.at(0), subject);
        await tester.enterText(fields.at(1), description);
        await tester.pump();
      }

      Future<void> submit(WidgetTester tester) async {
        await tester.tap(material ? find.byTooltip(t.screenTickets.create.send) : button(NavBarAction.done));
        await tester.pumpAndSettle();
      }

      testWidgets('$platform: поля как в редактировании профиля — «Тема» подписью поля, описание отдельным блоком', (tester) async {
        await pump(
          tester,
          BlocProvider.value(value: cubit, child: material ? const SettingsTicketCreateMaterial() : const SettingsTicketCreateCupertino()),
          material: material,
        );
        final create = t.screenTickets.create;

        // Подпись темы — в самом поле: лейбл с подсказкой на Material, placeholder на iOS.
        if (material) {
          final subject = tester.widget<m.TextField>(find.byType(m.TextField).at(0));
          expect(subject.decoration!.labelText, create.subject);
          expect(subject.decoration!.hintText, create.subjectPlaceholder);
        } else {
          final subject = tester.widget<c.CupertinoTextField>(find.byType(c.CupertinoTextField).at(0));
          expect(subject.prefix, isNull, reason: 'без подписи слева от поля — она ломала многострочный placeholder');
          expect(subject.placeholder, create.subject);
          expect(find.text(create.description.toUpperCase()), findsOneWidget, reason: 'заголовок блока описания');
        }

        const description = 'Не открывается чат';
        await fill(tester, subject: 'Чат', description: description);
        // Счётчик знаков описания: на Material — у самого поля (maxLength), на iOS —
        // в подвале блока, как у «О себе» в профиле.
        expect(find.text('${description.runes.length}/$ticketDescriptionMaxRunes'), findsOneWidget);
      });

      testWidgets('$platform: тип — строкой с листом выбора, выбранный отмечен', (tester) async {
        await pump(
          tester,
          BlocProvider.value(value: cubit, child: material ? const SettingsTicketCreateMaterial() : const SettingsTicketCreateCupertino()),
          material: material,
        );
        final create = t.screenTickets.create;

        // Строка: заголовок «Тип» и текущее значение «Ошибка» рядом.
        expect(find.text(create.category), findsOneWidget);
        expect(find.text(t.screenTickets.categoryBug), findsOneWidget);

        // Тап открывает лист с тремя вариантами, выбранный отмечен.
        await tester.tap(find.text(create.category));
        await tester.pumpAndSettle();
        expect(find.text(t.screenTickets.categoryFeature), findsOneWidget);
        expect(find.text(t.screenTickets.categoryQuestion), findsOneWidget);

        // Выбор другого типа: лист закрылся, значение обновилось везде.
        await tester.tap(find.text(t.screenTickets.categoryFeature));
        await tester.pumpAndSettle();
        expect(cubit.state.category, Ticket_Category.CATEGORY_FEATURE);
        expect(find.text(t.screenTickets.categoryBug), findsNothing);
        expect(find.text(t.screenTickets.categoryFeature), findsOneWidget);
      });

      testWidgets('$platform: пустая тема — ошибка валидации, без запроса; подпись об устройстве', (tester) async {
        await pump(
          tester,
          BlocProvider.value(value: cubit, child: material ? const SettingsTicketCreateMaterial() : const SettingsTicketCreateCupertino()),
          material: material,
        );
        expect(find.textContaining('iPhone 15 Pro'), findsOneWidget, reason: 'какие сведения об устройстве уйдут');
        // Тумблера журнала больше нет: журнал уходит скрытно (приёмка 2026-12-04).
        final switches = material ? find.byType(m.SwitchListTile) : find.byType(c.CupertinoSwitch);
        expect(switches, findsNothing);

        await submit(tester);

        expect(find.text(t.screenTickets.error.subject(count: 100)), findsOneWidget);
        expect(api.unaryCalls, isEmpty);
      });

      testWidgets('$platform: черновик вложения — миниатюра без имени файла', (tester) async {
        final file = File('${dir.path}/64b8e4711cbd30e840.jpg');
        await tester.runAsync(() async => file.writeAsBytes(await testPng(60, 80)));
        await tester.runAsync(() => cubit.addFiles([XFile(file.path)]));
        await pump(
          tester,
          BlocProvider.value(value: cubit, child: material ? const SettingsTicketCreateMaterial() : const SettingsTicketCreateCupertino()),
          material: material,
        );

        expect(find.byType(material ? TicketFileChipMaterial : TicketFileChipCupertino), findsOneWidget);
        // Имя выбранного из галереи файла — хеш, его не показывают (приёмка 2026-12-04).
        expect(find.text('64b8e4711cbd30e840.jpg'), findsNothing);
      });

      testWidgets('$platform: пока отправляется — форма заблокирована (уходит снимок на момент отправки)', (tester) async {
        await pump(
          tester,
          BlocProvider.value(value: cubit, child: material ? const SettingsTicketCreateMaterial() : const SettingsTicketCreateCupertino()),
          material: material,
        );
        await fill(tester, subject: 'Тема', description: 'Текст описания');
        // Загрузка висит — форма остаётся «отправляется».
        uploads.uploadGate = Completer<void>();

        await tester.tap(material ? find.byTooltip(t.screenTickets.create.send) : button(NavBarAction.done));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(cubit.state.sending, isTrue);
        final enabled = material
            ? tester.widgetList<m.TextField>(find.byType(m.TextField)).map((f) => f.enabled)
            : tester.widgetList<c.CupertinoTextField>(find.byType(c.CupertinoTextField)).map((f) => f.enabled);
        expect(enabled, [false, false], reason: 'тема и описание заблокированы');
      });

      testWidgets('$platform: без сети обращение не заводится, форма не сбрасывается', (tester) async {
        await pump(
          tester,
          BlocProvider.value(value: cubit, child: material ? const SettingsTicketCreateMaterial() : const SettingsTicketCreateCupertino()),
          material: material,
        );
        await fill(tester, subject: 'Не приходят пуши', description: 'Перестали приходить после обновления');
        utils.online = false;

        await submit(tester);

        expect(find.text(t.common.noConnectionTitle), findsOneWidget);
        expect(api.unaryCalls, isEmpty, reason: 'запроса нет');
        expect(uploads.uploaded, isEmpty, reason: 'ничего не грузится');
        expect(find.text('Не приходят пуши'), findsOneWidget);
        expect(find.text('Перестали приходить после обновления'), findsOneWidget);
        expect(cubit.state.error, TicketError.offline);
      });
    }
  });

  group('карточка', () {
    late Directory dir;
    late SqliteDatabase db;
    late TicketRepositories repositories;
    late FakeApi api;
    late FakeUtils utils;
    late TicketCubit cubit;

    /// Обои карточки — состояние устройства по умолчанию.
    late FakeCommonCubit common;

    Future<void> open(Ticket_Status status) async {
      await repositories.tickets.upsertCard(
        card(
          first,
          status: status,
          commentsCount: status == Ticket_Status.STATUS_NEW ? 1 : 2,
          // Журнал уходит поддержке, но в карточке пользователя не показывается
          // (приёмка 2026-12-04) — карточка с журналом не должна его рисовать.
          log: Ticket_Attachment(
            cdnID: first,
            fileName: 'iperon_logs_20261204_120000.txt.gz',
            contentType: 'application/gzip',
            size: Int64(123456),
          ),
        ),
        comments: [
          comment(adminComment, 'Уже чиним', byAdmin: true),
          if (status != Ticket_Status.STATUS_NEW) comment(adminComment2, 'Готово', byAdmin: true, seconds: 5000),
        ],
      );
      cubit = TicketCubit(
        id: TicketsRepository.idHex(first),
        api: api,
        repositories: repositories,
        logger: getIt.get<Logger>(),
        utils: utils,
      );
      await cubit.initialization();
    }

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('tickets_ui_card');
      db = SqliteDatabase(path: '${dir.path}/iperon.db');
      await Repositories.accountMigrations().migrate(db);
      repositories = TicketRepositories(db);
      api = FakeApi();
      utils = FakeUtils();
      await getIt.reset();
      getIt.registerSingleton<Logger>(Logger());
      getIt.registerSingleton<API>(api);
      getIt.registerSingleton<Repositories>(repositories);
      common = FakeCommonCubit();
    });

    tearDown(() async {
      await cubit.close();
      await common.close();
      await api.dispose();
      await db.close();
      await dir.delete(recursive: true);
      await getIt.reset();
    });

    for (final material in [false, true]) {
      final platform = material ? 'Material' : 'Cupertino';

      // Экран высокий: переписка и ввод — под шапкой и сведениями об устройстве,
      // в стандартном окне 800×600 они за краем ленты и не собираются.
      // Обои — из `CommonCubit` (состояние устройства), как в окне чата.
      Future<void> pumpCard(WidgetTester tester, {CommonCubit? withCommon, Size size = const Size(800, 3000)}) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await pump(
          tester,
          BlocProvider<CommonCubit>.value(
            value: withCommon ?? common,
            child: BlocProvider.value(value: cubit, child: material ? const SettingsTicketMaterial() : const SettingsTicketCupertino()),
          ),
          material: material,
        );
      }

      // Пузыри переписки сверху вниз: лента идёт снизу вверх, как в чате,
      // поэтому в дереве порядок обратный (первый — последнее сообщение).
      List<Finder> bubbles(WidgetTester tester) {
        final elements = find.byType(TicketBubble).evaluate().toList();
        double top(Element element) => (element.renderObject! as RenderBox).localToGlobal(Offset.zero).dy;
        elements.sort((a, b) => top(a).compareTo(top(b)));
        return [for (final element in elements) find.byElementPredicate((candidate) => identical(candidate, element))];
      }

      Finder inBubble(Finder bubble, String text) => find.descendant(of: bubble, matching: find.text(text));

      /// Позиция прокрутки ленты переписки.
      ScrollPosition feedPosition(WidgetTester tester) => tester
          .state<ScrollableState>(find.ancestor(of: find.byType(TicketBubble).first, matching: find.byType(Scrollable)).first)
          .position;

      /// Шапка обращения.
      Finder header() => find.byType(material ? m.Card : c.CupertinoListSection).first;

      // Заливка пузыря переписки.
      Color bubbleColor(WidgetTester tester, Finder bubble) =>
          (tester.widget<DecoratedBox>(find.descendant(of: bubble, matching: find.byType(DecoratedBox)).first).decoration as BoxDecoration)
              .color!;

      testWidgets('$platform: открытое — переписка и ввод; закрытие с подтверждением', (tester) async {
        // Кэш (настоящая БД) — вне fake async зоны виджет-теста.
        await tester.runAsync(() => open(Ticket_Status.STATUS_IN_PROGRESS));

        await pumpCard(tester);

        // Текст пузыря — с невидимым хвостом под время (как в чатах), поэтому не целиком.
        expect(find.textContaining('Уже чиним'), findsOneWidget);
        expect(find.textContaining('Готово'), findsOneWidget);
        expect(find.textContaining('Описание обращения'), findsOneWidget, reason: 'описание — первое сообщение переписки');
        // Журнал в карточке не рисуется, даже если он есть в обращении.
        expect(find.textContaining('iperon_logs_'), findsNothing);
        expect(find.text(t.screenTickets.card.support), findsNWidgets(2), reason: 'имя поддержки над каждым ответом');
        expect(material ? find.byType(m.TextField) : find.byType(c.CupertinoTextField), findsOneWidget, reason: 'на открытом можно писать');

        // «Закрыть обращение» — сначала подтверждение, запроса ещё нет.
        await tester.tap(material ? find.byType(m.PopupMenuButton<bool>) : button(NavBarAction.more));
        await tester.pumpAndSettle();
        await tester.tap(find.text(t.screenTickets.card.closeTicket).last);
        await tester.pumpAndSettle();
        expect(find.text(t.screenTickets.card.closeTitle), findsOneWidget);
        expect(api.unaryCalls.where((c) => c.type == MessageType.TICKET_CLOSE), isEmpty);

        await tester.tap(find.text(t.screenTickets.card.closeTicket).last);
        await tester.pumpAndSettle();

        expect(api.unaryCalls.where((c) => c.type == MessageType.TICKET_CLOSE), hasLength(1));
      });

      testWidgets('$platform: вложения — как в чатах: фото миниатюрой в пузыре, файлы строкой без имён', (tester) async {
        final shot = attachment(Uint8List.fromList(List.filled(12, 0x11)), '64b8e4711c.jpg', 'image/jpeg', 529408);
        final portrait = attachment(Uint8List.fromList(List.filled(12, 0x12)), 'a3f9.png', 'image/png', 517 * 1024);
        final wide = attachment(Uint8List.fromList(List.filled(12, 0x13)), 'c0de.png', 'image/png', 545 * 1024);
        final pdf = attachment(Uint8List.fromList(List.filled(12, 0x21)), 'report.pdf', 'application/pdf', 1331200);
        final file = File('${dir.path}/photo.png');
        await tester.runAsync(() async {
          await file.writeAsBytes(await testPng(600, 800));
          await repositories.tickets.upsertCard(
            card(first, attachments: [shot, pdf]),
            comments: [
              comment(Uint8List.fromList(List.filled(12, 0x31)), '', attachments: [shot, portrait, wide]),
            ],
          );
          cubit = TicketCubit(
            id: TicketsRepository.idHex(first),
            api: api,
            repositories: repositories,
            logger: getIt.get<Logger>(),
            utils: utils,
            loadFile: (_) async => file,
          );
          await cubit.initialization();
        });

        await pumpCard(tester);
        // Фото декодируются настоящим декодером — вне fake async зоны.
        await tester.runAsync(() async {
          for (var i = 0; i < 200 && find.byType(Image).evaluate().length < 4; i++) {
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });

        expect(find.byType(Image), findsNWidgets(4), reason: 'фото обращения и три фото комментария — миниатюрами');
        // Разделитель дроби — по локали приложения, поэтому только конец подписи.
        expect(find.textContaining('МБ · PDF'), findsOneWidget, reason: 'файл — размер и тип, как вложение чата');
        expect(find.textContaining('.pdf'), findsNothing, reason: 'имена (хеши) не показываются');

        // Комментарий без текста: пузырь есть, альбом из трёх фото — рядом 1 + 2
        // (170 + 2 + 130) с отступами пузыря, как альбом в чатах, ниже — время.
        final album = tester.getSize(bubbles(tester).last);
        expect(album.height, greaterThan(170 + 2 + 130 + 8));
        expect(album.width, 260 + 8);
        expect(
          find.descendant(of: bubbles(tester).last, matching: find.text(timeOf(1500))),
          findsWidgets,
          reason: 'время сообщения без текста — строкой под вложениями',
        );
        // Описание: фото по пропорциям (портрет — до предела 340), файл и текст.
        expect(tester.getSize(bubbles(tester).first).height, greaterThan(340));
      });

      testWidgets('$platform: переписка — на обоях из «Тем для чатов», пузыри — цветами сообщений чата', (tester) async {
        // Кэш (настоящая БД) — вне fake async зоны виджет-теста.
        await tester.runAsync(() => open(Ticket_Status.STATUS_IN_PROGRESS));
        final common = FakeCommonCubit(
          settingsDevice: const SettingsDeviceModel(chatWallpaper: 'space', chatWallpaperColor: 4, chatWallpaperIntensity: 70),
        );
        addTearDown(common.close);
        await pumpCard(tester, withCommon: common);

        // Обои — от состояния устройства: узор, цвет и интенсивность; смена — сразу.
        ChatWallpaper wallpaper() => tester.widget<ChatWallpaper>(find.byType(ChatWallpaper));
        expect(wallpaper().pattern, 'space');
        expect(wallpaper().colorIndex, 4);
        expect(wallpaper().intensity, 70);
        common.emit(
          common.state.copyWith(settingsDevice: common.state.settingsDevice.copyWith(chatWallpaper: 'nature', chatWallpaperColor: 2)),
        );
        await tester.pump();
        expect(wallpaper().pattern, 'nature');
        expect(wallpaper().colorIndex, 2);

        // Как в окне чата: на iOS обои на весь экран (и за полупрозрачной панелью
        // навигации, и за вводом), на Material — под перепиской, между панелью и вводом.
        final area = tester.getRect(find.byType(ChatWallpaper));
        if (material) {
          expect(area.top, tester.getRect(find.byType(m.AppBar)).bottom);
          expect(area.bottom, tester.getTopLeft(find.byType(m.TextField)).dy - 6, reason: 'до полосы ввода');
          // Светлая тема теста: цвет панели — как в окне чата.
          final inputBar = tester.widget<m.Material>(find.ancestor(of: find.byType(m.TextField), matching: find.byType(m.Material)).first);
          expect(inputBar.color, ThemesCupertino.groupedCard.color);
        } else {
          expect(area.top, 0);
          expect(area.size, const Size(800, 3000));
        }
        expect(tester.getRect(bubbles(tester).first).overlaps(area), isTrue, reason: 'переписка — над обоями');

        // Пузыри — цветами сообщений чата: описание исходящее, ответы поддержки входящие.
        final context = tester.element(bubbles(tester).first);
        final chat = material ? ChatMaterial.bubbleStyle(context) : ChatCupertino.bubbleStyle(context);
        expect(bubbleColor(tester, bubbles(tester)[0]), chat.outgoing, reason: 'описание — как исходящее сообщение');
        expect(bubbleColor(tester, bubbles(tester)[1]), chat.incoming, reason: 'ответ поддержки — как входящее');
        expect(bubbleColor(tester, bubbles(tester)[2]), chat.incoming);
      });

      testWidgets('$platform: время — в пузырях, даты и смена статуса — плашками, лента снизу вверх, как в чате', (tester) async {
        final now = DateTime.now();
        int seconds(DateTime at) => at.millisecondsSinceEpoch ~/ 1000;
        final today = DateTime(now.year, now.month, now.day);
        final yesterday = today.subtract(const Duration(days: 1)).add(const Duration(hours: 21, minutes: 10));
        final answered = today.add(const Duration(hours: 14, minutes: 27));
        // Кэш (настоящая БД) — вне fake async зоны виджет-теста.
        await tester.runAsync(() async {
          await repositories.tickets.upsertCard(
            card(
              first,
              status: Ticket_Status.STATUS_IN_PROGRESS,
            ).copyWith((ticket) => ticket.createdAt = Timestamp(seconds: Int64(seconds(yesterday)))),
            comments: [
              comment(
                adminComment,
                'Уже чиним',
                byAdmin: true,
                seconds: seconds(answered),
              ).copyWith((comment) => comment.statusAfter = Ticket_Status.STATUS_IN_PROGRESS),
              comment(adminComment2, 'Готово', byAdmin: true, seconds: seconds(today.add(const Duration(hours: 14, minutes: 30)))),
            ],
          );
          cubit = TicketCubit(
            id: TicketsRepository.idHex(first),
            api: api,
            repositories: repositories,
            logger: getIt.get<Logger>(),
            utils: utils,
          );
          await cubit.initialization();
        });

        await pumpCard(tester);

        // Дни — плашками, как в чате: описание вчера, ответы поддержки сегодня.
        expect(find.text(t.screenChat.yesterday), findsOneWidget);
        expect(find.text(t.screenChat.today), findsOneWidget);
        final description = tester.getTopLeft(bubbles(tester).first).dy;
        final answer = tester.getTopLeft(bubbles(tester)[1]).dy;
        expect(tester.getBottomLeft(find.text(t.screenChat.yesterday)).dy, lessThanOrEqualTo(description));
        expect(description, lessThan(tester.getTopLeft(find.text(t.screenChat.today)).dy));
        expect(tester.getBottomLeft(find.text(t.screenChat.today)).dy, lessThanOrEqualTo(answer));

        // Лента снизу вверх, как в чате: открывается в конце (смещение 0), шапка —
        // над перепиской. Иначе при открытии показывалась середина переписки:
        // прокрутка в конец срабатывала раньше, чем догружались фотографии.
        final feed = tester.widget<SingleChildScrollView>(
          find.ancestor(of: bubbles(tester).first, matching: find.byType(SingleChildScrollView)),
        );
        expect(feed.reverse, isTrue);
        expect(tester.getBottomLeft(find.byType(material ? m.Card : c.CupertinoListSection).first).dy, lessThanOrEqualTo(description));
        final position = feedPosition(tester);
        expect(position.pixels, position.minScrollExtent);

        // Имя поддержки — над пузырём, с его края (было на 12 левее пузыря).
        expect(tester.getTopLeft(find.text(t.screenTickets.card.support).first).dx, tester.getTopLeft(bubbles(tester)[1]).dx);

        // Время — только в пузыре («21:10», «14:27»); подписи «сегодня в 14:27»
        // под пузырём больше нет — на обоях они сливались.
        expect(inBubble(bubbles(tester)[0], timeOf(seconds(yesterday))), findsWidgets);
        expect(inBubble(bubbles(tester)[1], timeOf(seconds(answered))), findsWidgets);
        expect(find.textContaining('в 14:'), findsNothing);

        // Смена статуса — плашкой после комментария, как сервисные в чате.
        expect(
          find.descendant(
            of: find.byType(ChatPill),
            matching: find.text(t.screenTickets.card.statusChanged(status: t.screenTickets.statusInProgress)),
          ),
          findsOneWidget,
        );

        if (!material) {
          // Панель ввода — как в чате: непрозрачная, с разделителем сверху.
          final field = find.byType(c.CupertinoTextField);
          final decoration =
              tester.widget<DecoratedBox>(find.ancestor(of: field, matching: find.byType(DecoratedBox)).first).decoration as BoxDecoration;
          expect(decoration.color, ThemesCupertino.appBackground.resolveFrom(tester.element(field)));
          expect((decoration.border as Border).top.width, 0.5);
        }
      });

      testWidgets('$platform: стрелка отправки — акцент, когда есть что отправить, иначе серая, как в чате', (tester) async {
        // Кэш (настоящая БД) — вне fake async зоны виджет-теста.
        await tester.runAsync(() => open(Ticket_Status.STATUS_IN_PROGRESS));

        await pumpCard(tester);
        final context = tester.element(find.byType(material ? SettingsTicketMaterial : SettingsTicketCupertino));
        final arrow = find.byIcon(material ? m.Icons.send : c.CupertinoIcons.arrow_up_circle_fill);
        bool enabled() => material
            ? tester
                      .widget<m.IconButton>(
                        find.ancestor(of: find.byTooltip(t.screenTickets.card.send), matching: find.byType(m.IconButton)),
                      )
                      .onPressed !=
                  null
            : tester.widget<c.CupertinoButton>(find.ancestor(of: arrow, matching: find.byType(c.CupertinoButton)).first).onPressed != null;

        // Цвет значка: на Material его задаёт кнопка через IconTheme.
        Color? arrowColor() => material ? IconTheme.of(tester.element(arrow)).color : tester.widget<Icon>(arrow).color;
        final accent = material ? m.Theme.of(context).colorScheme.primary : c.CupertinoTheme.of(context).primaryColor;

        // Пусто — неактивна и серая (цвет действий навбара в тёмной теме был белым).
        expect(enabled(), isFalse);
        expect(arrowColor(), material ? isNot(accent) : c.CupertinoColors.systemGrey3.resolveFrom(context));

        await tester.enterText(find.byType(material ? m.TextField : c.CupertinoTextField), 'Привет');
        // Кнопка Material меняет цвет анимацией.
        await tester.pumpAndSettle();
        expect(enabled(), isTrue);
        expect(arrowColor(), accent);
      });

      testWidgets('$platform: поле ввода не блокируется на время отправки — клавиатура остаётся, как в чате', (tester) async {
        final gated = _GatedApi();
        addTearDown(gated.dispose);
        // Кэш (настоящая БД) — вне fake async зоны виджет-теста.
        await tester.runAsync(() async {
          await repositories.tickets.upsertCard(
            card(first, status: Ticket_Status.STATUS_IN_PROGRESS),
            comments: [comment(adminComment, 'Уже чиним', byAdmin: true)],
          );
          cubit = TicketCubit(
            id: TicketsRepository.idHex(first),
            api: gated,
            repositories: repositories,
            logger: getIt.get<Logger>(),
            utils: utils,
          );
          await cubit.initialization();
        });
        await pumpCard(tester);

        final field = find.byType(material ? m.TextField : c.CupertinoTextField);
        bool fieldEnabled() =>
            material ? tester.widget<m.TextField>(field).enabled != false : tester.widget<c.CupertinoTextField>(field).enabled != false;
        String typed() =>
            tester.widgetList<EditableText>(find.descendant(of: field, matching: find.byType(EditableText))).first.controller.text;
        // Пока комментарий уходит, на месте кнопки — индикатор.
        Finder sendButton() => material
            ? find.byTooltip(t.screenTickets.card.send)
            : find.ancestor(of: find.byIcon(c.CupertinoIcons.arrow_up_circle_fill), matching: find.byType(c.CupertinoButton)).first;

        // Отправка висит: поле активно и держит клавиатуру (заблокированное поле
        // теряло фокус, и клавиатура уходила после каждого сообщения).
        gated.hold = Completer<void>();
        await tester.enterText(field, 'Привет');
        await tester.pump();
        await tester.tap(sendButton());
        await tester.pump();
        expect(cubit.state.sending, isTrue);
        expect(fieldEnabled(), isTrue);
        expect(tester.testTextInput.isVisible, isTrue, reason: 'пока комментарий уходит');

        // Отправилось — поле чистое, клавиатура на месте.
        gated.hold!.complete();
        await tester.pumpAndSettle();
        expect(cubit.state.sending, isFalse);
        expect(typed(), isEmpty);
        expect(tester.testTextInput.isVisible, isTrue, reason: 'после отправки');

        // Набранное за время отправки не стирается.
        gated.hold = Completer<void>();
        await tester.enterText(field, 'Первое');
        await tester.pump();
        await tester.tap(sendButton());
        await tester.pump();
        expect(cubit.state.sending, isTrue);
        await tester.enterText(field, 'Второе');
        await tester.pump();
        gated.hold!.complete();
        await tester.pumpAndSettle();
        expect(cubit.state.sending, isFalse);
        expect(typed(), 'Второе');
      });

      testWidgets('$platform: длинная переписка — диапазон прокрутки одинаков по всей ленте', (tester) async {
        // Вьюпорт как телефон: переписка длиннее ленты. Кэш (настоящая БД) — вне
        // fake async зоны виджет-теста.
        await tester.runAsync(() async {
          await repositories.tickets.upsertCard(
            card(first, status: Ticket_Status.STATUS_IN_PROGRESS),
            comments: [
              for (var i = 1; i <= 50; i++)
                comment(
                  Uint8List.fromList(List.filled(12, i)),
                  'Ответ $i${i % 4 == 0 ? ' — длинный текст, который занимает несколько строк и делает высоту пузыря заметно больше остальных' : ''}',
                  byAdmin: i.isOdd,
                  seconds: 1500 + i * 60,
                ),
            ],
          );
          cubit = TicketCubit(
            id: TicketsRepository.idHex(first),
            api: api,
            repositories: repositories,
            logger: getIt.get<Logger>(),
            utils: utils,
          );
          await cubit.initialization();
        });
        await pumpCard(tester, size: const Size(800, 1400));

        final position = feedPosition(tester);
        final range = position.maxScrollExtent;
        final viewport = position.viewportDimension;
        expect(range, greaterThan(0), reason: 'переписка длиннее ленты');
        expect(position.pixels, position.minScrollExtent, reason: 'открывается в конце');

        // Едем к началу: высота переписки известна точно, а не оценивается по
        // уже построенным сообщениям — иначе диапазон меняется на каждом шаге, и
        // от него дёргается индикатор прокрутки (приёмка 2026-12-05).
        for (var offset = 0.0; offset < range; offset += 120) {
          position.jumpTo(offset);
          await tester.pump();
          expect(position.maxScrollExtent, range, reason: 'смещение $offset');
          expect(position.viewportDimension, viewport, reason: 'смещение $offset');
        }

        // Начало ленты — шапка обращения над перепиской.
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
        expect(position.maxScrollExtent, range);
        expect(tester.getBottomLeft(header()).dy, lessThanOrEqualTo(tester.getTopLeft(bubbles(tester).first).dy));
      });

      testWidgets('$platform: короткая переписка — сверху, свободное место под ней', (tester) async {
        // Кэш (настоящая БД) — вне fake async зоны виджет-теста.
        await tester.runAsync(() => open(Ticket_Status.STATUS_IN_PROGRESS));
        await pumpCard(tester);

        // Шапка — у верхнего края ленты (плюс поле ленты), а не прилипла к вводу,
        // как сообщение чата: лента снизу вверх, и без минимальной высоты
        // содержимого короткая переписка оказалась бы внизу.
        final top = tester.getTopLeft(find.ancestor(of: find.byType(TicketBubble).first, matching: find.byType(Scrollable)).first).dy;
        expect(tester.getTopLeft(header()).dy, closeTo(top + (material ? 10 : 8), 0.5));
        expect(feedPosition(tester).maxScrollExtent, 0);
      });

      testWidgets('$platform: альбомная ориентация — переписка во всю ширину, наравне с вводом', (tester) async {
        // Кэш (настоящая БД) — вне fake async зоны виджет-теста.
        await tester.runAsync(() => open(Ticket_Status.STATUS_IN_PROGRESS));
        await pumpCard(tester, size: const Size(852, 393));

        // Как в чате: лента занимает всю ширину экрана, а не колонку по центру —
        // иначе исходящие пузыри останавливались далеко слева от кнопки отправки
        // (приёмка 2026-12-05).
        final feed = find.ancestor(of: find.byType(TicketBubble).first, matching: find.byType(Scrollable)).first;
        expect(tester.getRect(feed).width, 852);
        expect(tester.getRect(feed).left, 0);
        // Описание (исходящее) — у правого края, ответ поддержки — у левого.
        expect(tester.getRect(feed).right - tester.getRect(bubbles(tester).first).right, inInclusiveRange(0, 12.01));
        expect(tester.getRect(bubbles(tester).last).left, inInclusiveRange(0, 12.01));
      });

      testWidgets('$platform: выполненное — без ввода, «Новое обращение»', (tester) async {
        // Кэш (настоящая БД) — вне fake async зоны виджет-теста.
        await tester.runAsync(() => open(Ticket_Status.STATUS_DONE));

        await pumpCard(tester);

        expect(find.text(t.screenTickets.statusDone), findsOneWidget);
        expect(find.text(t.screenTickets.card.finishedNote), findsOneWidget);
        expect(find.text(t.screenTickets.newTicket), findsOneWidget);
        expect(material ? find.byType(m.TextField) : find.byType(c.CupertinoTextField), findsNothing);
        expect(find.text(t.screenTickets.card.closeTicket), findsNothing, reason: 'закрытое не закрывают');
      });
    }
  });
}

// Вложение без имени (приёмка 2026-12-04): тип виден по значку, подпись —
// размер и расширение.
void attachmentHelperTests() {
  test('значок по типу файла, тип — по расширению, когда серверный неизвестен', () {
    expect(ticketFileIcon('application/pdf'), FontAwesomeIcons.solidFilePdf);
    expect(ticketFileIcon('application/octet-stream', 'dump.zip'), FontAwesomeIcons.solidFileZipper);
    expect(ticketFileIcon('video/quicktime'), FontAwesomeIcons.solidFileVideo);
    expect(ticketFileIcon('audio/mpeg'), FontAwesomeIcons.solidFileAudio);
    expect(ticketFileIcon('image/png'), FontAwesomeIcons.solidFileImage);
    expect(ticketFileIcon('application/octet-stream', 'noext'), FontAwesomeIcons.solidFile);
  });

  test('фотография — миниатюрой; SVG и прочие файлы — строкой', () {
    expect(isTicketImage(Ticket_Attachment(contentType: 'image/jpeg')), isTrue);
    expect(isTicketImage(Ticket_Attachment(contentType: 'image/svg+xml')), isFalse);
    expect(isTicketImage(Ticket_Attachment(contentType: 'video/mp4')), isFalse);
  });

  testWidgets('подпись вложения: «517 КБ · JPG», без размера или расширения — что есть', (tester) async {
    late String jpeg;
    late String plain;
    late String empty;
    await tester.pumpWidget(
      TranslationProvider(
        child: Builder(
          builder: (context) {
            jpeg = ticketFileLabel(context, Ticket_Attachment(fileName: '64b8e4711c.jpg', size: Int64(529408)));
            plain = ticketFileLabel(context, Ticket_Attachment(fileName: 'notes.txt'));
            empty = ticketFileLabel(context, Ticket_Attachment());

            return const SizedBox();
          },
        ),
      ),
    );
    expect(jpeg, '517 КБ · JPG');
    expect(plain, 'TXT');
    expect(empty, isEmpty);
  });
}

// Дизайн отказа — по флагу `cupertino` (а не по платформе, где идут тесты):
// Cupertino-вариант без ScaffoldMessenger не падает, Material — показывает плашку.
// `t` — по запросу: переводы строятся в setUpAll, после регистрации тестов.
void errorDesignTests(Translations Function() translations) {
  Future<void> show(WidgetTester tester, {required bool material, required bool cupertino}) async {
    late BuildContext captured;
    final target = Builder(
      builder: (context) {
        captured = context;
        return const SizedBox();
      },
    );
    await tester.pumpWidget(
      TranslationProvider(
        child: material ? m.MaterialApp(home: m.Scaffold(body: target)) : c.CupertinoApp(home: target),
      ),
    );
    unawaited(showTicketError(captured, TicketError.limit, cupertino: cupertino));
    await tester.pumpAndSettle();
  }

  testWidgets('showTicketError(cupertino: true) — диалог Cupertino', (tester) async {
    await show(tester, material: false, cupertino: true);
    expect(find.byType(c.CupertinoAlertDialog), findsOneWidget);
    expect(find.text(translations().screenTickets.error.limit), findsOneWidget);
  });

  testWidgets('showTicketError(cupertino: false) — плашка Material', (tester) async {
    await show(tester, material: true, cupertino: false);
    expect(find.byType(m.SnackBar), findsOneWidget);
    expect(find.text(translations().screenTickets.error.limit), findsOneWidget);
  });
}

/// Время комментария (секунды) строкой пузыря — «14:27», как в чатах.
String timeOf(int seconds) => DateFormat.Hm().format(DateTime.fromMillisecondsSinceEpoch(seconds * 1000));

final class FakeSettings extends ChangeNotifier implements Settings {
  bool disabled = false;

  @override
  bool get ticketsDisabled => disabled;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
