import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Пропускает к применению только те смены значения, которые не попадают на
/// переход страницы; отложенные применяются после перехода.
///
/// Так экран информации сообщества меняет навбар над обложкой (план 24).
/// Навбары соседних страниц «склеиваются» через Hero: общий навбар перехода
/// держит ключи навбара страницы и пересобирается при изменении
/// `MediaQuery.padding` (последние кадры анимации клавиатуры). Навбар, ушедший
/// из дерева во время перехода, оставляет мёртвый ключ, и пересборка падает
/// (`_TransitionableNavigationBar.renderBox`). До фикса экран терял навбар
/// посреди перехода: клавиатура уходила, вьюпорт рос, и пружина прокрутки
/// утягивала короткую страницу к началу — за порог, где панели нет.
///
/// Переход — это анимация своего маршрута (`ModalRoute.animation`), страницы
/// над ним (`secondaryAnimation`) или жест «назад» навигатора. Отложенное
/// значение применяется кадром позже конца перехода: в кадре окончания рейс
/// Hero ещё разбирается.
class TransitionGate<T> {
  TransitionGate({required this.apply, T? initial}) : _applied = initial, _value = initial;

  /// Применяет значение к дереву — обычно `setState`.
  final void Function(T value) apply;

  /// Последнее применённое и последнее переданное значения.
  T? _applied;
  T? _value;

  Animation<double>? _animation;
  Animation<double>? _secondary;
  ValueListenable<bool>? _gesture;
  bool _scheduled = false;
  bool _disposed = false;

  /// Из `didChangeDependencies` экрана: находит маршрут и навигатор.
  void bind(BuildContext context) {
    final route = ModalRoute.of(context);
    final animation = route?.animation;
    if (!identical(animation, _animation)) {
      _animation?.removeStatusListener(_onStatus);
      _animation = animation;
      animation?.addStatusListener(_onStatus);
    }
    final secondary = route?.secondaryAnimation;
    if (!identical(secondary, _secondary)) {
      _secondary?.removeStatusListener(_onStatus);
      _secondary = secondary;
      secondary?.addStatusListener(_onStatus);
    }
    final gesture = Navigator.maybeOf(context)?.userGestureInProgressNotifier;
    if (!identical(gesture, _gesture)) {
      _gesture?.removeListener(_onGesture);
      _gesture = gesture;
      gesture?.addListener(_onGesture);
    }
  }

  /// Передаёт новое значение: применяет сразу или, если идёт переход, после
  /// него. Повтор того же значения не применяется.
  void set(T value) {
    if (_disposed || value == _value) return;
    _value = value;
    if (_transitioning) return;
    _applied = value;
    apply(value);
  }

  bool get _transitioning => _isAnimating(_animation) || _isAnimating(_secondary) || (_gesture?.value ?? false);

  static bool _isAnimating(Animation<double>? animation) => animation != null && animation.status.isAnimating;

  void _onStatus(AnimationStatus status) {
    if (!status.isAnimating) _applyLater();
  }

  void _onGesture() {
    if (_gesture?.value != true) _applyLater();
  }

  /// Кадром позже конца перехода. Вне кадра (жест «назад» кончился без
  /// анимации) кадр для колбэка не запланирован — планируем сами.
  void _applyLater() {
    if (_scheduled || _disposed) return;
    _scheduled = true;
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.idle) scheduler.scheduleFrame();
    scheduler.addPostFrameCallback((_) {
      _scheduled = false;
      if (_disposed || _transitioning) return;
      final value = _value;
      if (value != null && value != _applied) {
        _applied = value;
        apply(value);
      }
    });
  }

  /// Из `dispose` экрана: отложенное значение не применяется.
  void dispose() {
    _disposed = true;
    _animation?.removeStatusListener(_onStatus);
    _secondary?.removeStatusListener(_onStatus);
    _gesture?.removeListener(_onGesture);
  }
}
