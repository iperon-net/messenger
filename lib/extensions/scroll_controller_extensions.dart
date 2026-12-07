import 'package:flutter/widgets.dart';

/// Позиция прокрутки, у которой известна геометрия (высота вьюпорта и
/// содержимого), или `null`.
///
/// `hasClients` этого не гарантирует: список, впервые построенный, когда его
/// маршрут уже под непрозрачным (страница строится — maintainState —, но не
/// раскладывается), позицию получает, а размеров — нет. Чтение `viewportDimension`
/// / `maxScrollExtent` и прокрутка такой позиции падают (null check в release —
/// docs/plans/16-crashlytics-fixes.md).
extension ScrollControllerLaidOut on ScrollController {
  ScrollPosition? get laidOutPosition {
    if (!hasClients) return null;
    final position = this.position;
    return position.haveDimensions ? position : null;
  }
}
