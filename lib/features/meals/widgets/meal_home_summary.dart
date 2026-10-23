import 'package:flutter/material.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../home/widgets/home_format.dart';
import '../../home/widgets/home_surface.dart';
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
    super.key,
  });
  final Json? data;
  final bool loading, updating;
  final String? error;
  final VoidCallback onRetry, onRegister;
  final VoidCallback? onReview;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final color = theme.extension<AppFeatureColors>()!.editorial;
    final value = data;
    final count = value?['quantidadeRegistros'] as int? ?? 0;
    final nutrients = mealObjects(
      value?['totais'],
    ).map(MealNutrient.new).toList();
    MealNutrient? find(String code) {
      for (final item in nutrients) {
        if (item.code == code) return item;
      }
      return null;
    }

    String amount(String code) {
      final number = find(code)?.amount;
      return number == null ? '—' : HomeFormat.number(number, decimals: 1);
    }

    final body = Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(Icons.restaurant_outlined, color: color, size: 22),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text('Alimentação', style: textTheme.titleMedium),
              ),
              if (onReview != null)
                ExcludeSemantics(
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (value != null) ...[
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: amount('ENERGIA_KCAL'),
                    style: textTheme.headlineLarge,
                  ),
                  TextSpan(text: ' kcal', style: textTheme.titleMedium),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              count == 0
                  ? 'Ainda sem refeições registradas'
                  : '$count ${count == 1 ? 'refeição registrada' : 'refeições registradas'} no dia',
              style: textTheme.bodyMedium,
            ),
            if (count != 0) ...[
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.xl,
                runSpacing: AppSpacing.md,
                children: [
                  for (final code in [
                    'PROTEINAS_G',
                    'CARBOIDRATO_DISPONIVEL_G',
                    'GORDURAS_G',
                  ])
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${amount(code)} g', style: textTheme.titleMedium),
                        Text(
                          mealNutrients[code]!.$1,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                ],
              ),
              if (value['totaisCompletos'] != true ||
                  value['possuiEstimativas'] == true) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  [
                    if (value['totaisCompletos'] != true) 'Resumo parcial',
                    if (value['possuiEstimativas'] == true)
                      'Inclui estimativas',
                  ].join(' · '),
                  style: textTheme.bodySmall?.copyWith(color: color),
                ),
              ],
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
          if (error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              value == null
                  ? 'Não foi possível carregar a alimentação.'
                  : 'Não foi possível atualizar. Exibindo a leitura anterior deste dia.',
              style: textTheme.bodyMedium,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const Key('home.meal.retry'),
                onPressed: onRetry,
                child: const Text('Tentar novamente'),
              ),
            ),
          ],
        ],
      ),
    );
    return HomeSurface(
      key: const Key('home.meal.card'),
      accent: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: onReview != null,
            label: 'Ver refeições do dia',
            child: InkWell(
              key: const Key('home.meal.review'),
              onTap: onReview,
              child: body,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('home.meal.register'),
                onPressed: onRegister,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Registrar refeição'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
