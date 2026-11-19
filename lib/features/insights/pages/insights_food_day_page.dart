import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../home/widgets/home_format.dart';
import '../../meals/models/nutrition_models.dart';
import '../../records/models/record_models.dart';
import '../../records/models/record_review_request.dart';
import '../data/insights_service.dart';
import '../models/insights_models.dart';
import '../widgets/insights_widgets.dart';

class InsightsFoodDayPage extends StatelessWidget {
  const InsightsFoodDayPage({required this.request, super.key});
  final InsightsFoodDayRequest request;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        '${HomeFormat.weekday(request.day.date)}, ${HomeFormat.date(request.day.date)}',
      ),
    ),
    body: InsightsContent(children: [InsightsFoodDayContent(request: request)]),
  );
}

class InsightsFoodDayContent extends StatefulWidget {
  const InsightsFoodDayContent({
    required this.request,
    this.mealsFirst = false,
    super.key,
  });
  final InsightsFoodDayRequest request;
  final bool mealsFirst;

  @override
  State<InsightsFoodDayContent> createState() => _InsightsFoodDayContentState();
}

class _InsightsFoodDayContentState extends State<InsightsFoodDayContent> {
  late Future<List<MealNutrition>> _meals;

  @override
  void initState() {
    super.initState();
    _meals = _readMeals();
  }

  Future<List<MealNutrition>> _readMeals() =>
      context.read<InsightsService>().mealsOn(widget.request.day.date);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppFeatureColors>()!;
    final day = widget.request.day;
    final nutrient = widget.request.nutrient;
    final accent = nutrientAccent(colors, nutrient);
    final summary = DomainSurface(
      accent: accent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: accent.withValues(alpha: .15),
                foregroundColor: accent,
                child: Icon(nutrientIcon(nutrient), size: 28),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  nutrient == InsightsNutrient.protein
                      ? 'Proteínas registradas'
                      : nutrient.label,
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (day.value != null)
            InsightsHeroMetric(
              value: insightsAmount(day.value, nutrient.unit),
              accent: accent,
            )
          else
            Text(
              day.meals == 0
                  ? 'Sem refeições registradas'
                  : 'Valor indisponível',
            ),
          if (day.goal != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                'Meta do dia · ${insightsAmount(day.goal, nutrient.unit)}',
              ),
            ),
          InsightsDataNotes(partial: day.partial, estimated: day.estimated),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.mealsFirst) ...[
          summary,
          const SizedBox(height: AppSpacing.lg),
        ],
        Text('Por refeição', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        FutureBuilder<List<MealNutrition>>(
          future: _meals,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done ||
                snapshot.hasError) {
              return InsightsStatus(
                error:
                    snapshot.connectionState == ConnectionState.done &&
                        snapshot.hasError
                    ? FailureMessages.message(
                        snapshot.error!,
                        operation: FailureOperation.load,
                        subject: 'as refeições do dia',
                      )
                    : null,
                onRetry: () => setState(() => _meals = _readMeals()),
              );
            }
            final meals = snapshot.requireData;
            if (meals.isEmpty) return const Text('Nenhuma refeição neste dia.');
            return Column(
              children: [
                for (final meal in meals)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _MealContribution(
                      key: ValueKey(meal.id),
                      meal: meal,
                      nutrient: nutrient,
                      accent: accent,
                      mealAccent: colors.meal,
                    ),
                  ),
              ],
            );
          },
        ),
        if (widget.mealsFirst) ...[
          const SizedBox(height: AppSpacing.lg),
          summary,
        ],
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton(
          onPressed: () => unawaited(
            Navigator.pushNamed(
              context,
              AppRoutes.mealRecords,
              arguments: RecordReviewRequest(RecordHabit.meal, day.date),
            ),
          ),
          child: const Text('Ver refeições no histórico'),
        ),
      ],
    );
  }
}

class _MealContribution extends StatelessWidget {
  const _MealContribution({
    required this.meal,
    required this.nutrient,
    required this.accent,
    required this.mealAccent,
    super.key,
  });
  final MealNutrition meal;
  final InsightsNutrient nutrient;
  final Color accent, mealAccent;

  MealNutrient? _itemNutrient(NutritionItem item) {
    for (final value in item.nutrients) {
      if (value.code == nutrient.code && value.unit == nutrient.unit) {
        return value;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final time = meal.dateTime;
    final clock =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    final subtotal = meal.total(nutrient.code);
    return DomainSurface(
      accent: scheme.outline,
      child: ExpansionTile(
        initiallyExpanded: true,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: CircleAvatar(
          backgroundColor: mealAccent.withValues(alpha: .14),
          foregroundColor: mealAccent,
          child: const Icon(Icons.restaurant_rounded),
        ),
        title: Text(meal.description, style: theme.textTheme.titleMedium),
        subtitle: Text(
          '$clock · ${insightsAmount(subtotal?.amount, nutrient.unit)}',
          style: theme.textTheme.bodyMedium?.copyWith(color: accent),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        children: [
          if (subtotal != null && !subtotal.complete)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.xs),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Subtotal parcial'),
              ),
            ),
          for (final item in meal.items)
            _FoodContribution(name: item.name, value: _itemNutrient(item)),
        ],
      ),
    );
  }
}

class _FoodContribution extends StatelessWidget {
  const _FoodContribution({required this.name, required this.value});
  final String name;
  final MealNutrient? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final nutrient = value;
    final label =
        nutrient == null || (nutrient.amount == null && !nutrient.trace)
        ? '—'
        : nutrient.display;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, color: scheme.outlineVariant),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              Text(name),
              Semantics(
                label: label == '—' ? 'Valor indisponível' : label,
                excludeSemantics: true,
                child: Text(label, style: theme.textTheme.bodyMedium),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
