import 'package:flutter/material.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../../shared/widgets/metric_text.dart';
import '../../meals/widgets/nutrition_widgets.dart';
import '../../records/widgets/record_date_time_field.dart';
import '../providers/home_dashboard_store.dart';

class HomeLatestMeal extends StatelessWidget {
  const HomeLatestMeal({
    required this.dashboard,
    required this.onOpen,
    required this.scrollController,
    super.key,
  });
  final HomeDashboardStore dashboard;
  final void Function(int) onOpen;
  final ScrollController scrollController;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = theme.extension<AppFeatureColors>()!.meal;
    final meal = dashboard.latestMeal;
    if (dashboard.date == null || dashboard.latestMealEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.xxxl),
        Semantics(
          header: true,
          child: Text('Última refeição', style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (meal != null)
          DomainSurface(
            accent: color,
            child: InkWell(
              key: const Key('home.latestMeal.open'),
              onTap: () => onOpen(meal.id),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final photo = meal.hasPhoto
                        ? MealPrivatePhoto(
                            id: meal.id,
                            height: 88,
                            thumbnail: true,
                            visibilityController: scrollController,
                          )
                        : Container(
                            height: 88,
                            color: color.withValues(alpha: 0.08),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.restaurant_rounded,
                              color: color,
                              size: 30,
                            ),
                          );
                    final info = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meal.description,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          recordHourLabel(meal.dateTime),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        MetricText(
                          meal.total('ENERGIA_KCAL')?.display ?? '— kcal',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: color,
                          ),
                        ),
                        if (!meal.complete)
                          Text(
                            'Resumo parcial',
                            style: theme.textTheme.bodySmall,
                          ),
                        if (meal.estimated)
                          Text(
                            'Inclui estimativas',
                            style: theme.textTheme.bodySmall,
                          ),
                      ],
                    );
                    if (constraints.maxWidth < 270 ||
                        MediaQuery.textScalerOf(context).scale(16) > 20) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          photo,
                          const SizedBox(height: AppSpacing.md),
                          info,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        SizedBox(width: 88, child: photo),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(child: info),
                        const SizedBox(width: AppSpacing.sm),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        if (dashboard.latestMealLoading && meal == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Text('Carregando última refeição…'),
          ),
        if (dashboard.latestMealLoading && meal != null)
          const Text('Atualizando…'),
        if (dashboard.latestMealError != null) ...[
          Text(dashboard.latestMealError!, style: theme.textTheme.bodyMedium),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('home.latestMeal.retry'),
              onPressed: () => dashboard.loadLatestMeal(force: true),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar novamente'),
            ),
          ),
        ],
      ],
    );
  }
}
