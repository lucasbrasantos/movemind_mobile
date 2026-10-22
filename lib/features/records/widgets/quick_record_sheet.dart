import 'package:flutter/material.dart';

import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/tonal_card.dart';
import '../../home/widgets/home_navigation.dart';
import '../models/record_models.dart';
import '../models/quick_record_action.dart';

class QuickRecordSheet extends StatelessWidget {
  const QuickRecordSheet({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppFeatureColors>()!;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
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
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(minimumTouchTarget),
                    ),
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Escolha uma ação rápida para agora.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              for (final habit in [RecordHabit.water, RecordHabit.sleep]) ...[
                TonalCard(
                  key: ValueKey('register.quick.${habit.name}'),
                  accent: habit == RecordHabit.water
                      ? colors.water
                      : colors.sleep,
                  glow: true,
                  onTap: () => Navigator.pop(
                    context,
                    habit == RecordHabit.water
                        ? QuickRecordAction.water
                        : QuickRecordAction.sleep,
                  ),
                  padding: EdgeInsets.zero,
                  color: theme.colorScheme.surfaceContainerLowest,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      gradient: habit == RecordHabit.water
                          ? LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                colors.water.withValues(alpha: 0.10),
                                colors.sleep.withValues(alpha: 0.10),
                              ],
                            )
                          : null,
                    ),
                    child: Row(
                      children: [
                        ClipOval(
                          child: TonalIcon(
                            icon: habit == RecordHabit.water
                                ? Icons.water_drop_rounded
                                : Icons.bedtime_rounded,
                            color: habit == RecordHabit.water
                                ? colors.water
                                : colors.sleep,
                            size: 56,
                            iconSize: 28,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                habit == RecordHabit.water ? 'Água' : 'Sono',
                                style: theme.textTheme.headlineSmall,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                habit == RecordHabit.water
                                    ? 'Um gole, um novo cuidado'
                                    : 'Como foi sua noite?',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Icon(
                          Icons.add_rounded,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  OutlinedButton.icon(
                    key: const Key('register.quick.meal'),
                    onPressed: () =>
                        Navigator.pop(context, QuickRecordAction.meal),
                    icon: const Icon(Icons.restaurant_outlined),
                    label: const Text('Refeição'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        showHomeUnavailable(context, 'Mais registros'),
                    icon: const Icon(Icons.more_horiz_rounded),
                    label: const Text('Mais'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
