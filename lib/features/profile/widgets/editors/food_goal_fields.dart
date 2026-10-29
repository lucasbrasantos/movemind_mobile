import 'package:flutter/material.dart';
import '../../../../app/theme/app_feature_colors.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/widgets/metric_text.dart';
import '../../models/food_goal_draft.dart';
import '../../models/nutrition_suggestion.dart';
import '../../providers/nutrition_suggestion_store.dart';
import 'goal_advanced_controls.dart' show editorDate;

class FoodGoalFields extends StatefulWidget {
  const FoodGoalFields({
    super.key,
    required this.draft,
    required this.onChanged,
    required this.onPickDate,
    required this.createSuggestionStore,
    this.enabled = true,
    this.weight,
    this.height,
  });
  final FoodGoalDraft draft;
  final VoidCallback onChanged, onPickDate;
  final NutritionSuggestionStore Function() createSuggestionStore;
  final bool enabled;
  final double? weight, height;
  @override
  State<FoodGoalFields> createState() => _FoodGoalFieldsState();
}

class _FoodGoalFieldsState extends State<FoodGoalFields> {
  final _age = TextEditingController();
  final _weight = TextEditingController();
  final _height = TextEditingController();
  NutritionSuggestionStore? _suggestion;
  String? _sex, _activity, _error;
  bool _wizard = false;

  void _start() {
    _suggestion ??= widget.createSuggestionStore()..addListener(_changed);
    _suggestion!.clear();
    _weight.text = widget.weight == null ? '' : goalNumber(widget.weight!);
    _height.text = widget.height == null ? '' : goalNumber(widget.height!);
    setState(() {
      _wizard = true;
      _error = null;
    });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _manual() {
    _suggestion?.clear();
    _age.clear();
    _weight.clear();
    _height.clear();
    setState(() {
      _wizard = false;
      _sex = _activity = _error = null;
    });
  }

  void _invalidate() {
    _suggestion?.clear();
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _estimate() async {
    final age = int.tryParse(_age.text.trim());
    double? number(TextEditingController field) =>
        double.tryParse(field.text.trim().replaceAll(',', '.'));
    final weight = number(_weight), height = number(_height);
    if (age == null || age < 18 || age > 120) {
      setState(
        () => _error =
            'A estimativa é para adultos. Confira a idade ou escolha a configuração manual.',
      );
      return;
    }
    if (weight == null ||
        !weight.isFinite ||
        weight <= 0 ||
        height == null ||
        !height.isFinite ||
        height <= 0 ||
        _sex == null ||
        _activity == null) {
      setState(
        () =>
            _error = 'Confira peso, altura, parâmetro da fórmula e atividade.',
      );
      return;
    }
    setState(() => _error = null);
    await _suggestion!.estimate(
      NutritionSuggestionInput(
        age: age,
        weight: weight,
        height: height,
        sexParameter: _sex!,
        activity: _activity!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppFeatureColors>()!;
    final busy = _suggestion?.loading == true;
    final enabled = widget.enabled && !busy;
    final preview = _suggestion?.data;
    const labels = [
      'Calorias',
      'Proteínas',
      'Carboidratos disponíveis',
      'Gorduras',
    ];
    final accents = [
      colors.meal,
      colors.protein,
      colors.carbohydrate,
      colors.fat,
    ];
    Widget numberField(
      String label,
      TextEditingController controller, {
      String? suffix,
    }) => TextField(
      controller: controller,
      enabled: enabled,
      onChanged: (_) => _invalidate(),
      keyboardType: TextInputType.numberWithOptions(decimal: label != 'Idade'),
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(labelText: label, suffixText: suffix),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Alvos diários, todos opcionais.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton.icon(
              key: const ValueKey('goals.food.estimate'),
              onPressed: enabled ? _start : null,
              icon: const Icon(Icons.auto_graph_rounded),
              label: const Text('Estimar com meus dados'),
            ),
            TextButton(
              onPressed: widget.enabled ? _manual : null,
              child: const Text('Configurar manualmente'),
            ),
          ],
        ),
        if (_wizard) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Uma estimativa para começar',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Modelo geral de manutenção para adultos. Para gestação, amamentação ou necessidades específicas, use a configuração manual.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          numberField('Idade', _age, suffix: 'anos'),
          const SizedBox(height: AppSpacing.md),
          numberField('Peso para esta estimativa', _weight, suffix: 'kg'),
          const SizedBox(height: AppSpacing.md),
          numberField('Altura para esta estimativa', _height, suffix: 'cm'),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Parâmetro utilizado pela fórmula',
            style: theme.textTheme.labelLarge,
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (final entry in const [
                ('masculino', 'Masculino'),
                ('feminino', 'Feminino'),
              ])
                ChoiceChip(
                  label: Text(entry.$2),
                  selected: _sex == entry.$1,
                  onSelected: enabled
                      ? (_) {
                          _invalidate();
                          setState(() => _sex = entry.$1);
                        }
                      : null,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Atividade na sua rotina', style: theme.textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (final entry in const [
                ('pouco_ativa', 'Baixa'),
                ('moderadamente_ativa', 'Moderada'),
                ('ativa', 'Alta'),
                ('muito_ativa', 'Muito alta'),
              ])
                ChoiceChip(
                  label: Text(entry.$2),
                  selected: _activity == entry.$1,
                  onSelected: enabled
                      ? (_) {
                          _invalidate();
                          setState(() => _activity = entry.$1);
                        }
                      : null,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                ),
            ],
          ),
          Text(switch (_activity) {
            'pouco_ativa' =>
              'Rotina principalmente sentada e pouco movimento ao longo do dia.',
            'moderadamente_ativa' =>
              'Movimento regular na rotina, com caminhadas e atividades leves.',
            'ativa' =>
              'Bastante movimento no dia, com atividades físicas frequentes.',
            'muito_ativa' =>
              'Rotina fisicamente exigente e muito movimento ao longo do dia.',
            _ => 'Considere o dia inteiro, além dos momentos de exercício.',
          }, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            key: const ValueKey('goals.food.calculate'),
            onPressed: enabled ? _estimate : null,
            child: Text(busy ? 'Calculando…' : 'Ver estimativa'),
          ),
          if (_error != null || _suggestion?.error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              liveRegion: true,
              child: Text(
                _error ?? _suggestion!.error!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.error,
                ),
              ),
            ),
          ],
          if (preview != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Prévia de manutenção',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  MetricText(
                    '${goalNumber(preview.calories)} kcal',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Proteínas: ${goalNumber(preview.protein)} g\nCarboidratos: ${goalNumber(preview.carbohydrates)} g\nGorduras: ${goalNumber(preview.fat)} g',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Estimativa inicial editável. Os dados usados aqui não alteram seu perfil de saúde.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            FilledButton(
              key: const ValueKey('goals.food.use-suggestion'),
              onPressed: enabled
                  ? () {
                      widget.draft.apply(preview);
                      widget.onChanged();
                      _manual();
                    }
                  : null,
              child: const Text('Usar estes valores'),
            ),
          ],
          const Divider(height: AppSpacing.xxl),
        ],
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < labels.length; i++) ...[
          Text(
            labels[i],
            style: theme.textTheme.titleSmall?.copyWith(color: accents[i]),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            key: ValueKey('profile.food-goals.field.$i'),
            controller: widget.draft.fields[i],
            enabled: enabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: i == 3
                ? TextInputAction.done
                : TextInputAction.next,
            decoration: InputDecoration(
              hintText: 'Sem meta',
              suffixText: i == 0 ? 'kcal' : 'g',
              errorText: widget.draft.errors[i],
            ),
            onChanged: (_) {
              widget.draft.dirty = true;
              widget.draft.errors.remove(i);
              widget.onChanged();
            },
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        TextButton.icon(
          key: const ValueKey('profile.food-goals.start'),
          onPressed: enabled ? widget.onPickDate : null,
          icon: const Icon(Icons.event_outlined),
          label: Text('Início: ${editorDate(widget.draft.start)}'),
        ),
        if (widget.draft.start.isBefore(goalsToday()))
          TextButton.icon(
            key: const ValueKey('profile.food-goals.start.today'),
            onPressed: enabled
                ? () {
                    widget.draft.start = goalsToday();
                    widget.draft.dirty = true;
                    widget.onChanged();
                  }
                : null,
            icon: const Icon(Icons.today_outlined),
            label: const Text('Iniciar nova vigência hoje'),
          ),
        Text(
          'Deixar um campo vazio remove aquele alvo na nova vigência. Salvar hoje mantém o agendamento futuro.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  @override
  void dispose() {
    _suggestion?.removeListener(_changed);
    _suggestion?.dispose();
    _age.dispose();
    _weight.dispose();
    _height.dispose();
    super.dispose();
  }
}
