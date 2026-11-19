import 'dart:async';
import 'package:flutter/material.dart';
import '../../auth/providers/auth_store.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../shared/widgets/tonal_card.dart';
import '../models/nutrition_models.dart';
import '../providers/meal_store.dart';

class MealFrame extends StatelessWidget {
  const MealFrame({
    required this.title,
    required this.children,
    this.actions,
    super.key,
  });
  final String title;
  final List<Widget> children;
  final List<Widget>? actions;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: actions),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              for (final child in children)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: child,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class MealCard extends StatelessWidget {
  const MealCard({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TonalCard(
      accent:
          theme.extension<AppFeatureColors>()?.editorial ??
          theme.colorScheme.tertiary,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: child,
    );
  }
}

class MealPortionEditor extends StatelessWidget {
  const MealPortionEditor({
    required this.item,
    required this.disabled,
    super.key,
  });
  final MealDraftItem item;
  final bool disabled;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;
      return Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: largeText || item.grams.isEmpty ? constraints.maxWidth : 140,
            child: TextFormField(
              key: ValueKey('grams.${item.key}'),
              initialValue: item.grams,
              enabled: !disabled,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Porção',
                suffixText: 'g',
                errorMaxLines: 2,
                errorText: item.grams.isEmpty
                    ? 'Informe a porção em gramas'
                    : null,
              ),
              onChanged: (v) {
                item.grams = v;
                context.read<MealStore>().changed();
              },
            ),
          ),
          TextButton.icon(
            onPressed: disabled
                ? null
                : () => Navigator.pushNamed(
                    context,
                    AppRoutes.mealCatalog,
                    arguments: item.key,
                  ),
            icon: const Icon(Icons.swap_horiz_rounded),
            label: Text(item.resolved ? 'Trocar' : 'Escolher alimento'),
          ),
          if (item.source == 'Manual')
            TextButton(
              onPressed: disabled
                  ? null
                  : () => Navigator.pushNamed(
                      context,
                      AppRoutes.mealManual,
                      arguments: item.key,
                    ),
              child: const Text('Editar alimento manual'),
            ),
        ],
      );
    },
  );
}

class MealNotice extends StatelessWidget {
  const MealNotice(
    this.text, {
    this.action,
    this.label = 'Tentar novamente',
    super.key,
  });
  final String text, label;
  final VoidCallback? action;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: MealCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text),
          if (action != null) TextButton(onPressed: action, child: Text(label)),
        ],
      ),
    ),
  );
}

class MealFlowMessages extends StatelessWidget {
  const MealFlowMessages({super.key});
  @override
  Widget build(BuildContext context) {
    final store = context.watch<MealStore>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (store.storageWarning != null)
          MealNotice(store.storageWarning!, action: store.retryStorage),
        if (store.error != null)
          MealNotice(
            store.error!,
            action: store.locked ? store.recover : null,
            label: 'Consultar operação',
          ),
        if (store.locked || store.editConflict)
          Wrap(
            spacing: 8,
            children: [
              if (store.locked)
                TextButton(
                  onPressed: store.busy ? null : store.recover,
                  child: const Text('Consultar estado'),
                ),
              if (store.locked)
                TextButton(
                  onPressed: store.busy ? null : store.retryOperation,
                  child: const Text('Tentar operação novamente'),
                ),
              if (store.editing)
                TextButton(
                  onPressed: store.busy
                      ? null
                      : () async {
                          if (await confirmMealAction(
                            context,
                            'Abrir versão atual?',
                            'As alterações locais serão substituídas pela versão do servidor.',
                          )) {
                            await store.reloadEditedMeal();
                          }
                        },
                  child: const Text('Abrir versão atual'),
                ),
            ],
          ),
      ],
    );
  }
}

Future<bool> confirmMealAction(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    ) ==
    true;

String mealSourceLabel(String source) => switch (source) {
  'IAEstimada' => 'Estimativa por IA',
  'TBCA' => 'Catálogo TBCA',
  'Manual' => 'Informado por você',
  _ => 'Precisa de revisão',
};

class MealTotals extends StatelessWidget {
  const MealTotals({
    required this.nutrition,
    this.partial = false,
    this.compact = false,
    super.key,
  });
  final MealNutrition nutrition;
  final bool partial, compact;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final energy = nutrition.total('ENERGIA_KCAL');
    final macros = ['CARBOIDRATO_DISPONIVEL_G', 'PROTEINAS_G', 'GORDURAS_G'];
    final values = [
      for (final code in macros) nutrition.total(code)?.amount ?? 0,
    ];
    final largest = values.fold<double>(0, (a, b) => a > b ? a : b);
    return MealCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            partial || !nutrition.complete
                ? 'Resumo parcial'
                : 'Resumo nutricional',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            energy?.display ?? '— kcal',
            style: theme.textTheme.headlineLarge,
          ),
          if (nutrition.estimated)
            const Text('Inclui valores estimados por IA'),
          if (partial || !nutrition.complete)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Alguns nutrientes ou itens não têm informação. Ausência não significa zero.',
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          for (final code in macros)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${mealNutrients[code]!.$1} · ${nutrition.total(code)?.display ?? '— g'}',
                  ),
                  const SizedBox(height: 6),
                  Semantics(
                    label:
                        '${mealNutrients[code]!.$1} em gramas, sem meta de consumo',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.control),
                      child: LinearProgressIndicator(
                        value: largest <= 0
                            ? 0
                            : (nutrition.total(code)?.amount ?? 0) / largest,
                        minHeight: 7,
                        color: scheme.primary,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (!compact)
            Table(
              columnWidths: const {1: IntrinsicColumnWidth()},
              children: [
                for (final n in nutrition.totals)
                  TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(n.name),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          '${n.display}${n.complete ? '' : ' *'}',
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          if (!compact && !nutrition.complete)
            const Text('* Total com informação incompleta.'),
        ],
      ),
    );
  }
}

class MealPrivatePhoto extends StatefulWidget {
  const MealPrivatePhoto({
    required this.id,
    this.analysis = false,
    this.height = 160,
    this.thumbnail = false,
    this.visibilityController,
    super.key,
  });
  final int id;
  final bool analysis;
  final double height;
  final bool thumbnail;
  final ScrollController? visibilityController;
  @override
  State<MealPrivatePhoto> createState() => _MealPrivatePhotoState();
}

class _MealPrivatePhotoState extends State<MealPrivatePhoto>
    with WidgetsBindingObserver {
  Json? _photo;
  bool _loading = false, _failed = false;
  int _loadGeneration = 0;
  String? _ownerToken;
  Timer? _renew;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.visibilityController?.addListener(_checkVisibility);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  bool _inView = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthStore>().token;
    if (_ownerToken != token) {
      _ownerToken = token;
      _resetPhoto();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  void _resetPhoto() {
    ++_loadGeneration;
    _photo = null;
    _failed = false;
    _loading = false;
    _renew?.cancel();
    _inView = false;
  }

  void _checkVisibility() {
    if (!mounted) return;
    final render = context.findRenderObject();
    final offset = render is RenderBox && render.hasSize
        ? render.localToGlobal(Offset.zero)
        : null;
    final visible =
        TickerMode.valuesOf(context).enabled &&
        (widget.visibilityController == null ||
            offset != null &&
                offset.dy + widget.height > -100 &&
                offset.dy <
                    MediaQuery.sizeOf(context).height -
                        MediaQuery.viewInsetsOf(context).bottom +
                        100);
    final becameVisible = visible && !_inView;
    _inView = visible;
    if (!visible) _renew?.cancel();
    if (becameVisible) _load();
  }

  @override
  void didUpdateWidget(covariant MealPrivatePhoto old) {
    super.didUpdateWidget(old);
    if (old.visibilityController != widget.visibilityController) {
      old.visibilityController?.removeListener(_checkVisibility);
      widget.visibilityController?.addListener(_checkVisibility);
    }
    if (widget.id != old.id || widget.analysis != old.analysis) {
      _resetPhoto();
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
    }
  }

  Future<void> _load() async {
    if (!mounted || _loading || !_inView) return;
    final auth = context.read<AuthStore>();
    if (!auth.isAuthenticated || auth.token == null) return;
    _loading = true;
    final token = auth.token;
    final generation = ++_loadGeneration;
    final id = widget.id, analysis = widget.analysis;
    bool valid() =>
        mounted &&
        generation == _loadGeneration &&
        widget.id == id &&
        widget.analysis == analysis &&
        context.read<AuthStore>().token == token;
    try {
      final value = await context.read<MealStore>().service.photo(
        id,
        analysis: analysis,
      );
      if (!valid()) return;
      setState(() {
        _photo = value;
        _failed = false;
      });
      _renew?.cancel();
      final expiry = DateTime.tryParse(value['expiraEmUtc'] as String? ?? '');
      if (expiry != null && _inView) {
        final duration =
            expiry.toUtc().difference(DateTime.now().toUtc()) -
            const Duration(seconds: 15);
        _renew = Timer(
          duration.isNegative ? const Duration(seconds: 30) : duration,
          _load,
        );
      }
    } catch (_) {
      if (valid()) setState(() => _failed = true);
    } finally {
      if (valid()) _loading = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkVisibility();
      if (_inView) _load();
    } else {
      _renew?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: SizedBox(
        height: widget.height,
        child: _failed
            ? ColoredBox(
                color: scheme.surfaceContainer,
                child: Center(
                  child: widget.thumbnail
                      ? IconButton(
                          onPressed: _load,
                          tooltip: 'Atualizar foto da refeição',
                          icon: const Icon(Icons.image_not_supported_outlined),
                        )
                      : TextButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.image_not_supported_outlined),
                          label: const Text(
                            'Foto indisponível · tentar novamente',
                          ),
                        ),
                ),
              )
            : _photo == null
            ? ColoredBox(
                color: scheme.surfaceContainer,
                child: const Center(
                  child: Icon(
                    Icons.image_outlined,
                    semanticLabel: 'Foto da refeição aguardando carregamento',
                  ),
                ),
              )
            : Image.network(
                _photo!['url'] as String,
                fit: widget.thumbnail ? BoxFit.cover : BoxFit.contain,
                cacheWidth: widget.thumbnail ? 320 : 1024,
                semanticLabel: 'Foto privada da refeição',
                errorBuilder: (_, _, _) => Center(
                  child: widget.thumbnail
                      ? IconButton(
                          onPressed: _load,
                          tooltip: 'Atualizar foto da refeição',
                          icon: const Icon(Icons.image_not_supported_outlined),
                        )
                      : TextButton(
                          onPressed: _load,
                          child: const Text('Atualizar foto'),
                        ),
                ),
              ),
      ),
    );
  }

  @override
  void dispose() {
    _renew?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.visibilityController?.removeListener(_checkVisibility);
    super.dispose();
  }
}
