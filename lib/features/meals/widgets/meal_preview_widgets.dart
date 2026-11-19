import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_images.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/meal_models.dart';
import '../providers/meal_flow_store.dart';

String mealScenarioLabel(MealSimulationScenario scenario) => switch (scenario) {
  MealSimulationScenario.success => 'Sucesso',
  MealSimulationScenario.withEstimation => 'Com estimativa',
  MealSimulationScenario.slow => 'Espera prolongada',
  MealSimulationScenario.recoverableFailure => 'Falha e nova tentativa',
  MealSimulationScenario.expiration => 'Expiração',
};

class MealSimulationMenu extends StatelessWidget {
  const MealSimulationMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<MealFlowStore>();
    return PopupMenuButton<MealSimulationScenario>(
      key: const Key('meal.scenarios'),
      tooltip: 'Cenários da prévia',
      icon: const Icon(Icons.tune_rounded),
      constraints: const BoxConstraints(maxWidth: 300),
      onSelected: store.selectScenario,
      itemBuilder: (_) => [
        const PopupMenuItem<MealSimulationScenario>(
          enabled: false,
          child: Text('Cenário de teste'),
        ),
        for (final value in MealSimulationScenario.values)
          PopupMenuItem(
            key: ValueKey('meal.scenario.${value.name}'),
            value: value,
            enabled: !store.busy && store.analysis == null,
            child: Row(
              children: [
                Icon(
                  store.scenario == value
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(mealScenarioLabel(value))),
              ],
            ),
          ),
        if (store.analysis != null)
          const PopupMenuItem<MealSimulationScenario>(
            enabled: false,
            child: Text('Descarte o rascunho para mudar de cenário.'),
          ),
      ],
    );
  }
}

class MealPreviewNotice extends StatelessWidget {
  const MealPreviewNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      'Prévia · análise simulada, sem registrar refeições',
      style: theme.textTheme.bodySmall,
      textAlign: TextAlign.center,
    );
  }
}

class MealPhotoView extends StatelessWidget {
  const MealPhotoView({required this.photo, required this.height, super.key});
  final MealPhoto? photo;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = photo;
    final cacheWidth =
        (MediaQuery.sizeOf(context).width *
                MediaQuery.devicePixelRatioOf(context))
            .round()
            .clamp(1, 1536);
    Widget failure(BuildContext context, Object error, StackTrace? stack) =>
        ColoredBox(
          color: scheme.surfaceContainer,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                'Esta foto não está mais disponível. Escolha uma nova imagem.',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
    return Semantics(
      image: selected != null,
      label: selected == null
          ? 'Fotografia ilustrativa de uma refeição'
          : 'Foto selecionada da sua refeição',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.hero),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: selected == null
              ? Image.asset(
                  AppImages.healthyFoodPrimary,
                  fit: BoxFit.cover,
                  cacheWidth: cacheWidth,
                  excludeFromSemantics: true,
                )
              : Image.file(
                  File(selected.path),
                  fit: BoxFit.contain,
                  cacheWidth: cacheWidth,
                  excludeFromSemantics: true,
                  errorBuilder: failure,
                ),
        ),
      ),
    );
  }
}

class MealInlineMessage extends StatelessWidget {
  const MealInlineMessage({required this.message, super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.extension<AppFeatureColors>()!.editorial;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('meal.message'),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(color: accent.withValues(alpha: 0.35)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, color: accent, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(message, style: theme.textTheme.bodyMedium)),
          ],
        ),
      ),
    );
  }
}

Future<bool> confirmMealDiscard(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Descartar este rascunho?'),
        content: const Text(
          'A foto e a análise desta prévia serão descartadas. Nenhuma refeição foi registrada.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Manter rascunho'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    ) ??
    false;

Future<void> showMealNextStep(
  BuildContext context,
  String feature,
) => showDialog<void>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: Text(feature),
    content: const Text(
      'Este caminho será implementado na próxima etapa. Nesta prévia, você pode fotografar ou escolher uma foto para experimentar a análise.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialogContext),
        child: const Text('Entendi'),
      ),
    ],
  ),
);
