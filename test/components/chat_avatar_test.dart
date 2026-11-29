import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_boring_avatars/flutter_boring_avatars.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/media_prepare.dart' show avatarThumbhash, thumbhashDecoded;
import 'package:messenger/components/chats/avatar_images.dart';
import 'package:messenger/components/chats/chat_avatar.dart';
import 'package:messenger/components/chats/chat_tile_cupertino.dart' show ChatTileCupertino;
import 'package:messenger/models.dart' as models;

// Аватар с фото, пока файл декодируется: слот не пустеет — под фото всегда
// заглушка, поверх неё — размытое превью; прогретые декоды переживают чистку
// `ImageCache` и возвращаются на возврат из фона
// (план 07-avatar-persistent-storage).
void main() {
  const size = ChatTileCupertino.avatarSize;
  late Directory dir;
  late File photo;
  late Uint8List bytes;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('chat_avatar');
    photo = File('${dir.path}/avatar.png');
    // 300×300: под слот 49 декодируется в 147 px, превью ThumbHash — ≤100 px.
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 300, 300), Paint()..color = const Color(0xFF336699));
    canvas.drawCircle(const Offset(75, 75), 40, Paint()..color = const Color(0xFFFF9900));
    final image = await recorder.endRecording().toImage(300, 300);
    try {
      bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });

  tearDown(() async {
    AvatarImages.instance.clear();
    await dir.delete(recursive: true);
  });

  Widget avatar({String path = '', String thumbhash = ''}) => Directionality(
    textDirection: TextDirection.ltr,
    child: ChatAvatar(
      chat: models.Chat(id: 'a' * 24, type: models.ChatType.private, title: 'A', avatarPath: path, avatarThumbhash: thumbhash),
      accentColor: const Color(0xFF007AFF),
      size: size,
    ),
  );

  /// Нарисовано фото (декодировано под слот: 147 px).
  bool photoShown(WidgetTester tester) =>
      tester.widgetList<RawImage>(find.byType(RawImage)).any((raw) => raw.image != null && raw.image!.width > 120);

  /// Нарисовано размытое превью (≤100 px).
  bool previewShown(WidgetTester tester) =>
      tester.widgetList<RawImage>(find.byType(RawImage)).any((raw) => raw.image != null && raw.image!.width <= 100);

  /// Дождаться конца прогрева: `ImageCache` держит картинку, а `AvatarImages`
  /// получил то же уведомление и запомнил декод.
  Future<void> decoded(WidgetTester tester, ImageCache cache, Object key) async {
    await tester.runAsync(() async {
      for (var i = 0; i < 500 && !cache.statusForKey(key).keepAlive; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await Future<void>.delayed(Duration.zero);
    });
    expect(cache.statusForKey(key).keepAlive, isTrue);
  }

  /// Дать файлу прочитаться и декодироваться (реальный асинхронный декод —
  /// только внутри runAsync), кадр — после.
  Future<void> decode(WidgetTester tester, {required bool Function() until}) async {
    for (var i = 0; i < 200 && !until(); i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(until(), isTrue);
  }

  testWidgets('фото без ThumbHash: пока файл декодируется — заглушка, а не пустое место', (tester) async {
    await tester.runAsync(() async {
      await photo.writeAsBytes(bytes);
      await tester.pumpWidget(avatar(path: photo.path));
    });

    // Первый кадр: файл ещё не прочитан — слот занимает заглушка.
    expect(find.byType(BoringAvatar), findsOneWidget);
    expect(photoShown(tester), isFalse);

    await decode(tester, until: () => photoShown(tester));

    expect(photoShown(tester), isTrue);
  });

  testWidgets('фото с ThumbHash: под превью и фото всегда заглушка, превью — затем фото', (tester) async {
    final thumbhash = (await tester.runAsync(() => avatarThumbhash(bytes)))!;
    expect(thumbhash, isNotEmpty);
    await tester.runAsync(() async {
      await photo.writeAsBytes(bytes);
      await tester.pumpWidget(avatar(path: photo.path, thumbhash: thumbhash));
    });

    // Превью само декодируется асинхронно: в первом кадре его подменяет заглушка.
    expect(find.byType(BoringAvatar), findsOneWidget);
    expect(photoShown(tester), isFalse);

    await decode(tester, until: () => photoShown(tester));

    expect(photoShown(tester), isTrue);
    expect(find.byType(BoringAvatar), findsOneWidget);
  });

  testWidgets('размытое превью рисуется синхронно: файла фото нет — превью уже в первом кадре', (tester) async {
    final thumbhash = (await tester.runAsync(() => avatarThumbhash(bytes)))!;
    await tester.runAsync(() async {
      // Прогрев превью — как AvatarPreviews делает после запуска.
      thumbhashDecoded(thumbhash);
      for (var i = 0; i < 500 && thumbhashDecoded(thumbhash) == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    expect(thumbhashDecoded(thumbhash), isNotNull);

    // Кадр без runAsync: ничего не успеет декодироваться — только готовое.
    await tester.pumpWidget(avatar(path: '${dir.path}/missing.png', thumbhash: thumbhash));

    expect(previewShown(tester), isTrue);
    expect(find.byType(BoringAvatar), findsOneWidget);
  });

  testWidgets('готовый декод переживает чистку ImageCache: фото — в первом кадре нового виджета', (tester) async {
    await tester.runAsync(() async => photo.writeAsBytes(bytes));
    final cache = PaintingBinding.instance.imageCache;
    final key = await ChatAvatar.fileImage(photo.path, size: size)!.obtainKey(const ImageConfiguration());
    // Прогрев (AvatarPreviews) — декод завершён и запомянут.
    await tester.runAsync(() async => AvatarImages.instance.warm(photo.path, size: size));
    await decoded(tester, cache, key);

    // Приложение побывало в фоне: Flutter вычистил кэш картинок по нехватке
    // памяти — прежде строка, созданная после, ждала бы декодирования.
    cache.clear();
    expect(cache.statusForKey(key).keepAlive, isFalse);

    await tester.pumpWidget(avatar(path: photo.path));

    expect(photoShown(tester), isTrue);
  });

  testWidgets('фото декодируется впервые: в первом кадре — заглушка, затем фото', (tester) async {
    await tester.runAsync(() async => photo.writeAsBytes(bytes));

    await tester.runAsync(() => tester.pumpWidget(avatar(path: photo.path)));
    expect(find.byType(BoringAvatar), findsOneWidget);
    expect(photoShown(tester), isFalse);

    await decode(tester, until: () => photoShown(tester));
    expect(photoShown(tester), isTrue);
  });
}
