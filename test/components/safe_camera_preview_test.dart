import 'package:camera/camera.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/components/camera/safe_camera_preview.dart';

// Живое превью вызывает `buildPreview()` один раз, пока контроллер жив: плагиновый
// `CameraPreview` делает это на каждой перестройке, а тот бросает
// `CameraException(Disposed CameraController)`, как только контроллер закрыт
// (креш из Crashlytics, 0.0.722–0.0.729). Остановка записи видео-сообщения
// уведомляла слушателей контроллера и закрывала его в одной микро-задаче —
// следующий кадр перестраивал помеченное превью и падал. Здесь тот же порядок
// событий.

/// Контроллер с открытым кадром без платформы: настоящий инициализирует плагин
/// (каналы), а на устройстве контроллер закрывается уже после инициализации.
class _InitializedController extends CameraController {
  _InitializedController()
    : super(const CameraDescription(name: 'test', lensDirection: CameraLensDirection.back, sensorOrientation: 90), ResolutionPreset.low);

  static const _description = CameraDescription(name: 'test', lensDirection: CameraLensDirection.back, sensorOrientation: 90);

  static const _initialized = CameraValue(
    isInitialized: true,
    isRecordingVideo: false,
    isTakingPicture: false,
    isStreamingImages: false,
    isRecordingPaused: false,
    flashMode: FlashMode.off,
    exposureMode: ExposureMode.auto,
    focusMode: FocusMode.auto,
    exposurePointSupported: false,
    focusPointSupported: false,
    previewSize: Size(640, 480),
    deviceOrientation: DeviceOrientation.portraitUp,
    description: _description,
  );

  /// Сколько раз у контроллера спросили превью.
  int built = 0;

  @override
  CameraValue get value => _initialized;

  @override
  Widget buildPreview() {
    built++;
    // Как плагин: текстура камеры.
    return const Texture(textureId: 7);
  }
}

Widget _host(SafeCameraPreview preview) => Directionality(
  textDirection: TextDirection.ltr,
  child: SizedBox(width: 100, height: 100, child: preview),
);

void main() {
  testWidgets('после закрытия контроллера превью перестраивается без buildPreview()', (tester) async {
    final controller = _InitializedController();
    await tester.pumpWidget(_host(SafeCameraPreview(controller)));
    expect(find.byType(Texture), findsOneWidget);
    expect(controller.built, 1);

    // Остановка записи: контроллер уведомил слушателей (конец записи) и в той
    // же микро-задаче закрылся — превью ещё в дереве и помечено перестройкой.
    controller.notifyListeners();
    await controller.dispose();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(Texture), findsOneWidget);
    expect(controller.built, 1);

    // Владелец убрал превью: подписка снимается с уже закрытого контроллера.
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('перестройки при живом контроллере не спрашивают превью заново', (tester) async {
    final controller = _InitializedController();
    await tester.pumpWidget(_host(SafeCameraPreview(controller)));
    controller.notifyListeners();
    await tester.pumpWidget(_host(SafeCameraPreview(controller)));
    await tester.pump();
    expect(controller.built, 1);
    await tester.pumpWidget(const SizedBox());
    await controller.dispose();
  });

  testWidgets('неоткрытый контроллер не рисует превью', (tester) async {
    const description = CameraDescription(name: 'test', lensDirection: CameraLensDirection.back, sensorOrientation: 90);
    final controller = CameraController(description, ResolutionPreset.low);
    await tester.pumpWidget(_host(SafeCameraPreview(controller)));
    expect(find.byType(Texture), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await controller.dispose();
  });
}
