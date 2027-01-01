import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:messenger/chats/video_prepare.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/screens/chats/chat_common.dart';
import 'package:url_launcher_platform_interface/method_channel_url_launcher.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart';

// План 39, шаг 15: видео ушло без сжатия — пользователь узнаёт об этом явно.
// Без декодера HEVC (Windows без «Расширений видео HEVC») уведомление несёт
// пояснение и кнопку, открывающую страницу расширения в Microsoft Store.

/// Записывает, какие адреса открывали (всегда «открылось»).
class _RecordingLauncher extends UrlLauncherPlatform {
  final attempted = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    attempted.add(url);
    return true;
  }
}

PreparedVideo _video(ChatVideoNotice notice, {String codec = 'hevc'}) => PreparedVideo(
  path: 'clip.mp4',
  width: 1920,
  height: 1080,
  duration: 8,
  size: 64,
  thumbPath: '',
  thumbhash: '',
  notice: notice,
  codec: codec,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Translations t;
  late _RecordingLauncher launcher;

  setUpAll(() async {
    t = await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  setUp(() {
    getIt.registerSingleton<Logger>(Logger());
    launcher = _RecordingLauncher();
    UrlLauncherPlatform.instance = launcher;
  });

  tearDown(() {
    UrlLauncherPlatform.instance = MethodChannelUrlLauncher();
    getIt.reset();
  });

  Future<void> pumpNotice(WidgetTester tester, List<PreparedVideo> videos) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: m.MaterialApp(home: m.Scaffold(body: const SizedBox())),
      ),
    );
    showUncompressedVideoNotice(tester.element(find.byType(m.Scaffold)), videos);
    await tester.pump();
  }

  testWidgets('нет декодера HEVC — пояснение и кнопка «Расширение видео HEVC»', (tester) async {
    await pumpNotice(tester, [_video(ChatVideoNotice.decoder)]);
    expect(find.text(t.screenChat.videoUncompressedDecoder(codec: 'HEVC')), findsOneWidget);
    expect(find.text(t.screenChat.videoHevcExtensionHint), findsOneWidget);
    expect(find.text(t.screenChat.videoHevcExtension), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('кнопка открывает карточку товара в Store', (tester) async {
    await pumpNotice(tester, [_video(ChatVideoNotice.decoder)]);
    // Плашка въезжает снизу — ждём, пока кнопка не встанет на место.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text(t.screenChat.videoHevcExtension));
    await tester.pump();
    // Идентификатор «HEVC Video Extensions» (Microsoft Corporation) — как в
    // Firefox about:support; схема сработала — браузер не понадобился.
    expect(launcher.attempted, ['ms-windows-store://pdp/?ProductId=9NMZLZ57R3T7']);
  });

  test('Store нет — та же страница открывается в браузере', () async {
    final attempted = <Uri>[];
    await openHevcExtensionStoreWith((uri) async {
      attempted.add(uri);
      return false;
    });
    expect(attempted.map((u) => u.toString()).toList(), [
      'ms-windows-store://pdp/?ProductId=9NMZLZ57R3T7',
      'https://apps.microsoft.com/detail/9NMZLZ57R3T7',
    ]);
  });

  test('ничего не открылось — без исключения, в журнал', () async {
    final attempted = <Uri>[];
    await openHevcExtensionStoreWith((uri) async {
      attempted.add(uri);
      throw StateError('no handler');
    });
    expect(attempted, hasLength(2));
  });

  testWidgets('нет декодера другого кодека — сообщение без кнопки', (tester) async {
    await pumpNotice(tester, [_video(ChatVideoNotice.decoder, codec: 'av1')]);
    expect(find.text(t.screenChat.videoUncompressedDecoder(codec: 'AV1')), findsOneWidget);
    expect(find.text(t.screenChat.videoHevcExtensionHint), findsNothing);
    expect(find.text(t.screenChat.videoHevcExtension), findsNothing);
  });

  testWidgets('сбой сжатия — короткое сообщение, без подсказки', (tester) async {
    await pumpNotice(tester, [_video(ChatVideoNotice.compress)]);
    expect(find.text(t.screenChat.videoUncompressedCompress), findsOneWidget);
    expect(find.text(t.screenChat.videoHevcExtension), findsNothing);
  });
}
