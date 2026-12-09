import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/app_images.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../home/widgets/home_format.dart';
import '../models/insights_models.dart';
import '../providers/insights_store.dart';
import 'insights_widgets.dart';

class InsightsRecommendationsContent extends StatelessWidget {
  const InsightsRecommendationsContent({required this.store, super.key});

  final InsightsStore store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colors = theme.extension<AppFeatureColors>()!;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;
    final data = store.recommendations;
    final error = store.recommendationsError;
    if (data == null) {
      return InsightsStatus(
        error: error,
        onRetry: () => unawaited(store.refreshRecommendations()),
      );
    }

    final water = data.water.metric.average;
    final sleep = data.sleep.metric.average;
    final food = data.food.metric.average;
    final habits = [
      (
        label: 'Água',
        icon: Icons.water_drop_outlined,
        accent: colors.water,
        value: water == null ? null : '${HomeFormat.water(water)} por dia',
        suggestion: data.water,
        route: AppRoutes.insightsWater,
        action: 'Ver evolução da água',
        art: _WaterIllustration(accent: colors.water),
      ),
      (
        label: 'Sono',
        icon: Icons.bedtime_outlined,
        accent: colors.sleep,
        value: sleep == null
            ? null
            : '${HomeFormat.sleep(sleep.round())} por dia',
        suggestion: data.sleep,
        route: AppRoutes.insightsSleep,
        action: 'Ver evolução do sono',
        art: const _HabitIllustration(asset: AppImages.insightsSleep),
      ),
      (
        label: 'Alimentação',
        icon: Icons.restaurant_rounded,
        accent: colors.meal,
        value: food == null ? null : '${insightsAmount(food, 'kcal')} por dia',
        suggestion: data.food,
        route: AppRoutes.insightsFood,
        action: 'Ver evolução da proteína',
        art: const _HabitIllustration(asset: AppImages.insightsFood),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (store.recommendationsLoading) const LinearProgressIndicator(),
        if (error != null)
          InsightsStatus(
            error: error,
            onRetry: () => unawaited(store.refreshRecommendations()),
          ),
        DomainSurface(
          accent: theme.colorScheme.primary,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sua semana em resumo', style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  insightsDateRange(data.window),
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final habit in habits) ...[
                  if (habit.label != habits.first.label)
                    const Divider(height: 1),
                  _WeekSummaryRow(
                    label: habit.label,
                    icon: habit.icon,
                    accent: habit.accent,
                    value:
                        habit.value ??
                        (habit.suggestion.metric.recordedDays == 0
                            ? 'Sem registros'
                            : 'Valor indisponível'),
                    hasValue: habit.value != null,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton(
          onPressed: null,
          style: OutlinedButton.styleFrom(
            disabledForegroundColor: theme.colorScheme.onSurfaceVariant,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_outlined, size: 20),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Gerar relatório personalizado'),
                      Text(
                        'Em breve',
                        style: textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final habit in habits) ...[
          const SizedBox(height: AppSpacing.md),
          DomainSurface(
            accent: habit.accent,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(habit.icon, color: habit.accent, size: 22),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    habit.label,
                                    style: textTheme.titleLarge,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              habit.suggestion.highlight ??
                                  habit.value ??
                                  (habit.suggestion.metric.recordedDays == 0
                                      ? 'Sem registros'
                                      : 'Valor indisponível'),
                              style: textTheme.titleMedium?.copyWith(
                                color: theme.brightness == Brightness.dark
                                    ? habit.accent
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!largeText) ...[
                        const SizedBox(width: AppSpacing.md),
                        habit.art,
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(habit.suggestion.title, style: textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Text(habit.suggestion.text, style: textTheme.bodyLarge),
                  if (largeText) ...[
                    const SizedBox(height: AppSpacing.md),
                    habit.art,
                  ],
                  InsightsDataNotes(
                    partial: habit.suggestion.metric.partial,
                    estimated: habit.suggestion.metric.estimated,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pushNamed(
                        context,
                        habit.route,
                        arguments: habit.route == AppRoutes.insightsFood
                            ? InsightsFoodRequest(
                                data.window.period,
                                InsightsNutrient.protein,
                              )
                            : data.window.period,
                      ),
                      child: Row(
                        children: [
                          Expanded(child: Text(habit.action)),
                          const Icon(Icons.chevron_right_rounded),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        /*
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                scrollable: true,
                title: const Text('Créditos das ilustrações'),
                content: const SelectableText(
                  'Garrafa de água por erix subyarko, via SVG Repo (CC BY). '
                  'Enquadramento e cor adaptados para o MoveMind.\n'
                  'svgrepo.com/svg/422971/water-bottle-drink\n'
                  'svgrepo.com/page/licensing/#attribution-cc-by\n\n'
                  'Quarto e salada por publicdomainvectors.org, via Free SVG (CC0).',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Fechar'),
                  ),
                ],
              ),
            ),
            child: const Text('Créditos das ilustrações'),
          ),
        ),
        */
      ],
    );
  }
}

class _WeekSummaryRow extends StatelessWidget {
  const _WeekSummaryRow({
    required this.label,
    required this.icon,
    required this.accent,
    required this.value,
    required this.hasValue,
  });

  final String label, value;
  final IconData icon;
  final Color accent;
  final bool hasValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              children: [
                Text(label, style: textTheme.titleSmall),
                Text(
                  value,
                  style: hasValue
                      ? textTheme.titleMedium
                      : textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitIllustration extends StatelessWidget {
  const _HabitIllustration({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadii.control),
    child: Image.asset(
      asset,
      width: 88,
      height: 88,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    ),
  );
}

class _WaterIllustration extends StatelessWidget {
  const _WaterIllustration({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 88,
    height: 96,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: SvgPicture.asset(
        AppImages.insightsWater,
        colorFilter: ColorFilter.mode(accent, BlendMode.srcIn),
        excludeFromSemantics: true,
      ),
    ),
  );
}
