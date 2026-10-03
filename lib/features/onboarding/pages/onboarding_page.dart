import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_images.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../profile/models/goal_draft.dart';
import '../../profile/widgets/editors/editor_feature_surface.dart';
import '../../profile/widgets/editors/goal_value_control.dart';
import '../../profile/widgets/editors/health_fields.dart';
import '../../profile/widgets/editors/priority_selection.dart';
import '../../profile/widgets/editors/goal_advanced_controls.dart';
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
  final _selected = <String>{};
  final _preferences = <String>{};
  int _step = 1;
  bool _loaded = false;
  bool _profileDirty = false;
  bool _waterEnabled = false;
  bool _sleepEnabled = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final store = context.read<OnboardingStore>();
    if (!await store.load() || !mounted) return;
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
        scheduled.where((g) => g['tipoHabitoNome'] == 'Agua').firstOrNull ??
            goals['agua'],
      );
      _sleep.read(
        scheduled.where((g) => g['tipoHabitoNome'] == 'Sono').firstOrNull ??
            goals['sono'],
      );
      _waterEnabled =
          goals['agua'] != null ||
          scheduled.any((g) => g['tipoHabitoNome'] == 'Agua');
      _sleepEnabled =
          goals['sono'] != null ||
          scheduled.any((g) => g['tipoHabitoNome'] == 'Sono');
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
    super.dispose();
  }

  void _next() => setState(() {
    _localError = null;
    _step++;
  });

  Future<void> _advance() async {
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
    final saveWater = _waterEnabled && _water.dirty;
    final saveSleep = _sleepEnabled && _sleep.dirty;
    final water = saveWater ? _water.request() : null;
    final sleep = saveSleep ? _sleep.request() : null;
    if ((saveWater && water == null) || (saveSleep && sleep == null)) {
      setState(() => _localError = 'Confira os valores e datas das metas.');
      return;
    }
    if (water != null || sleep != null) {
      if (!await store.saveGoals({'agua': water, 'sono': sleep}) || !mounted) {
        return;
      }
      _water.dirty = false;
      _sleep.dirty = false;
    }
    await _complete();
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
                        : ListView(
                            key: ValueKey(_step),
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              AppSpacing.lg,
                              horizontalPadding,
                              AppSpacing.xxl,
                            ),
                            children: [
                              if (_step == 1) _welcome(theme, scheme),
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
                                onPressed: store.busy ? null : _advance,
                                child: Text(
                                  store.busy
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
                                  onPressed: store.busy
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
                              if (_step == 1) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Center(
                                  child: Text(
                                    'Leva menos de 2 minutos.',
                                    style: theme.textTheme.bodySmall,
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
    child: Column(
      children: [
        Row(
          children: [
            if (_step > 1)
              IconButton(
                tooltip: 'Voltar para etapa ${_step - 1}',
                onPressed: () => setState(() {
                  _step--;
                  _localError = null;
                }),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            Expanded(
              child: Image.asset(
                AppImages.mark(theme.brightness),
                height: 40,
                alignment: Alignment.centerLeft,
                semanticLabel: 'MoveMind',
              ),
            ),
            Text('Etapa $_step de 4', style: theme.textTheme.labelLarge),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          label: 'Etapa $_step de 4',
          child: LinearProgressIndicator(
            value: _step / 4,
            minHeight: 6,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: scheme.surfaceContainerHighest,
          ),
        ),
      ],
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

  Widget _welcome(ThemeData theme, ColorScheme scheme) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Image.asset(
          AppImages.loginHero,
          semanticLabel: 'Pessoa bebendo água',
          height: 240,
          width: double.infinity,
          fit: BoxFit.cover,
          alignment: Alignment.center,
        ),
      ),
      const SizedBox(height: AppSpacing.xl),
      Text('Seu cuidado, no seu ritmo.', style: theme.textTheme.headlineMedium),
      const SizedBox(height: AppSpacing.sm),
      Text(
        'Organize hábitos, acompanhe seu dia e registre o que importa sem complicação.',
        style: theme.textTheme.bodyLarge,
      ),
      const SizedBox(height: AppSpacing.xl),
      for (final item in const [
        (
          Icons.bolt_rounded,
          'Registros rápidos',
          'Check-ins sem atrapalhar a rotina.',
        ),
        (
          Icons.wb_sunny_outlined,
          'Visão do seu dia',
          'Água e sono em um só lugar.',
        ),
        (
          Icons.auto_graph_rounded,
          'Evolução com contexto',
          'Acompanhe seu próprio ritmo.',
        ),
      ]) ...[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(item.$1, color: scheme.primary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(item.$2, style: theme.textTheme.titleMedium),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(item.$3, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    ],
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
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Defina um ponto de partida', style: theme.textTheme.headlineMedium),
      const SizedBox(height: AppSpacing.sm),
      Text(
        'Metas ajustáveis para acompanhar seu ritmo, sem cobrança.',
        style: theme.textTheme.bodyLarge,
      ),
      const SizedBox(height: AppSpacing.xl),
      _goalCard(
        _water,
        theme,
        scheme,
        features.water,
        reducedMotion,
        _waterEnabled,
        (value) => setState(() {
          _waterEnabled = value;
          _water.dirty = true;
        }),
      ),
      const SizedBox(height: AppSpacing.lg),
      _goalCard(
        _sleep,
        theme,
        scheme,
        features.sleep,
        reducedMotion,
        _sleepEnabled,
        (value) => setState(() {
          _sleepEnabled = value;
          _sleep.dirty = true;
        }),
      ),
      const SizedBox(height: AppSpacing.lg),
      Text(
        'Você poderá ajustar essas metas no Perfil futuramente.',
        style: theme.textTheme.bodySmall,
      ),
    ],
  );

  Widget _goalCard(
    GoalDraft goal,
    ThemeData theme,
    ColorScheme scheme,
    Color accent,
    bool reducedMotion,
    bool enabled,
    ValueChanged<bool> onEnabled,
  ) {
    final title = goal.periodicity == 2
        ? '${goal.title} por semana'
        : goal.type == 'sono'
        ? 'Sono por noite'
        : 'Água por dia';
    final subtitle = goal.type == 'sono'
        ? 'Descanso restaurador'
        : 'Hidratação contínua';
    return EditorFeatureSurface(
      accent: accent,
      active: enabled,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final textWidth = math.max(
                  _textWidth(title, theme.textTheme.titleMedium!),
                  _textWidth(subtitle, theme.textTheme.bodySmall!),
                );
                final fullOptionsWidth =
                    _textWidth('Mais opções', theme.textTheme.labelSmall!) +
                    minimumTouchTarget;
                final compactOptions =
                    constraints.maxWidth <
                    40 +
                        AppSpacing.sm +
                        textWidth +
                        (enabled ? fullOptionsWidth : 0);
                final separateIcon =
                    constraints.maxWidth <
                    40 +
                        AppSpacing.sm +
                        textWidth +
                        (enabled ? minimumTouchTarget : 0);
                final icon = Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(AppRadii.control),
                  ),
                  child: Icon(goal.icon, color: accent, size: 24),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (separateIcon) ...[
                      icon,
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    Row(
                      children: [
                        if (!separateIcon) ...[
                          icon,
                          const SizedBox(width: AppSpacing.sm),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: theme.textTheme.titleMedium),
                              Text(subtitle, style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                        if (enabled)
                          _goalOptionsButton(
                            goal,
                            accent,
                            theme,
                            compactOptions,
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(AppRadii.control),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Diminuir meta de ${goal.title}',
                    style: IconButton.styleFrom(
                      backgroundColor: scheme.surfaceContainerHigh,
                      foregroundColor: scheme.onSurface,
                      minimumSize: const Size.square(minimumTouchTarget),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.control),
                      ),
                    ),
                    onPressed: enabled && goal.canAdjust(-1)
                        ? () => setState(() => goal.adjust(-1))
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      children: [
                        GoalValueControl(
                          goal: goal,
                          accent: accent,
                          enabled: enabled,
                          onChanged: () => setState(() {}),
                        ),
                        Text(
                          enabled ? 'Toque para digitar' : 'Ative para ajustar',
                          style: theme.textTheme.labelSmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton(
                    tooltip: 'Aumentar meta de ${goal.title}',
                    style: IconButton.styleFrom(
                      backgroundColor: scheme.surfaceContainerHigh,
                      foregroundColor: scheme.onSurface,
                      minimumSize: const Size.square(minimumTouchTarget),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.control),
                      ),
                    ),
                    onPressed: enabled && goal.canAdjust(1)
                        ? () => setState(() => goal.adjust(1))
                        : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (!goal.existing)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Usar esta meta',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Semantics(
                    label: 'Criar meta de ${goal.title}',
                    child: Switch(value: enabled, onChanged: onEnabled),
                  ),
                ],
              ),
            if (goal.start.isAfter(DateUtils.dateOnly(DateTime.now())) ||
                goal.end != null)
              Text(
                '${goal.start.isAfter(DateUtils.dateOnly(DateTime.now())) ? 'Início: ${_date(goal.start)}' : 'Início: hoje'}${goal.end != null ? ' · Fim: ${_date(goal.end!)}' : ''}',
                style: theme.textTheme.bodySmall,
              ),
            if (enabled) ...[
              if (reducedMotion)
                goal.advanced
                    ? _goalAdvancedOptions(goal)
                    : const SizedBox.shrink()
              else
                AnimatedSize(
                  duration: AppMotion.standard,
                  alignment: Alignment.topCenter,
                  child: goal.advanced
                      ? _goalAdvancedOptions(goal)
                      : const SizedBox.shrink(),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _goalOptionsButton(
    GoalDraft goal,
    Color accent,
    ThemeData theme,
    bool compact,
  ) => compact
      ? IconButton(
          tooltip: goal.advanced ? 'Ocultar opções' : 'Mais opções',
          onPressed: () => setState(() => goal.advanced = !goal.advanced),
          icon: Icon(
            goal.advanced ? Icons.expand_less_rounded : Icons.tune_rounded,
            color: accent,
            size: 20,
          ),
        )
      : Tooltip(
          message: goal.advanced ? 'Ocultar opções' : 'Mais opções',
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: accent,
              minimumSize: const Size(0, minimumTouchTarget),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              textStyle: theme.textTheme.labelSmall,
            ),
            onPressed: () => setState(() => goal.advanced = !goal.advanced),
            icon: Icon(
              goal.advanced ? Icons.expand_less_rounded : Icons.tune_rounded,
              size: 16,
            ),
            label: const Text('Mais opções'),
          ),
        );

  double _textWidth(String text, TextStyle style) =>
      editorTextWidth(context, text, style);

  Widget _goalAdvancedOptions(GoalDraft goal) => GoalAdvancedControls(
    goal: goal,
    onChanged: () => setState(() {}),
    onPickDate: (end) => _pickDate(goal, end: end),
  );

  Future<void> _pickDate(GoalDraft goal, {required bool end}) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final first = end && goal.start.isAfter(today) ? goal.start : today;
    final selected = await showDatePicker(
      context: context,
      initialDate: end ? (goal.end ?? first) : goal.start,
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

  static String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
