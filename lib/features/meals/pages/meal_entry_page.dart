import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/tonal_card.dart';
import '../models/meal_models.dart';
import '../providers/meal_flow_store.dart';
import '../widgets/meal_preview_widgets.dart';

class MealEntryPage extends StatefulWidget {
  const MealEntryPage({super.key});

  @override
  State<MealEntryPage> createState() => _MealEntryPageState();
}

class _MealEntryPageState extends State<MealEntryPage> {
  final _scroll = ScrollController();
  bool _confirming = false;
  bool _showDraft = false;

  @override
  void initState() {
    super.initState();
    _showDraft = context.read<MealFlowStore>().hasDraft;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MealFlowStore>().checkInterruptedCapture();
    });
  }

  Future<void> _pick(MealPhotoSource source) async {
    final store = context.read<MealFlowStore>();
    if (_confirming || store.busy) return;
    final replace = store.analysis != null;
    if (replace) {
      _confirming = true;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Começar outra refeição?'),
          content: const Text(
            'Ao escolher uma nova foto, a análise anterior será descartada. Se cancelar a seleção, seu rascunho será mantido.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Manter rascunho'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Escolher nova foto'),
            ),
          ],
        ),
      );
      _confirming = false;
      if (!mounted || confirmed != true) return;
    }
    final selected = await store.selectPhoto(
      source,
      replaceAnalysis: replace,
      captureCamera: source == MealPhotoSource.camera
          ? () => Navigator.pushNamed<MealPhoto>(context, AppRoutes.mealCamera)
          : null,
    );
    if (mounted && selected) {
      setState(() => _showDraft = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        if (MediaQuery.disableAnimationsOf(context)) {
          _scroll.jumpTo(0);
        } else {
          _scroll.animateTo(
            0,
            duration: AppMotion.standard,
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _analyse() async {
    final store = context.read<MealFlowStore>();
    if (_confirming || store.busy) return;
    final ready = store.analysis != null || await store.start();
    if (!mounted || !ready) return;
    Navigator.pushReplacementNamed(context, AppRoutes.mealPreviewAnalysis);
  }

  Future<void> _discard() async {
    if (_confirming) return;
    _confirming = true;
    final confirmed = await confirmMealDiscard(context);
    _confirming = false;
    if (!mounted || !confirmed) return;
    final discarded = await context.read<MealFlowStore>().discard();
    if (mounted && discarded) setState(() => _showDraft = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accent = theme.extension<AppFeatureColors>()!.editorial;
    final store = context.watch<MealFlowStore>();
    final selected = store.photo != null;
    final hasAnalysis = store.analysis != null;
    final showDraft = _showDraft && store.hasDraft;
    final photoHeight = (MediaQuery.sizeOf(context).height * 0.22).clamp(
      140.0,
      200.0,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar refeição'),
        actions: const [MealSimulationMenu()],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              key: const Key('meal.entry.scroll'),
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              children: [
                if (showDraft) ...[
                  TonalCard(
                    accent: accent,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Seu rascunho está aqui',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Continue de onde parou nesta sessão.',
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          children: [
                            FilledButton.tonal(
                              key: const Key('meal.draft.continue'),
                              onPressed: store.busy
                                  ? null
                                  : () {
                                      if (hasAnalysis) {
                                        _analyse();
                                      } else {
                                        setState(() => _showDraft = false);
                                      }
                                    },
                              child: const Text('Continuar'),
                            ),
                            TextButton(
                              key: const Key('meal.draft.discard'),
                              onPressed: store.busy ? null : _discard,
                              child: const Text('Descartar'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                MealPhotoView(photo: store.photo, height: photoHeight),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  hasAnalysis
                      ? 'Sua refeição em rascunho'
                      : selected
                      ? 'Foto pronta para analisar'
                      : 'Registre do seu jeito',
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  hasAnalysis
                      ? 'Continue a análise acima ou escolha uma nova foto para recomeçar.'
                      : selected
                      ? 'Confira se todo o prato aparece na imagem.'
                      : 'Fotografe sua refeição e confira os alimentos antes de registrar.',
                  style: textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                if (store.error != null) ...[
                  MealInlineMessage(message: store.error!),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (selected && !hasAnalysis) ...[
                  FilledButton.icon(
                    key: const Key('meal.analyse'),
                    onPressed: store.busy ? null : _analyse,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    icon: store.changingAnalysis
                        ? const Icon(Icons.hourglass_empty_rounded)
                        : const Icon(Icons.auto_awesome_outlined),
                    label: Text(
                      store.changingAnalysis
                          ? 'Preparando foto…'
                          : 'Analisar foto',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        key: const Key('meal.camera'),
                        onPressed: store.busy
                            ? null
                            : () => _pick(MealPhotoSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Tirar outra'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('meal.gallery'),
                        onPressed: store.busy
                            ? null
                            : () => _pick(MealPhotoSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Galeria'),
                      ),
                    ],
                  ),
                ] else ...[
                  FilledButton.icon(
                    key: const Key('meal.camera'),
                    onPressed: store.busy
                        ? null
                        : () => _pick(MealPhotoSource.camera),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(64),
                    ),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: Text(
                      hasAnalysis
                          ? 'Fotografar outra refeição'
                          : 'Fotografar refeição',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    key: const Key('meal.gallery'),
                    onPressed: store.busy
                        ? null
                        : () => _pick(MealPhotoSource.gallery),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Escolher da galeria'),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(
                  store.picking
                      ? 'Abrindo sua foto…'
                      : 'Uma boa luz e o prato inteiro ajudam na análise.',
                  style: textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                Divider(color: scheme.outlineVariant),
                _AlternativeAction(
                  icon: Icons.search_rounded,
                  label: 'Buscar no catálogo',
                  onTap: () => showMealNextStep(context, 'Buscar no catálogo'),
                ),
                _AlternativeAction(
                  icon: Icons.edit_outlined,
                  label: 'Adicionar manualmente',
                  onTap: () =>
                      showMealNextStep(context, 'Adicionar manualmente'),
                ),
                const SizedBox(height: AppSpacing.lg),
                const MealPreviewNotice(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AlternativeAction extends StatelessWidget {
  const _AlternativeAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      minTileHeight: 56,
      leading: Icon(icon, color: theme.colorScheme.onSurfaceVariant),
      title: Text(label, style: theme.textTheme.bodyLarge),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
    );
  }
}
