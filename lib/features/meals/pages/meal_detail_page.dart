import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../records/widgets/record_date_time_field.dart';
import '../models/nutrition_models.dart';
import '../providers/meal_store.dart';
import '../widgets/nutrition_widgets.dart';

class MealDetailPage extends StatefulWidget {
  const MealDetailPage({required this.id, super.key});
  final int id;
  @override
  State<MealDetailPage> createState() => _MealDetailPageState();
}

class _MealDetailPageState extends State<MealDetailPage> {
  MealNutrition? _meal;
  String? _error;
  bool _loading = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final meal = await context.read<MealStore>().service.get(widget.id);
      if (mounted) setState(() => _meal = meal);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = FailureMessages.message(
            e,
            operation: FailureOperation.load,
            subject: 'a refeição',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meal = _meal;
    final store = context.watch<MealStore>();
    return MealFrame(
      title: 'Sua refeição',
      children: [
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) MealNotice(_error!, action: _load),
        if (store.refreshWarning != null)
          MealNotice(
            store.refreshWarning!,
            action: store.retryUpdates,
            label: 'Atualizar dados',
          ),
        const MealFlowMessages(),
        if (meal != null) ...[
          Text(meal.description, style: theme.textTheme.headlineSmall),
          Text(
            '${recordDateLabel(meal.dateTime)} · ${recordHourLabel(meal.dateTime)} · Brasília',
          ),
          if (meal.hasPhoto) MealPrivatePhoto(id: meal.id),
          MealTotals(nutrition: meal),
          Text('Alimentos do prato', style: theme.textTheme.titleLarge),
          for (final item in meal.items)
            MealCard(
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(item.name),
                subtitle: Text(
                  '${mealAmount(item.grams, precision: 3)} g · ${mealSourceLabel(item.source)}',
                ),
                children: [
                  if (item.notes != null) Text(item.notes!),
                  const Text('Nutrientes nesta porção'),
                  for (final n in item.nutrients)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text('${n.name}: ${n.preciseDisplay}'),
                      ),
                    ),
                  if (item.nutrients.isEmpty)
                    const Text(
                      'Nutrientes não informados. O resumo é parcial.',
                    ),
                ],
              ),
            ),
          if (meal.category != null || meal.notes != null)
            ExpansionTile(
              title: const Text('Detalhes da refeição'),
              children: [
                if (meal.category != null)
                  ListTile(
                    title: const Text('Categoria'),
                    subtitle: Text(meal.category!),
                  ),
                if (meal.notes != null)
                  ListTile(
                    title: const Text('Observações'),
                    subtitle: Text(meal.notes!),
                  ),
              ],
            ),
          OutlinedButton.icon(
            onPressed: store.busy
                ? null
                : () async {
                    await store.restore();
                    if (store.hasDraft && context.mounted) {
                      if (!await confirmMealAction(
                        context,
                        'Há um rascunho em andamento',
                        'Deseja descartá-lo para editar esta refeição?',
                      )) {
                        return;
                      }
                      await store.discard();
                    }
                    if (store.hasDraft) return;
                    final success = await store.beginEdit(meal);
                    if (context.mounted && success) {
                      await Navigator.pushNamed(context, AppRoutes.mealReview);
                      if (mounted) _load();
                    }
                  },
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar refeição'),
          ),
          TextButton.icon(
            onPressed: store.busy
                ? null
                : () async {
                    if (!await confirmMealAction(
                      context,
                      'Excluir refeição?',
                      'Esta refeição e a foto serão removidas do seu histórico.',
                    )) {
                      return;
                    }
                    final removed = await store.deleteMeal(meal);
                    if (context.mounted && removed) {
                      AppFeedback.show(context, 'Refeição excluída.');
                      Navigator.pop(context);
                    }
                  },
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Excluir refeição'),
          ),
        ],
      ],
    );
  }
}
