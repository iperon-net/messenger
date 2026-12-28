import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../i18n/translations.g.dart';
import '../models.dart';

/// Формы видео-сообщений (план 32): маска каждой формы и её имя.
///
/// Все формы — маски поверх одного квадратного файла (480×480): путь строится
/// в квадрате со стороной [VideoMessageShapePath.path] `size` от (0, 0) и
/// целиком лежит внутри него. Новая форма — значение [VideoMessageShape]
/// (модель и прото) + ветки в [VideoMessageShapePath.path] и
/// [videoMessageShapeName] + тест пути; рекордер, пузырь и плеер берут путь
/// здесь и о новой форме не знают.
extension VideoMessageShapePath on VideoMessageShape {
  /// Радиус скругления квадрата — доля стороны (0.0.722: 0.22 — углы резче,
  /// чем хотелось бы; 0.3 — плавнее).
  static const double _cornerFraction = 0.3;

  /// Вершина звезды между лучами — доля наружного радиуса.
  static const double _starInnerFraction = 0.5;

  /// Скругление концов лучей и впадин звезды — доля стороны между вершинами.
  static const double _starTipFraction = 0.22;
  static const double _starNotchFraction = 0.3;

  /// Путь маски в квадрате (0, 0)–(size, size).
  Path path(double size) => switch (this) {
    VideoMessageShape.circle => Path()..addOval(Rect.fromLTWH(0, 0, size, size)),
    VideoMessageShape.roundedSquare =>
      Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size, size), Radius.circular(size * _cornerFraction))),
    VideoMessageShape.star => _star(size, _starInnerFraction, _starTipFraction, _starNotchFraction),
    VideoMessageShape.poop => _poop(size),
    VideoMessageShape.heart => _heart(size),
  };
}

/// Пятиконечная звезда лучом вверх: скруглённые концы лучей достают до
/// окружности, вписанной в квадрат (радиус `size / 2`), впадины — на [inner],
/// доле этого радиуса; концы лучей и впадин скруглены дугой длиной [tipRound]
/// и [notchRound] — долями стороны между соседними вершинами.
///
/// Вершины вынесены за эту окружность на глубину скругления, поэтому конец
/// луча касается её изнутри и звезда одного размера с кругом, а не на
/// несколько процентов меньше. За пределы квадрата не выходит ничего: все
/// точки контура — внутри вписанной окружности. Дуга срезает кончик луча и
/// сглаживает внутренний угол впадины — впадина получается дальше от центра,
/// чем [inner].
Path _star(double size, double inner, double tipRound, double notchRound) {
  const tips = 5;
  final radius = size / 2;
  final center = Offset(radius, radius);
  List<Offset> verticesAt(double outer) => [
    for (var i = 0; i < tips * 2; i++)
      center +
          Offset(math.cos(-math.pi / 2 + i * math.pi / tips), math.sin(-math.pi / 2 + i * math.pi / tips)) *
              (i.isEven ? outer : outer * inner),
  ];
  // Конец луча — середина квадратичной дуги с контрольной точкой в вершине —
  // ближе к центру вершины на четверть `tipRound · (P + N − 2V)` (P и N —
  // соседние впадины). Звезда с вершинами на [radius] меньше нужного на эту
  // глубину; масштаб фигуры пропорционален наружному радиусу.
  final base = verticesAt(radius);
  final tip = base[0];
  final cut = tipRound * 0.25 * (base[1] + base[base.length - 1] - tip * 2).distance;
  final vertices = verticesAt(cut < radius ? radius * radius / (radius - cut) : radius);
  final edge = (vertices[1] - vertices[0]).distance;
  final path = Path();
  for (final (i, vertex) in vertices.indexed) {
    final toPrevious = vertices[(i - 1) % vertices.length] - vertex;
    final toNext = vertices[(i + 1) % vertices.length] - vertex;
    final round = edge * (i.isEven ? tipRound : notchRound);
    final from = vertex + toPrevious * (round / toPrevious.distance);
    final to = vertex + toNext * (round / toNext.distance);
    if (i == 0) {
      path.moveTo(from.dx, from.dy);
    } else {
      path.lineTo(from.dx, from.dy);
    }
    path.quadraticBezierTo(vertex.dx, vertex.dy, to.dx, to.dy);
  }
  return path..close();
}

/// 💩: три «слоя» безе, уменьшающиеся кверху, и загнутый влево кончик —
/// силуэт эмодзи. Каждый слой — овал; объединение пересекающихся овалов даёт
/// ступеньки-перетяжки на стыках, как у эмодзи. Кончик — острая дуга из двух
/// квадратичных кривых, хорда между концами спрятана внутри верхнего овала.
Path _poop(double size) {
  Path ellipse(double cx, double cy, double rx, double ry) =>
      Path()..addOval(Rect.fromCenter(center: Offset(cx * size, cy * size), width: rx * 2 * size, height: ry * 2 * size));
  final bottom = ellipse(0.5, 0.72, 0.46, 0.24);
  final middle = ellipse(0.5, 0.47, 0.34, 0.17);
  final top = ellipse(0.5, 0.26, 0.23, 0.13);
  final tip = Path()
    ..moveTo(0.4 * size, 0.22 * size)
    ..quadraticBezierTo(0.33 * size, 0.08 * size, 0.4 * size, 0.02 * size)
    ..quadraticBezierTo(0.48 * size, -0.01 * size, 0.52 * size, 0.12 * size)
    ..quadraticBezierTo(0.54 * size, 0.19 * size, 0.58 * size, 0.24 * size)
    ..close();
  return Path.combine(PathOperation.union, bottom, Path.combine(PathOperation.union, middle, Path.combine(PathOperation.union, top, tip)));
}

/// ❤: две дольки сверху, впадина между ними и остриё снизу — силуэт эмодзи.
/// Контур — три кубические кривые слева, правая половина — их зеркало:
/// координаты правой половины получены отражением `x → size − x`, поэтому
/// фигура симметрична относительно вертикали. Дольки достают до верхней и
/// боковых сторон квадрата, остриё — до нижней, как круг и звезда.
Path _heart(double size) => Path()
  // От острия по левому боку наверх, к левой дольке и во впадину.
  ..moveTo(0.5 * size, 1.0 * size)
  ..cubicTo(0.20 * size, 0.60 * size, 0.0 * size, 0.51 * size, 0.0 * size, 0.30 * size)
  ..cubicTo(0.0 * size, 0.13 * size, 0.12 * size, 0.0 * size, 0.275 * size, 0.0 * size)
  ..cubicTo(0.36 * size, 0.0 * size, 0.445 * size, 0.045 * size, 0.5 * size, 0.115 * size)
  // Правая половина — зеркало левой, вниз к острию.
  ..cubicTo(0.555 * size, 0.045 * size, 0.64 * size, 0.0 * size, 0.725 * size, 0.0 * size)
  ..cubicTo(0.88 * size, 0.0 * size, 1.0 * size, 0.13 * size, 1.0 * size, 0.30 * size)
  ..cubicTo(1.0 * size, 0.51 * size, 0.80 * size, 0.60 * size, 0.5 * size, 1.0 * size)
  ..close();

/// Путь маски [shape], вписанной в меньшую сторону прямоугольника [size] и
/// центрированной в нём: файл видео-сообщения квадратный, в квадратном
/// [size] маска занимает его целиком.
Path videoMessageShapeClip(VideoMessageShape shape, Size size) {
  final side = math.min(size.width, size.height);
  return shape.path(side).shift(Offset((size.width - side) / 2, (size.height - side) / 2));
}

/// Имя формы — в меню форм на экране записи.
String videoMessageShapeName(Translations t, VideoMessageShape shape) => switch (shape) {
  VideoMessageShape.circle => t.screenChats.videoMessageShape.circle,
  VideoMessageShape.roundedSquare => t.screenChats.videoMessageShape.roundedSquare,
  VideoMessageShape.star => t.screenChats.videoMessageShape.star,
  VideoMessageShape.poop => t.screenChats.videoMessageShape.poop,
  VideoMessageShape.heart => t.screenChats.videoMessageShape.heart,
};

/// Накладывает маску формы [shape] на [child] — кадр видео-сообщения.
class VideoMessageShapeClip extends StatelessWidget {
  final VideoMessageShape shape;
  final Widget child;

  const VideoMessageShapeClip({super.key, required this.shape, required this.child});

  @override
  Widget build(BuildContext context) => ClipPath(clipper: _VideoMessageClipper(shape), clipBehavior: Clip.antiAlias, child: child);
}

class _VideoMessageClipper extends CustomClipper<Path> {
  final VideoMessageShape shape;

  const _VideoMessageClipper(this.shape);

  @override
  Path getClip(Size size) => videoMessageShapeClip(shape, size);

  @override
  bool shouldReclip(_VideoMessageClipper oldClipper) => oldClipper.shape != shape;
}
