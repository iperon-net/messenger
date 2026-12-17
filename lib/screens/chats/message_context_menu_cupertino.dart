import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../../components/chats/message_double_tap.dart';
import '../../components/chats/quotable_text.dart';
import '../../components/chats/row_context_menu_cupertino.dart';

/// Пузырь сообщения с `CupertinoContextMenu`. Превью открытого меню —
/// тот же пузырь той же ширины, что в ленте (ширину запоминаем при раскладке),
/// ужатый под выданный меню прямоугольник. Длинное сообщение прокручивается в
/// доступной по высоте области: любой фрагмент можно выделить и процитировать,
/// а действия остаются на экране.
///
/// Пакет поднимает копию пузыря в корневой overlay и ведёт её к открытому меню
/// в прямоугольнике «пузырь × 1,02–1,15 вокруг центра» — без ограничения по
/// экрану: сообщение выше окна ленты на нажатии закрывало весь экран вместе с
/// навбаром и зоной статус-бара, а превью в переходе растягивалось на него же.
/// Поэтому копия в overlay обрезается по окну ленты, а превью сообщения выше
/// окна в переходе маршрута сразу рисуется там, где встанет в открытом меню.
class MessageContextMenuCupertino extends StatefulWidget {
  final List<Widget> actions;
  final Widget bubble;
  final Widget Function(double maxWidth) preview;
  final GlobalKey<QuotableTextState>? selectionKey;

  const MessageContextMenuCupertino({super.key, required this.actions, required this.bubble, required this.preview, this.selectionKey});

  @override
  State<MessageContextMenuCupertino> createState() => MessageContextMenuCupertinoCupertinoState();
}

class MessageContextMenuCupertinoCupertinoState extends State<MessageContextMenuCupertino> {
  /// Размер пузыря в ленте (в покое): по нему — раскладка «приподнятого»
  /// пузыря и превью меню.
  Size? _size;

  /// Анимация «нажатия» меню (до открытия — его `AnimationController`).
  AnimationController? _press;

  /// Пузырь и окно ленты (глобальные координаты) на момент нажатия.
  Rect? _bubbleRect;
  Rect? _viewportRect;

  /// Пузырь выше окна ленты: пакет вёл бы превью к прямоугольнику выше экрана.
  bool _oversized = false;

  /// Копия к концу нажатия и превью в открытом меню (глобальные координаты):
  /// между ними пакет ведёт прямоугольник при открытии маршрута.
  Rect? _decoyRect;
  Rect? _finalRect;

  /// Начало нажатия — замеры прошлого не нужны. Ленту пакет перестраивает и
  /// посреди цикла меню (при открытии и закрытии маршрута меняется «текущесть»
  /// маршрута под ним), причём уже с контроллером на нуле — как перед новым
  /// нажатием; по rebuild'ам ленты одно от другого не отличить. Статус
  /// первого нажатия пакет шлёт до того, как билдер получит контроллер и
  /// повесит этот слушатель, — тогда замеры сбрасывает сам билдер.
  ///
  /// Отпустили, не дождавшись меню (обычный тап, первый из двойного), —
  /// сразу на место. Меню на касании прячет пузырь в ленте и поднимает его
  /// копию в оверлей, а на отпускании плавно откатывает: пузырь мигал бы на
  /// каждом тапе (и на двойном — до реакции).
  void _onPressStatus(AnimationStatus status) {
    if (status == AnimationStatus.forward) _bubbleRect = _decoyRect = _finalRect = null;
    if (status == AnimationStatus.reverse) _press?.reset();
  }

  /// Двойной тап (реакция), а «нажатие» уже началось — тоже на место.
  void _cancelPress() {
    if (_press case final press? when press.value > 0 && press.value < CupertinoContextMenu.animationOpensAt) {
      press.reset();
    }
  }

  /// Прямоугольники на момент нажатия: пузырь — по его репортёру размера в
  /// ленте, окно — по ближайшему viewport'у прокрутки (лента обрезает им
  /// пузырь; навбар и поле ввода в него не входят).
  Rect? _measureBubble() {
    _viewportRect = null;
    _oversized = false;
    final reporter = _feedReporter(context.findRenderObject());
    if (reporter == null || !reporter.hasSize) return null;
    for (RenderObject? node = reporter; node != null; node = node.parent) {
      if (node is RenderBox && node is RenderAbstractViewport) {
        _viewportRect = node.localToGlobal(Offset.zero) & node.size;
        break;
      }
    }
    final bubble = reporter.localToGlobal(Offset.zero) & reporter.size;
    final viewport = _viewportRect;
    if (viewport == null) return bubble;
    // Ленты с меню стоят в `SafeArea` — их окно и так начинается под навбаром.
    // Запас для ленты, заходящей под панель: не выше нижней кромки верхнего
    // безопасного отступа — иначе копия закрывает панель и зону статус-бара.
    final window = Rect.fromLTRB(viewport.left, math.max(viewport.top, MediaQuery.paddingOf(context).top), viewport.right, viewport.bottom);
    _viewportRect = window;
    _oversized = bubble.height > window.height;
    return bubble;
  }

  /// Открытое меню раскладывает превью на конечном месте — в том числе кадровым
  /// прогоном пакета вне экрана, до анимации. Запоминаем его глобальное
  /// положение после раскладки (во время неё предки ещё могут сдвигаться).
  void _rememberFinalRect(BuildContext context) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      _finalRect = box.localToGlobal(Offset.zero) & box.size;
    }, debugLabel: 'messageContextMenuFinalRect');
  }

  /// Прямоугольник, который пакет выдаёт превью в переходе маршрута: от копии
  /// (при закрытии — от пузыря) к месту в открытом меню, по кривой пакета.
  Rect _routeRect(Animation<double> animation) {
    final reverse = animation.status == AnimationStatus.reverse;
    final from = reverse ? _bubbleRect : _decoyRect;
    final to = _finalRect;
    if (from == null || to == null) return to ?? from ?? Rect.zero;
    final opensAt = CupertinoContextMenu.animationOpensAt;
    final t = (animation.value - opensAt) / (1 - opensAt);
    return Rect.lerp(from, to, (reverse ? Curves.easeInBack : Curves.easeOutBack).transform(t))!;
  }

  @override
  Widget build(BuildContext context) {
    // Без действий — просто пузырь: иначе открытый маршрут падает на
    // `actions.first` (assert пакета вырезается в release; краш 0.0.658).
    if (widget.actions.isEmpty) return widget.bubble;
    return RowMenuAnchorCupertino(
      actions: widget.actions,
      builder: (context, animation) {
        // С контроллером билдер зовётся для ленты и копии в overlay, с
        // анимацией маршрута — для открывшегося меню.
        final press = animation is AnimationController;
        if (press && !identical(animation, _press)) {
          // Другой контроллер — пакет пересоздал своё состояние после того,
          // как у пузыря пропадали действия: замеры того цикла не нужны.
          _bubbleRect = _decoyRect = _finalRect = null;
          _press = animation..addStatusListener(_onPressStatus);
        }
        final size = _size;
        if (press || size == null) {
          final pressed = animation.value > 0;
          return _SizeReporter(
            onSize: (value) {
              if (!pressed) _size = value;
            },
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Копия в оверлее — в точном прямоугольнике меню; в ленте ширина
                // свободная — там как в покое.
                final decoy = size != null && constraints.hasTightWidth && size.width > 0;
                // Замеры — в начале нажатия (`_onPressStatus`), здесь — первый
                // кадр копии нового нажатия.
                if (decoy && _bubbleRect == null) _bubbleRect = _measureBubble();
                final bubble = decoy ? _bubbleRect : null;
                // Прямоугольник пакета — пузырь, растянутый вокруг своего центра.
                final decoyRect = bubble == null
                    ? null
                    : (bubble.center - Offset(constraints.maxWidth, constraints.maxHeight) / 2) & constraints.biggest;
                if (decoyRect != null) _decoyRect = decoyRect;
                // «Нажатие»: меню растягивает прямоугольник пузыря (×1,02–1,15 вокруг
                // центра) и раскладывает его заново — длинный текст переносился бы
                // по-другому и «ездил». Поэтому раскладка — по прежней ширине, а
                // растягивается картинка (Transform) и заполняет прямоугольник
                // пакета. Дерево одно и то же в покое и при нажатии — состояние
                // пузыря (двойной тап) не пересоздаётся. Размер — только в покое:
                // растянутый исказил бы и ширину превью меню.
                //
                // Высота копии не ограничена: пока меню закрывается, пузырь зажат
                // в прежний прямоугольник — если за это время он вырос (поставили
                // реакцию из меню — добавилась строка реакций), иначе «RenderFlex
                // overflowed». В ленте (ширина свободная) — как в покое.
                //
                // Копия обрезается по окну ленты: иначе пузырь у навбара заходит на
                // него, а сообщение выше окна ленты закрывает весь экран вместе с
                // навбаром и зоной статус-бара.
                final viewport = decoy ? _viewportRect : null;
                final clip = decoyRect == null || viewport == null
                    ? null
                    : viewport.shift(-decoyRect.topLeft).intersect(Offset.zero & constraints.biggest);
                return ClipRect(
                  clipper: clip == null ? null : _RectClipper(clip),
                  child: Transform.scale(
                    scale: decoy ? constraints.maxWidth / size.width : 1,
                    alignment: Alignment.center,
                    child: OverflowBox(
                      minWidth: decoy ? size.width : null,
                      maxWidth: decoy ? size.width : null,
                      minHeight: 0,
                      maxHeight: double.infinity,
                      alignment: Alignment.center,
                      fit: OverflowBoxFit.deferToChild,
                      child: MessageMenuPress(cancel: _cancelPress, child: widget.bubble),
                    ),
                  ),
                );
              },
            ),
          );
        }
        // Без FittedBox: масштабирование превью ломает геометрию overlay —
        // маркеры выделения прыгают относительно текста. Длинное сообщение
        // прокручивается, поэтому доступен текст за пределами видимой области.
        final maxPreviewHeight = _maxPreviewHeight(context, widget.actions.length);
        return LayoutBuilder(
          builder: (context, constraints) {
            final preview = SingleChildScrollView(child: widget.preview(size.width));
            final selectionKey = widget.selectionKey;
            final box = SizedBox(
              width: size.width,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxPreviewHeight),
                child: selectionKey == null ? preview : QuotableScrollGuard(quoteKey: selectionKey, child: preview),
              ),
            );
            // Открытое меню (свободные ограничения).
            if (!constraints.hasTightHeight) {
              _rememberFinalRect(context);
              return box;
            }
            // Переход маршрута: обычный пузырь пакет сам ведёт от копии к превью.
            // Огромный стартует из прямоугольника выше экрана (и на отскоке кривой
            // сжимается почти в ноль) — превью держим на конечном месте, выходя за
            // выданный прямоугольник.
            final to = _finalRect;
            if (!_oversized || to == null) return box;
            return Transform.translate(
              offset: to.topLeft - _routeRect(animation).topLeft,
              child: OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: 0,
                maxWidth: double.infinity,
                minHeight: 0,
                maxHeight: maxPreviewHeight,
                child: box,
              ),
            );
          },
        );
      },
    );
  }
}

/// Репортёр размера пузыря в ленте (копия в overlay — вне этого поддерева).
_RenderSizeReporter? _feedReporter(RenderObject? root) {
  if (root is _RenderSizeReporter) return root;
  _RenderSizeReporter? found;
  root?.visitChildren((child) => found ??= _feedReporter(child));
  return found;
}

/// Фиксированный прямоугольник обрезки (локальные координаты).
class _RectClipper extends CustomClipper<Rect> {
  const _RectClipper(this.rect);

  final Rect rect;

  @override
  Rect getClip(Size size) => rect;

  @override
  bool shouldReclip(_RectClipper oldClipper) => oldClipper.rect != rect;
}

/// Высота экрана без безопасных зон, отступов меню (сверху, между превью и
/// действиями, снизу — по 20) и самих действий. У действий минимум 43, но с
/// увеличенным системным текстом они выше — резервируем высоту с тем же
/// масштабом, иначе меню и превью вместе не помещаются на экране.
double _maxPreviewHeight(BuildContext context, int actions) {
  final media = MediaQuery.of(context);
  final actionScale = media.textScaler.scale(16) / 16;
  return math.max(120.0, media.size.height - media.padding.vertical - 3 * 20 - actions * 44 * actionScale);
}

/// Сообщает размер ребёнка после каждой раскладки (без GlobalKey: превью
/// меню строится одновременно в ленте и в оверлее).
class _SizeReporter extends SingleChildRenderObjectWidget {
  final ValueChanged<Size> onSize;

  const _SizeReporter({required this.onSize, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSizeReporter(onSize);

  @override
  void updateRenderObject(BuildContext context, _RenderSizeReporter renderObject) => renderObject.onSize = onSize;
}

class _RenderSizeReporter extends RenderProxyBox {
  ValueChanged<Size> onSize;

  _RenderSizeReporter(this.onSize);

  @override
  void performLayout() {
    super.performLayout();
    onSize(size);
  }
}
