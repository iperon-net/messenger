import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/video_backend.dart';

/// video_player на Windows — media_kit (docs/plans/39-windows-client.md, шаг 9).
void main() {
  test('off Windows the backend is not registered', () {
    // Хост тестов — не Windows: регистрация должна выйти до getIt (Logger в
    // тестах не зарегистрирован) и не трогать VideoPlayerPlatform — иначе на
    // macOS, где тоже работает video_player_avfoundation, его подменил бы libmpv.
    expect(initVideoPlayerBackend, returnsNormally);
  }, skip: Platform.isWindows ? 'на Windows-хосте бэкенд регистрируется по-настоящему' : false);

  test('third_party/media_kit_video stays a Windows-only plugin', () {
    // С ios/macos у опубликованного пакета нет Package.swift, и Flutter
    // возвращает CocoaPods (план 10); с android лишний нативный плагин в
    // мобильной сборке. Поэтому копия в third_party держит только windows.
    final pubspec = File('third_party/media_kit_video/pubspec.yaml').readAsStringSync();
    final plugin = pubspec.substring(pubspec.lastIndexOf('flutter:'));
    final platforms = RegExp(r'^ {6}(\w+):\s*$', multiLine: true).allMatches(plugin).map((m) => m.group(1)).toList();
    expect(platforms, ['windows']);

    // И приложение берёт именно копию, а не пакет с pub.dev.
    final app = File('pubspec.yaml').readAsStringSync();
    expect(app, contains('  media_kit_video:\n    path: third_party/media_kit_video\n'));
  });
}
