import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../push/widgets/push_habit_icon.dart';
import '../models/reminder.dart';
import '../providers/reminder_store.dart';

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
    if (mounted) unawaited(context.read<ReminderStore?>()?.refresh());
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
    final next = agenda?.next;
    return Column(
      children: [
        if (agenda != null && (agenda.reminders.isNotEmpty || agenda.paused))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: store.saving
                    ? null
                    : () => store.setPaused(!agenda.paused),
                icon: Icon(
                  agenda.paused
                      ? Icons.play_arrow_rounded
                      : Icons.pause_rounded,
                ),
                label: Text(
                  agenda.paused ? 'Retomar lembretes' : 'Pausar todos',
                ),
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: store.refresh,
            child: ListView(
              key: const PageStorageKey('notifications-reminders'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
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
                    (agenda.reminders.isNotEmpty || agenda.paused)) ...[
                  DomainSurface(
                    accent: scheme.primary,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        Icon(
                          agenda.paused
                              ? Icons.pause_circle_outline_rounded
                              : Icons.alarm_rounded,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _summary(context, agenda, next),
                                style: textTheme.titleSmall,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                agenda.paused
                                    ? 'Retome quando quiser.'
                                    : next?.draft.title ??
                                          'Horário de Brasília',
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
                if (agenda != null && agenda.reminders.isEmpty)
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
                if (agenda != null && agenda.reminders.isNotEmpty)
                  Material(
                    color: scheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (final (index, reminder)
                            in agenda.reminders.indexed) ...[
                          if (index > 0)
                            const Divider(
                              height: 1,
                              indent: AppSpacing.lg,
                              endIndent: AppSpacing.lg,
                            ),
                          _ReminderTile(
                            reminder: reminder,
                            onEdit: () => _edit(reminder),
                            onChanged: store.saving
                                ? null
                                : (value) => store.setActive(reminder, value),
                          ),
                        ],
                      ],
                    ),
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

  String _summary(BuildContext context, ReminderAgenda agenda, Reminder? next) {
    if (agenda.paused) return 'Lembretes pausados';
    final at = next?.nextAt;
    if (at == null) return 'Nenhum próximo lembrete';
    final l10n = MaterialLocalizations.of(context);
    final day = DateUtils.isSameDay(at, agenda.today)
        ? 'hoje'
        : l10n.formatShortDate(at);
    final time = l10n.formatTimeOfDay(
      TimeOfDay.fromDateTime(at),
      alwaysUse24HourFormat: true,
    );
    return 'Próximo $day às $time';
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    required this.reminder,
    required this.onEdit,
    required this.onChanged,
  });

  final Reminder reminder;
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
        ],
      ),
      trailing: Semantics(
        label: 'Ativar ${draft.title}',
        child: Switch(value: reminder.active, onChanged: onChanged),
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
