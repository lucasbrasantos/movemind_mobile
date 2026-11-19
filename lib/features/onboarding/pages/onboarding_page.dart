import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_images.dart';
import '../widgets/onboarding_welcome.dart';
import '../widgets/goal_selection_toggle.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../profile/models/goal_draft.dart';
import '../../profile/models/food_goal_draft.dart';
import '../../profile/models/nutrition_goal_models.dart';
import '../../profile/widgets/editors/food_goal_fields.dart';
import '../../profile/widgets/editors/habit_goal_fields.dart';
import '../../profile/widgets/editors/goal_accordion_card.dart';
import '../../profile/widgets/editors/health_fields.dart';
import '../../profile/widgets/editors/priority_selection.dart';
import '../providers/onboarding_gate.dart';
import '../providers/onboarding_store.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _weight = TextEditingController();
  final _height = TextEditingController();
  final _objective = TextEditingController();
  final _notes = TextEditingController();
  final _water = GoalDraft(
    'agua',
    'Água',
    Icons.water_drop_rounded,
    2,
    'litros',
  );
  final _sleep = GoalDraft('sono', 'Sono', Icons.nightlight_round, 8, 'horas');
  final _food = FoodGoalDraft();
  final _selected = <String>{};
  final _preferences = <String>{};
  int _step = 1;
  bool _loaded = false;
  bool _profileDirty = false;
  bool _waterEnabled = false;
  bool _sleepEnabled = false;
  bool _foodEnabled = false, _submitting = false;
  String? _expandedGoal = 'agua';
  String? _localError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final store = context.read<OnboardingStore>();
    if (!await store.load() || !mounted) return;
    if (_loaded) {
      _reconcile(store);
      setState(() {});
      return;
    }
    _selected
      ..clear()
      ..addAll(store.priorities);
    final profile = store.profile;
    if (profile != null) {
      _weight.text = _text(profile['pesoKg']);
      _height.text = _text(profile['alturaCm']);
      _objective.text = (profile['objetivoPrincipal'] as String?) ?? '';
      _notes.text = (profile['observacoes'] as String?) ?? '';
      _preferences.addAll(
        (profile['preferenciasUso'] as List? ?? const []).whereType<String>(),
      );
    }
    final goals = store.goals;
    if (goals != null) {
      final scheduled = (goals['agendadas'] as List? ?? const [])
          .whereType<Map<String, dynamic>>();
      _water.read(
        goals['agua'] ??
            scheduled.where((g) => g['tipoHabitoNome'] == 'Agua').firstOrNull,
      );
      _sleep.read(
        goals['sono'] ??
            scheduled.where((g) => g['tipoHabitoNome'] == 'Sono').firstOrNull,
      );
      _waterEnabled =
          goals['agua'] != null ||
          scheduled.any((g) => g['tipoHabitoNome'] == 'Agua');
      _sleepEnabled =
          goals['sono'] != null ||
          scheduled.any((g) => g['tipoHabitoNome'] == 'Sono');
      final food = goals['alimentacao'];
      if (food is Map<String, dynamic>) {
        final data = NutritionGoals.fromJson(food);
        _food.read(data);
        _foodEnabled =
            data.current?.hasTargets == true ||
            data.scheduled?.hasTargets == true;
      }
    }
    setState(() => _loaded = true);
  }

  static String _text(Object? value) => value == null ? '' : '$value';

  @override
  void dispose() {
    for (final controller in [_weight, _height, _objective, _notes]) {
      controller.dispose();
    }
    _water.dispose();
    _sleep.dispose();
    _food.dispose();
    super.dispose();
  }

  void _next() => setState(() {
    _localError = null;
    _step++;
  });

  Future<void> _advance() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_submitting ||
        context.read<OnboardingStore>().busy ||
        context.read<OnboardingStore>().uncertain) {
      return;
    }
    if (_step == 1) return _next();
    final store = context.read<OnboardingStore>();
    if (_step == 2) {
      if (_selected.isEmpty) {
        setState(() => _localError = 'Selecione ao menos uma prioridade.');
        return;
      }
      if (_selected.length == store.priorities.length &&
          _selected.containsAll(store.priorities)) {
        _next();
        return;
      }
      if (await store.savePriorities(_selected) && mounted) _next();
      return;
    }
    if (_step == 3) {
      if (!_profileDirty) return _next();
      final weight = _number(_weight.text);
      final height = _number(_height.text);
      if ((_weight.text.trim().isNotEmpty && weight == null) ||
          (_height.text.trim().isNotEmpty && height == null)) {
        setState(() => _localError = 'Confira os valores de peso e altura.');
        return;
      }
      final saved = await store.saveProfile({
        'pesoKg': weight,
        'alturaCm': height,
        'objetivoPrincipal': _emptyToNull(_objective.text),
        'preferencias': store.profile?['preferencias'],
        'preferenciasUso': _preferences.toList()..sort(),
        'observacoes': _emptyToNull(_notes.text),
      });
      if (saved && mounted) _next();
      return;
    }
    await _saveGoals(store);
  }

  void _reconcile(OnboardingStore store) {
    for (final goal in [_water, _sleep]) {
      final input = goal.request();
      if (input != null && store.confirmed(goal.type, {goal.type: input})) {
        goal.dirty = false;
      }
    }
    final food = _food.input();
    if (food != null && store.confirmed('food', food.toJson())) {
      _food.dirty = false;
    }
  }

  Future<void> _saveGoals(OnboardingStore store) async {
    for (final goal in [_water, _sleep]) {
      final selected = goal.type == 'agua' ? _waterEnabled : _sleepEnabled;
      if (selected &&
          goal.dirty &&
          (goal.request() == null || goal.start.isBefore(goalsToday()))) {
        setState(
          () => _localError =
              'Confira o valor e defina explicitamente o início da nova vigência: hoje ou uma data futura.',
        );
        return;
      }
    }
    final food = _foodEnabled && _food.dirty ? _food.input() : null;
    if (_foodEnabled && _food.dirty && food == null) {
      setState(
        () => _localError =
            'Confira os campos alimentares e a data de início. Consulte as metas se o serviço não estiver disponível.',
      );
      return;
    }
    final resource = store.goals?['alimentacao'];
    if (food != null &&
        resource is Map<String, dynamic> &&
        resource['versao'] != _food.version) {
      setState(
        () => _localError =
            'As metas alimentares mudaram. Revise a versão atual antes de aplicar seu rascunho.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _localError = null;
    });
    try {
      for (final goal in [_water, _sleep]) {
        final selected = goal.type == 'agua' ? _waterEnabled : _sleepEnabled;
        if (!selected || !goal.dirty) continue;
        if (!await store.saveGoals({goal.type: goal.request()}) || !mounted) {
          return;
        }
        goal.dirty = false;
      }
      if (food != null) {
        if (!await store.saveFoodGoals(food.toJson()) || !mounted) return;
        _food.dirty = false;
      }
      if (mounted) await _complete();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _complete() async {
    if (!await context.read<OnboardingGate>().complete() && mounted) {
      setState(
        () => _localError = 'Não foi possível concluir. Tente novamente.',
      );
    }
  }

  static String? _emptyToNull(String value) =>
      value.trim().isEmpty ? null : value.trim();

  static double? _number(String text) => text.trim().isEmpty
      ? null
      : double.tryParse(text.trim().replaceAll(',', '.'));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final horizontalPadding = MediaQuery.sizeOf(context).width < 380
        ? AppSpacing.lg
        : AppSpacing.xl;
    final scheme = theme.colorScheme;
    final featureColors = theme.extension<AppFeatureColors>()!;
    final store = context.watch<OnboardingStore>();
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                _header(theme, scheme),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: reducedMotion
                        ? Duration.zero
                        : AppMotion.standard,
                    child: !_loaded
                        ? _loading(store, scheme)
                        : _step == 1
                        ? OnboardingWelcome(
                            onBegin:
                                store.busy || _submitting || store.uncertain
                                ? null
                                : _advance,
                          )
                        : ListView(
                            key: ValueKey(_step),
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              AppSpacing.lg,
                              horizontalPadding,
                              AppSpacing.xxl,
                            ),
                            children: [
                              if (_step == 2)
                                _priorities(
                                  theme,
                                  scheme,
                                  featureColors,
                                  reducedMotion,
                                ),
                              if (_step == 3) _profile(theme, scheme),
                              if (_step == 4)
                                _goals(
                                  theme,
                                  scheme,
                                  featureColors,
                                  reducedMotion,
                                ),
                              if (_localError != null ||
                                  store.error != null) ...[
                                const SizedBox(height: AppSpacing.lg),
                                Text(
                                  _localError ?? store.error!,
                                  style: TextStyle(color: scheme.error),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.xl),
                              FilledButton(
                                onPressed:
                                    store.busy || _submitting || store.uncertain
                                    ? null
                                    : _advance,
                                child: Text(
                                  store.busy || _submitting
                                      ? 'Salvando…'
                                      : switch (_step) {
                                          1 => 'Começar',
                                          4 => 'Concluir configuração',
                                          _ => 'Continuar',
                                        },
                                ),
                              ),
                              if (_step >= 3) ...[
                                const SizedBox(height: AppSpacing.sm),
                                TextButton(
                                  onPressed: store.busy || _submitting
                                      ? null
                                      : () async {
                                          if (_step == 3) {
                                            _next();
                                          } else {
                                            await _complete();
                                          }
                                        },
                                  child: Text(
                                    _step == 3
                                        ? 'Preencher depois'
                                        : 'Definir depois',
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ThemeData theme, ColorScheme scheme) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.sm,
      AppSpacing.lg,
      AppSpacing.md,
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final label = 'Etapa $_step de 4';
        final painter = TextPainter(
          text: TextSpan(text: label, style: theme.textTheme.labelLarge),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        final stacked =
            painter.width +
                112 +
                (_step > 1 ? minimumTouchTarget : 0) +
                AppSpacing.lg >
            constraints.maxWidth;
        painter.dispose();
        final brand = Image.asset(
          AppImages.mark(theme.brightness),
          width: 112,
          height: 40,
          fit: BoxFit.contain,
          alignment: Alignment.centerLeft,
          semanticLabel: 'MoveMind',
        );
        final step = Text(
          label,
          textAlign: TextAlign.end,
          style: theme.textTheme.labelLarge,
        );
        final back = IconButton(
          tooltip: 'Voltar para etapa ${_step - 1}',
          onPressed: context.watch<OnboardingStore>().busy || _submitting
              ? null
              : () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  setState(() {
                    _step--;
                    _localError = null;
                  });
                },
          icon: const Icon(Icons.arrow_back_rounded),
        );
        return Column(
          children: [
            Row(
              children: [
                if (_step > 1) back,
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: brand),
                ),
                if (!stacked) step,
              ],
            ),
            if (stacked) ...[
              const SizedBox(height: AppSpacing.sm),
              Align(alignment: Alignment.centerRight, child: step),
            ],
            const SizedBox(height: AppSpacing.md),
            Semantics(
              label: label,
              child: LinearProgressIndicator(
                value: _step / 4,
                minHeight: 6,
                borderRadius: BorderRadius.circular(8),
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _loading(OnboardingStore store, ColorScheme scheme) => Center(
    key: const ValueKey('loading'),
    child: store.error == null
        ? const CircularProgressIndicator()
        : Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  store.error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.error),
                ),
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton(
                  onPressed: _load,
                  child: const Text('Tentar novamente'),
                ),
                TextButton(
                  onPressed: () =>
                      context.read<OnboardingGate>().continueLater(),
                  child: const Text('Continuar depois'),
                ),
              ],
            ),
          ),
  );

  Widget _priorities(
    ThemeData theme,
    ColorScheme scheme,
    AppFeatureColors features,
    bool reducedMotion,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'O que você quer acompanhar primeiro?',
        style: theme.textTheme.headlineMedium,
      ),
      const SizedBox(height: AppSpacing.sm),
      Text(
        'Escolha o que faz mais sentido agora. Você poderá mudar depois.',
        style: theme.textTheme.bodyLarge,
      ),
      const SizedBox(height: AppSpacing.xl),
      PrioritySelection(
        selectedTypes: _selected,
        onChanged: (next) => setState(() {
          _selected
            ..clear()
            ..addAll(next);
          _localError = null;
        }),
      ),
      Text(
        'Selecione pelo menos uma prioridade.',
        style: theme.textTheme.bodySmall,
      ),
    ],
  );

  Widget _profile(ThemeData theme, ColorScheme scheme) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Conte um pouco sobre você', style: theme.textTheme.headlineMedium),
      const SizedBox(height: AppSpacing.sm),
      Text(
        'Essas informações ajudam a ajustar sua experiência. Você poderá editar tudo depois.',
        style: theme.textTheme.bodyLarge,
      ),
      const SizedBox(height: AppSpacing.xl),
      HealthFields(
        weight: _weight,
        height: _height,
        objective: _objective,
        notes: _notes,
        usagePreferences: _preferences,
        onChanged: () => _profileDirty = true,
        onPreferencesChanged: (next) => setState(() {
          _preferences
            ..clear()
            ..addAll(next);
          _profileDirty = true;
        }),
      ),
    ],
  );

  Widget _goals(
    ThemeData theme,
    ColorScheme scheme,
    AppFeatureColors features,
    bool reducedMotion,
  ) {
    final store = context.watch<OnboardingStore>();
    final enabled = !store.busy && !_submitting && !store.loading;
    final foodResource = store.goals?['alimentacao'];
    final foodData = foodResource is Map<String, dynamic>
        ? NutritionGoals.fromJson(foodResource)
        : null;
    final foodVersion = foodResource is Map<String, dynamic>
        ? foodResource['versao'] as int?
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Defina um ponto de partida',
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Escolha uma meta para configurar. Todas são opcionais e podem mudar com seu ritmo.',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.xl),
        for (final goal in [_water, _sleep]) ...[
          GoalAccordionCard(
            type: goal.type,
            title: goal.title,
            status:
                (goal.type == 'agua' ? _waterEnabled : _sleepEnabled) &&
                    goal.dirty
                ? GoalCardStatus.selected
                : goal.existing
                ? (goal.start.isAfter(goalsToday())
                      ? GoalCardStatus.scheduled
                      : GoalCardStatus.active)
                : (goal.type == 'agua' ? _waterEnabled : _sleepEnabled)
                ? GoalCardStatus.selected
                : GoalCardStatus.optional,
            icon: goal.icon,
            accent: features.forType(goal.type),
            expanded: _expandedGoal == goal.type,
            summary: goal.existing
                ? 'Meta existente · ${goal.value.text} ${goal.shortUnit}'
                : (goal.type == 'agua' ? _waterEnabled : _sleepEnabled)
                ? 'Rascunho · ${goal.value.text} ${goal.shortUnit}'
                : 'Modelo editável · opcional',
            enabled: enabled,
            onToggle: () => setState(
              () =>
                  _expandedGoal = _expandedGoal == goal.type ? null : goal.type,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GoalSelectionToggle(
                  title: Text(
                    goal.existing
                        ? 'Ajustar nesta configuração'
                        : 'Usar esta meta',
                  ),
                  value: goal.type == 'agua' ? _waterEnabled : _sleepEnabled,
                  onChanged: enabled
                      ? (value) => setState(() {
                          if (goal.type == 'agua') {
                            _waterEnabled = value;
                          } else {
                            _sleepEnabled = value;
                          }
                          if (value) goal.dirty = true;
                        })
                      : null,
                ),
                HabitGoalFields(
                  goal: goal,
                  accent: features.forType(goal.type),
                  enabled:
                      enabled &&
                      (goal.type == 'agua' ? _waterEnabled : _sleepEnabled),
                  onChanged: () => setState(() => _localError = null),
                  onPickDate: (end) => _pickDate(goal, end: end),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        GoalAccordionCard(
          type: 'alimentacao',
          title: 'Alimentação',
          status: _foodEnabled && _food.dirty
              ? GoalCardStatus.selected
              : foodData?.current?.hasTargets == true
              ? GoalCardStatus.active
              : foodData?.scheduled?.hasTargets == true
              ? GoalCardStatus.scheduled
              : _foodEnabled
              ? GoalCardStatus.selected
              : GoalCardStatus.optional,
          icon: Icons.restaurant_outlined,
          accent: features.meal,
          expanded: _expandedGoal == 'alimentacao',
          summary: _food.summary,
          enabled: enabled,
          onToggle: () => setState(
            () => _expandedGoal = _expandedGoal == 'alimentacao'
                ? null
                : 'alimentacao',
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GoalSelectionToggle(
                title: const Text('Configurar metas alimentares'),
                value: _foodEnabled,
                onChanged: enabled
                    ? (value) => setState(() {
                        _foodEnabled = value;
                      })
                    : null,
              ),
              if (foodVersion == null)
                const Text(
                  'As metas alimentares ainda não estão disponíveis. Você pode concluir as outras configurações e tentar novamente depois.',
                ),
              FoodGoalFields(
                draft: _food,
                enabled: enabled && _foodEnabled && foodVersion != null,
                weight: _number(_weight.text),
                height: _number(_height.text),
                createSuggestionStore: store.createSuggestionStore,
                onChanged: () => setState(() => _localError = null),
                onPickDate: _pickFoodDate,
              ),
              if (_food.dirty &&
                  foodVersion != null &&
                  foodVersion != _food.version)
                TextButton(
                  onPressed: enabled
                      ? () => setState(() {
                          _food.version = foodVersion;
                          _localError = null;
                        })
                      : null,
                  child: const Text('Revisei meu rascunho com a versão atual'),
                ),
            ],
          ),
        ),
        if (store.uncertain) ...[
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: enabled ? _load : null,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Consultar configuração atual'),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Você poderá ajustar essas metas no Perfil futuramente.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  Future<void> _pickFoodDate() async {
    final today = goalsToday();
    final initial = _food.start.isBefore(today) ? today : _food.start;
    final value = await showDatePicker(
      context: context,
      firstDate: today,
      initialDate: initial,
      lastDate: DateTime(initial.year + 10, 12, 31),
    );
    if (value != null && mounted) {
      setState(() {
        _food.start = value;
        _food.dirty = true;
      });
    }
  }

  Future<void> _pickDate(GoalDraft goal, {required bool end}) async {
    final today = goalsToday();
    final first = end && goal.start.isAfter(today) ? goal.start : today;
    final selected = await showDatePicker(
      context: context,
      initialDate: end
          ? (goal.end == null || goal.end!.isBefore(first) ? first : goal.end!)
          : (goal.start.isBefore(today) ? today : goal.start),
      firstDate: end ? first : today,
      lastDate: today.add(const Duration(days: 3650)),
    );
    if (selected == null || !mounted) return;
    setState(() {
      goal.dirty = true;
      if (end) {
        goal.end = selected;
      } else {
        goal.start = selected;
        if (goal.end != null && goal.end!.isBefore(selected)) goal.end = null;
      }
    });
  }
}
