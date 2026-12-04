import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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

/// Секция «Обратная связь» в настройках (Android и десктоп): «Служба поддержки»
/// с бейджем непрочитанных ответов. Скрыта, когда обращения выключены на сервере.
/// Отдельной плитки «Экспорт логов» нет: журнал уходит вместе с обращением
/// (чекбокс в форме), экспорт для разработки — на экране разработчика.
class SettingsTicketsSectionMaterial extends StatelessWidget {
  const SettingsTicketsSectionMaterial({super.key, required this.unread});

  final int unread;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: getIt.get<Settings>(),
    builder: (context, _) {
      if (getIt.get<Settings>().ticketsDisabled) return const SizedBox.shrink();
      return Card(
        child: Column(
          children: [
            MaterialListTileIcon(
              title: Text(context.t.screenSettings.ticketsMy),
              color: const Color(0xFF5856D6),
              icon: FontAwesomeIcons.headset,
              onTab: () async => context.go('/settings/tickets'),
              selected: SplitSelection.of(context) == 'tickets',
              additionalInfo: unread > 0 ? TicketCountBadgeMaterial(count: unread) : null,
              isTrailing: true,
            ),
          ],
        ),
      );
    },
  );
}

/// Бейдж счётчика на плитке настроек: красный круг с числом непрочитанных.
class TicketCountBadgeMaterial extends StatelessWidget {
  const TicketCountBadgeMaterial({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: scheme.error, borderRadius: BorderRadius.circular(10)),
      child: Text(
        count > 99 ? '99+' : count.toString(),
        style: TextStyle(fontSize: AppFontSizes.badge, fontWeight: FontWeight.w600, color: scheme.onError),
      ),
    );
  }
}

/// Плашка статуса обращения: цвет по [ticketStatusTone].
class TicketStatusPillMaterial extends StatelessWidget {
  const TicketStatusPillMaterial({super.key, required this.status});

  final Ticket_Status status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (color, foreground) = switch (ticketStatusTone(status)) {
      TicketStatusTone.accent => (scheme.primary, scheme.primary),
      TicketStatusTone.warning => (Colors.orange, Colors.orange.shade800),
      TicketStatusTone.success => (Colors.green, Colors.green.shade800),
      TicketStatusTone.neutral => (scheme.outline, scheme.onSurfaceVariant),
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
class TicketCategoryIconMaterial extends StatelessWidget {
  const TicketCategoryIconMaterial({super.key, required this.category});

  final Ticket_Category category;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = ticketCategoryStyle(category);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Center(child: FaIcon(icon, size: 16, color: Colors.white)),
    );
  }
}

/// Счётчик комментариев в списке обращений — круглый бейдж, 22×22, как
/// непрочитанные в списках чатов (приёмка 2026-12-04).
///
/// Без `alignment`: в `trailing` у `ListTile` место по вертикали отдано
/// целиком, и контейнер с `alignment` растягивался на высоту строки вместо
/// круга. Минимальные размеры контейнера передаются тексту, поэтому он
/// центрируется сам (`textAlign`), а бейдж растёт только с масштабом шрифта.
class TicketCommentsBadgeMaterial extends StatelessWidget {
  const TicketCommentsBadgeMaterial({super.key, required this.count});

  final int count;

  static const double _side = 22;
  // Строка текста: 18 + поля 2 × 2 = 22 — круг для одной цифры.
  static const double _line = 18;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: _side, minHeight: _side),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: (_side - _line) / 2),
      decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(_side / 2)),
      child: Text(
        ChatTileContent.badge(count),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: AppFontSizes.badge,
          height: _line / AppFontSizes.badge,
          color: scheme.onPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// «Мои обращения» (Android и десктоп): список из кэша, при открытии — свежий
/// с сервера (pull-to-refresh); тап — карточка, «+» — новое обращение.
class SettingsTicketsMaterial extends StatelessWidget {
  const SettingsTicketsMaterial({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.screenTickets;
    return BlocBuilder<TicketsCubit, TicketsState>(
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !context.isSplitPaneRoot,
          title: Text(t.title),
          actions: [
            IconButton(tooltip: t.newTicket, onPressed: () => context.push('/settings/tickets/create'), icon: const Icon(Icons.add)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        body: SafeArea(
          child: state.status != Status.success
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: () => context.read<TicketsCubit>().refresh(),
                  child: state.items.isEmpty
                      // Чтобы pull-to-refresh работал и на пустом списке.
                      ? ListView(
                          children: [
                            SizedBox(
                              height: MediaQuery.sizeOf(context).height * 0.6,
                              child: ticketEmptyStateMaterial(
                                context,
                                failed: state.failed && !state.refreshing,
                                onRetry: () => context.read<TicketsCubit>().refresh(),
                                onNew: () => context.push('/settings/tickets/create'),
                              ),
                            ),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                          children: [
                            // Не удалось обновить, а кэш не пуст: список
                            // остаётся, сверху — заметка (тап — повтор).
                            if (state.failed && !state.refreshing)
                              TicketStaleNoticeMaterial(onRetry: () => context.read<TicketsCubit>().refresh()),
                            Card(
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  for (final item in state.items)
                                    _ticketRow(context, item, unread: state.unread.contains(TicketsRepository.idHex(item.id))),
                                ],
                              ),
                            ),
                          ],
                        ),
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
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 12, top: 4, bottom: 4),
      leading: TicketCategoryIconMaterial(category: item.category),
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
          if (unread) Icon(Icons.circle, size: 8, color: Theme.of(context).colorScheme.primary),
          TicketStatusPillMaterial(status: item.status),
          if (item.commentsCount > 0) TicketCommentsBadgeMaterial(count: item.commentsCount),
        ],
      ),
      selected: SplitSelection.of(context) == id,
      onTap: () => openFromList(context, '/settings/tickets/$id'),
    );
  }
}

/// Пустое состояние (обращений ещё нет) или ошибка загрузки, когда в кэше
/// ничего нет: «Повторить» и «Новое обращение».
Widget ticketEmptyStateMaterial(BuildContext context, {required bool failed, required VoidCallback onRetry, required VoidCallback onNew}) {
  final t = context.t.screenTickets;
  final muted = Theme.of(context).colorScheme.onSurfaceVariant;
  return Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 12,
      children: [
        FaIcon(FontAwesomeIcons.headset, size: 40, color: muted),
        Text(
          failed ? t.loadFailed : t.empty,
          textAlign: TextAlign.center,
          style: TextStyle(color: muted),
        ),
        if (failed) TextButton(onPressed: onRetry, child: Text(t.retry)),
        FilledButton(onPressed: onNew, child: Text(t.newTicket)),
      ],
    ),
  );
}

/// Выбранный файл: квадрат с превью картинки или значком типа файла, без
/// имени (у выбранных из галереи это хеши, приёмка 2026-12-04); снять —
/// крестиком.
class TicketFileChipMaterial extends StatelessWidget {
  const TicketFileChipMaterial({required this.file, required this.onRemove, super.key});

  /// Сторона миниатюры.
  static const double size = 72;

  final TicketFile file;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final image = file.contentType.startsWith('image/');
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;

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
              color: scheme.surfaceContainerHighest,
              child: image
                  ? Image.file(
                      file.file,
                      fit: BoxFit.cover,
                      cacheWidth: (size * 3).round(),
                      errorBuilder: (_, error, stackTrace) =>
                          Center(child: FaIcon(ticketFileIcon(file.contentType, file.name), size: 26, color: muted)),
                    )
                  : Center(child: FaIcon(ticketFileIcon(file.contentType, file.name), size: 26, color: muted)),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: -6,
              right: -10,
              child: IconButton(
                tooltip: context.t.screenTickets.create.removeAttachment,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 22, height: 22),
                onPressed: onRemove,
                icon: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(color: scheme.outline, shape: BoxShape.circle),
                  child: Center(child: FaIcon(FontAwesomeIcons.xmark, size: 10, color: scheme.surface)),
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
class TicketStaleNoticeMaterial extends StatelessWidget {
  const TicketStaleNoticeMaterial({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      dense: true,
      leading: FaIcon(FontAwesomeIcons.circleExclamation, size: 15, color: muted),
      title: Text(
        context.t.screenTickets.stale,
        style: TextStyle(fontSize: AppFontSizes.caption, color: muted),
      ),
      onTap: onRetry,
    );
  }
}
