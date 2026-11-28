import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../push/widgets/push_habit_icon.dart';
import '../models/reminder.dart';
import '../providers/reminder_store.dart';
import '../../medications/data/medication_store.dart';
import '../../medications/pages/medications_page.dart';

class ReminderPanel extends StatefulWidget {
  const ReminderPanel({super.key});

  @override
  State<ReminderPanel> createState() => _ReminderPanelState();
}

class _ReminderPanelState extends State<ReminderPanel>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  void _refresh() {
    if (!mounted) return;
    unawaited(context.read<ReminderStore?>()?.refresh());
    unawaited(context.read<MedicationStore?>()?.refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _edit([Reminder? reminder]) {
    unawaited(
      Navigator.pushNamed(
        context,
        AppRoutes.reminderEditor,
        arguments: reminder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ReminderStore?>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    if (store == null) {
      return const Center(child: Text('Disponível no Android.'));
    }
    final agenda = store.agenda;
    final medications = context.watch<MedicationStore?>();
    final medical =
        medications?.activeItems
            ?.where((item) => item.slots.isNotEmpty)
            .toList() ??
        [];
    final enabledCount =
        (agenda?.reminders.where((item) => item.active).length ?? 0) +
        medical.where((item) => item.alertsEnabled).length;
    final next = agenda?.next;
    final nextMedical = medications?.next;
    final medicationFirst =
        nextMedical?.next != null &&
        (next == null || nextMedical!.next!.isBefore(next.nextAt!));
    final nextAt = medicationFirst ? nextMedical!.next : next?.nextAt;
    final nextTitle = medicationFirst ? nextMedical!.name : next?.draft.title;
    final manual = agenda?.reminders ?? const <Reminder>[];
    final habits = manual
        .where((item) => item.draft.kind != ReminderKind.custom)
        .toList();
    final custom = manual
        .where((item) => item.draft.kind == ReminderKind.custom)
        .toList();
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: store.refresh,
            child: ListView(
              key: const PageStorageKey('notifications-reminders'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                if (agenda != null && (enabledCount > 0 || agenda.paused)) ...[
                  _AgendaPauseControl(
                    paused: agenda.paused,
                    enabledCount: enabledCount,
                    saving: store.saving,
                    onChanged: (avisosAtivos) async {
                      if (await store.setPaused(!avisosAtivos) && mounted) {
                        unawaited(
                          this.context.read<MedicationStore?>()?.refresh(
                            force: true,
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (store.loadError case final error?)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(error),
                    subtitle: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: store.refresh,
                        child: const Text('Atualizar'),
                      ),
                    ),
                  ),
                if (store.writeError case final error?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Text(
                      error,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  ),
                if (agenda == null && store.loadError == null)
                  const Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Carregando lembretes',
                      ),
                    ),
                  ),
                if (agenda != null &&
                    !agenda.paused &&
                    (manual.isNotEmpty || medical.isNotEmpty)) ...[
                  DomainSurface(
                    accent: scheme.primary,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        Icon(Icons.alarm_rounded, color: scheme.primary),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _summary(context, agenda, nextAt),
                                style: textTheme.titleSmall,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                nextTitle ?? 'Horário de Brasília',
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (agenda != null && manual.isEmpty && medical.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xl,
                    ),
                    child: Column(
                      children: [
                        PushHabitIcon(
                          ReminderKind.custom.destination,
                          radius: 30,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Nenhum lembrete criado',
                          textAlign: TextAlign.center,
                          style: textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Escolha um horário para lembrar do que importa.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (agenda != null)
                  for (final (label, icon, group) in [
                    ('Hábitos', Icons.favorite_outline_rounded, habits),
                    ('Personalizados', Icons.alarm_rounded, custom),
                  ])
                    if (group.isNotEmpty)
                      _AgendaGroup(
                        label: label,
                        icon: icon,
                        children: [
                          for (final reminder in group)
                            _ReminderTile(
                              reminder: reminder,
                              agendaPaused: agenda.paused,
                              onEdit: () => _edit(reminder),
                              onChanged: store.saving
                                  ? null
                                  : (value) => store.setActive(reminder, value),
                            ),
                        ],
                      ),
                if (agenda != null && medical.isNotEmpty)
                  _AgendaGroup(
                    label: 'Medicamentos',
                    icon: Icons.medication_outlined,
                    children: [
                      for (final item in medical)
                        ListTile(
                          title: Text(item.name),
                          subtitle: Text(
                            '${item.slots.map((slot) => slot.time).join(' · ')}\n'
                            '${item.days.map((day) => reminderDayLabels[day - 1]).join(', ')}\n'
                            '${medicationAlertState(item, agenda.paused)}',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => unawaited(
                            Navigator.pushNamed(
                              context,
                              AppRoutes.medicationEditor,
                              arguments: item,
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        if (agenda != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: store.saving ? null : () => _edit(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Novo lembrete'),
              ),
            ),
          ),
      ],
    );
  }

  String _summary(BuildContext context, ReminderAgenda agenda, DateTime? at) {
    if (at == null) return 'Nenhum próximo lembrete';
    final l10n = MaterialLocalizations.of(context);
    final day = DateUtils.isSameDay(at, agenda.today)
        ? 'hoje'
        : l10n.formatShortDate(at);
    final time = l10n.formatTimeOfDay(
      TimeOfDay.fromDateTime(at),
      alwaysUse24HourFormat: true,
    );
    return 'Próximo aviso · $day às $time';
  }
}

class _AgendaPauseControl extends StatelessWidget {
  const _AgendaPauseControl({
    required this.paused,
    required this.enabledCount,
    required this.saving,
    required this.onChanged,
  });

  final bool paused, saving;
  final int enabledCount;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final warning =
        theme.extension<AppFeatureColors>()?.meal ?? scheme.tertiary;
    final accent = paused ? warning : scheme.primary;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.standard;
    final count = enabledCount == 1
        ? '1 lembrete em pausa'
        : '$enabledCount lembretes em pausa';
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: accent),
      duration: duration,
      curve: Curves.easeOut,
      builder: (context, tone, child) =>
          DomainSurface(accent: tone!, child: child!),
      child: SwitchListTile(
        value: !paused,
        onChanged: saving ? null : onChanged,
        inactiveThumbColor: warning,
        inactiveTrackColor: warning.withValues(alpha: .22),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        secondary: AnimatedSwitcher(
          duration: duration,
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Icon(
            paused
                ? Icons.notifications_paused_rounded
                : Icons.notifications_active_outlined,
            key: ValueKey(paused),
            color: accent,
          ),
        ),
        title: AnimatedSwitcher(
          duration: duration,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.centerLeft,
            children: [...previous, ?current],
          ),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(.09, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: Semantics(
            key: ValueKey(paused),
            liveRegion: true,
            child: Text(
              paused ? 'Avisos pausados' : 'Avisos ativos',
              style: theme.textTheme.titleMedium?.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        subtitle: Text(
          saving
              ? 'Atualizando agenda…'
              : paused && enabledCount > 0
              ? '$count · Retomar agenda'
              : paused
              ? 'Retomar agenda'
              : 'Pausar todos',
        ),
      ),
    );
  }
}

class _AgendaGroup extends StatelessWidget {
  const _AgendaGroup({
    required this.label,
    required this.icon,
    required this.children,
  });
  final String label;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadii.card),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          key: PageStorageKey(label),
          initiallyExpanded: true,
          leading: Icon(icon),
          title: Text(label, style: theme.textTheme.titleSmall),
          trailing: null,
          subtitle: Text(
            children.length == 1
                ? '1 lembrete'
                : '${children.length} lembretes',
          ),
          children: children,
        ),
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    required this.reminder,
    required this.agendaPaused,
    required this.onEdit,
    required this.onChanged,
  });

  final Reminder reminder;
  final bool agendaPaused;
  final VoidCallback onEdit;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final draft = reminder.draft;
    final times = draft.times.take(3).join(' · ');
    final remaining = draft.times.length - 3;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      leading: PushHabitIcon(draft.kind.destination),
      onTap: onEdit,
      title: Text(draft.title, style: textTheme.titleSmall),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            remaining > 0 ? '$times +$remaining' : times,
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          Text(_repetition(context, draft)),
          if (agendaPaused && reminder.active)
            const Row(
              children: [
                Icon(Icons.pause_circle_outline_rounded, size: 16),
                SizedBox(width: AppSpacing.xs),
                Expanded(child: Text('Pausado pela agenda')),
              ],
            )
          else if (!reminder.active)
            const Text('Desativado'),
        ],
      ),
      trailing: Semantics(
        label: 'Ativar ${draft.title}',
        child: Switch(
          value: reminder.active && !agendaPaused,
          onChanged: agendaPaused ? null : onChanged,
        ),
      ),
    );
  }

  String _repetition(BuildContext context, ReminderDraft draft) {
    if (draft.onceOn case final date?) {
      return MaterialLocalizations.of(context).formatShortDate(date);
    }
    if (draft.days.length == 7) return 'Todos os dias';
    if (draft.days.length == 5 &&
        !draft.days.contains(6) &&
        !draft.days.contains(7)) {
      return 'Seg a sex';
    }
    if (draft.days.isEmpty) return 'Escolha os dias';
    return draft.days.map((day) => reminderDayLabels[day - 1]).join(', ');
  }
}
