import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/meal_models.dart';
import '../providers/meal_notice_settings.dart';
import '../providers/meal_store.dart';
import '../widgets/meal_photo_privacy_dialog.dart';
import '../widgets/meal_preview_widgets.dart';
import '../widgets/nutrition_widgets.dart';

class MealRegisterPage extends StatefulWidget {
  const MealRegisterPage({super.key});
  @override
  State<MealRegisterPage> createState() => _MealRegisterPageState();
}

class _MealRegisterPageState extends State<MealRegisterPage> {
  bool _confirmingPhoto = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MealStore>().restore();
    });
  }

  Future<void> _continue() async {
    final store = context.read<MealStore>();
    final draft = store.draft;
    if (draft?.pendingManual != null) {
      final result = await Navigator.pushNamed(
        context,
        AppRoutes.mealManual,
        arguments: draft?.pendingReplacing,
      );
      if (mounted && result == true) {
        Navigator.pushReplacementNamed(context, AppRoutes.mealReview);
      }
      return;
    }
    Navigator.pushReplacementNamed(
      context,
      draft?.items.isNotEmpty == true || draft?.editing == true
          ? AppRoutes.mealReview
          : AppRoutes.mealAnalysis,
      arguments: draft?.pendingReplacing,
    );
  }

  Future<void> _manual({bool catalog = false}) async {
    final store = context.read<MealStore>();
    await store.beginManual();
    if (!mounted || store.locked || !store.ready) return;
    final result = await Navigator.pushNamed(
      context,
      catalog ? AppRoutes.mealCatalog : AppRoutes.mealManual,
    );
    if (mounted && result == true) {
      Navigator.pushReplacementNamed(context, AppRoutes.mealReview);
    }
  }

  Future<void> _photograph() => context.read<MealStore>().selectPhoto(
    MealPhotoSource.camera,
    captureCamera: () =>
        Navigator.pushNamed<MealPhoto>(context, AppRoutes.mealCamera),
  );

  Future<void> _analyzePhoto() async {
    final store = context.read<MealStore>();
    final photo = store.photo;
    if (_confirmingPhoto || store.busy || photo == null) return;

    _confirmingPhoto = true;
    try {
      final send = await showDialog<bool>(
        context: context,
        builder: (_) => const MealPhotoPrivacyDialog(),
      );
      if (!mounted || send != true || !identical(store.photo, photo)) return;

      final success = await store.startAnalysis();
      if (mounted && (success || store.locked)) {
        Navigator.pushReplacementNamed(context, AppRoutes.mealAnalysis);
      }
    } finally {
      _confirmingPhoto = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<MealStore>();
    final willNotify = context.watch<MealNoticeSettings?>()?.enabled == true;
    return MealFrame(
      title: 'Registrar refeição',
      children: [
        if (store.restoring) const LinearProgressIndicator(),
        const MealFlowMessages(),
        if (store.completed != null && !store.hasDraft)
          MealNotice(
            'Sua última operação foi confirmada.',
            label: 'Ver refeição',
            action: () => Navigator.pushReplacementNamed(
              context,
              AppRoutes.mealDetail,
              arguments: store.completed!.id,
            ),
          ),
        if (store.hasDraft &&
            (store.draft!.items.isNotEmpty ||
                store.draft!.analysisId != null ||
                store.locked ||
                store.draft!.pendingManual != null))
          MealCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Você tem um registro em andamento',
                  style: theme.textTheme.titleMedium,
                ),
                const Text(
                  'Retome de onde parou. A refeição só será registrada quando você confirmar.',
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton(
                      onPressed: store.busy ? null : _continue,
                      child: const Text('Continuar'),
                    ),
                    TextButton(
                      onPressed: store.busy
                          ? null
                          : () async {
                              if (await confirmMealAction(
                                context,
                                'Descartar rascunho?',
                                'As correções locais serão apagadas. Uma análise ativa será cancelada.',
                              )) {
                                await store.discard();
                              }
                            },
                      child: const Text('Descartar'),
                    ),
                  ],
                ),
              ],
            ),
          )
        else ...[
          MealPhotoView(
            photo: store.photo,
            height: store.photo == null ? 180 : 240,
          ),
          Text(
            store.photo == null
                ? 'Seu prato, de um jeito simples'
                : 'Tudo certo com a foto?',
            style: theme.textTheme.headlineSmall,
          ),
          Text(
            store.photo == null
                ? 'Fotografe de cima, com boa luz e o prato inteiro visível. Você poderá revisar antes de registrar.'
                : 'Confira se todos os alimentos aparecem. A quantidade será estimada e poderá ser ajustada.',
          ),
          FilledButton.icon(
            onPressed: store.busy || store.restoring ? null : _photograph,
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text(
              store.photo == null
                  ? 'Fotografar refeição'
                  : 'Fotografar novamente',
            ),
          ),
          OutlinedButton.icon(
            onPressed: store.busy || store.restoring
                ? null
                : () => store.selectPhoto(MealPhotoSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Escolher da galeria'),
          ),
          if (store.photo != null) ...[
            if (willNotify)
              const Text(
                'Você receberá um aviso com som no app quando a análise estiver pronta para revisão.',
                key: Key('meal.register.notificationHint'),
              ),
            FilledButton(
              onPressed: store.busy || store.restoring ? null : _analyzePhoto,
              child: Text(
                store.busy ? 'Preparando e enviando…' : 'Analisar foto',
              ),
            ),
          ],
          const Divider(),
          TextButton.icon(
            onPressed: store.busy || store.restoring
                ? null
                : () => _manual(catalog: true),
            icon: const Icon(Icons.search_rounded),
            label: const Text('Buscar no catálogo'),
          ),
          TextButton.icon(
            onPressed: store.busy || store.restoring ? null : _manual,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Adicionar manualmente'),
          ),
        ],
        if (store.busy)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }
}
