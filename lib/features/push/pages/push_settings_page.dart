import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../meals/providers/meal_store.dart';
import '../../reminders/widgets/reminder_panel.dart';
import '../models/push_inbox.dart';
import '../models/push_notice.dart';
import '../providers/push_inbox_store.dart';
import '../providers/push_store.dart';
import '../widgets/push_habit_icon.dart';
import '../widgets/push_details_dialog.dart';
import '../widgets/meal_notice_details_dialog.dart';

class PushSettingsPage extends StatefulWidget {
  const PushSettingsPage({this.notice, this.openReminders = false, super.key});

  final PushNotice? notice;
  final bool openReminders;

  @override
  State<PushSettingsPage> createState() => _PushSettingsPageState();
}

class _PushSettingsPageState extends State<PushSettingsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final inbox = context.read<PushInboxStore?>();
      final notice = widget.notice;
      if (inbox == null) return;
      if (notice == null) {
        if (!inbox.loading) unawaited(inbox.refresh());
        return;
      }
      final push = context.read<PushStore?>();
      if (push?.belongsToSession(notice) != true) return;
      unawaited(
        _openNotice(
          destination: notice.destination,
          title: notice.title ?? 'Notificação',
          body: notice.body ?? '',
          sentAt: notice.sentAt,
          unreadId: notice.notificationId,
        ),
      );
    });
  }

  Future<void> _openNotice({
    required PushDestination destination,
    required String title,
    required String body,
    required DateTime? sentAt,
    int? unreadId,
  }) async {
    if (unreadId != null) {
      unawaited(context.read<PushInboxStore>().markRead(unreadId));
    }
    final (route, label) = switch (destination) {
      PushDestination.water => (AppRoutes.waterEditor, 'Registrar água'),
      PushDestination.sleep => (AppRoutes.sleepEditor, 'Registrar sono'),
      PushDestination.food => (AppRoutes.mealEntry, 'Registrar refeição'),
      PushDestination.medication => (AppRoutes.medications, 'Ver medicamentos'),
      _ => (null, null),
    };
    final openRecord = await showDialog<bool>(
      context: context,
      builder: (_) => PushDetailsDialog(
        destination: destination,
        title: title,
        body: body,
        sentAt: sentAt,
        actionLabel: label,
      ),
    );
    if (mounted &&
        openRecord == true &&
        route != null &&
        ModalRoute.of(context)?.isCurrent == true) {
      unawaited(Navigator.pushNamed(context, route));
    }
  }

  Future<void> _openInboxItem(PushInboxItem item) async {
    final meals = item.destination == PushDestination.mealReady
        ? context.read<MealStore?>()
        : null;
    if (meals == null) {
      await _openNotice(
        destination: item.destination,
        title: item.title,
        body: item.body,
        sentAt: item.sentAt,
        unreadId: item.read ? null : item.id,
      );
      return;
    }
    if (!item.read) unawaited(context.read<PushInboxStore>().markRead(item.id));
    final destination = await showDialog<RouteSettings>(
      context: context,
      builder: (_) => MealNoticeDetailsDialog(notice: item, meals: meals),
    );
    if (mounted &&
        destination != null &&
        ModalRoute.of(context)?.isCurrent == true) {
      unawaited(
        Navigator.pushNamed(
          context,
          destination.name!,
          arguments: destination.arguments,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final inbox = context.watch<PushInboxStore?>();
    if (inbox == null) {
      return const AppScaffold(
        title: 'Notificações',
        child: Center(child: Text('Disponível no Android.')),
      );
    }
    return AppScaffold(
      title: 'Notificações',
      child: DefaultTabController(
        length: 2,
        initialIndex: widget.openReminders ? 1 : 0,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: _PushDeviceControl(),
            ),
            const TabBar(
              tabs: [
                Tab(text: 'Recebidas'),
                Tab(text: 'Lembretes'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _InboxList(
                    inbox: inbox,
                    onOpen: (item) => unawaited(_openInboxItem(item)),
                  ),
                  const ReminderPanel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PushDeviceControl extends StatelessWidget {
  const _PushDeviceControl();

  @override
  Widget build(BuildContext context) {
    final push = context.watch<PushStore>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = push.busy
        ? 'Sincronizando com o MoveMind…'
        : push.failed
        ? 'A sincronização falhou'
        : !push.enabled
        ? 'Pausados neste aparelho'
        : !push.allowed
        ? 'Permissão do Android pendente'
        : push.registered
        ? 'Aparelho pronto para receber avisos'
        : 'Vinculando à sua conta…';
    return DomainSurface(
      accent: scheme.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            title: const Text('Avisos neste aparelho'),
            subtitle: Text(status),
            value: push.enabled,
            onChanged: push.busy ? null : push.setEnabled,
          ),
          if (!push.busy && (push.failed || (push.enabled && !push.allowed)))
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.md,
                bottom: AppSpacing.xs,
              ),
              child: TextButton(
                onPressed: push.enabled && !push.allowed
                    ? push.requestPermission
                    : push.refresh,
                child: Text(
                  push.enabled && !push.allowed
                      ? 'Permitir avisos no Android'
                      : 'Tentar novamente',
                ),
              ),
            ),
          if (!push.busy && push.enabled && !push.allowed)
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Text(
                'Se o pedido não aparecer, abra Notificações nos ajustes do MoveMind no Android.',
              ),
            ),
        ],
      ),
    );
  }
}

enum _InboxAction { readAll, clearRead }

class _InboxList extends StatelessWidget {
  const _InboxList({required this.inbox, required this.onOpen});

  final PushInboxStore inbox;
  final ValueChanged<PushInboxItem> onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return RefreshIndicator(
      onRefresh: inbox.refresh,
      child: ListView(
        key: const PageStorageKey('notifications-inbox'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: [
          if (inbox.loaded && inbox.items.isNotEmpty)
            Row(
              children: [
                Expanded(
                  child: Text(switch (inbox.unread) {
                    0 => 'Tudo em dia',
                    1 => '1 não lida',
                    final count => '$count não lidas',
                  }, style: textTheme.titleMedium),
                ),
                PopupMenuButton<_InboxAction>(
                  enabled: !inbox.changing,
                  tooltip: 'Ações das notificações',
                  onSelected: (action) => inbox.updateAll(
                    archive: action == _InboxAction.clearRead,
                  ),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: _InboxAction.readAll,
                      enabled: inbox.unread > 0,
                      child: const Text('Marcar todas como lidas'),
                    ),
                    const PopupMenuItem(
                      value: _InboxAction.clearRead,
                      child: Text('Limpar lidas'),
                    ),
                  ],
                ),
              ],
            ),
          if (inbox.error case final error?)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.info_outline_rounded, color: scheme.error),
              title: Text(error),
              subtitle: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: inbox.refresh,
                  child: const Text('Atualizar'),
                ),
              ),
            ),
          if (!inbox.loaded && inbox.loading)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxl),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Carregando notificações',
                ),
              ),
            ),
          if (inbox.loaded && inbox.items.isEmpty && inbox.error == null)
            const _InboxEmpty(),
          for (var index = 0; index < inbox.items.length; index++) ...[
            if (index == 0 ||
                !DateUtils.isSameDay(
                  inbox.items[index - 1].sentAt,
                  inbox.items[index].sentAt,
                ))
              _NotificationDay(inbox.items[index].sentAt),
            _InboxTile(
              inbox.items[index],
              onOpen: () => onOpen(inbox.items[index]),
            ),
          ],
          if (inbox.hasMore)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: OutlinedButton(
                onPressed: inbox.loading || inbox.changing
                    ? null
                    : inbox.loadMore,
                child: Text(inbox.loading ? 'Carregando…' : 'Ver mais antigas'),
              ),
            ),
        ],
      ),
    );
  }
}

class _NotificationDay extends StatelessWidget {
  const _NotificationDay(this.day);
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final today = DateUtils.dateOnly(DateTime.now());
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final label = DateUtils.isSameDay(day, today)
        ? 'Hoje'
        : DateUtils.isSameDay(day, yesterday)
        ? 'Ontem'
        : MaterialLocalizations.of(context).formatFullDate(day);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _InboxTile extends StatelessWidget {
  const _InboxTile(this.item, {required this.onOpen});
  final PushInboxItem item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accent = pushAccent(theme, item.destination);
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(item.sentAt));
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Material(
        color: item.read
            ? scheme.surfaceContainerLow
            : Color.alphaBlend(
                accent.withValues(alpha: .09),
                scheme.surfaceContainerLow,
              ),
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          onTap: onOpen,
          leading: PushHabitIcon(item.destination),
          title: Text(
            item.title,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: item.read ? FontWeight.w500 : FontWeight.w700,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.body, maxLines: 2, overflow: TextOverflow.ellipsis),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  time,
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          trailing: item.read
              ? const Icon(Icons.chevron_right_rounded)
              : Semantics(
                  label: 'Não lida',
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                    child: const SizedBox.square(dimension: 9),
                  ),
                ),
        ),
      ),
    );
  }
}

class _InboxEmpty extends StatelessWidget {
  const _InboxEmpty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.xxxl,
        horizontal: AppSpacing.lg,
      ),
      child: Column(
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: 128,
              height: 93,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Transform.rotate(
                    angle: -.16,
                    child: Container(
                      width: 88,
                      height: 61,
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: .10),
                        border: Border.all(
                          color: scheme.primary.withValues(alpha: .28),
                        ),
                        borderRadius: BorderRadius.circular(AppRadii.control),
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(11, 5),
                    child: Container(
                      width: 88,
                      height: 61,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        border: Border.all(
                          color: scheme.primary.withValues(alpha: .36),
                        ),
                        borderRadius: BorderRadius.circular(AppRadii.control),
                      ),
                      child: Icon(
                        Icons.notifications_none_rounded,
                        color: scheme.primary,
                        size: 34,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Nenhum aviso por aqui',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Os avisos da sua conta aparecem aqui quando forem enviados.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
