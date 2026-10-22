import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/nutrition_models.dart';
import '../providers/meal_store.dart';
import '../widgets/nutrition_widgets.dart';

class MealManualPage extends StatefulWidget {
  const MealManualPage({this.replacing, super.key});
  final String? replacing;
  @override
  State<MealManualPage> createState() => _MealManualPageState();
}

class _MealManualPageState extends State<MealManualPage> {
  bool _ready = false;
  String? _error;
  int _nutrientRevision = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final store = context.read<MealStore>();
      await store.beginManual();
      if (!mounted || store.locked || store.draft == null) return;
      final draft = store.draft!;
      if (draft.pendingManual == null ||
          draft.pendingReplacing != widget.replacing) {
        MealDraftItem? old;
        for (final item in draft.items) {
          if (item.key == widget.replacing) old = item;
        }
        final item = old == null
            ? store.manualItem()
            : MealDraftItem.fromJson(old.toJson());
        if (item.source != 'Manual') {
          item.values = {};
          item.traces = {};
          item.manualChanged = true;
        }
        item.source = 'Manual';
        item.foodId = null;
        item.analysisItemId = null;
        item.resolved = true;
        draft.pendingManual = item;
        draft.pendingReplacing = widget.replacing;
        await store.persist();
      }
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<MealStore>();
    final item = store.draft?.pendingManual;
    if (!_ready || item == null) {
      return const MealFrame(
        title: 'Alimento manual',
        children: [MealFlowMessages(), Text('Preparando formulário…')],
      );
    }
    final disabled = store.busy || store.locked;
    return MealFrame(
      title: 'Alimento manual',
      children: [
        const Text(
          'Informe o alimento e a quantidade consumida. Os nutrientes são opcionais e não criam um alimento no catálogo.',
        ),
        const MealFlowMessages(),
        TextFormField(
          initialValue: item.name,
          enabled: !disabled,
          maxLength: 255,
          decoration: const InputDecoration(labelText: 'Nome do alimento'),
          onChanged: (v) {
            item.name = v;
            store.changed();
          },
        ),
        TextFormField(
          initialValue: item.grams,
          enabled: !disabled,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Quantidade consumida',
            suffixText: 'g',
          ),
          onChanged: (v) {
            item.grams = v;
            store.changed();
          },
        ),
        ExpansionTile(
          title: const Text('Nutrientes por 100 g (opcional)'),
          subtitle: const Text('Sem informação, deixe em branco'),
          childrenPadding: const EdgeInsets.only(top: AppSpacing.lg),
          children: [
            for (final entry in mealNutrients.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: Column(
                  children: [
                    TextFormField(
                      key: ValueKey(
                        '${entry.key}.${item.traces.contains(entry.key)}.$_nutrientRevision',
                      ),
                      initialValue: item.values[entry.key] ?? '',
                      enabled: !disabled && !item.traces.contains(entry.key),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: entry.value.$1,
                        suffixText: entry.value.$2,
                        helperText: item.traces.contains(entry.key)
                            ? 'Quantidade vestigial, sem valor numérico'
                            : 'Zero é diferente de não informado',
                      ),
                      onChanged: (v) {
                        item.values[entry.key] = v;
                        item.manualChanged = true;
                        store.changed();
                      },
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${entry.value.$1}: apenas traços'),
                      value: item.traces.contains(entry.key),
                      onChanged: disabled
                          ? null
                          : (v) {
                              if (v == true) {
                                item.traces.add(entry.key);
                                item.values[entry.key] = '';
                              } else {
                                item.traces.remove(entry.key);
                              }
                              item.manualChanged = true;
                              store.changed();
                            },
                    ),
                  ],
                ),
              ),
            TextButton(
              onPressed: disabled
                  ? null
                  : () {
                      item.values.clear();
                      item.traces.clear();
                      item.manualChanged = true;
                      store.changed();
                      setState(() => _nutrientRevision++);
                    },
              child: const Text('Limpar nutrientes informados'),
            ),
          ],
        ),
        if (_error != null) MealNotice(_error!),
        FilledButton(
          onPressed: disabled
              ? null
              : () async {
                  final validation = item.validate();
                  if (validation != null) {
                    setState(() => _error = validation);
                    return;
                  }
                  final replacing = store.draft!.pendingReplacing;
                  store.draft!.pendingManual = null;
                  store.draft!.pendingReplacing = null;
                  store.putItem(item, replacing: replacing);
                  await store.persist();
                  if (context.mounted) Navigator.pop(context, true);
                },
          child: const Text('Usar no prato'),
        ),
      ],
    );
  }
}
