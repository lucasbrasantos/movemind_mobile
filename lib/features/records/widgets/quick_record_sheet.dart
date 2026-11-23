import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../home/widgets/home_navigation.dart';
import '../../medications/data/medication_store.dart';
import '../../reminders/providers/reminder_store.dart';
import '../models/quick_record_action.dart';

class QuickRecordSheet extends StatelessWidget {
  const QuickRecordSheet({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppFeatureColors>()!;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      'O que você quer registrar?',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              for (final item in [
                (
                  QuickRecordAction.water,
                  'Água',
                  Icons.water_drop_rounded,
                  colors.water,
                ),
                (
                  QuickRecordAction.meal,
                  'Refeição',
                  Icons.restaurant_rounded,
                  colors.meal,
                ),
                (
                  QuickRecordAction.sleep,
                  'Sono',
                  Icons.bedtime_rounded,
                  colors.sleep,
                ),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: ListTile(
                    key: Key('register.quick.${item.$1.name}'),
                    contentPadding: const EdgeInsets.all(AppSpacing.md),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.control),
                    ),
                    tileColor: item.$4.withValues(alpha: .1),
                    leading: Icon(item.$3, color: item.$4, size: 28),
                    title: Text(item.$2, style: theme.textTheme.titleMedium),
                    trailing: Icon(Icons.chevron_right_rounded, color: item.$4),
                    onTap: () => Navigator.pop(context, item.$1),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              const SizedBox(height: AppSpacing.lg),
              Text('Outras atividades', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              if (context.read<ReminderStore?>() != null)
                ListTile(
                  leading: Icon(Icons.alarm_rounded, color: scheme.primary),
                  title: const Text('Lembretes'),
                  onTap: () =>
                      Navigator.pop(context, QuickRecordAction.reminders),
                ),
              if (context.read<MedicationStore?>() != null)
                ListTile(
                  leading: Icon(
                    Icons.medication_outlined,
                    color: scheme.primary,
                  ),
                  title: const Text('Medicamentos'),
                  onTap: () =>
                      Navigator.pop(context, QuickRecordAction.medications),
                ),
              ListTile(
                key: const Key('register.quick.activity'),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.sm,
                ),
                leading: Icon(
                  Icons.directions_run_rounded,
                  color: scheme.tertiary,
                ),
                title: const Text('Atividade Física'),
                subtitle: const Text('Em breve'),
                onTap: () => showHomeUnavailable(context, 'Atividade Física'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
