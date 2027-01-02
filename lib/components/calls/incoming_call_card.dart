import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../calls.dart';
import '../../cubit.dart';
import '../../di.dart';
import '../../i18n/translations.g.dart';
import 'call_gate.dart';
import 'call_ringtone.dart';
import 'call_view.dart';

/// Карточка входящего звонка на десктопе (docs/plans/44-desktop-incoming-call-card.md).
///
/// Слой в корневом `Stack` приложения (`app_material.dart`, рядом с
/// `InAppNoticeHost`): над всеми маршрутами и диалогами, под код-паролем. Пока
/// звонок в статусе `incoming`, в правом верхнем углу — карточка: аватар, имя,
/// «Входящий звонок» / «Входящий видеозвонок», «Отклонить» и «Принять» (в [Calls]
/// через [CallCubit]; приняв, `CallGate` открывает обычный `/call`). Чаты
/// остаются видны — окно больше не заменяется экраном звонилки.
///
/// ✕ сворачивает карточку в полоску [CallReturnBanner] сверху: тап возвращает её,
/// рингтон ([CallRingtone]) играет до конца дозвона. Ушли из `incoming` (приняли,
/// отклонили, ответили на другом устройстве, звонящий снял) — всё убирается;
/// новый звонок снова показывает карточку.
class IncomingCallCard extends StatefulWidget {
  const IncomingCallCard({super.key});

  @override
  State<IncomingCallCard> createState() => _IncomingCallCardState();
}

class _IncomingCallCardState extends State<IncomingCallCard> {
  // Отступы карточки от верхнего и правого края окна.
  static const double _top = 12;
  static const double _right = 12;
  static const double _width = 336;

  final _calls = getIt.get<Calls>();
  final _ringtone = CallRingtone();
  StreamSubscription<CallSnapshot>? _sub;

  /// Звонок, который сейчас звонит (`incoming`); `null` — входящего нет.
  CallSnapshot? _ringing;

  /// callId звонка, карточку которого свернули (✕). Другой звонок снова
  /// показывается карточкой.
  String? _collapsed;

  static CallSnapshot? _ringingOf(CallSnapshot snapshot) => snapshot.status == CallStatus.incoming ? snapshot : null;

  @override
  void initState() {
    super.initState();
    _ringing = _ringingOf(_calls.snapshot);
    if (_ringing != null) unawaited(_ringtone.start());
    _sub = _calls.snapshots.listen(_onSnapshot);
  }

  void _onSnapshot(CallSnapshot snapshot) {
    final ringing = _ringingOf(snapshot);
    // Входящего нет и не было (снимки активного разговора — дорожки, mute):
    // слой скрыт, перестраивать нечего.
    if (ringing == null && _ringing == null) return;
    if (ringing == null) _collapsed = null;
    // Рингтон — по переходу в `incoming` и из него: лишние снимки живущего
    // звонка (смена дорожек, mute) рингтон не перезапускают.
    if (_ringing == null && ringing != null) {
      unawaited(_ringtone.start());
    } else if (_ringing != null && ringing == null) {
      unawaited(_ringtone.stop());
    }
    setState(() => _ringing = ringing);
  }

  @override
  void dispose() {
    _sub?.cancel();
    unawaited(_ringtone.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ringing = _ringing;
    if (ringing == null) return const SizedBox.shrink();
    return BlocProvider<CallCubit>(
      // Кубит живёт весь звонок, включая свёрнутую карточку: имя и аватар не
      // разрешаются заново на возврате. Другой звонок — новый кубит.
      key: ValueKey(ringing.callId),
      create: (_) => CallCubit()..initialization(),
      child: BlocBuilder<CallCubit, CallState>(
        builder: (context, state) {
          // Пустые области этого слоя прозрачны для указателя: Stack без
          // hitTestSelf пропускает клики к чатам под ним.
          return Stack(
            fit: StackFit.expand,
            children: [
              if (_collapsed == ringing.callId)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: CallReturnBanner(
                    snapshot: ringing,
                    // Полоска — та же подпись, что на карточке: групповой звонок
                    // остаётся групповым и свёрнутым; в 1-на-1 добавляем имя.
                    status: state.group || state.displayName.isEmpty
                        ? _incomingSubtitle(context, state)
                        : '${_incomingSubtitle(context, state)}: ${state.displayName}',
                    onTap: () => setState(() => _collapsed = null),
                  ),
                )
              else
                Positioned(
                  top: _top,
                  right: _right,
                  width: _width,
                  // Выезд сверху, как у баннера о новом сообщении (InAppNoticeHost).
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) => Opacity(
                      opacity: value,
                      child: Transform.translate(offset: Offset(0, -16 * (1 - value)), child: child),
                    ),
                    child: _CardOverlay(
                      _CardBody(
                        state: state,
                        onAccept: context.read<CallCubit>().accept,
                        onReject: context.read<CallCubit>().reject,
                        onCollapse: () => setState(() => _collapsed = ringing.callId),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Локальный [Overlay] для карточки. Она лежит в `builder` приложения — выше
/// навигатора, где своего `Overlay` нет, а подсказка (tooltip) кнопки ✕ без
/// него падает (в debug — assertion при сборке). `Clip.none` — подсказка выходит
/// за пределы карточки. Запись одна, по карточке и определяет размер `Overlay`
/// (`canSizeOverlay`: позиционируется только по верху, высота не задана);
/// содержимое обновляется через [OverlayEntry.markNeedsBuild], дерево карточки
/// не пересоздаётся.
class _CardOverlay extends StatefulWidget {
  final Widget child;

  const _CardOverlay(this.child);

  @override
  State<_CardOverlay> createState() => _CardOverlayState();
}

class _CardOverlayState extends State<_CardOverlay> {
  late final _entry = OverlayEntry(builder: (_) => widget.child, canSizeOverlay: true);

  @override
  void didUpdateWidget(_CardOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    _entry.markNeedsBuild();
  }

  // Запись не dispose'им: она должна быть сначала убрана из Overlay, а уходит
  // они вместе — запись живёт ровно столько же, сколько этот Overlay.
  @override
  Widget build(BuildContext context) => Overlay(clipBehavior: Clip.none, initialEntries: [_entry]);
}

/// Подпись входящего звонка — общая для карточки и полоски свёрнутого:
/// групповой — «Групповой звонок: кто в нём» (как на экране звонка), иначе
/// «Входящий звонок» / «Входящий видеозвонок».
String _incomingSubtitle(BuildContext context, CallState state) {
  final t = context.t.screenCall;
  if (state.group) {
    final names = [for (final participant in state.participants) participant.name].where((name) => name.isNotEmpty).join(', ');
    return names.isEmpty ? t.groupInvite : '${t.groupInvite}: $names';
  }
  return state.video ? t.incomingVideo : t.incomingAudio;
}

/// Сама карточка: аватар, имя, подпись, кнопки «Отклонить» / «Принять» и ✕
/// (свернуть). Оформление — как у баннера о новом сообщении
/// (`InAppNoticeMaterial`): приподнятая карточка по теме приложения.
class _CardBody extends StatelessWidget {
  final CallState state;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onCollapse;

  const _CardBody({required this.state, required this.onAccept, required this.onReject, required this.onCollapse});

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenCall;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Имя построчно из профиля (кэш/стрим, см. CallCubit); пока не разрешено —
    // нейтральный фолбэк одной строкой, как на экране звонка.
    final nameLines = state.nameLines.isNotEmpty ? state.nameLines : [t.title];
    final subtitle = _incomingSubtitle(context, state);

    return Material(
      elevation: 6,
      color: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: callPeerAvatar(context, state, size: 48, placeholder: scheme.surfaceContainerHighest),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final line in nameLines)
                          Text(
                            line,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(color: scheme.onSurface),
                          ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: t.collapseCard,
                  onPressed: onCollapse,
                  icon: const HugeIcon(icon: HugeIcons.strokeRoundedCancel01, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onReject,
                    style: _buttonStyle(CallView.declineColor),
                    icon: const HugeIcon(icon: HugeIcons.strokeRoundedCallEnd03, size: 18, color: CallView.onCallAccent),
                    label: Text(t.decline, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onAccept,
                    style: _buttonStyle(CallView.acceptColor),
                    icon: const HugeIcon(icon: HugeIcons.strokeRoundedCall02, size: 18, color: CallView.onCallAccent),
                    label: Text(t.accept, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Кнопки — тех же красного/зелёного, что на экране звонка: «Отклонить» и
  // «Принять» узнаются без чтения. Цвет на заливке задан явно: тёмная тема
  // иначе сделала бы подпись тёмной на красном/зелёном.
  static ButtonStyle _buttonStyle(Color background) => FilledButton.styleFrom(
    backgroundColor: background,
    foregroundColor: CallView.onCallAccent,
    minimumSize: const Size(0, 40),
    padding: const EdgeInsets.symmetric(horizontal: 10),
  );
}
