import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../components.dart';
import '../../constants.dart';
import '../../cubit.dart';
import '../../di.dart';
import '../../extensions.dart';
import '../../i18n/translations.g.dart';
import '../../protobuf.dart';
import '../../repositories.dart';
import '../../settings.dart';
import '../../split_layout.dart';
import '../../themes.dart';
import '../../tickets/ticket_files.dart';
import 'settings_tickets_common.dart';

/// Секция «Обратная связь» в настройках (iOS): «Служба поддержки» с бейджем
/// непрочитанных ответов. Скрыта, когда обращения выключены на сервере.
/// Отдельной плитки «Экспорт логов» нет: журнал уходит вместе с обращением
/// (чекбокс в форме), экспорт для разработки — на экране разработчика.
class SettingsTicketsSectionCupertino extends StatelessWidget {
  const SettingsTicketsSectionCupertino({super.key, required this.unread});

  final int unread;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: getIt.get<Settings>(),
    builder: (context, _) {
      if (getIt.get<Settings>().ticketsDisabled) return const SizedBox.shrink();
      final background = ThemesCupertino.groupedBackground.resolveFrom(context);
      final card = ThemesCupertino.groupedCard.resolveFrom(context);
      return CupertinoListSection.insetGrouped(
        backgroundColor: background,
        decoration: BoxDecoration(color: card, borderRadius: const BorderRadius.all(Radius.circular(10))),
        children: [
          CupertinoListTileIcon(
            title: Text(context.t.screenSettings.ticketsMy),
            color: const Color(0xFF5856D6),
            icon: FontAwesomeIcons.headset,
            onTab: () async => context.go('/settings/tickets'),
            backgroundColor: splitSelectedBackground(context, 'tickets', base: card),
            additionalInfo: unread > 0 ? TicketCountBadgeCupertino(count: unread) : null,
            isTrailing: true,
          ),
        ],
      );
    },
  );
}

/// Бейдж счётчика на плитке настроек: красный круг с числом непрочитанных.
/// Заливка — системный красный, не акцент, поэтому цифра всегда белая (как
/// `onError` у Material-версии); `onAccent` в тёмной теме дал бы тёмную цифру.
class TicketCountBadgeCupertino extends StatelessWidget {
  const TicketCountBadgeCupertino({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 20),
    height: 20,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    alignment: Alignment.center,
    decoration: BoxDecoration(color: CupertinoColors.systemRed.resolveFrom(context), borderRadius: BorderRadius.circular(10)),
    child: Text(
      count > 99 ? '99+' : count.toString(),
      style: TextStyle(fontSize: AppFontSizes.badge, fontWeight: FontWeight.w600, color: CupertinoColors.white),
    ),
  );
}

/// Плашка статуса обращения: цвет по [ticketStatusTone].
class TicketStatusPillCupertino extends StatelessWidget {
  const TicketStatusPillCupertino({super.key, required this.status});

  final Ticket_Status status;

  @override
  Widget build(BuildContext context) {
    final (color, foreground) = switch (ticketStatusTone(status)) {
      TicketStatusTone.accent => (CupertinoTheme.of(context).primaryColor, ThemesCupertino.navActionColor(context)),
      TicketStatusTone.warning => (CupertinoColors.systemOrange.resolveFrom(context), CupertinoColors.systemOrange.resolveFrom(context)),
      TicketStatusTone.success => (CupertinoColors.systemGreen.resolveFrom(context), CupertinoColors.systemGreen.resolveFrom(context)),
      TicketStatusTone.neutral => (CupertinoColors.systemGrey.resolveFrom(context), CupertinoColors.secondaryLabel.resolveFrom(context)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(8)),
      child: Text(
        ticketStatusText(context.t, status),
        style: TextStyle(fontSize: AppFontSizes.badge, fontWeight: FontWeight.w600, color: foreground),
      ),
    );
  }
}

/// Значок типа обращения в цветном круге (жук / лампочка / знак вопроса) —
/// круглый, как аватары в списках чатов (приёмка 2026-12-04).
class TicketCategoryIconCupertino extends StatelessWidget {
  const TicketCategoryIconCupertino({super.key, required this.category});

  final Ticket_Category category;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = ticketCategoryStyle(category);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      // Круг фиксированного насыщенного цвета (не акцент) — значок белый, как
      // у Material-версии; `onAccent` в тёмной теме сделал бы его тёмным.
      child: Center(child: FaIcon(icon, size: 16, color: CupertinoColors.white)),
    );
  }
}

/// «Мои обращения» (iOS): список из кэша, при открытии — свежий с сервера
/// (pull-to-refresh); тап — карточка, «+» — новое обращение.
class SettingsTicketsCupertino extends StatelessWidget {
  const SettingsTicketsCupertino({super.key});

  /// Поля уже стандартных (20 / 20+14): список обращений во всю ширину экрана.
  static const _sectionMargin = EdgeInsets.fromLTRB(12, 0, 12, 10);
  static const _tilePadding = EdgeInsetsDirectional.only(start: 14, end: 12, top: 10, bottom: 10);

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenTickets;
    return BlocBuilder<TicketsCubit, TicketsState>(
      builder: (context, state) => CupertinoPageScaffold(
        backgroundColor: ThemesCupertino.groupedBackground,
        navigationBar: AppCupertinoNavigationBar(
          child: CupertinoNavigationBar(
            automaticallyImplyLeading: !context.isSplitPaneRoot,
            previousPageTitle: '',
            automaticBackgroundVisibility: false,
            backgroundColor: ThemesCupertino.groupedBackground,
            middle: Text(t.title),
            trailing: NavBarButtonCupertino(
              NavBarAction.add,
              label: t.newTicket,
              onPressed: () => context.push('/settings/tickets/create'),
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: state.status != Status.success
              ? const Center(child: CupertinoActivityIndicator())
              : CustomScrollView(
                  slivers: [
                    // Pull-to-refresh: свежий список с сервера.
                    CupertinoSliverRefreshControl(onRefresh: () => context.read<TicketsCubit>().refresh()),
                    if (state.items.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: ticketEmptyStateCupertino(
                          context,
                          failed: state.failed && !state.refreshing,
                          onRetry: () => context.read<TicketsCubit>().refresh(),
                          onNew: () => context.push('/settings/tickets/create'),
                        ),
                      )
                    else ...[
                      // Не удалось обновить, а кэш не пуст: список остаётся,
                      // сверху — заметка (тап — повтор).
                      if (state.failed && !state.refreshing)
                        SliverToBoxAdapter(child: TicketStaleNoticeCupertino(onRetry: () => context.read<TicketsCubit>().refresh())),
                      SliverToBoxAdapter(
                        child: CupertinoListSection.insetGrouped(
                          margin: _sectionMargin,
                          backgroundColor: ThemesCupertino.groupedBackground.resolveFrom(context),
                          decoration: BoxDecoration(
                            color: ThemesCupertino.groupedCard.resolveFrom(context),
                            borderRadius: const BorderRadius.all(Radius.circular(10)),
                          ),
                          children: [
                            for (final item in state.items)
                              _ticketRow(context, item, unread: state.unread.contains(TicketsRepository.idHex(item.id))),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  /// Строка обращения: тип значком-кругом, тема, номер · дата, статус плашкой
  /// и счётчик комментариев бейджем как в чатах; новый ответ поддержки —
  /// точкой и жирной темой.
  Widget _ticketRow(BuildContext context, Tickets_Item item, {required bool unread}) {
    final date = item.updatedAt.toDateTime().relativeFormat(context.t);
    final id = TicketsRepository.idHex(item.id);
    return CupertinoListTile(
      padding: _tilePadding,
      leading: TicketCategoryIconCupertino(category: item.category),
      title: Text(
        item.subject,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontWeight: unread ? FontWeight.w600 : FontWeight.w400),
      ),
      subtitle: Text([item.number, date].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (unread)
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: CupertinoTheme.of(context).primaryColor, shape: BoxShape.circle),
            ),
          TicketStatusPillCupertino(status: item.status),
          if (item.commentsCount > 0) TicketCommentsBadgeCupertino(count: item.commentsCount),
        ],
      ),
      backgroundColor: splitSelectedBackground(context, id, base: ThemesCupertino.groupedCard.resolveFrom(context)),
      onTap: () => openFromList(context, '/settings/tickets/$id'),
    );
  }
}

/// Счётчик комментариев в списке обращений — круглый бейдж как непрочитанные
/// в списках чатов (приёмка 2026-12-04).
class TicketCommentsBadgeCupertino extends StatelessWidget {
  const TicketCommentsBadgeCupertino({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final primary = CupertinoTheme.of(context).primaryColor;
    return Container(
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: primary, borderRadius: BorderRadius.circular(10)),
      child: Text(
        ChatTileContent.badge(count),
        style: TextStyle(fontSize: 14, color: ThemesCupertino.onAccent(context), fontWeight: FontWeight.w500),
      ),
    );
  }
}

/// Пустое состояние (обращений ещё нет) или ошибка загрузки, когда в кэше
/// ничего нет: «Повторить» и «Новое обращение».
Widget ticketEmptyStateCupertino(BuildContext context, {required bool failed, required VoidCallback onRetry, required VoidCallback onNew}) {
  final t = context.t.screenTickets;
  final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
  return Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 12,
      children: [
        FaIcon(FontAwesomeIcons.headset, size: 40, color: secondary),
        Text(
          failed ? t.loadFailed : t.empty,
          textAlign: TextAlign.center,
          style: TextStyle(color: secondary),
        ),
        if (failed) CupertinoButton(onPressed: onRetry, child: Text(t.retry)),
        CupertinoButton.filled(onPressed: onNew, child: Text(t.newTicket)),
      ],
    ),
  );
}

/// Выбранный файл: квадрат с превью картинки или значком типа файла, без
/// имени (у выбранных из галереи это хеши, приёмка 2026-12-04); снять —
/// крестиком.
class TicketFileChipCupertino extends StatelessWidget {
  const TicketFileChipCupertino({required this.file, required this.onRemove, super.key});

  /// Сторона миниатюры.
  static const double size = 72;

  final TicketFile file;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final image = file.contentType.startsWith('image/');
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: size,
              height: size,
              color: CupertinoColors.systemFill.resolveFrom(context),
              child: image
                  ? Image.file(
                      file.file,
                      fit: BoxFit.cover,
                      cacheWidth: (size * 3).round(),
                      errorBuilder: (_, error, stackTrace) =>
                          Center(child: FaIcon(ticketFileIcon(file.contentType, file.name), size: 26, color: secondary)),
                    )
                  : Center(child: FaIcon(ticketFileIcon(file.contentType, file.name), size: 26, color: secondary)),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: -6,
              right: -6,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(color: secondary, shape: BoxShape.circle),
                  child: Center(child: FaIcon(FontAwesomeIcons.xmark, size: 10, color: ThemesCupertino.groupedCard.resolveFrom(context))),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Заметка над кэшированным списком: обновить не удалось, показаны
/// сохранённые обращения; тап — повтор.
class TicketStaleNoticeCupertino extends StatelessWidget {
  const TicketStaleNoticeCupertino({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return CupertinoButton(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      minimumSize: Size.zero,
      onPressed: onRetry,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6,
        children: [
          FaIcon(FontAwesomeIcons.circleExclamation, size: 13, color: secondary),
          Flexible(
            child: Text(
              context.t.screenTickets.stale,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: AppFontSizes.caption, color: secondary),
            ),
          ),
        ],
      ),
    );
  }
}
