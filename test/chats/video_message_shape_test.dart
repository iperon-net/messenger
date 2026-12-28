import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/chats/video_message_shape.dart';
import 'package:messenger/i18n/translations.g.dart';
import 'package:messenger/models.dart';

// План 32 (видео-сообщения), шаг 4: формы — маски поверх одного квадратного
// файла. Контур каждой формы лежит в квадрате (0, 0)–(size, size), формы
// различаются, выбор хранится на устройстве именем значения.
void main() {
  const size = 480.0;
  late Translations t;

  setUpAll(() async => t = await AppLocale.ru.build());

  Offset at(double x, double y) => Offset(x * size, y * size);

  // Границы нарисованного контура. `getBounds()` у кривых захватывает и
  // контрольные точки — вершины звезды лежат за её контуром.
  Rect contourBounds(Path path) {
    var left = double.infinity, top = double.infinity;
    var right = double.negativeInfinity, bottom = double.negativeInfinity;
    for (final metric in path.computeMetrics()) {
      final step = metric.length / 2000;
      for (var d = 0.0; d <= metric.length; d += step) {
        final point = metric.getTangentForOffset(math.min(d, metric.length))!.position;
        left = math.min(left, point.dx);
        top = math.min(top, point.dy);
        right = math.max(right, point.dx);
        bottom = math.max(bottom, point.dy);
      }
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  group('пути форм', () {
    for (final shape in VideoMessageShape.values) {
      test('$shape: контур целиком в квадрате, центр и верх — внутри, угол — снаружи', () {
        final path = shape.path(size);
        final bounds = contourBounds(path);
        expect(bounds.left, greaterThanOrEqualTo(-0.5));
        expect(bounds.top, greaterThanOrEqualTo(-0.5));
        expect(bounds.right, lessThanOrEqualTo(size + 0.5));
        expect(bounds.bottom, lessThanOrEqualTo(size + 0.5));
        expect(bounds.width, greaterThan(size * 0.9));
        expect(path.contains(at(0.5, 0.5)), isTrue, reason: 'центр');
        // Верх: у какашки верхушка — загнутый влево кончик, у сердечка во
        // впадине между дольками пусто — точка берётся внутри дольки.
        final top = switch (shape) {
          VideoMessageShape.poop => at(0.42, 0.07),
          VideoMessageShape.heart => at(0.275, 0.05),
          _ => at(0.5, 0.06),
        };
        expect(path.contains(top), isTrue, reason: 'верх');
        expect(path.contains(at(0.03, 0.03)), isFalse, reason: 'угол');
      });

      test('$shape: одна форма при любом размере, симметричен относительно вертикали', () {
        final unit = contourBounds(shape.path(1));
        for (final side in [160.0, 480.0, 1024.0]) {
          final scaled = contourBounds(shape.path(side));
          expect(scaled.left, closeTo(unit.left * side, 0.05));
          expect(scaled.top, closeTo(unit.top * side, 0.05));
          expect(scaled.right, closeTo(unit.right * side, 0.05));
          expect(scaled.bottom, closeTo(unit.bottom * side, 0.05));
        }
        final path = shape.path(size);
        // Какашка несимметрична намеренно: кончик загнут влево.
        if (shape == VideoMessageShape.poop) return;
        for (final point in [at(0.1, 0.3), at(0.3, 0.12), at(0.45, 0.95), at(0.2, 0.7), at(0.5, 0.2), at(0.02, 0.5)]) {
          expect(path.contains(point), path.contains(Offset(size - point.dx, point.dy)), reason: '$point');
        }
      });
    }

    test('круг и квадрат занимают квадрат целиком, звезда — лучом до верхней стороны', () {
      for (final shape in [VideoMessageShape.circle, VideoMessageShape.roundedSquare]) {
        final path = shape.path(size);
        expect(path.getBounds(), const Rect.fromLTRB(0, 0, size, size));
        expect(contourBounds(path).center.dx, closeTo(size / 2, 0.05));
        expect(contourBounds(path).center.dy, closeTo(size / 2, 0.05));
      }
      final star = contourBounds(VideoMessageShape.star.path(size));
      expect(star.top, closeTo(0, 0.5), reason: 'верхний луч достаёт до стороны, как круг');
      expect(star.center.dx, closeTo(size / 2, 0.5));
      // Нижние лучи уходят вниз под углом: снизу остаётся больше места, чем
      // сверху, — звезда симметрична относительно центра, а не квадрата.
      expect(star.bottom, lessThan(size * 0.95));
    });

    test('формы различаются', () {
      // Каждая пара форм отличается хотя бы на одной из точек: верх у звезды
      // уже, слева у звезды впадина, у квадрата прямая середина стороны —
      // там, где круг уже закончился.
      final points = [at(0.5, 0.06), at(0.08, 0.58), at(0.5, 0.005), at(0.3, 0.5), at(0.76, 0.24), at(0.005, 0.3)];
      for (final a in VideoMessageShape.values) {
        for (final b in VideoMessageShape.values) {
          if (a == b) continue;
          final differ = points.any((point) => a.path(size).contains(point) != b.path(size).contains(point));
          expect(differ, isTrue, reason: '$a и $b совпадают на проверенных точках');
        }
      }
    });

    test('круг и квадрат содержат точку слева между лучами звезды, звезда — нет', () {
      final point = at(0.08, 0.58);
      expect(VideoMessageShape.circle.path(size).contains(point), isTrue);
      expect(VideoMessageShape.roundedSquare.path(size).contains(point), isTrue);
      expect(VideoMessageShape.star.path(size).contains(point), isFalse);
    });

    test('квадрат: середина стороны прямая, там где круг уже закончился', () {
      final square = VideoMessageShape.roundedSquare.path(size);
      final circle = VideoMessageShape.circle.path(size);
      final point = at(0.005, 0.3);
      expect(square.contains(point), isTrue);
      expect(circle.contains(point), isFalse);
      // Радиус скругления — 22 % стороны: точка у самого угла за дугой —
      // снаружи, чуть дальше от угла по дуге — внутри.
      expect(square.contains(at(0.02, 0.08)), isFalse);
      expect(square.contains(at(0.1, 0.15)), isTrue);
    });

    test('звезда: пять лучей до вписанной окружности и пять впадин между ними', () {
      final star = VideoMessageShape.star.path(size);
      final center = Offset(size / 2, size / 2);
      Offset polar(double angle, double fraction) => center + Offset(math.cos(angle), math.sin(angle)) * (size / 2 * fraction);
      for (var i = 0; i < 5; i++) {
        final angle = -math.pi / 2 + i * 2 * math.pi / 5;
        expect(star.contains(polar(angle, 0.95)), isTrue, reason: 'луч $i');
        // Впадина — примерно на половине наружного радиуса.
        expect(star.contains(polar(angle + math.pi / 5, 0.8)), isFalse, reason: 'впадина $i');
        expect(star.contains(polar(angle + math.pi / 5, 0.5)), isTrue, reason: 'внутри звезды у впадины $i');
      }
    });

    test('звезда: концы лучей и впадины скруглены — направление контура меняется плавно', () {
      // У вершины без скругления направление контура меняется скачком — на
      // 127° у конца луча и на 55° у впадины; с дугой поворот размазан по ней.
      var maxTurn = 0.0;
      var length = 0.0;
      for (final metric in VideoMessageShape.star.path(size).computeMetrics()) {
        expect(metric.isClosed, isTrue);
        length += metric.length;
        final step = metric.length / 4000;
        Offset? previous;
        for (var d = 0.0; d <= metric.length + step; d += step) {
          final tangent = metric.getTangentForOffset(math.min(d, metric.length))!.vector;
          if (previous != null) {
            final turn = (math.atan2(tangent.dy, tangent.dx) - math.atan2(previous.dy, previous.dx)).abs();
            maxTurn = math.max(maxTurn, math.min(turn, 2 * math.pi - turn) * 180 / math.pi);
          }
          previous = tangent;
        }
      }
      // Сторона звезды — примерно треть размера: контур из десяти сторон и
      // двадцати дуг заметно длиннее.
      expect(length, greaterThan(size * 3));
      // Шаг обхода — 0,4 px: на шаг приходится меньше градуса.
      expect(maxTurn, lessThan(5));
    });
  });

  group('маска в прямоугольнике', () {
    test('вписывается в меньшую сторону и центрируется', () {
      for (final shape in VideoMessageShape.values) {
        final clipped = contourBounds(videoMessageShapeClip(shape, const Size(200, 100)));
        expect(clipped.center.dx, closeTo(100, 0.05));
        expect(clipped.left, greaterThanOrEqualTo(50));
        expect(clipped.right, lessThanOrEqualTo(150));
        expect(clipped.top, greaterThanOrEqualTo(-0.05));
        expect(clipped.bottom, lessThanOrEqualTo(100.05));
        final own = contourBounds(shape.path(100));
        expect(clipped.width, closeTo(own.width, 0.05));
        expect(clipped.height, closeTo(own.height, 0.05));
        final portrait = contourBounds(videoMessageShapeClip(shape, const Size(120, 300)));
        expect(portrait.center.dx, closeTo(60, 0.05));
        expect(portrait.top, greaterThanOrEqualTo(90));
        expect(portrait.bottom, lessThanOrEqualTo(210));
      }
    });

    test('в квадрате маска занимает его целиком', () {
      expect(videoMessageShapeClip(VideoMessageShape.roundedSquare, const Size(160, 160)).getBounds(), const Rect.fromLTRB(0, 0, 160, 160));
      expect(videoMessageShapeClip(VideoMessageShape.circle, const Size(160, 160)).getBounds(), const Rect.fromLTRB(0, 0, 160, 160));
      expect(contourBounds(videoMessageShapeClip(VideoMessageShape.star, const Size(160, 160))).top, closeTo(0, 0.5));
    });
  });

  test('имена форм — у каждой своё, непустое', () {
    final names = {for (final shape in VideoMessageShape.values) shape: videoMessageShapeName(t, shape)};
    expect(names.values.toSet().length, VideoMessageShape.values.length);
    for (final name in names.values) {
      expect(name, isNotEmpty);
    }
    expect(names[VideoMessageShape.circle], 'Круг');
    expect(names[VideoMessageShape.roundedSquare], 'Квадрат');
    expect(names[VideoMessageShape.star], 'Звезда');
    expect(names[VideoMessageShape.poop], 'Ёлочка, но это не точно');
    expect(names[VideoMessageShape.heart], 'Сердечко');
  });

  test('форма по имени: неизвестное читается кругом', () {
    expect(VideoMessageShape.byName('circle'), VideoMessageShape.circle);
    expect(VideoMessageShape.byName('roundedSquare'), VideoMessageShape.roundedSquare);
    expect(VideoMessageShape.byName('star'), VideoMessageShape.star);
    expect(VideoMessageShape.byName('heart'), VideoMessageShape.heart);
    expect(VideoMessageShape.byName('hexagon'), VideoMessageShape.circle);
    expect(VideoMessageShape.byName(''), VideoMessageShape.circle);
  });
}
