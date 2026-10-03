import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/app_images.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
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
  final _water = _GoalDraft(
    'agua',
    'Água',
    Icons.water_drop_rounded,
    2,
    'litros',
  );
  final _sleep = _GoalDraft('sono', 'Sono', Icons.nightlight_round, 8, 'horas');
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
      for (final option in const [
        (
          'agua',
          'Hidratação',
          'Equilíbrio e fluidez',
          Icons.water_drop_outlined,
        ),
        ('sono', 'Sono', 'Descanso e recuperação', Icons.nightlight_outlined),
      ]) ...[
        _priorityCard(
          theme: theme,
          scheme: scheme,
          color: features.forType(option.$1),
          type: option.$1,
          title: option.$2,
          subtitle: option.$3,
          icon: option.$4,
          reducedMotion: reducedMotion,
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      Text(
        'Selecione pelo menos uma prioridade.',
        style: theme.textTheme.bodySmall,
      ),
    ],
  );

  Widget _priorityCard({
    required ThemeData theme,
    required ColorScheme scheme,
    required Color color,
    required String type,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool reducedMotion,
  }) {
    final selected = _selected.contains(type);
    return Semantics(
      button: true,
      selected: selected,
      label: '$title, ${selected ? 'selecionado' : 'não selecionado'}',
      child: _featureCardSurface(
        scheme: scheme,
        accent: color,
        active: selected,
        reducedMotion: reducedMotion,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => setState(() {
              selected ? _selected.remove(type) : _selected.add(type);
              _localError = null;
            }),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final separateSubtitle =
                      _textWidth(subtitle, theme.textTheme.bodySmall!) >
                      constraints.maxWidth - 40 - 28 - AppSpacing.lg;
                  final subtitleWidget = Text(
                    subtitle,
                    style: theme.textTheme.bodySmall,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(
                                AppRadii.control,
                              ),
                            ),
                            child: Icon(icon, color: color, size: 22),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: theme.textTheme.titleMedium),
                                if (!separateSubtitle) subtitleWidget,
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected
                                  ? color
                                  : scheme.surfaceContainerHigh,
                              border: Border.all(
                                color: selected ? color : scheme.outline,
                              ),
                            ),
                            child: Icon(
                              selected
                                  ? Icons.check_rounded
                                  : Icons.add_rounded,
                              size: 18,
                              color: selected
                                  ? scheme.surface
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      if (separateSubtitle) ...[
                        const SizedBox(height: AppSpacing.sm),
                        subtitleWidget,
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _featureCardSurface({
    required ColorScheme scheme,
    required Color accent,
    required bool active,
    required bool reducedMotion,
    required Widget child,
  }) => AnimatedContainer(
    duration: reducedMotion ? Duration.zero : AppMotion.standard,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadii.card),
      color: Color.alphaBlend(
        accent.withValues(alpha: active ? 0.07 : 0.025),
        scheme.surfaceContainerLow,
      ),
      border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.45)),
    ),
    child: Stack(
      children: [
        Positioned(
          top: 0,
          bottom: 0,
          left: 0,
          child: Container(
            width: 5,
            color: accent.withValues(alpha: active ? 1 : 0.55),
          ),
        ),
        child,
      ],
    ),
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
      LayoutBuilder(
        builder: (context, constraints) {
          final fields = [
            _field(_weight, 'Peso (kg)', hint: 'Ex.: 72,0', numeric: true),
            _field(_height, 'Altura (cm)', hint: 'Ex.: 175', numeric: true),
          ];
          final minWidth =
              _textWidth('Altura (cm)', theme.textTheme.bodyLarge!) +
              AppSpacing.lg * 2;
          return (constraints.maxWidth - AppSpacing.md) / 2 >= minWidth
              ? Row(
                  children: [
                    Expanded(child: fields[0]),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: fields[1]),
                  ],
                )
              : Column(
                  children: [
                    fields[0],
                    const SizedBox(height: AppSpacing.lg),
                    fields[1],
                  ],
                );
        },
      ),
      const SizedBox(height: AppSpacing.lg),
      _field(
        _objective,
        'Objetivo principal',
        hint: 'Ex.: cuidar da minha rotina',
      ),
      const SizedBox(height: AppSpacing.xl),
      Text('Preferências de uso', style: theme.textTheme.titleMedium),
      Text(
        'Guardadas para personalização futura.',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: AppSpacing.sm),
      LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final pref in const [
              ('lembretes_discretos', 'Lembretes discretos'),
              ('registros_rapidos', 'Registros rápidos'),
              ('ritmo_livre', 'Ritmo livre'),
              ('foco_matinal', 'Foco matinal'),
            ])
              _preferenceChip(
                theme,
                scheme,
                pref.$1,
                pref.$2,
                constraints.maxWidth,
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.xl),
      _field(
        _notes,
        'Algo mais que devemos considerar? (opcional)',
        hint: 'Compartilhe apenas se desejar',
        maxLines: 3,
      ),
      const SizedBox(height: AppSpacing.lg),
      Text(
        'Use apenas o que se sentir confortável em compartilhar.',
        style: theme.textTheme.bodySmall,
      ),
    ],
  );

  Widget _preferenceChip(
    ThemeData theme,
    ColorScheme scheme,
    String id,
    String label,
    double maxWidth,
  ) {
    final selected = _preferences.contains(id);
    final labelStyle = theme.textTheme.labelMedium!;
    const indicatorSize = 16.0;
    const contentInsets = indicatorSize + AppSpacing.xs * 3;
    final constrainLabel =
        _textWidth(label, labelStyle) + contentInsets > maxWidth;
    final labelWidget = Text(
      label,
      style: labelStyle,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
    );
    void togglePreference() => setState(() {
      _profileDirty = true;
      selected ? _preferences.remove(id) : _preferences.add(id);
    });

    return Semantics(
      key: ValueKey('preference.$id'),
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: togglePreference,
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: 0.12)
            : scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          side: BorderSide(
            color: selected
                ? scheme.primary.withValues(alpha: 0.55)
                : scheme.outlineVariant,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.control),
          onTap: togglePreference,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: minimumTouchTarget,
              minWidth: minimumTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    size: indicatorSize,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  if (constrainLabel)
                    Flexible(fit: FlexFit.loose, child: labelWidget)
                  else
                    labelWidget,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    bool numeric = false,
    int maxLines = 1,
  }) => TextField(
    controller: controller,
    onChanged: (_) => _profileDirty = true,
    keyboardType: numeric
        ? const TextInputType.numberWithOptions(decimal: true)
        : maxLines > 1
        ? TextInputType.multiline
        : TextInputType.text,
    maxLines: maxLines,
    decoration: InputDecoration(labelText: label, hintText: hint),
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
    _GoalDraft goal,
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
    return _featureCardSurface(
      scheme: scheme,
      accent: accent,
      active: enabled,
      reducedMotion: reducedMotion,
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
                        _goalValueInput(goal, theme, accent, enabled),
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
    _GoalDraft goal,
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

  Widget _goalValueInput(
    _GoalDraft goal,
    ThemeData theme,
    Color accent,
    bool enabled,
  ) {
    final valueStyle = theme.textTheme.headlineMedium!;
    final unitStyle = theme.textTheme.titleLarge!.copyWith(color: accent);
    return LayoutBuilder(
      builder: (context, constraints) {
        final unitWidth = _textWidth(goal.shortUnit, unitStyle);
        final valueWidth = _textWidth(
          goal.value.text.isEmpty ? '0' : goal.value.text,
          valueStyle,
        );
        final available = math.max(
          0.0,
          constraints.maxWidth - unitWidth - AppSpacing.xs,
        );
        final fieldWidth = math.min(
          math.max(valueWidth + 16, minimumTouchTarget),
          available,
        );
        return Row(
          key: ValueKey('goal.value.${goal.type}'),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: fieldWidth,
              child: Semantics(
                label: 'Valor alvo de ${goal.title} em ${goal.shortUnit}',
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: minimumTouchTarget,
                  ),
                  child: TextField(
                    controller: goal.value,
                    readOnly: !enabled,
                    canRequestFocus: enabled,
                    onChanged: (_) => setState(() => goal.dirty = true),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
                    ],
                    textAlign: TextAlign.center,
                    style: valueStyle,
                    decoration: const InputDecoration.collapsed(hintText: '0'),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(goal.shortUnit, style: unitStyle),
          ],
        );
      },
    );
  }

  double _textWidth(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: MediaQuery.boldTextOf(context)
            ? style.copyWith(fontWeight: FontWeight.bold)
            : style,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  Widget _goalAdvancedOptions(_GoalDraft goal) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      DropdownButtonFormField<String>(
        key: ValueKey('${goal.type}-${goal.unit}'),
        initialValue: goal.unit,
        decoration: const InputDecoration(labelText: 'Unidade'),
        items:
            (goal.type == 'agua'
                    ? const [('litros', 'L'), ('mililitros', 'mL')]
                    : const [('horas', 'h'), ('minutos', 'min')])
                .map(
                  (item) =>
                      DropdownMenuItem(value: item.$1, child: Text(item.$2)),
                )
                .toList(),
        onChanged: (value) => setState(() {
          if (value != null) {
            goal.changeUnit(value);
            goal.dirty = true;
          }
        }),
      ),
      const SizedBox(height: AppSpacing.md),
      SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 1, label: Text('Diária')),
          ButtonSegment(value: 2, label: Text('Semanal')),
        ],
        selected: {goal.periodicity},
        onSelectionChanged: (value) => setState(() {
          goal.changePeriod(value.first);
          goal.dirty = true;
        }),
      ),
      const SizedBox(height: AppSpacing.sm),
      TextButton.icon(
        onPressed: () => _pickDate(goal, end: false),
        icon: const Icon(Icons.event_outlined),
        label: Text('Início: ${_date(goal.start)}'),
      ),
      TextButton.icon(
        onPressed: () => _pickDate(goal, end: true),
        icon: const Icon(Icons.event_busy_outlined),
        label: Text(
          goal.end == null ? 'Sem término' : 'Término: ${_date(goal.end!)}',
        ),
      ),
      if (goal.end != null)
        TextButton(
          onPressed: () => setState(() {
            goal.end = null;
            goal.dirty = true;
          }),
          child: const Text('Remover término'),
        ),
    ],
  );

  Future<void> _pickDate(_GoalDraft goal, {required bool end}) async {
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

class _GoalDraft {
  _GoalDraft(this.type, this.title, this.icon, double initial, this.unit)
    : value = TextEditingController(
        text: initial.toStringAsFixed(1).replaceAll('.', ','),
      ),
      start = DateUtils.dateOnly(DateTime.now());

  final String type;
  final String title;
  final IconData icon;
  final TextEditingController value;
  String unit;
  bool dirty = false;
  bool existing = false;
  bool advanced = false;
  int periodicity = 1;
  DateTime start;
  DateTime? end;

  void read(Object? data) {
    if (data is! Map<String, dynamic>) return;
    existing = true;
    value.text = '${data['valorAlvo'] ?? value.text}';
    unit = (data['unidade'] as String?) ?? unit;
    periodicity = (data['periodicidade'] as num?)?.toInt() ?? 1;
    start = DateTime.tryParse('${data['inicio'] ?? ''}') ?? start;
    end = DateTime.tryParse('${data['fim'] ?? ''}');
    if (start.isBefore(DateUtils.dateOnly(DateTime.now()))) {
      start = DateUtils.dateOnly(DateTime.now());
    }
  }

  String get shortUnit => switch (unit) {
    'litros' => 'L',
    'mililitros' => 'mL',
    'horas' => 'h',
    _ => 'min',
  };

  double get _unitMultiplier => switch (unit) {
    'mililitros' => 1000,
    'minutos' => 60,
    _ => 1,
  };

  double get _max =>
      (type == 'agua' ? 20.0 : 24.0) *
      (periodicity == 2 ? 7 : 1) *
      _unitMultiplier;

  double get _step =>
      (type == 'agua' ? 0.25 : 0.5) *
      (periodicity == 2 ? 7 : 1) *
      _unitMultiplier;

  double? get _amount =>
      double.tryParse(value.text.trim().replaceAll(',', '.'));

  bool canAdjust(int direction) {
    final amount = _amount;
    if (amount == null || !amount.isFinite) return false;
    final next = amount + direction * _step;
    return next > 0 && next <= _max;
  }

  void adjust(int direction) {
    if (!canAdjust(direction)) return;
    value.text = _display(_amount! + direction * _step).replaceAll('.', ',');
    dirty = true;
  }

  void changeUnit(String next) {
    final amount = double.tryParse(value.text.replaceAll(',', '.'));
    if (amount != null) {
      if (unit == 'litros' && next == 'mililitros' ||
          unit == 'horas' && next == 'minutos') {
        value.text = (amount * (unit == 'litros' ? 1000 : 60)).toStringAsFixed(
          0,
        );
      } else if (unit == 'mililitros' && next == 'litros' ||
          unit == 'minutos' && next == 'horas') {
        value.text = _display(amount / (unit == 'mililitros' ? 1000 : 60));
      }
    }
    unit = next;
  }

  void changePeriod(int next) {
    final amount = double.tryParse(value.text.replaceAll(',', '.'));
    if (amount != null && next != periodicity) {
      value.text = _display(next == 2 ? amount * 7 : amount / 7);
    }
    periodicity = next;
  }

  static String _display(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  Map<String, dynamic>? request() {
    final amount = _amount;
    if (amount == null ||
        amount <= 0 ||
        amount > _max ||
        ((amount * 100) - (amount * 100).round()).abs() > 0.000001 ||
        (end != null && end!.isBefore(start))) {
      return null;
    }
    return {
      'valorAlvo': amount,
      'unidade': unit,
      'periodicidade': periodicity,
      'dataInicio': _iso(start),
      'dataFim': end == null ? null : _iso(end!),
    };
  }

  static String _iso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  void dispose() => value.dispose();
}
