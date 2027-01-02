import 'dart:async';
import 'dart:typed_data' show Uint8List;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' show DesktopCapturerSource, SourceType, ThumbnailSize;
import 'package:material_ui/material_ui.dart' as m;
import 'package:messenger/calls.dart';
import 'package:messenger/components/calls/screen_share_notices.dart';
import 'package:messenger/components/calls/screen_source_picker.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';

// Демонстрация экрана на десктопе (план 27): выбор источника и пояснения
// результата запуска.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Translations t;

  setUpAll(() async {
    t = await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  Widget app(Widget child) => TranslationProvider(child: m.MaterialApp(home: child));

  group('выбор источника', () {
    testWidgets('экраны и окна по разделам, тап по плитке возвращает id, закрытие — null', (tester) async {
      final sources = [_Source('screen:0', name: 'Экран 1'), _Source('window:9', type: SourceType.Window, name: 'Iperon — чат')];
      String? picked = 'not opened';
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) =>
                m.TextButton(onPressed: () async => picked = await showScreenSourcePicker(context, sources), child: const Text('open')),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Что показать?'), findsOneWidget);
      expect(find.text('Экраны'), findsOneWidget);
      expect(find.text('Экран 1'), findsOneWidget);
      expect(find.text('Окна'), findsOneWidget);
      expect(find.text('Iperon — чат'), findsOneWidget);

      await tester.tap(find.text('Iperon — чат'));
      await tester.pumpAndSettle();
      expect(picked, 'window:9');
      expect(find.byType(ScreenSourcePicker), findsNothing);

      // Закрыт крестиком — ничего не выбрано.
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(m.IconButton));
      await tester.pumpAndSettle();
      expect(picked, isNull);
    });

    testWidgets('раздел показывается только с источниками', (tester) async {
      await tester.pumpWidget(app(const m.Scaffold(body: ScreenSourcePicker(sources: []))));
      await tester.pumpAndSettle();

      expect(find.text('Что показать?'), findsOneWidget);
      expect(find.text('Экраны'), findsNothing);
      expect(find.text('Окна'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('эскиз и название приходят позже списка — плитка обновляется', (tester) async {
      final source = _Source('window:1', type: SourceType.Window, name: 'Старое название');
      await tester.pumpWidget(app(m.Scaffold(body: ScreenSourcePicker(sources: [source]))));
      await tester.pumpAndSettle();
      expect(find.text('Старое название'), findsOneWidget);
      // Эскиза ещё нет — плейсхолдер, не картинка.
      expect(find.byType(Image), findsNothing);

      source.thumbnails.add(Uint8List.fromList([1, 2, 3]));
      source.names.add('Новое название');
      await tester.pump();

      expect(find.text('Новое название'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      // Эскиз, который не декодируется (здесь — битые байты), уходит в плейсхолдер,
      // а не в ошибку.
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('пояснение результата', () {
    // Логгер нужен, чтобы погасить ошибку открытия Системных настроек. Создаём
    // в setUp, вне fake-времени: у файлового лога свой таймер.
    setUp(() async {
      await getIt.reset();
      getIt.registerSingleton<Logger>(Logger());
    });
    tearDown(getIt.reset);

    test('какие результаты поясняем и на каких платформах', () {
      final denied = screenShareMessage(CallScreenShareResult.permissionDenied, t, desktop: true)!;
      expect(denied.title, 'Нет разрешения на запись экрана');
      expect(denied.hint, contains('Системных настройках'));
      expect(denied.settings, isTrue);

      // Android: закрыл системное согласие — не ошибка, сообщения нет.
      expect(screenShareMessage(CallScreenShareResult.permissionDenied, t, desktop: false), isNull);

      final restart = screenShareMessage(CallScreenShareResult.restartRequired, t, desktop: true)!;
      expect(restart.hint, contains('Перезапустите'));
      expect(restart.settings, isFalse);

      final failed = screenShareMessage(CallScreenShareResult.failed, t, desktop: false)!;
      expect(failed.title, 'Не удалось начать демонстрацию экрана');
      expect(failed.hint, isNull);

      // Windows: разрешения на захват нет, список пуст — не «дайте доступ» и не «перезапустите
      // приложение» (это macOS), а своя плашка с советом повторить; кнопки настроек нет.
      final noSources = screenShareMessage(CallScreenShareResult.noSources, t, desktop: true)!;
      expect(noSources.title, 'Не удалось получить список экранов и окон');
      expect(noSources.hint, contains('Попробуйте ещё раз'));
      expect(noSources.settings, isFalse);
      expect(screenShareMessage(CallScreenShareResult.noSources, t, desktop: false), isNotNull);

      for (final result in [
        CallScreenShareResult.started,
        CallScreenShareResult.stopped,
        CallScreenShareResult.pending,
        CallScreenShareResult.unavailable,
        CallScreenShareResult.cancelled,
      ]) {
        expect(screenShareMessage(result, t, desktop: true), isNull, reason: '$result');
      }
    });

    testWidgets('отказ в разрешении на macOS — плашка с кнопкой «Открыть настройки»', (tester) async {
      await tester.pumpWidget(
        app(
          m.Scaffold(
            body: Builder(
              builder: (context) => m.TextButton(
                onPressed: () => showScreenShareResult(context, CallScreenShareResult.permissionDenied),
                child: const Text('share'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('share'));
      await tester.pumpAndSettle();
      expect(find.text('Нет разрешения на запись экрана'), findsOneWidget);
      expect(find.textContaining('Системных настройках'), findsOneWidget);
      expect(find.text('Открыть настройки'), findsOneWidget);

      // В тестах открыть Системные настройки нельзя (нативного канала нет) —
      // ошибка глушится, плашка остаётся.
      await tester.tap(find.text('Открыть настройки'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Открыть настройки'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('нет источников на Windows — плашка с советом повторить, без кнопки настроек', (tester) async {
      await tester.pumpWidget(
        app(
          m.Scaffold(
            body: Builder(
              builder: (context) => m.TextButton(
                onPressed: () => showScreenShareResult(context, CallScreenShareResult.noSources),
                child: const Text('share'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('share'));
      await tester.pumpAndSettle();
      expect(find.text('Не удалось получить список экранов и окон'), findsOneWidget);
      expect(find.text('Попробуйте ещё раз. Не поможет — перезапустите Iperon.'), findsOneWidget);
      expect(find.text('Открыть настройки'), findsNothing);
      expect(find.text('Нет разрешения на запись экрана'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}

/// Экран или окно, как их отдаёт `desktopCapturer.getSources` на macOS: сам
/// список приходит без эскизов, дальше плагин присылает события источника.
class _Source implements DesktopCapturerSource {
  _Source(this.id, {this.type = SourceType.Screen, required this.name});

  @override
  final String id;

  @override
  final SourceType type;

  @override
  String name;

  @override
  Uint8List? thumbnail;

  final thumbnails = StreamController<Uint8List>.broadcast(sync: true);
  final names = StreamController<String>.broadcast(sync: true);

  @override
  ThumbnailSize get thumbnailSize => ThumbnailSize(0, 0);

  @override
  StreamController<String> get onNameChanged => names;

  @override
  StreamController<Uint8List> get onThumbnailChanged => thumbnails;
}
