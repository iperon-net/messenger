import 'package:flutter/widgets.dart';

/// Заливка входящих пузырей чата — общая для iOS и Android (см.
/// `ThemesCupertino.chatIncoming` / `ThemesMaterial.chatIncoming`): нейтральная
/// подложка платформы, тонированная долей `primaryContainer` seed-схемы темы.
/// Входящие следуют за цветовой темой, но остаются заметно тише исходящих:
/// подмешивается доля контейнера, а не он целиком, и нейтраль приглушает
/// насыщенность.
///
/// Используется и миниатюрами «Цветовой темы» в «Оформлении» — оттуда вызов
/// идёт без живого контекста, по seed-схеме конкретной темы.
class ChatBubbleColors {
  /// Нейтральная подложка iOS (как было до тонирования): тёмная `#262628`,
  /// светлая — белая. Android берёт `surfaceContainerHigh` своей схемы.
  static Color iosNeutral({required bool dark}) => dark ? const Color(0xFF262628) : const Color(0xFFFFFFFF);

  /// Доля `primaryContainer` в подложке. В светлой теме доля больше: белый
  /// нейтраль и бледный контейнер при равной доле дают почти незаметный сдвиг.
  static double tint({required bool dark}) => dark ? 0.3 : 0.5;

  /// Итоговая заливка входящего пузыря.
  static Color incoming({required Color neutral, required Color primaryContainer, required bool dark}) =>
      Color.lerp(neutral, primaryContainer, tint(dark: dark))!;
}
