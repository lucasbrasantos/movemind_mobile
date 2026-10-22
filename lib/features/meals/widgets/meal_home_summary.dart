import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../records/models/record_models.dart';
import '../../records/models/record_review_request.dart';
import '../models/nutrition_models.dart';
import '../providers/meal_store.dart';
import 'nutrition_widgets.dart';

class MealHomeSummary extends StatelessWidget {
  const MealHomeSummary({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<MealStore?>();
    if (store == null) return const SizedBox.shrink();
    final data = store.dailySummary;
    final totals = mealObjects(data?['totais']).map(MealNutrient.new).toList();
    MealNutrient? find(String code) {
      for (final n in totals) {
        if (n.code == code) return n;
      }
      return null;
    }

    return MealCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Alimentação de hoje', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          if (store.summaryLoading) const LinearProgressIndicator(),
          if (store.summaryError != null) ...[
            const Text('O resumo nutricional não está disponível agora.'),
            TextButton(
              onPressed: () => store.loadSummary(force: true),
              child: const Text('Atualizar resumo'),
            ),
          ] else if (data != null) ...[
            if ((data['quantidadeRegistros'] as int? ?? 0) == 0)
              const Text('Nenhuma refeição registrada hoje.')
            else ...[
              Text(
                find('ENERGIA_KCAL')?.display ?? '— kcal',
                style: theme.textTheme.headlineSmall,
              ),
              Text(
                '${data['quantidadeRegistros']} refeições${data['totaisCompletos'] == true ? '' : ' · Resumo parcial'}${data['possuiEstimativas'] == true ? ' · Inclui estimativas' : ''}',
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final code in [
                    'CARBOIDRATO_DISPONIVEL_G',
                    'PROTEINAS_G',
                    'GORDURAS_G',
                  ])
                    Text(
                      '${mealNutrients[code]!.$1}: ${find(code)?.display ?? '— g'}',
                    ),
                ],
              ),
            ],
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.mealEntry),
                child: const Text('Registrar refeição'),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.recordsReview,
                  arguments: RecordReviewRequest(
                    RecordHabit.meal,
                    brasiliaNow(),
                  ),
                ),
                child: const Text('Ver refeições do dia'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
