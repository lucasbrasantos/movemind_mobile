import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../auth/providers/auth_store.dart';
import '../models/goal_draft.dart';
import '../models/food_goal_draft.dart';
import '../models/profile_models.dart';
import '../models/nutrition_goal_models.dart';
import '../providers/profile_store.dart';
import '../providers/nutrition_goals_store.dart';
import '../widgets/editors/goal_accordion_card.dart';
import '../widgets/editors/habit_goal_fields.dart';
import '../widgets/editors/food_goal_fields.dart';
import '../widgets/editors/goal_advanced_controls.dart' show editorDate;
import '../widgets/editors/profile_editor_frame.dart';

class GoalsEditorPage extends StatefulWidget {
  const GoalsEditorPage({super.key, this.initialHabit});
  final String? initialHabit;
  @override
  State<GoalsEditorPage> createState() => _GoalsEditorPageState();
}

class _GoalsEditorPageState extends State<GoalsEditorPage> {
  final _drafts = {
    'agua': GoalDraft('agua', 'Água', Icons.water_drop_rounded, 2, 'litros'),
    'sono': GoalDraft('sono', 'Sono', Icons.nightlight_round, 8, 'horas'),
  };
  final _food = FoodGoalDraft();
  final _sources = <String, String>{};
  final _errors = <String, String?>{};
  String? _expanded, _token;
  bool _profileLoaded = false, _submitting = false;
  ProfileGoals? _goals;

  bool get _dirty => _food.dirty || _drafts.values.any((g) => g.dirty);
  @override
  void initState() {
    super.initState();
    _expanded =
        const ['agua', 'sono', 'alimentacao'].contains(widget.initialHabit)
        ? widget.initialHabit
        : 'agua';
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final auth = context.read<AuthStore>();
    final token = auth.token;
    final profile = context.read<ProfileStore?>();
    final nutrition = context.read<NutritionGoalsStore?>();
    setState(() => _token = token);
    void publish() {
      if (!mounted || !auth.isAuthenticated || auth.token != token) return;
      setState(() {
        if (profile?.data case final data?) {
          _goals = data.goals;
          if (!_profileLoaded) {
            for (final type in _drafts.keys) {
              final current = data.goals.activeFor(type);
              final scheduled = data.goals.scheduledFor(type).firstOrNull;
              _readHabit(
                type,
                current ?? scheduled,
                current != null
                    ? 'current'
                    : scheduled != null
                    ? 'scheduled.${scheduled.id}'
                    : 'new',
              );
            }
            _profileLoaded = true;
          }
        }
        if (_food.version == null && nutrition?.data != null) {
          _food.read(nutrition!.data!);
        }
      });
    }

    await Future.wait([
      if (profile != null)
        (_profileLoaded ? profile.refresh(force: true) : profile.ensureLoaded())
            .then((_) => publish()),
      if (nutrition != null) nutrition.load(force: true).then((_) => publish()),
    ]);
  }

  void _readHabit(String type, ProfileGoal? snapshot, String source) {
    _drafts[type]!.dispose();
    final goal = GoalDraft(
      type,
      type == 'agua' ? 'Água' : 'Sono',
      type == 'agua' ? Icons.water_drop_rounded : Icons.nightlight_round,
      type == 'agua' ? 2 : 8,
      type == 'agua' ? 'litros' : 'horas',
    );
    goal.start = goalsToday();
    if (snapshot != null) goal.readGoal(snapshot);
    _drafts[type] = goal;
    _sources[type] = source;
    _errors[type] = null;
  }

  Future<bool> _discardSource(bool dirty) async {
    if (!dirty) return true;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Descartar alterações?'),
            content: const Text('Este rascunho ainda não foi salvo.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Continuar editando'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Descartar'),
              ),
            ],
          ),
        ) ==
        true;
  }

  Future<void> _source(String type, ProfileGoal? goal, String source) async {
    if (_sources[type] == source ||
        !await _discardSource(_drafts[type]!.dirty) ||
        !mounted) {
      return;
    }
    setState(() => _readHabit(type, goal, source));
  }

  Future<void> _foodSource(
    NutritionGoals data,
    NutritionGoalSnapshot? snapshot,
    String source,
  ) async {
    if (_food.source == source ||
        !await _discardSource(_food.dirty) ||
        !mounted) {
      return;
    }
    setState(() {
      _food.read(data, snapshot: snapshot, from: source);
      _errors['alimentacao'] = null;
    });
  }

  Future<void> _pickHabitDate(GoalDraft goal, bool end) async {
    final today = goalsToday();
    final first = end && goal.start.isAfter(today) ? goal.start : today;
    final preferred = end ? goal.end ?? first : goal.start;
    final initial = preferred.isBefore(first) ? first : preferred;
    final date = await showDatePicker(
      context: context,
      firstDate: first,
      initialDate: initial,
      lastDate: DateTime(initial.year + 10, 12, 31),
    );
    if (date != null && mounted) {
      setState(() {
        if (end) {
          goal.end = date;
        } else {
          goal.start = date;
        }
        goal.dirty = true;
        _errors[goal.type] = null;
      });
    }
  }

  Future<void> _pickFoodDate() async {
    final today = goalsToday();
    final initial = _food.start.isBefore(today) ? today : _food.start;
    final date = await showDatePicker(
      context: context,
      firstDate: today,
      initialDate: initial,
      lastDate: DateTime(initial.year + 10, 12, 31),
    );
    if (date != null && mounted) {
      setState(() {
        _food.start = date;
        _food.dirty = true;
      });
    }
  }

  Future<void> _save(String type) async {
    final auth = context.read<AuthStore>();
    final profile = context.read<ProfileStore?>();
    final nutrition = context.read<NutritionGoalsStore?>();
    if (_submitting ||
        !auth.isAuthenticated ||
        auth.token != _token ||
        profile?.isSaving == true ||
        nutrition?.saving == true) {
      return;
    }
    final goal = _drafts[type];
    final unchanged = type == 'alimentacao'
        ? !_food.dirty && (_food.version ?? 0) > 0
        : goal != null && goal.existing && !goal.dirty;
    if (unchanged) {
      if (!_dirty) Navigator.pop(context, true);
      return;
    }
    final foodInput = type == 'alimentacao' ? _food.input() : null;
    if (type == 'alimentacao') {
      if (nutrition == null ||
          nutrition.uncertain ||
          nutrition.conflict ||
          _food.version != nutrition.data?.version) {
        setState(
          () => _errors[type] =
              'Consulte as metas atuais e revise seu rascunho antes de salvar.',
        );
        return;
      }
      if (foodInput == null) {
        setState(
          () => _errors[type] = _food.start.isBefore(goalsToday())
              ? 'Defina explicitamente o início da nova vigência: hoje ou uma data futura.'
              : 'Confira os campos indicados.',
        );
        return;
      }
    } else {
      if (profile == null || profile.uncertainGoalWrite) return;
      if (goal!.start.isBefore(goalsToday()) || goal.input() == null) {
        setState(
          () => _errors[type] =
              'Confira o valor e escolha uma nova data de início (hoje ou futura). A vigência histórica foi mantida.',
        );
        return;
      }
    }
    setState(() {
      _submitting = true;
      _errors[type] = null;
    });
    final ok = type == 'alimentacao'
        ? await nutrition!.save(foodInput!)
        : await profile!.saveGoal(type, goal!.input()!);
    if (!mounted || !auth.isAuthenticated || auth.token != _token) return;
    setState(() {
      _submitting = false;
      _errors[type] = ok
          ? null
          : type == 'alimentacao'
          ? nutrition!.saveError
          : profile!.saveError;
      if (ok) {
        if (type == 'alimentacao') {
          _food.dirty = false;
          _food.version = nutrition!.data!.version;
        } else {
          goal!.dirty = false;
          goal.existing = true;
          _goals = profile!.data?.goals ?? _goals;
        }
      }
    });
    if (!ok) return;
    final warning = type == 'alimentacao'
        ? nutrition!.refreshWarning
        : profile!.refreshWarning;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !auth.isAuthenticated || auth.token != _token) return;
    AppFeedback.show(
      context,
      warning ??
          (type == 'alimentacao' ? 'Metas alimentares salvas.' : 'Meta salva.'),
      kind: warning == null ? AppFeedbackKind.success : AppFeedbackKind.warning,
      isCurrent: () => auth.isAuthenticated && auth.token == _token,
      actionLabel: warning == null ? null : 'Atualizar',
      onAction: warning == null ? null : _load,
    );
    if (!_dirty) Navigator.pop(context, true);
  }

  Widget _saveAction(String type, bool enabled) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg),
    child: FilledButton(
      key: const ValueKey('profile.editor.save'),
      onPressed: enabled ? () => _save(type) : null,
      child: Text(
        _submitting
            ? 'Salvando…'
            : 'Salvar ${type == 'alimentacao' ? 'metas alimentares' : 'meta de ${type == 'agua' ? 'água' : 'sono'}'}',
      ),
    ),
  );
  Widget _error(String type) {
    final theme = Theme.of(context);
    return _errors[type] == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _errors[type]!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppFeatureColors>()!;
    final auth = context.watch<AuthStore>();
    final profile = context.watch<ProfileStore?>();
    final nutrition = context.watch<NutritionGoalsStore?>();
    final ready = auth.isAuthenticated && auth.token == _token;
    final enabled =
        ready &&
        !_submitting &&
        profile?.isSaving != true &&
        nutrition?.saving != true &&
        nutrition?.updating != true;
    final data = nutrition?.data;
    return ProfileEditorFrame(
      title: 'Metas',
      introduction:
          'Escolha uma meta para ajustar. Os modelos são pontos de partida editáveis; seu histórico é preservado.',
      icon: Icons.flag_outlined,
      accent: colors.forType(_expanded ?? 'agua'),
      loading:
          !_profileLoaded &&
          _food.version == null &&
          (profile?.isLoading == true || nutrition?.loading == true),
      error: ready ? null : profile?.errorMessage ?? nutrition?.error,
      saving: _submitting,
      dirty: _dirty,
      onSave: () {},
      onRetry: _load,
      showSaveAction: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final goal in _drafts.values) ...[
            GoalAccordionCard(
              key: ValueKey('profile.goals.habit.${goal.type}'),
              type: goal.type,
              title: goal.title,
              status: goal.dirty
                  ? GoalCardStatus.selected
                  : goal.existing
                  ? (goal.start.isAfter(profileToday())
                        ? GoalCardStatus.scheduled
                        : GoalCardStatus.active)
                  : GoalCardStatus.optional,
              icon: goal.icon,
              accent: colors.forType(goal.type),
              expanded: _expanded == goal.type,
              enabled: enabled,
              summary: _profileLoaded
                  ? '${goal.value.text} ${goal.shortUnit} · ${goal.dirty
                        ? 'Rascunho'
                        : goal.existing
                        ? 'Configurada'
                        : 'Modelo diário'}'
                  : 'Consultar configuração',
              onToggle: () => setState(
                () => _expanded = _expanded == goal.type ? null : goal.type,
              ),
              child: !_profileLoaded
                  ? Column(
                      children: [
                        Text(
                          profile?.errorMessage ??
                              'Não foi possível carregar esta meta.',
                        ),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_goals?.activeFor(goal.type) case final current?)
                          Text(
                            'Vigente: ${current.target} ${goal.shortUnit} · desde ${editorDate(current.start)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        for (final scheduled
                            in _goals?.scheduledFor(goal.type) ??
                                <ProfileGoal>[])
                          Text(
                            'Agendada: ${scheduled.target} ${goal.shortUnit} · ${editorDate(scheduled.start)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            if (_goals?.activeFor(goal.type)
                                case final current?)
                              ChoiceChip(
                                label: const Text('Vigente'),
                                selected: _sources[goal.type] == 'current',
                                onSelected: enabled
                                    ? (_) =>
                                          _source(goal.type, current, 'current')
                                    : null,
                              ),
                            for (final scheduled
                                in _goals?.scheduledFor(goal.type) ??
                                    <ProfileGoal>[])
                              ChoiceChip(
                                label: const Text('Agendada'),
                                selected:
                                    _sources[goal.type] ==
                                    'scheduled.${scheduled.id}',
                                onSelected: enabled
                                    ? (_) => _source(
                                        goal.type,
                                        scheduled,
                                        'scheduled.${scheduled.id}',
                                      )
                                    : null,
                              ),
                            ChoiceChip(
                              label: const Text('Nova vigência'),
                              selected: _sources[goal.type] == 'new',
                              onSelected: enabled
                                  ? (_) => _source(goal.type, null, 'new')
                                  : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        HabitGoalFields(
                          goal: goal,
                          accent: colors.forType(goal.type),
                          enabled:
                              enabled && profile?.uncertainGoalWrite != true,
                          onChanged: () =>
                              setState(() => _errors[goal.type] = null),
                          onPickDate: (end) => _pickHabitDate(goal, end),
                        ),
                        if (goal.start.isBefore(goalsToday()))
                          TextButton.icon(
                            key: ValueKey(
                              'profile.goals.start.today.${goal.type}',
                            ),
                            onPressed: enabled
                                ? () => setState(() {
                                    goal.start = goalsToday();
                                    goal.dirty = true;
                                  })
                                : null,
                            icon: const Icon(Icons.today_rounded),
                            label: const Text('Iniciar nova vigência hoje'),
                          ),
                        if (profile?.uncertainGoalWrite == true)
                          TextButton(
                            onPressed: _load,
                            child: const Text('Consultar metas atuais'),
                          ),
                        _error(goal.type),
                        _saveAction(
                          goal.type,
                          enabled && profile?.uncertainGoalWrite != true,
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          GoalAccordionCard(
            key: const ValueKey('profile.goals.habit.alimentacao'),
            type: 'alimentacao',
            title: 'Alimentação',
            status: _food.dirty
                ? GoalCardStatus.selected
                : _food.source == 'scheduled' &&
                      data?.scheduled?.hasTargets == true
                ? GoalCardStatus.scheduled
                : data?.current?.hasTargets == true
                ? GoalCardStatus.active
                : GoalCardStatus.optional,
            icon: Icons.restaurant_outlined,
            accent: colors.meal,
            expanded: _expanded == 'alimentacao',
            enabled: enabled,
            onToggle: () => setState(
              () =>
                  _expanded = _expanded == 'alimentacao' ? null : 'alimentacao',
            ),
            summary: _food.summary,
            child: data == null
                ? Column(
                    children: [
                      Text(
                        nutrition?.error ??
                            'As metas alimentares ainda não estão disponíveis.',
                      ),
                      TextButton(
                        onPressed: _load,
                        child: const Text('Consultar metas atuais'),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (data.current != null)
                        Text(
                          'Vigentes: ${data.current!.targetCount} alvos · desde ${editorDate(data.current!.start)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      if (data.scheduled != null)
                        Text(
                          'Agendadas: ${data.scheduled!.targetCount} alvos · ${editorDate(data.scheduled!.start)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          if (data.current != null)
                            ChoiceChip(
                              label: const Text('Vigentes'),
                              selected: _food.source == 'current',
                              onSelected: enabled
                                  ? (_) => _foodSource(
                                      data,
                                      data.current,
                                      'current',
                                    )
                                  : null,
                            ),
                          if (data.scheduled != null)
                            ChoiceChip(
                              label: const Text('Agendadas'),
                              selected: _food.source == 'scheduled',
                              onSelected: enabled
                                  ? (_) => _foodSource(
                                      data,
                                      data.scheduled,
                                      'scheduled',
                                    )
                                  : null,
                            ),
                          ChoiceChip(
                            label: const Text('Nova vigência'),
                            selected: _food.source == 'new',
                            onSelected: enabled
                                ? (_) => _foodSource(data, null, 'new')
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FoodGoalFields(
                        draft: _food,
                        enabled: enabled && nutrition?.uncertain != true,
                        weight: profile?.data?.health?.weightKg,
                        height: profile?.data?.health?.heightCm,
                        createSuggestionStore: nutrition!.createSuggestionStore,
                        onChanged: () =>
                            setState(() => _errors['alimentacao'] = null),
                        onPickDate: _pickFoodDate,
                      ),
                      if (nutrition.uncertain ||
                          nutrition.conflict ||
                          nutrition.error != null ||
                          data.version != _food.version)
                        OutlinedButton(
                          onPressed: enabled ? _load : null,
                          child: const Text('Consultar metas atuais'),
                        ),
                      if (data.version != _food.version) ...[
                        Text(
                          'A versão atual está exibida acima. Seu rascunho foi mantido; confira os valores e a vigência antes de continuar.',
                          style: theme.textTheme.bodyMedium,
                        ),
                        TextButton(
                          onPressed: enabled
                              ? () => setState(() {
                                  _food.version = data.version;
                                  _errors['alimentacao'] = null;
                                })
                              : null,
                          child: const Text(
                            'Revisar meu rascunho com esta versão',
                          ),
                        ),
                      ],
                      _error('alimentacao'),
                      _saveAction(
                        'alimentacao',
                        enabled &&
                            !nutrition.uncertain &&
                            !nutrition.conflict &&
                            data.version == _food.version,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    for (final draft in _drafts.values) {
      draft.dispose();
    }
    _food.dispose();
    super.dispose();
  }
}
