import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../records/models/record_models.dart';
import '../../records/widgets/record_date_time_field.dart';
import '../providers/meal_store.dart';
import '../models/meal_models.dart';
import '../widgets/meal_preview_widgets.dart';
import '../widgets/nutrition_widgets.dart';

class MealReviewPage extends StatefulWidget {
  const MealReviewPage({super.key});
  @override
  State<MealReviewPage> createState() => _MealReviewPageState();
}

class _MealReviewPageState extends State<MealReviewPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final store = context.read<MealStore>();
      await store.restore();
      if (store.draft?.analysisId != null) await store.refreshAnalysis();
      store.retryPreview();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<MealStore>();
    final draft = store.draft;
    final invalidAnalysis =
        draft?.analysisId != null &&
        store.analysis != null &&
        store.analysis!.state != MealAnalysisState.awaitingConfirmation;
    final disabled = store.busy || store.locked || invalidAnalysis;
    if (draft == null) {
      return MealFrame(
        title: 'Revisar refeição',
        children: [
          if (store.completed != null)
            FilledButton(
              onPressed: () => Navigator.pushReplacementNamed(
                context,
                AppRoutes.mealDetail,
                arguments: store.completed!.id,
              ),
              child: const Text('Ver refeição registrada'),
            )
          else
            const Text('Nenhum rascunho em andamento.'),
          const MealFlowMessages(),
          if (invalidAnalysis)
            MealNotice(
              'Esta análise não está mais disponível para confirmação.',
              label: 'Consultar análise',
              action: () => Navigator.pushReplacementNamed(
                context,
                AppRoutes.mealAnalysis,
              ),
            ),
        ],
      );
    }
    return MealFrame(
      title: store.editing ? 'Editar refeição' : 'Revisar refeição',
      children: [
        if (store.editing)
          const Text(
            'A porção usa os nutrientes históricos. Trocar um alimento carrega uma nova base.',
          ),
        if (store.photo != null) MealPhotoView(photo: store.photo, height: 140),
        if (store.photo == null && draft.analysisId != null)
          MealPrivatePhoto(id: draft.analysisId!, analysis: true, height: 140),
        Text('Seu prato', style: theme.textTheme.headlineSmall),
        const Text(
          'Confira os alimentos e as porções. Troque somente o que precisar.',
        ),
        const MealFlowMessages(),
        if (draft.pendingManual != null)
          MealNotice(
            'Você tem um alimento manual em edição.',
            label: 'Continuar alimento',
            action: () => Navigator.pushNamed(
              context,
              AppRoutes.mealManual,
              arguments: draft.pendingReplacing,
            ),
          ),
        if (draft.items.isEmpty)
          MealNotice(
            'Nenhum alimento identificado. Você pode buscar no catálogo, adicionar manualmente ou descartar e usar outra foto.',
          ),
        for (final item in draft.items)
          MealCard(
            key: ValueKey(item.key),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remover ${item.name}',
                      onPressed: disabled
                          ? null
                          : () async {
                              if (await confirmMealAction(
                                context,
                                'Remover alimento?',
                                '${item.name} sairá deste prato.',
                              )) {
                                store.removeItem(item.key);
                              }
                            },
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  mealSourceLabel(item.source),
                  style: theme.textTheme.labelMedium,
                ),
                if (!item.resolved)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      item.reason ??
                          'Escolha uma correspondência ou cadastre este alimento.',
                    ),
                  ),
                if (item.confidence != null &&
                    item.confidence! < 0.6 &&
                    item.resolved)
                  const Text('Confira este alimento com atenção.'),
                const SizedBox(height: AppSpacing.md),
                MealPortionEditor(item: item, disabled: disabled),
              ],
            ),
          ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: disabled
                  ? null
                  : () => Navigator.pushNamed(context, AppRoutes.mealCatalog),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Adicionar alimento'),
            ),
            TextButton(
              onPressed: disabled
                  ? null
                  : () => Navigator.pushNamed(context, AppRoutes.mealManual),
              child: const Text('Cadastro manual'),
            ),
          ],
        ),
        if (draft.pendingManual != null)
          TextButton(
            onPressed: disabled ? null : store.clearPendingManual,
            child: const Text('Descartar edição do alimento manual'),
          ),
        if (store.analysis?.warnings.isNotEmpty == true)
          ExpansionTile(
            title: const Text('Observações da análise'),
            children: [
              for (final warning in store.analysis!.warnings)
                ListTile(title: Text(warning)),
            ],
          ),
        ExpansionTile(
          key: ValueKey('meal.metadata.${draft.mealId}.${draft.version}'),
          title: const Text('Detalhes da refeição'),
          subtitle: Text(
            '${draft.description} · ${recordDateLabel(DateTime.parse(draft.date))}',
          ),
          childrenPadding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            TextFormField(
              initialValue: draft.description,
              enabled: !disabled,
              maxLength: 255,
              decoration: const InputDecoration(labelText: 'Descrição'),
              onChanged: (v) {
                draft.description = v;
                store.changed(metadata: true);
              },
            ),
            RecordDateTimeField(
              label: 'Data e hora de Brasília',
              value: DateTime.parse(draft.date),
              onChanged: (v) {
                if (!disabled &&
                    v != null &&
                    recordTimestamp(v) !=
                        recordTimestamp(DateTime.parse(draft.date))) {
                  draft.date = recordTimestamp(v);
                  store.changed(metadata: true);
                }
              },
            ),
            TextFormField(
              initialValue: draft.category,
              enabled: !disabled,
              maxLength: 255,
              decoration: const InputDecoration(
                labelText: 'Categoria (opcional)',
              ),
              onChanged: (v) {
                draft.category = v;
                store.changed(metadata: true);
              },
            ),
            TextFormField(
              initialValue: draft.notes,
              enabled: !disabled,
              maxLength: 512,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Observações (opcional)',
              ),
              onChanged: (v) {
                draft.notes = v;
                store.changed(metadata: true);
              },
            ),
          ],
        ),
        if (store.previewLoading) const LinearProgressIndicator(),
        if (store.previewError != null)
          MealNotice(
            store.previewError!,
            action: store.retryPreview,
            label: 'Atualizar prévia',
          ),
        if (store.preview != null)
          MealTotals(
            nutrition: store.preview!,
            partial: store.partial,
            compact: true,
          ),
        FilledButton(
          onPressed: disabled
              ? null
              : () async {
                  final editing = store.editing;
                  final value = await store.confirm();
                  if (context.mounted && value != null && !store.hasDraft) {
                    AppFeedback.show(
                      context,
                      editing ? 'Refeição atualizada.' : 'Refeição registrada.',
                    );
                    Navigator.pushReplacementNamed(
                      context,
                      AppRoutes.mealDetail,
                      arguments: value.id,
                    );
                  }
                },
          child: Text(
            store.busy
                ? 'Salvando…'
                : store.editing
                ? 'Salvar alterações'
                : 'Confirmar e registrar',
          ),
        ),
        TextButton(
          onPressed: disabled
              ? null
              : () async {
                  if (await confirmMealAction(
                    context,
                    'Descartar rascunho?',
                    'As alterações não confirmadas serão apagadas.',
                  )) {
                    await store.discard();
                    if (context.mounted && !store.hasDraft) {
                      Navigator.pop(context);
                    }
                  }
                },
          child: const Text('Descartar rascunho'),
        ),
      ],
    );
  }
}
