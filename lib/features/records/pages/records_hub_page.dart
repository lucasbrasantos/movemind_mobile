import 'package:flutter/material.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../models/record_models.dart';

class RecordsHubPage extends StatelessWidget {
  const RecordsHubPage({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppFeatureColors>()!;
    return BackdropGroup(
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Text('Registros', style: theme.textTheme.headlineMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Escolha o que você quer acompanhar.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxxl),
                for (final habit in RecordHabit.values) ...[
                  DomainSurface(
                    accent: switch (habit) {
                      RecordHabit.water => colors.water,
                      RecordHabit.sleep => colors.sleep,
                      RecordHabit.meal => colors.meal,
                    },
                    child: InkWell(
                      key: ValueKey('records.module.${habit.name}'),
                      onTap: () => Navigator.pushNamed(context, switch (habit) {
                        RecordHabit.water => AppRoutes.waterRecords,
                        RecordHabit.sleep => AppRoutes.sleepRecords,
                        RecordHabit.meal => AppRoutes.mealRecords,
                      }),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Row(
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                switch (habit) {
                                  RecordHabit.water =>
                                    Icons.water_drop_outlined,
                                  RecordHabit.sleep =>
                                    Icons.nightlight_outlined,
                                  RecordHabit.meal => Icons.restaurant_outlined,
                                },
                                size: 30,
                                color: switch (habit) {
                                  RecordHabit.water => colors.water,
                                  RecordHabit.sleep => colors.sleep,
                                  RecordHabit.meal => colors.meal,
                                },
                              ),
                            ),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(switch (habit) {
                                    RecordHabit.water => 'Água',
                                    RecordHabit.sleep => 'Sono',
                                    RecordHabit.meal => 'Alimentação',
                                  }, style: theme.textTheme.titleLarge),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    switch (habit) {
                                      RecordHabit.water =>
                                        'Consumo e hidratação',
                                      RecordHabit.sleep =>
                                        'Seus períodos de descanso',
                                      RecordHabit.meal =>
                                        'Refeições e nutrientes',
                                    },
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
