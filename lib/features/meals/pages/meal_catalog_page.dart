import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/errors/failure_messages.dart';
import '../models/nutrition_models.dart';
import '../providers/meal_store.dart';
import '../widgets/nutrition_widgets.dart';

class MealCatalogPage extends StatefulWidget {
  const MealCatalogPage({this.replacing, super.key});
  final String? replacing;
  @override
  State<MealCatalogPage> createState() => _MealCatalogPageState();
}

class _MealCatalogPageState extends State<MealCatalogPage> {
  final _query = TextEditingController();
  Timer? _debounce;
  int _generation = 0, _page = 0;
  bool _loading = false, _more = false, _choosing = false;
  String? _error, _alternativesError;
  List<CatalogFood> _items = [], _alternatives = [];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAlternatives());
  }

  MealDraftItem? _original(MealStore store) {
    for (final i in store.draft?.items ?? <MealDraftItem>[]) {
      if (i.key == widget.replacing) return i;
    }
    return null;
  }

  Future<void> _loadAlternatives() async {
    final store = context.read<MealStore>(),
        item = _original(context.read<MealStore>());
    if (item?.analysisItemId == null || store.draft?.analysisId == null) return;
    try {
      final items = await store.service.alternatives(
        store.draft!.analysisId!,
        item!.analysisItemId!,
      );
      if (mounted) {
        setState(() {
          _alternatives = items;
          _alternativesError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _alternativesError =
              'Não foi possível carregar as alternativas. A busca continua disponível.',
        );
      }
    }
  }

  void _changed(String text) {
    _debounce?.cancel();
    final generation = ++_generation;
    setState(() {
      _items = [];
      _page = 0;
      _more = false;
      _error = null;
      _loading = text.trim().isNotEmpty;
    });
    if (text.trim().isEmpty) return;
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => _search(generation, 1),
    );
  }

  Future<void> _search(int generation, int page) async {
    final service = context.read<MealStore>().service;
    setState(() => _loading = true);
    try {
      final result = await service.search(_query.text.trim(), page);
      if (!mounted || generation != _generation) return;
      setState(() {
        _items = page == 1 ? result.items : [..._items, ...result.items];
        _more = result.hasMore;
        _page = page;
        _error = null;
      });
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = FailureMessages.message(
            e,
            operation: FailureOperation.load,
            subject: 'os alimentos',
          ),
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _inspect(CatalogFood food) async {
    if (_choosing) return;
    setState(() => _choosing = true);
    try {
      final store = context.read<MealStore>();
      final detail = await store.service.food(food.id);
      if (!mounted) return;
      setState(() => _choosing = false);
      final selected = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (context) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.4,
          builder: (context, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              Text(detail.name, style: Theme.of(context).textTheme.titleLarge),
              if (detail.description != null &&
                  detail.description != detail.name)
                Text(detail.description!),
              Text(
                [
                  detail.category,
                  detail.tbcaCode == null ? null : 'TBCA ${detail.tbcaCode}',
                ].whereType<String>().join(' · '),
              ),
              const SizedBox(height: AppSpacing.lg),
              const Text('Nutrientes por 100 g'),
              for (final n in detail.nutrients)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    '${n.name}: ${n.trace ? 'Traços' : '${mealAmount(n.per100, precision: 6)} ${n.unit}'}',
                  ),
                ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Usar este alimento'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || selected != true || store.locked) return;
      store.putItem(
        store.fromFood(detail, grams: _original(store)?.grams ?? ''),
        replacing: widget.replacing,
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = FailureMessages.message(
            e,
            operation: FailureOperation.load,
            subject: 'o alimento',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
  }

  Widget _food(CatalogFood food) => MealCard(
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(food.name),
      subtitle: Text(
        [
          food.description != food.name ? food.description : null,
          food.category,
          food.tbcaCode == null ? null : 'TBCA ${food.tbcaCode}',
        ].whereType<String>().join('\n'),
      ),
      isThreeLine: false,
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: _choosing ? null : () => _inspect(food),
    ),
  );
  @override
  Widget build(BuildContext context) => MealFrame(
    title: widget.replacing == null ? 'Adicionar alimento' : 'Trocar alimento',
    children: [
      TextField(
        controller: _query,
        autofocus: true,
        maxLength: 255,
        decoration: const InputDecoration(
          labelText: 'Buscar alimento ou preparo',
          prefixIcon: Icon(Icons.search_rounded),
        ),
        onChanged: _changed,
      ),
      if (_alternativesError != null)
        MealNotice(_alternativesError!, action: _loadAlternatives),
      if (_query.text.trim().isEmpty && _alternatives.isNotEmpty) ...[
        const Text('Alternativas desta análise'),
        for (final food in _alternatives) _food(food),
      ],
      if (_query.text.trim().isEmpty && _alternatives.isEmpty)
        const Text(
          'Pesquise pelo alimento e seu preparo, por exemplo: arroz cozido.',
        ),
      if (_loading || _choosing) const LinearProgressIndicator(),
      if (_error != null)
        MealNotice(
          _error!,
          action: () => _search(_generation, _page == 0 ? 1 : _page),
        ),
      if (!_loading &&
          _query.text.trim().isNotEmpty &&
          _items.isEmpty &&
          _error == null)
        const Text(
          'Nenhum alimento encontrado. Você pode tentar outro termo ou cadastrar manualmente.',
        ),
      for (final food in _items) _food(food),
      if (_more)
        OutlinedButton(
          onPressed: _loading ? null : () => _search(_generation, _page + 1),
          child: const Text('Carregar mais'),
        ),
      TextButton.icon(
        onPressed: _choosing
            ? null
            : () async {
                final result = await Navigator.pushNamed(
                  context,
                  AppRoutes.mealManual,
                  arguments: widget.replacing,
                );
                if (context.mounted && result == true) {
                  Navigator.pop(context, true);
                }
              },
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Adicionar manualmente'),
      ),
    ],
  );
  @override
  void dispose() {
    ++_generation;
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }
}
