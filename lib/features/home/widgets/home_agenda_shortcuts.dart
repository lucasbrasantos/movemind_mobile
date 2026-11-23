import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../medications/data/medication_store.dart';
import '../../reminders/providers/reminder_store.dart';

class HomeAgendaShortcuts extends StatefulWidget {
  const HomeAgendaShortcuts({super.key});

  @override
  State<HomeAgendaShortcuts> createState() => _HomeAgendaShortcutsState();
}

class _HomeAgendaShortcutsState extends State<HomeAgendaShortcuts>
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

  @override
  Widget build(BuildContext context) {
    final reminders = context.watch<ReminderStore?>();
    final medications = context.watch<MedicationStore?>();
    final agenda = reminders?.agenda;
    final reminder = agenda?.next;
    final medication = medications?.nextInRoutine;
    final allPaused = agenda?.paused ?? medications?.paused ?? false;
    return Column(
      children: [
        if (reminders != null) ...[
          const SizedBox(height: AppSpacing.lg),
          _Shortcut(
            icon: Icons.alarm_rounded,
            title: 'Lembretes',
            summary: reminders.loadError != null
                ? 'Agenda indisponível'
                : agenda == null
                ? 'Carregando agenda…'
                : agenda.paused
                ? 'Agenda pausada'
                : reminder != null
                ? _date(context, reminder.nextAt!, today: agenda.today)
                : agenda.reminders.isEmpty
                ? 'Criar primeiro lembrete'
                : 'Nenhum lembrete ativo',
            detail: !allPaused && reminders.loadError == null
                ? reminder?.draft.title
                : null,
            route: AppRoutes.reminders,
          ),
        ],
        if (medications != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _Shortcut(
            icon: Icons.medication_outlined,
            title: 'Medicamentos',
            summary: medications.loadError != null
                ? 'Cadastro indisponível'
                : medications.activeItems == null
                ? 'Carregando medicamentos…'
                : medications.activeItems!.isEmpty
                ? 'Adicionar medicamento'
                : allPaused &&
                      medications.activeItems!.any((item) => item.alertsEnabled)
                ? 'Avisos pausados'
                : medication != null
                ? _date(context, medication.nextRoutine!)
                : 'Nenhum horário programado',
            detail:
                !allPaused &&
                    medications.loadError == null &&
                    medication != null
                ? '${medication.name} · ${medication.nextDose}'
                : null,
            route: AppRoutes.medications,
          ),
        ],
      ],
    );
  }

  String _date(BuildContext context, DateTime scheduled, {DateTime? today}) {
    final locales = MaterialLocalizations.of(context);
    final day = DateUtils.isSameDay(scheduled, today)
        ? 'Hoje'
        : locales.formatShortDate(scheduled);
    return '$day às ${locales.formatTimeOfDay(TimeOfDay.fromDateTime(scheduled), alwaysUse24HourFormat: true)}';
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.title,
    required this.summary,
    required this.route,
    this.detail,
  });

  final IconData icon;
  final String title, summary, route;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return DomainSurface(
      accent: accent,
      child: ListTile(
        onTap: () => unawaited(Navigator.pushNamed(context, route)),
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: .12),
          foregroundColor: accent,
          child: Icon(icon),
        ),
        title: Text(title, style: theme.textTheme.titleSmall),
        subtitle: Text(
          detail == null ? summary : '$summary\n$detail',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
