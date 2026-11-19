import 'package:flutter/material.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../../shared/widgets/domain_empty_message.dart';
import '../../../shared/widgets/metric_text.dart';
import '../../home/widgets/home_format.dart';
import '../models/nutrition_models.dart';

class MealHomeSummary extends StatelessWidget {
  const MealHomeSummary({
    required this.data,
    required this.loading,
    required this.updating,
    required this.error,
    required this.onRetry,
    required this.onRegister,
    this.onReview,
    this.onDefineGoals,
    this.showRegister = true,
    this.scope = 'home',
    super.key,
  });
  final Json? data;
  final bool showRegister;
  final String scope;
  final bool loading, updating;
  final String? error;
  final VoidCallback onRetry, onRegister;
  final VoidCallback? onReview, onDefineGoals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final colors = theme.extension<AppFeatureColors>()!;
    final color = colors.meal;
    final value = data;
    final count = value?['quantidadeRegistros'] as int? ?? 0;
    final empty = scope == 'home' && value != null && count == 0;
    final offerRegister =
        showRegister || (empty && !loading && !updating && error == null);
    final progress = value == null
        ? null
        : MealNutritionProgress.fromSummary(value);
    final body = Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.restaurant_rounded, color: color, size: 22),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Balanço nutricional',
                    style: textTheme.titleMedium,
                  ),
                ),
              ),
              if (onReview != null)
                ExcludeSemantics(
                  child: Icon(Icons.chevron_right_rounded, color: color),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          if (empty) ...[
            DomainEmptyMessage(
              title: 'Seu primeiro registro começa aqui',
              message:
                  'Adicione uma refeição para conhecer o balanço deste dia.',
              accent: color,
            ),
          ] else if (progress != null) ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final tight =
                    constraints.maxWidth < 340 &&
                    MediaQuery.textScalerOf(context).scale(16) <= 20;
                final calorie = _CalorieRing(
                  value: progress.calories,
                  color: color,
                  compact: tight,
                );
                final macros = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _MacroBar(
                      label: 'Proteínas',
                      value: progress.protein,
                      color: colors.protein,
                      id: '$scope.protein',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _MacroBar(
                      label: 'Carboidratos',
                      value: progress.carbohydrates,
                      color: colors.carbohydrate,
                      id: '$scope.carbohydrate',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _MacroBar(
                      label: 'Gorduras',
                      value: progress.fat,
                      color: colors.fat,
                      id: '$scope.fat',
                    ),
                  ],
                );
                final circleWidth = _CalorieRing.diameter(
                  context,
                  progress.calories,
                  constraints.maxWidth,
                  compact: tight,
                );
                // O gráfico muda de composição antes de comprimir valores/fontes.
                final macroWidth =
                    constraints.maxWidth - circleWidth - AppSpacing.md;
                final amountStyle = textTheme.bodySmall!;
                final widestValue =
                    [progress.protein, progress.carbohydrates, progress.fat]
                        .map(
                          (v) => MetricText.width(
                            context,
                            _reading(v, 'g'),
                            amountStyle,
                          ),
                        )
                        .fold<double>(0, (a, b) => a > b ? a : b);
                final beside =
                    macroWidth >=
                        MetricText.width(
                              context,
                              'Carboidratos',
                              textTheme.bodySmall!,
                            ) +
                            11 &&
                    macroWidth >= widestValue &&
                    MediaQuery.textScalerOf(context).scale(16) <= 20;
                return beside
                    ? Row(
                        key: const Key('nutrition.graph.row'),
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(width: circleWidth, child: calorie),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(child: macros),
                        ],
                      )
                    : Column(
                        key: const Key('nutrition.graph.column'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.center,
                            child: SizedBox(width: circleWidth, child: calorie),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          macros,
                        ],
                      );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              count == 0
                  ? 'Ainda sem refeições registradas'
                  : '$count ${count == 1 ? 'refeição registrada' : 'refeições registradas'} no dia',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (value!['totaisCompletos'] != true ||
                value['possuiEstimativas'] == true) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                [
                  if (value['totaisCompletos'] != true) 'Resumo parcial',
                  if (value['possuiEstimativas'] == true) 'Inclui estimativas',
                ].join(' · '),
                style: textTheme.bodySmall?.copyWith(color: color),
              ),
            ],
          ] else if (loading) ...[
            const Text('Carregando alimentação…'),
            const SizedBox(height: AppSpacing.md),
            if (MediaQuery.disableAnimationsOf(context))
              const Icon(Icons.hourglass_empty_rounded)
            else
              const LinearProgressIndicator(),
          ] else if (error == null)
            const Text('O resumo alimentar ainda não está disponível.'),
          if (value != null && (loading || updating)) ...[
            const SizedBox(height: AppSpacing.md),
            Text('Atualizando…', style: textTheme.bodySmall),
          ],
        ],
      ),
    );
    return DomainSurface(
      key: Key('$scope.meal.card'),
      accent: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: onReview != null,
            label: 'Ver refeições do dia',
            child: InkWell(
              key: Key('$scope.meal.review'),
              onTap: onReview,
              child: body,
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    value == null
                        ? 'Não foi possível carregar a alimentação.'
                        : 'Não foi possível atualizar. Exibindo a leitura anterior deste dia.',
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: Key('$scope.meal.retry'),
                      onPressed: onRetry,
                      child: const Text('Tentar novamente'),
                    ),
                  ),
                ],
              ),
            ),
          if (offerRegister ||
              (progress?.hasMissingTargets == true && onDefineGoals != null))
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (offerRegister)
                    OutlinedButton.icon(
                      key: Key('$scope.meal.register'),
                      onPressed: onRegister,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: color,
                        side: BorderSide(color: color.withValues(alpha: .5)),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(
                        empty
                            ? 'Fazer primeiro registro'
                            : 'Registrar refeição',
                      ),
                    ),
                  if (progress?.hasMissingTargets == true &&
                      onDefineGoals != null)
                    TextButton(
                      key: Key('$scope.meal.goals'),
                      onPressed: onDefineGoals,
                      child: const Text('Definir metas'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String _reading(MealNutrientProgress value, String unit) {
  final consumed = value.consumed == null
      ? '—'
      : HomeFormat.grouped(value.consumed!);
  return value.target == null
      ? '$consumed $unit'
      : '$consumed / ${HomeFormat.grouped(value.target!)} $unit';
}

class _MacroBar extends StatelessWidget {
  const _MacroBar({
    required this.label,
    required this.value,
    required this.color,
    required this.id,
  });
  final String label, id;
  final MealNutrientProgress value;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final reading = _reading(value, 'g');
    final labelWidget = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: textTheme.bodySmall),
      ],
    );
    final amount = MetricText(reading, style: textTheme.bodySmall);
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final needed =
                  MetricText.width(context, label, textTheme.bodySmall!) +
                  11 +
                  AppSpacing.sm +
                  MetricText.width(context, reading, textTheme.bodySmall!);
              return needed <= constraints.maxWidth
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        labelWidget,
                        const SizedBox(width: AppSpacing.sm),
                        amount,
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        labelWidget,
                        const SizedBox(height: AppSpacing.xs),
                        amount,
                      ],
                    );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              key: Key('$id.progress'),
              value: value.percent == null
                  ? 0
                  : value.percent!.clamp(0, 100) / 100,
              minHeight: 7,
              borderRadius: BorderRadius.circular(AppRadii.control),
              color: color,
              backgroundColor: scheme.onSurface.withValues(alpha: .09),
            ),
          ),
          if (value.target == null || value.percent != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              value.target == null
                  ? 'Sem meta definida'
                  : '${HomeFormat.percentage(value.percent!)}${value.partial ? ' · parcial' : ''}',
              style: textTheme.labelSmall?.copyWith(
                color: value.target == null ? scheme.onSurfaceVariant : color,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CalorieRing extends StatelessWidget {
  const _CalorieRing({
    required this.value,
    required this.color,
    this.compact = false,
  });
  final MealNutrientProgress value;
  final Color color;
  final bool compact;
  static double diameter(
    BuildContext context,
    MealNutrientProgress value,
    double available, {
    bool compact = false,
  }) {
    final label =
        '${value.consumed == null ? '—' : HomeFormat.grouped(value.consumed!)} kcal';
    final textTheme = Theme.of(context).textTheme;
    final consumedWidth = MetricText.width(
      context,
      label,
      textTheme.titleLarge!.copyWith(
        fontSize: compact ? AppGoalMetrics.compactNutritionValueFontSize : null,
      ),
    );
    final targetWidth = value.target == null
        ? 0.0
        : MetricText.width(
            context,
            '/ ${HomeFormat.grouped(value.target!)} kcal',
            textTheme.bodySmall!,
          );
    final width = consumedWidth > targetWidth ? consumedWidth : targetWidth;
    final minimum = compact ? AppGoalMetrics.compactNutritionRing : 144.0;
    return (width + (compact ? 28 : 42)).clamp(
      minimum,
      available < minimum ? minimum : available,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: CircularProgressIndicator(
                key: const Key('nutrition.calories.progress'),
                value: value.percent == null
                    ? 0
                    : value.percent!.clamp(0, 100) / 100,
                strokeWidth: 9,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: color.withValues(alpha: .14),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(compact ? 12 : 18),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.local_fire_department_rounded,
                    color: color,
                    size: compact ? 20 : 24,
                  ),
                ),
                SizedBox(height: compact ? AppSpacing.xs : AppSpacing.sm),
                MetricText(
                  '${value.consumed == null ? '—' : HomeFormat.grouped(value.consumed!)} kcal',
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: compact
                        ? AppGoalMetrics.compactNutritionValueFontSize
                        : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (value.target != null)
                  MetricText(
                    '/ ${HomeFormat.grouped(value.target!)} kcal',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else
                  Text(
                    'Sem meta definida',
                    textAlign: TextAlign.center,
                    style: textTheme.labelSmall,
                  ),
                if (value.percent != null)
                  Text(
                    '${HomeFormat.percentage(value.percent!)}${value.partial ? ' · parcial' : ''}',
                    textAlign: TextAlign.center,
                    style: textTheme.labelSmall?.copyWith(color: color),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
