import 'package:flutter/material.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../records/widgets/record_date_time_field.dart';
import '../models/nutrition_models.dart';
import 'nutrition_widgets.dart';

class MealHistoryEntry extends StatelessWidget {
  const MealHistoryEntry({
    required this.meal,
    required this.onOpen,
    required this.actions,
    required this.scrollController,
    super.key,
  });
  final MealNutrition meal;
  final VoidCallback onOpen;
  final Widget actions;
  final ScrollController scrollController;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = theme.extension<AppFeatureColors>()!.meal;
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(meal.description, style: theme.textTheme.titleMedium),
            ),
            actions,
          ],
        ),
        Text(
          recordHourLabel(meal.dateTime),
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          meal.total('ENERGIA_KCAL')?.display ?? '— kcal',
          style: theme.textTheme.titleLarge?.copyWith(color: accent),
        ),
        if (!meal.complete)
          Text('Resumo parcial', style: theme.textTheme.bodySmall),
        if (meal.estimated)
          Text('Inclui estimativas', style: theme.textTheme.bodySmall),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: onOpen,
            child: const Text('Ver refeição'),
          ),
        ),
      ],
    );
    return DomainSurface(
      accent: accent,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (!meal.hasPhoto) return info;
              final photo = MealPrivatePhoto(
                id: meal.id,
                height: 96,
                thumbnail: true,
                visibilityController: scrollController,
              );
              if (constraints.maxWidth < 290 ||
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 96, child: photo),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(child: info),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
