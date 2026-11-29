import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_boring_avatars/flutter_boring_avatars.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/media_prepare.dart' show avatarThumbhash;
import 'package:messenger/components/chats/chat_avatar.dart';
import 'package:messenger/components/chats/chat_tile_cupertino.dart' show ChatTileCupertino;
import 'package:messenger/models.dart' as models;

// Аватар с фото, пока файл декодируется: пустого слота не бывает — превью
// (ThumbHash) или заглушка; прогретый файл (`ChatAvatar.warm`) попадает в
// первый кадр (план 07-avatar-persistent-storage).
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

  tearDown(() async => dir.delete(recursive: true));

  Widget avatar({String thumbhash = ''}) => Directionality(
    textDirection: TextDirection.ltr,
    child: ChatAvatar(
      chat: models.Chat(id: 'a' * 24, type: models.ChatType.private, title: 'A', avatarPath: photo.path, avatarThumbhash: thumbhash),
      accentColor: const Color(0xFF007AFF),
      size: size,
    ),
  );

  /// Нарисовано фото (декодировано под слот: 147 px), а не превью (≤100 px).
  bool photoShown(WidgetTester tester) =>
      tester.widgetList<RawImage>(find.byType(RawImage)).any((raw) => raw.image != null && raw.image!.width > 120);

  /// Дать файлу прочитаться и декодироваться (реальный асинхронный декод —
  /// только внутри runAsync), кадр — после.
  Future<void> decode(WidgetTester tester, {bool Function()? until}) async {
    for (var i = 0; i < 100; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
      if (until == null || until()) return;
    }
  }

  testWidgets('фото без ThumbHash: пока файл декодируется — заглушка, а не пустое место', (tester) async {
    await tester.runAsync(() async {
      await photo.writeAsBytes(bytes);
      await tester.pumpWidget(avatar());
    });

    // Первый кадр: файл ещё не прочитан.
    expect(find.byType(BoringAvatar), findsOneWidget);
    expect(photoShown(tester), isFalse);

    await decode(tester, until: () => photoShown(tester));

    expect(find.byType(BoringAvatar), findsNothing);
    expect(photoShown(tester), isTrue);
  });

  testWidgets('фото с ThumbHash: заглушки не бывает — превью, затем фото', (tester) async {
    final thumbhash = (await tester.runAsync(() => avatarThumbhash(bytes)))!;
    expect(thumbhash, isNotEmpty);
    await tester.runAsync(() async {
      await photo.writeAsBytes(bytes);
      await tester.pumpWidget(avatar(thumbhash: thumbhash));
    });

    expect(find.byType(BoringAvatar), findsNothing);
    await decode(tester, until: () => photoShown(tester));

    expect(find.byType(BoringAvatar), findsNothing);
    expect(photoShown(tester), isTrue);
  });

  testWidgets('warm: прогретое фото — сразу в первом кадре, без заглушки', (tester) async {
    await tester.runAsync(() async {
      await photo.writeAsBytes(bytes);
      ChatAvatar.warm(photo.path, size: size);
      final key = await ChatAvatar.fileImage(photo.path, size: size)!.obtainKey(const ImageConfiguration());
      for (var i = 0; i < 500 && PaintingBinding.instance.imageCache.statusForKey(key).pending; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(PaintingBinding.instance.imageCache.statusForKey(key).keepAlive, isTrue);
    });

    await tester.pumpWidget(avatar());

    expect(find.byType(BoringAvatar), findsNothing);
    expect(photoShown(tester), isTrue);
  });
}
