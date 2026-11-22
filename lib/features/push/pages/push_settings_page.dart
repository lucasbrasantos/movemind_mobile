import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../../../app/app_images.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../models/push_inbox.dart';
import '../models/push_notice.dart';
import '../providers/push_inbox_store.dart';
import '../providers/push_store.dart';
import '../widgets/push_habit_icon.dart';

class PushSettingsPage extends StatefulWidget {
  const PushSettingsPage({this.notice, super.key});

  final PushNotice? notice;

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
      _openNotice(
        destination: notice.destination,
        title: notice.title ?? 'Notificação',
        body: notice.body ?? '',
        unreadId: notice.notificationId,
      );
    });
  }

  void _openNotice({
    required PushDestination destination,
    required String title,
    required String body,
    int? unreadId,
  }) {
    if (unreadId != null) {
      unawaited(context.read<PushInboxStore>().markRead(unreadId));
    }
    final route = switch (destination) {
      PushDestination.water => AppRoutes.waterEditor,
      PushDestination.sleep => AppRoutes.sleepEditor,
      PushDestination.food => AppRoutes.mealEntry,
      _ => null,
    };
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (sheetContext) {
          final theme = Theme.of(sheetContext);
          final textTheme = theme.textTheme;
          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                0,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PushHabitIcon(destination),
                  const SizedBox(height: AppSpacing.md),
                  Text(title, style: textTheme.titleLarge),
                  if (body.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(body, style: textTheme.bodyLarge),
                  ],
                  if (route != null) ...[
                    const SizedBox(height: AppSpacing.xl),
                    FilledButton(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        if (mounted) {
                          unawaited(Navigator.pushNamed(context, route));
                        }
                      },
                      child: const Text('Ir para registro'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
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
                    onOpen: (item) => _openNotice(
                      destination: item.destination,
                      title: item.title,
                      body: item.body,
                      unreadId: item.read ? null : item.id,
                    ),
                  ),
                  const _RemindersPreview(),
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

class _RemindersPreview extends StatelessWidget {
  const _RemindersPreview();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return ListView(
      key: const PageStorageKey('notifications-reminders'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text('Lembretes em breve', style: textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Você poderá escolher os dias e horários que combinam com a sua rotina.',
          style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.xl),
        for (final (habit, asset, title) in const [
          (PushDestination.water, AppImages.insightsWater, 'Água'),
          (PushDestination.sleep, AppImages.insightsSleep, 'Sono'),
          (PushDestination.food, AppImages.insightsFood, 'Alimentação'),
        ]) ...[
          DomainSurface(
            accent: pushAccent(theme, habit),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(child: Text(title, style: textTheme.titleMedium)),
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 56,
                    child: habit == PushDestination.water
                        ? SvgPicture.asset(
                            asset,
                            colorFilter: ColorFilter.mode(
                              pushAccent(theme, habit),
                              BlendMode.srcIn,
                            ),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(AppSpacing.md),
                            child: Image.asset(asset, fit: BoxFit.cover),
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
