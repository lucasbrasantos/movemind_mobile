import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../models/home_models.dart';
import 'home_content.dart';
import 'home_format.dart';

class HomeSummary extends StatelessWidget {
  const HomeSummary({required this.data, required this.habitKeys, super.key});
  final HomeData data;
  final Map<HomeHabit, GlobalKey> habitKeys;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final habits = data.priorities.visibleHabits;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text('Resumo de hoje', style: textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (!data.hasRecords) ...[
          Text('Ainda sem registros hoje', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Suas metas estão abaixo para acompanhar o dia no seu ritmo.',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        HomeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < habits.length; index++) ...[
                if (index != 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xl,
                    ),
                    child: Divider(height: 1, color: scheme.outlineVariant),
                  ),
                _HabitSummary(
                  key: habitKeys[habits[index]],
                  habit: habits[index],
                  data: data,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _HabitSummary extends StatelessWidget {
  const _HabitSummary({required this.habit, required this.data, super.key});
  final HomeHabit habit;
  final HomeData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final color = homeHabitColor(theme, habit);
    final isWater = habit == HomeHabit.water;
    final count = isWater ? data.water!.recordCount : data.sleep!.recordCount;
    final periods = isWater
        ? [data.water!.goalPeriod]
        : data.sleep!.goalPeriods;
    final value = isWater
        ? HomeFormat.water(data.water!.consumedMl)
        : HomeFormat.sleep(data.sleep!.totalMinutes);
    return Semantics(
      container: true,
      label: isWater ? 'Resumo de água' : 'Resumo de sono',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Icon(homeHabitIcon(habit), color: color),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isWater ? 'Água hoje' : 'Sono iniciado hoje',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      count == 0 ? 'Ainda sem registros' : value,
                      style: count == 0
                          ? textTheme.bodyLarge
                          : textTheme.headlineSmall,
                    ),
                    if (count != 0) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '$count ${count == 1 ? 'registro' : 'registros'}',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (!isWater) ...[
            const SizedBox(height: AppSpacing.md),
            const Text('Registros pela data de início do sono.'),
          ],
          for (final period in periods) ...[
            const SizedBox(height: AppSpacing.xl),
            _GoalSummary(period: period, habit: habit, color: color),
          ],
        ],
      ),
    );
  }
}

class _GoalSummary extends StatelessWidget {
  const _GoalSummary({
    required this.period,
    required this.habit,
    required this.color,
  });
  final HomeGoalPeriod period;
  final HomeHabit habit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final format = habit == HomeHabit.water
        ? HomeFormat.water
        : HomeFormat.sleep;
    final percentage = HomeFormat.percentage(period.percentage);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(HomeFormat.goalLabel(period), style: textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(HomeFormat.goalDates(period), style: textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        Text(
          '${format(period.achieved)} de ${format(period.target)} no período',
          style: textTheme.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          label: '$percentage da meta, ${HomeFormat.goalDates(period)}',
          child: ExcludeSemantics(
            child: LinearProgressIndicator(
              // Apenas o desenho é limitado a 100%; o texto preserva o valor da API.
              value: period.percentage.clamp(0, 100) / 100,
              minHeight: 6,
              color: color,
              backgroundColor: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppSpacing.xs),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '$percentage da meta',
          style: textTheme.bodyMedium?.copyWith(color: color),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(HomeFormat.goalSource(period), style: textTheme.bodyMedium),
      ],
    );
  }
}
