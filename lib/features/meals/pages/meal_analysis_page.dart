import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/meal_models.dart';
import '../providers/meal_flow_store.dart';
import '../widgets/meal_preview_widgets.dart';

class MealAnalysisPage extends StatefulWidget {
  const MealAnalysisPage({super.key});

  @override
  State<MealAnalysisPage> createState() => _MealAnalysisPageState();
}

class _MealAnalysisPageState extends State<MealAnalysisPage>
    with WidgetsBindingObserver {
  late final MealFlowStore _store;
  bool _confirming = false;

  @override
  void initState() {
    super.initState();
    _store = context.read<MealFlowStore>();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      _store.setAppResumed(
        lifecycle == null || lifecycle == AppLifecycleState.resumed,
      );
      _store.setAnalysisVisible(true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _store.setAppResumed(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _store.setAnalysisVisible(false);
    super.dispose();
  }

  Future<void> _cancel() async {
    if (_confirming || _store.busy) return;
    _confirming = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancelar a análise?'),
        content: const Text(
          'O processamento será encerrado. Sua refeição ainda não foi registrada.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Continuar análise'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancelar análise'),
          ),
        ],
      ),
    );
    _confirming = false;
    if (mounted && confirmed == true) await _store.cancel();
  }

  void _entry() =>
      Navigator.pushReplacementNamed(context, AppRoutes.mealPreviewEntry);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accent = theme.extension<AppFeatureColors>()!.editorial;
    final store = context.watch<MealFlowStore>();
    final snapshot = store.analysis;
    final processing = snapshot?.isProcessing ?? false;
    final copy = _analysisCopy(snapshot);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final height = (MediaQuery.sizeOf(context).height * 0.27).clamp(
      140.0,
      240.0,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(processing ? 'Analisando refeição' : 'Análise da refeição'),
        actions: const [MealSimulationMenu()],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              key: const Key('meal.analysis.scroll'),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              children: [
                if (store.photo != null) ...[
                  MealPhotoView(photo: store.photo, height: height),
                  const SizedBox(height: AppSpacing.xxl),
                ],
                Row(
                  children: [
                    SizedBox.square(
                      key: processing ? const Key('meal.indicator') : null,
                      dimension: 28,
                      child: processing
                          ? ExcludeSemantics(
                              child: reducedMotion
                                  ? Icon(
                                      Icons.hourglass_empty_rounded,
                                      key: const Key('meal.indicator.static'),
                                      color: accent,
                                    )
                                  : CircularProgressIndicator(
                                      key: const Key('meal.indicator.motion'),
                                      color: accent,
                                      strokeWidth: 2.5,
                                    ),
                            )
                          : Icon(
                              _statusIcon(snapshot),
                              color: accent,
                              size: 28,
                            ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        copy.eyebrow,
                        style: textTheme.labelLarge?.copyWith(color: accent),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Semantics(
                  liveRegion: true,
                  child: AnimatedSwitcher(
                    duration: reducedMotion
                        ? Duration.zero
                        : AppMotion.standard,
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.topLeft,
                      children: [...previousChildren, ?currentChild],
                    ),
                    child: Text(
                      copy.title,
                      key: ValueKey(copy.title),
                      style: textTheme.headlineSmall,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  copy.body,
                  style: textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (store.error != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  MealInlineMessage(message: store.error!),
                ],
                const SizedBox(height: AppSpacing.xxl),
                if (processing) ...[
                  Text(
                    'Pode sair desta tela e retomar pelo rascunho enquanto o aplicativo permanecer aberto.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton.tonalIcon(
                    key: const Key('meal.continueLater'),
                    onPressed: store.busy ? null : () => Navigator.pop(context),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    icon: const Icon(Icons.schedule_rounded),
                    label: const Text('Continuar depois'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton.icon(
                    key: const Key('meal.cancel'),
                    onPressed: store.busy ? null : _cancel,
                    icon: const Icon(Icons.close_rounded),
                    label: Text(
                      store.changingAnalysis
                          ? 'Cancelando…'
                          : 'Cancelar análise',
                    ),
                  ),
                ] else ...[
                  if (snapshot?.canReprocess == true) ...[
                    FilledButton.icon(
                      key: const Key('meal.retry'),
                      onPressed: store.busy ? null : store.reprocess,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(
                        store.busy ? 'Preparando…' : 'Tentar novamente',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  OutlinedButton.icon(
                    key: const Key('meal.returnEntry'),
                    onPressed: store.busy ? null : _entry,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    icon: const Icon(Icons.restaurant_outlined),
                    label: const Text('Voltar ao registro'),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'A refeição só será registrada depois da sua confirmação.',
                  style: textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                const MealPreviewNotice(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

IconData _statusIcon(MealAnalysisSnapshot? snapshot) =>
    switch (snapshot?.state) {
      MealAnalysisState.awaitingConfirmation ||
      MealAnalysisState.confirmed => Icons.check_circle_outline_rounded,
      MealAnalysisState.failed => Icons.cloud_off_outlined,
      MealAnalysisState.expired => Icons.history_rounded,
      _ => Icons.info_outline_rounded,
    };

({String eyebrow, String title, String body}) _analysisCopy(
  MealAnalysisSnapshot? snapshot,
) => switch (snapshot?.state) {
  MealAnalysisState.receivingImage => (
    eyebrow: 'Preparando sua foto',
    title: 'Tudo começa pelo seu prato',
    body: 'Estamos preparando a foto para a demonstração da análise.',
  ),
  MealAnalysisState.pending => (
    eyebrow: 'Foto recebida na prévia',
    title: 'Aguardando processamento',
    body:
        'Sua foto está pronta. A análise começará em instantes nesta simulação.',
  ),
  MealAnalysisState.processing => switch (snapshot?.stage) {
    MealAnalysisStage.catalog => (
      eyebrow: 'Consultando o catálogo',
      title: 'Buscando os alimentos',
      body:
          'Nesta etapa, o fluxo procura alimentos semelhantes no catálogo nutricional.',
    ),
    MealAnalysisStage.correlation => (
      eyebrow: 'Conferindo as correspondências',
      title: 'Encontrando a melhor combinação',
      body:
          'Estamos simulando a conferência dos alimentos e das porções para sua revisão.',
    ),
    MealAnalysisStage.estimation => (
      eyebrow: 'Estimando informações nutricionais',
      title: 'Preparando uma estimativa',
      body:
          'Este cenário demonstra a etapa opcional de estimativa para alimentos sem equivalente adequado.',
    ),
    _ => (
      eyebrow: 'Analisando a foto',
      title: 'Identificando os alimentos',
      body: 'Estamos preparando os alimentos e as porções para você conferir.',
    ),
  },
  MealAnalysisState.awaitingConfirmation || MealAnalysisState.confirmed => (
    eyebrow: 'Prévia concluída',
    title: 'Análise concluída',
    body:
        'A demonstração terminou. A revisão dos alimentos será implementada na próxima etapa. Nenhuma refeição foi registrada.',
  ),
  MealAnalysisState.failed => (
    eyebrow: 'Vamos tentar de novo?',
    title: 'A análise não pôde ser concluída',
    body:
        snapshot?.failureMessage ??
        'Não foi possível concluir a análise agora. Sua foto foi mantida.',
  ),
  MealAnalysisState.cancelled => (
    eyebrow: 'Processamento encerrado',
    title: 'Análise cancelada',
    body:
        'Você pode voltar ao registro e escolher uma nova foto. Nenhuma refeição foi registrada.',
  ),
  MealAnalysisState.expired => (
    eyebrow: 'É hora de recomeçar',
    title: 'Esta análise expirou',
    body: 'Volte ao registro para começar outra análise com uma nova foto.',
  ),
  _ => (
    eyebrow: 'Nenhuma análise em andamento',
    title: 'Escolha a foto da sua refeição',
    body:
        'Volte ao registro para fotografar ou escolher uma imagem da galeria.',
  ),
};
