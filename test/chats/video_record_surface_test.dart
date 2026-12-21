import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:messenger/chats/video_message_shape.dart';
import 'package:messenger/di.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/logger.dart';
import 'package:messenger/models.dart' as models;
import 'package:messenger/screens/chats/video_message_recorder.dart';
import 'package:messenger/screens/chats/video_record_surface.dart';
import 'package:messenger/screens/chats/voice_recorder.dart';

import 'fake_video_capture.dart';
import 'fake_video_transcoder.dart';

// План 32 (видео-сообщения), шаг 7: экран записи — панель, полноэкранная
// поверхность в оверлее кнопки (превью в форме, кнопки, меню форм), строка
// заготовки.

const _style = VoiceRecorderStyle(
  primary: Color(0xFF2C64F6),
  onPrimary: m.Colors.white,
  text: m.Colors.black,
  secondary: m.Colors.grey,
  danger: m.Colors.red,
  surface: m.Colors.white,
);

/// Живой кадр камеры в тестах — зелёный квадрат с ключом.
const _cameraPreview = ColoredBox(key: ValueKey('camera-preview'), color: Color(0xFF00FF00));

final _messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

final _sent = <VideoMessagePreview>[];
final _saved = <models.VideoMessageShape>[];
late FakeVideoTranscoder _transcoder;
var _canSend = true;
var _clip = 0;

Future<void> _ms(int milliseconds) => Future<void>.delayed(Duration(milliseconds: milliseconds));

/// Рекордер с фейковой камерой; [capture] — чтобы тест управлял записью.
Future<(VideoMessageRecorder, FakeVideoCapture)> _recorder({FakeVideoCapture? capture}) async {
  final camera = capture ?? FakeVideoCapture(previewChild: _cameraPreview);
  final recorder = VideoMessageRecorder(
    onSend: (preview) async => _sent.add(preview),
    onDenied: ({required permanently, required camera}) async {},
    initialShape: () => models.VideoMessageShape.circle,
    saveShape: (shape) async => _saved.add(shape),
    canSend: () => _canSend,
    capture: camera,
  );
  return (recorder, camera);
}

/// Запись, длящаяся дольше порога (настоящее время: камера и подготовка файла
/// асинхронны).
Future<void> _record(WidgetTester tester, VideoMessageRecorder recorder, {int ms = 200}) => tester.runAsync(() async {
  await recorder.press();
  await _ms(ms);
});

/// Ждёт [condition] в настоящем времени (до 5 с: первый кадр обложки в
/// тесте декодируется долго) — только внутри `tester.runAsync`.
Future<void> _until(bool Function() condition) async {
  for (var i = 0; i < 500 && !condition(); i++) {
    await _ms(10);
  }
  expect(condition(), isTrue, reason: 'условие не наступило');
}

/// Нажать (жест разбирается в фейковом времени — кадр до и после).
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

/// Дождаться [done], когда действие начато нажатием: его продолжения стоят
/// в очереди микрозадач фейкового времени (кадр их разгоняет), а файловый
/// ввод-вывод и подготовка идут в настоящем (для них — `runAsync`).
Future<void> _settle(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 300 && !done(); i++) {
    await tester.pump(const Duration(milliseconds: 20));
    await tester.runAsync(() => _ms(10));
  }
  expect(done(), isTrue, reason: 'условие не наступило');
}

/// Приложение с [child] в рамке [width]×[height] по центру: строкам и панелям
/// высота не нужна (по содержимому); оверлею кнопки записи нужен весь экран —
/// его размер тест задаёт видом ([_phoneScreen]).
Widget _app(Widget child, {required bool cupertino, double width = 390, double? height}) {
  final box = SizedBox(width: width, height: height, child: child);
  return TranslationProvider(
    child: cupertino
        ? c.CupertinoApp(
            home: c.CupertinoPageScaffold(child: Center(child: box)),
          )
        : m.MaterialApp(
            home: m.Scaffold(body: Center(child: box)),
          ),
  );
}

/// Экран телефона: оверлей кнопки и экран записи раскладываются по нему.
void _phoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Кнопка действия по подписи: iOS — подпись для скринридера (семантику
/// включает тест), Android — всплывающая подсказка.
Finder _action(String label, {required bool cupertino}) => cupertino ? find.bySemanticsLabel(label) : find.byTooltip(label);

/// `FaIcon` со значком (и размером): `find.byIcon` его не находит.
Finder _fa(FaIconData icon, {double? size}) =>
    find.byWidgetPredicate((w) => w is FaIcon && w.icon == icon.data && (size == null || w.size == size));

/// Форма маски превью на экране: путь клиппера `ClipPath` с превью камеры.
Path _previewShape(WidgetTester tester) {
  final clip = tester
      .widgetList<ClipPath>(find.ancestor(of: find.byKey(const ValueKey('camera-preview')), matching: find.byType(ClipPath)))
      .first;
  return clip.clipper!.getClip(const Size(100, 100));
}

/// След пути (у `Path` нет `==`): число контуров, габариты, длины контуров.
String _pathPrint(Path path) {
  final metrics = path.computeMetrics().toList();
  return '${metrics.length};${path.getBounds()};${[for (final m in metrics) m.length.toStringAsFixed(2)].join(',')}';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    await AppLocale.ru.build();
    await LocaleSettings.setLocale(AppLocale.ru);
  });

  setUp(() async {
    FlutterImageCompressPlatform.instance = PassthroughCompress();
    _transcoder = FakeVideoTranscoder(_messenger, await Directory.systemTemp.createTemp('vm_video_surface'));
    await _transcoder.install();
    _sent.clear();
    _saved.clear();
    _canSend = true;
    _clip = 0;
    VideoMessageRecorder.minDuration = const Duration(milliseconds: 150);
    VideoMessageRecorder.debugPermissionsGranted = true;
    VideoMessageRecorder.debugReset();
    VideoMessageRecorder.debugNewPath = () async => '${_transcoder.dir.path}/clip_${_clip++}.mp4';
    // Конструктор `VoiceRecorder` сам открывает канал плагина записи.
    _messenger.setMockMethodCallHandler(const MethodChannel('com.llfbandit.record/messages'), (call) async => null);
  });

  tearDown(() async {
    _transcoder.uninstall();
    _messenger.setMockMethodCallHandler(const MethodChannel('com.llfbandit.record/messages'), null);
    FlutterImageCompressPlatform.instance = UnsupportedFlutterImageCompress();
    await getIt.reset();
    getIt.registerSingleton<Logger>(Logger());
    await _transcoder.dir.delete(recursive: true);
  });

  for (final cupertino in [true, false]) {
    final platform = cupertino ? 'Cupertino' : 'Material';

    group('панель записи ($platform)', () {
      Future<void> pumpPanel(WidgetTester tester, VideoMessageRecorder recorder) => tester.pumpWidget(
        _app(
          SizedBox(
            width: 390,
            child: ListenableBuilder(
              listenable: recorder,
              builder: (context, _) => VideoRecordingPanel(recorder: recorder, style: _style),
            ),
          ),
          cupertino: cupertino,
        ),
      );

      testWidgets('$platform: пишет — время и «Влево — отмена»', (tester) async {
        final (recorder, _) = await _recorder();
        addTearDown(recorder.dispose);
        await _record(tester, recorder);
        await pumpPanel(tester, recorder);
        expect(find.text('Влево — отмена'), findsOneWidget);
        expect(find.text('Отмена'), findsNothing);
        // Время записи — на панели.
        expect(find.textContaining(RegExp(r'^0:0\d[,.]\d$')), findsOneWidget);
      });

      testWidgets('$platform: на «замке» — «Отмена», тап отбрасывает запись', (tester) async {
        final (recorder, capture) = await _recorder();
        addTearDown(recorder.dispose);
        await _record(tester, recorder);
        recorder.move(const Offset(0, -80));
        await pumpPanel(tester, recorder);
        expect(find.text('Влево — отмена'), findsNothing);
        await _tap(tester, find.text('Отмена'));
        expect(recorder.state, VideoRecordState.idle, reason: 'отмена закрывает экран сразу');
        await _settle(tester, () => capture.releases >= 1);
        expect(recorder.state, VideoRecordState.idle);
        expect(_sent, isEmpty);
      });

      testWidgets('$platform: готовится файл — «Отмена» прерывает обработку', (tester) async {
        final (recorder, _) = await _recorder();
        addTearDown(recorder.dispose);
        await _record(tester, recorder);
        _transcoder.compressGate = Completer();
        await tester.runAsync(() async {
          unawaited(recorder.release());
          await _until(() => recorder.preparing && _transcoder.compressing);
        });
        await pumpPanel(tester, recorder);
        await _tap(tester, find.text('Отмена'));
        _transcoder.compressGate!.complete();
        await _settle(tester, () => recorder.state == VideoRecordState.idle);
        expect(_sent, isEmpty);
        expect(recorder.preview, isNull);
      });
    });

    group('строка заготовки ($platform)', () {
      Future<void> pumpRow(WidgetTester tester, VideoMessageRecorder recorder) => tester.pumpWidget(
        _app(
          SizedBox(
            width: 360,
            child: ListenableBuilder(
              listenable: recorder,
              builder: (context, _) => VideoMessagePreviewRow(recorder: recorder, style: _style, cupertino: cupertino),
            ),
          ),
          cupertino: cupertino,
        ),
      );

      testWidgets('$platform: без заготовки пуста', (tester) async {
        final (recorder, _) = await _recorder();
        addTearDown(recorder.dispose);
        await pumpRow(tester, recorder);
        expect(tester.getSize(find.byType(VideoMessagePreviewRow)).height, 0);
      });

      testWidgets('$platform: обложка в форме, длительность; удалить — стирает файл', (tester) async {
        final (recorder, _) = await _recorder();
        addTearDown(recorder.dispose);
        await _record(tester, recorder);
        // Форма сообщения — выбранная к моменту остановки записи.
        recorder.setShape(models.VideoMessageShape.star);
        await tester.runAsync(() async {
          // Свернули приложение: записанное остаётся заготовкой.
          recorder.didChangeAppLifecycleState(AppLifecycleState.paused);
          await _until(() => recorder.state == VideoRecordState.preview);
        });
        await pumpRow(tester, recorder);
        final preview = recorder.preview!;
        // Запись 1200 мс → 2 с (секунды округляются вверх).
        expect(find.text('0:02'), findsOneWidget);
        // Маска обложки — форма сообщения.
        final clip = tester.widgetList<ClipPath>(find.ancestor(of: find.byType(Image), matching: find.byType(ClipPath))).first;
        expect(_pathPrint(clip.clipper!.getClip(const Size(100, 100))), _pathPrint(models.VideoMessageShape.star.path(100)));
        final handle = tester.ensureSemantics();
        await _tap(tester, _action('Удалить видео', cupertino: cupertino));
        expect(recorder.state, VideoRecordState.idle);
        await _settle(tester, () => !File(preview.video.path).existsSync() && !File(preview.video.thumbPath).existsSync());
        handle.dispose();
        expect(File(preview.video.path).existsSync(), isFalse);
        expect(File(preview.video.thumbPath).existsSync(), isFalse);
      });

      testWidgets('$platform: отправить — заготовка уходит; когда нельзя — кнопка молчит', (tester) async {
        final (recorder, _) = await _recorder();
        addTearDown(recorder.dispose);
        await _record(tester, recorder);
        await tester.runAsync(() async {
          recorder.didChangeAppLifecycleState(AppLifecycleState.paused);
          await _until(() => recorder.state == VideoRecordState.preview);
        });
        _canSend = false;
        await pumpRow(tester, recorder);
        final handle = tester.ensureSemantics();
        await tester.tap(_action('Отправить видео', cupertino: cupertino));
        await tester.pump();
        expect(_sent, isEmpty);
        expect(recorder.state, VideoRecordState.preview);

        _canSend = true;
        // Кнопка снова доступна: строка перерисовывается по рекордеру, а не по флагу.
        await pumpRow(tester, recorder);
        await _tap(tester, _action('Отправить видео', cupertino: cupertino));
        await _settle(tester, () => _sent.isNotEmpty && recorder.state == VideoRecordState.idle);
        handle.dispose();
        expect(_sent.single.shape, models.VideoMessageShape.circle);
        expect(recorder.state, VideoRecordState.idle);
      });
    });

    group('экран записи ($platform)', () {
      /// Кнопка записи с видеорекордером в оверлее: [panelTop] — верх строки
      /// поля ввода (в тесте — 800).
      Future<void> pumpButton(WidgetTester tester, VoiceRecorder recorder) => tester.pumpWidget(
        _app(
          m.Overlay(
            initialEntries: [
              m.OverlayEntry(
                builder: (_) => Align(
                  alignment: Alignment.bottomRight,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: VoiceRecordButton(recorder: recorder, style: _style, cupertino: cupertino, panelTop: () => 800),
                  ),
                ),
              ),
            ],
          ),
          cupertino: cupertino,
          height: 844,
        ),
      );

      Future<(VoiceRecorder, VideoMessageRecorder, FakeVideoCapture)> rig() async {
        final (recorder, capture) = await _recorder();
        final voice = VoiceRecorder(onSend: (_, _, _) async {}, onDenied: (_) async {}, video: recorder);
        return (voice, recorder, capture);
      }

      testWidgets('$platform: камера открывается — заглушка, затем живое превью в форме', (tester) async {
        final camera = FakeVideoCapture(previewChild: _cameraPreview)..startGate = Completer();
        final (recorder, _) = await _recorder(capture: camera);
        final voice = VoiceRecorder(onSend: (_, _, _) async {}, onDenied: (_) async {}, video: recorder);
        addTearDown(() async {
          recorder.dispose();
          voice.dispose();
        });
        _phoneScreen(tester);
        await pumpButton(tester, voice);
        expect(find.byType(VideoRecordSurface), findsNothing);

        await tester.runAsync(() async {
          unawaited(recorder.press());
          await _ms(20);
        });
        await tester.pump();
        expect(find.byType(VideoRecordSurface), findsOneWidget);
        expect(find.byKey(const ValueKey('camera-preview')), findsNothing);
        final Type spinner = cupertino ? c.CupertinoActivityIndicator : m.CircularProgressIndicator;
        expect(find.byType(spinner), findsOneWidget);

        await tester.runAsync(() async {
          camera.startGate!.complete();
          await _ms(20);
        });
        await tester.pump();
        expect(find.byKey(const ValueKey('camera-preview')), findsOneWidget);
        expect(_pathPrint(_previewShape(tester)), _pathPrint(models.VideoMessageShape.circle.path(100)));
        // Кружок у пальца — со значком камеры, плашка «замка» — над кнопкой.
        expect(_fa(FontAwesomeIcons.video, size: 28), findsOneWidget);
        expect(_fa(FontAwesomeIcons.lockOpen), findsOneWidget);
        // Размытие — до строки поля ввода, не весь экран.
        final blur = tester.getRect(find.byType(BackdropFilter));
        expect(blur.top, 0);
        expect(blur.bottom, 800);
      });

      testWidgets('$platform: кнопки камеры и звука режут запись; при обработке — молчат', (tester) async {
        final (voice, recorder, capture) = await rig();
        addTearDown(() async {
          recorder.dispose();
          voice.dispose();
        });
        _phoneScreen(tester);
        await pumpButton(tester, voice);
        final handle = tester.ensureSemantics();
        await tester.runAsync(() async {
          await recorder.press();
          await _ms(200);
        });
        await tester.pump();
        await _tap(tester, _action('Сменить камеру', cupertino: cupertino));
        expect(recorder.front, isFalse);
        await _settle(tester, () => capture.settings.length == 2);
        await _tap(tester, _action('Выключить звук', cupertino: cupertino));
        expect(recorder.mute, isTrue);
        await _settle(tester, () => capture.settings.length == 3);
        await tester.pump();
        expect(capture.settings.map((s) => (s.front, s.mute)), [(true, false), (false, false), (false, true)]);
        // Выключенный звук: кнопка предлагает включить.
        expect(find.bySemanticsLabel('Включить звук'), cupertino ? findsOneWidget : findsNothing);
        expect(find.byTooltip('Включить звук'), cupertino ? findsNothing : findsOneWidget);

        // Отпущенный палец: файл готовится — кнопки не переключают камеру дальше.
        _transcoder.compressGate = Completer();
        final releasing = tester.runAsync(() async {
          unawaited(recorder.release());
          await _until(() => recorder.preparing && _transcoder.compressing);
        });
        await releasing;
        await tester.pump();
        expect(find.text('Обработка видео…'), findsOneWidget);
        expect(find.textContaining('%'), findsOneWidget);
        await _tap(tester, _action('Сменить камеру', cupertino: cupertino));
        expect(capture.settings, hasLength(3), reason: 'при обработке файла камеру не переключают');

        // Обработка закончилась — сообщение ушло со склеенными клипами.
        _transcoder.compressGate!.complete();
        await _settle(tester, () => _sent.isNotEmpty && recorder.state == VideoRecordState.idle);
        handle.dispose();
        expect(_transcoder.compressArgs['join'], [capture.clips[1], capture.clips[2]]);
        expect(_sent.single.shape, models.VideoMessageShape.circle);
        expect(recorder.state, VideoRecordState.idle);
      });

      testWidgets('$platform: меню форм — выбор меняет превью и запоминается', (tester) async {
        final (voice, recorder, _) = await rig();
        addTearDown(() async {
          recorder.dispose();
          voice.dispose();
        });
        _phoneScreen(tester);
        await pumpButton(tester, voice);
        await tester.runAsync(() async {
          await recorder.press();
          await _ms(60);
        });
        await tester.pump();
        final handle = tester.ensureSemantics();
        await _tap(tester, _action('Форма видео', cupertino: cupertino));
        await tester.pumpAndSettle(); // меню открывается анимацией
        for (final name in ['Круг', 'Квадрат', 'Звезда']) {
          expect(find.text(name), findsWidgets);
        }
        await tester.tap(find.text('Звезда'));
        await tester.pumpAndSettle();
        handle.dispose();
        expect(_saved, [models.VideoMessageShape.star]);
        expect(_pathPrint(_previewShape(tester)), _pathPrint(models.VideoMessageShape.star.path(100)));
        await tester.runAsync(() => recorder.cancel());
        await tester.pump();
        expect(find.byType(VideoRecordSurface), findsNothing);
      });

      testWidgets('$platform: короче порога — экран закрывается, над кнопкой подсказка «Удерживайте»', (tester) async {
        final (voice, recorder, _) = await rig();
        addTearDown(() async {
          recorder.dispose();
          voice.dispose();
        });
        _phoneScreen(tester);
        await pumpButton(tester, voice);
        await tester.runAsync(() async {
          await recorder.press();
          await _ms(30);
          await recorder.release();
        });
        await tester.pump();
        expect(find.byType(VideoRecordSurface), findsNothing);
        expect(find.text('Удерживайте, чтобы записать видео'), findsOneWidget);
        expect(_sent, isEmpty);
        // Подсказка гаснет (таймер — настоящий: запись шла в настоящем времени).
        await tester.runAsync(() => _ms(1700));
        await tester.pump();
        expect(find.text('Удерживайте, чтобы записать видео'), findsNothing);
      });

      testWidgets('$platform: каждая форма — превью в ней; узкий экран с крупным шрифтом не ломает экран', (tester) async {
        final (voice, recorder, _) = await rig();
        addTearDown(() async {
          recorder.dispose();
          voice.dispose();
        });
        // Узкий телефон и крупный системный шрифт.
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.4;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpButton(tester, voice);
        await tester.runAsync(() async {
          await recorder.press();
          await _ms(60);
        });
        await tester.pump();
        for (final shape in models.VideoMessageShape.values) {
          recorder.setShape(shape);
          await tester.pump();
          expect(_pathPrint(_previewShape(tester)), _pathPrint(shape.path(100)), reason: 'превью в форме ${shape.name}');
          expect(find.byKey(const ValueKey('camera-preview')), findsOneWidget);
        }
        // Подготовка файла: прогресс и кнопки помещаются (запись — дольше порога).
        await tester.runAsync(() => _ms(200));
        _transcoder.compressGate = Completer();
        await tester.runAsync(() async {
          unawaited(recorder.release());
          await _until(() => recorder.preparing && _transcoder.compressing);
        });
        await tester.pump();
        expect(find.text('Обработка видео…'), findsOneWidget);
        expect(tester.takeException(), isNull);
        _transcoder.compressGate!.complete();
        await _settle(tester, () => _sent.isNotEmpty && recorder.state == VideoRecordState.idle);
      });

      testWidgets('$platform: на «замке» кружок со стрелкой отправляет', (tester) async {
        final (voice, recorder, _) = await rig();
        addTearDown(() async {
          recorder.dispose();
          voice.dispose();
        });
        _phoneScreen(tester);
        await pumpButton(tester, voice);
        await tester.runAsync(() async {
          await recorder.press();
          await _ms(200);
        });
        recorder.move(const Offset(0, -80));
        await tester.pump();
        final arrow = _fa(FontAwesomeIcons.arrowUp, size: 28);
        expect(arrow, findsOneWidget);
        expect(_fa(FontAwesomeIcons.lockOpen), findsNothing, reason: 'на «замке» плашки нет');
        await _tap(tester, arrow);
        await _settle(tester, () => _sent.isNotEmpty && recorder.state == VideoRecordState.idle);
        await tester.pump();
        expect(recorder.state, VideoRecordState.idle);
        expect(find.byType(VideoRecordSurface), findsNothing);
      });
    });
  }
}
