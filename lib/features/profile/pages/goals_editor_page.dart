import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/tonal_card.dart';
import '../models/goal_draft.dart';
import '../models/profile_models.dart';
import '../providers/profile_store.dart';
import '../widgets/editors/goal_advanced_controls.dart';
import '../widgets/editors/goal_value_control.dart';
import '../widgets/editors/profile_editor_frame.dart';

class GoalsEditorPage extends StatefulWidget {
  const GoalsEditorPage({super.key, this.initialHabit});
  final String? initialHabit;
  @override
  State<GoalsEditorPage> createState() => _GoalsEditorPageState();
}

class _GoalsEditorPageState extends State<GoalsEditorPage> {
  late String _habit;
  GoalDraft? _draft;
  ProfileGoals? _goals;
  String _source = 'new';
  int? _owner;
  bool _loaded = false, _submitting = false;
  String? _error;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _habit = widget.initialHabit == 'sono' ? 'sono' : 'agua';
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final store = context.read<ProfileStore>();
    await store.ensureLoaded();
    final data = store.data;
    if (!mounted || data == null) return;
    _owner = data.user.id;
    _goals = data.goals;
    _selectInitial();
    setState(() {
      _loaded = true;
      _error = null;
    });
  }

  void _selectInitial() {
    final current = _goals!.activeFor(_habit);
    final scheduled = _goals!.scheduledFor(_habit).firstOrNull;
    _readGoal(
      current ?? scheduled,
      source: current != null
          ? 'current'
          : scheduled != null
          ? 'scheduled.${scheduled.id}'
          : 'new',
    );
  }

  void _readGoal(ProfileGoal? goal, {required String source}) {
    _draft?.dispose();
    _source = source;
    _draft = GoalDraft(
      _habit,
      _habit == 'agua' ? 'Água' : 'Sono',
      _habit == 'agua' ? Icons.water_drop_rounded : Icons.nightlight_round,
      0,
      _habit == 'agua' ? 'litros' : 'horas',
    );
    if (goal != null) {
      _draft!.readGoal(goal);
    } else {
      _draft!.start = _today();
    }
  }

  static DateTime _today() {
    // The API accepts civil dates in Brasília, independently of device zone.
    final brazil = DateTime.now().toUtc().subtract(const Duration(hours: 3));
    return DateTime(brazil.year, brazil.month, brazil.day);
  }

  Future<bool> _maySwitch() async {
    if (_submitting || context.read<ProfileStore>().isSaving) return false;
    if (_draft?.dirty != true) return true;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Descartar alterações?'),
            content: const Text(
              'Salve primeiro ou descarte este rascunho para escolher outra meta.',
            ),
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

  Future<void> _changeHabit(String value) async {
    if (value == _habit || !await _maySwitch() || !mounted) return;
    setState(() {
      _habit = value;
      _error = null;
      _selectInitial();
    });
  }

  Future<void> _changeSource(ProfileGoal? goal, String source) async {
    if (source == _source || !await _maySwitch() || !mounted) return;
    setState(() {
      _error = null;
      _readGoal(goal, source: source);
    });
  }

  Future<void> _pickDate(bool end) async {
    final goal = _draft!;
    final today = _today();
    final first = end && goal.start.isAfter(today) ? goal.start : today;
    final preferred = end ? goal.end ?? first : goal.start;
    final initial = preferred.isBefore(first) ? first : preferred;
    var last = DateTime(today.year + 10, 12, 31);
    if (preferred.isAfter(last)) last = DateTime(preferred.year + 1, 12, 31);
    if (first.isAfter(last)) last = DateTime(first.year + 1, 12, 31);
    final selected = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(last) ? last : initial,
      firstDate: first,
      lastDate: last,
    );
    if (selected == null || !mounted) return;
    setState(() {
      goal.dirty = true;
      if (end) {
        goal.end = selected;
      } else {
        goal.start = selected;
      }
      _error = null;
    });
  }

  Future<void> _save() async {
    final store = context.read<ProfileStore>();
    final draft = _draft;
    if (_submitting ||
        store.isSaving ||
        !_loaded ||
        draft == null ||
        store.data?.user.id != _owner) {
      return;
    }
    if (!draft.dirty && draft.existing) {
      closeProfileEditor(context, null, saved: false);
      return;
    }
    if (draft.start.isBefore(_today())) {
      setState(
        () => _error =
            'Escolha uma nova data de início (hoje ou futura). A vigência histórica foi mantida até você alterar a data.',
      );
      return;
    }
    final input = draft.input();
    if (input == null) {
      setState(
        () => _error =
            'Confira o valor da meta e as datas. Use um valor maior que zero, com até duas casas decimais, e término igual ou posterior ao início.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
      _saveError = null;
    });
    final success = await store.saveGoal(_habit, input);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _saveError = success ? null : store.saveError;
    });
    if (success) {
      setState(() => draft.dirty = false);
      closeProfileEditor(context, store.refreshWarning);
    }
  }

  Widget _summary(ProfileGoal goal, String label, Color accent) {
    final theme = Theme.of(context);
    final unit = switch (goal.unit) {
      'litros' => 'L',
      'mililitros' => 'mL',
      'horas' => 'h',
      _ => 'min',
    };
    final target = goal.target == goal.target.roundToDouble()
        ? goal.target.toStringAsFixed(0)
        : goal.target.toString().replaceAll('.', ',');
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: TonalCard(
        accent: accent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '$target $unit · ${goal.periodicity == 2 ? 'Semanal' : 'Diária'}',
              style: theme.textTheme.bodyLarge,
            ),
            Text(
              'Início: ${editorDate(goal.start)}${goal.end == null ? '' : ' · Término: ${editorDate(goal.end!)}'}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<ProfileStore>();
    final features = theme.extension<AppFeatureColors>()!;
    final accent = features.forType(_habit);
    final ready = _loaded && store.data?.user.id == _owner;
    final goal = _draft;
    final enabled = !store.isSaving && !_submitting;
    return ProfileEditorFrame(
      title: 'Metas',
      introduction:
          'Ajuste um hábito por vez. A nova vigência é definida por você; seu histórico fica preservado.',
      icon: Icons.flag_outlined,
      accent: accent,
      loading: !ready && store.status != ProfileStatus.error,
      error: ready ? null : store.errorMessage,
      saving: !enabled,
      dirty: goal?.dirty ?? false,
      saveError: _error ?? _saveError,
      onSave: _save,
      onRetry: _load,
      child: !ready || goal == null
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final item in const [
                      ('agua', 'Água', Icons.water_drop_outlined),
                      ('sono', 'Sono', Icons.nightlight_outlined),
                    ])
                      ChoiceChip(
                        key: ValueKey('profile.goals.habit.${item.$1}'),
                        avatar: Icon(
                          item.$3,
                          color: features.forType(item.$1),
                          size: 20,
                        ),
                        label: Text(item.$2),
                        selected: _habit == item.$1,
                        onSelected: enabled
                            ? (_) => _changeHabit(item.$1)
                            : null,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_goals!.activeFor(_habit) case final current?)
                  _summary(current, 'Vigente', accent)
                else
                  Text(
                    'Nenhuma meta vigente de ${goal.title.toLowerCase()}.',
                    style: theme.textTheme.bodyMedium,
                  ),
                for (final scheduled in _goals!.scheduledFor(_habit))
                  _summary(scheduled, 'Agendada', accent),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Escolha o ponto de partida do editor',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    if (_goals!.activeFor(_habit) case final current?)
                      ChoiceChip(
                        label: const Text('Vigente'),
                        selected: _source == 'current',
                        onSelected: enabled
                            ? (_) => _changeSource(current, 'current')
                            : null,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                      ),
                    for (final scheduled in _goals!.scheduledFor(_habit))
                      ChoiceChip(
                        label: const Text('Agendada'),
                        selected: _source == 'scheduled.${scheduled.id}',
                        onSelected: enabled
                            ? (_) => _changeSource(
                                scheduled,
                                'scheduled.${scheduled.id}',
                              )
                            : null,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                      ),
                    ChoiceChip(
                      label: const Text('Nova vigência'),
                      selected: _source == 'new',
                      onSelected: enabled
                          ? (_) => _changeSource(null, 'new')
                          : null,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                TonalCard(
                  accent: accent,
                  glow: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Meta de ${goal.title.toLowerCase()}',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      GoalValueControl(
                        goal: goal,
                        accent: accent,
                        enabled: enabled,
                        onChanged: () => setState(() => _error = null),
                      ),
                      if (!goal.existing)
                        Text(
                          'Rascunho ainda não salvo. Digite o valor desejado.',
                          style: theme.textTheme.bodySmall,
                        ),
                      const SizedBox(height: AppSpacing.lg),
                      GoalAdvancedControls(
                        goal: goal,
                        enabled: enabled,
                        onChanged: () => setState(() => _error = null),
                        onPickDate: _pickDate,
                      ),
                      if (goal.start.isBefore(_today())) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Para ajustar uma meta iniciada no passado, defina explicitamente o início da nova vigência.',
                          style: theme.textTheme.bodySmall,
                        ),
                        TextButton.icon(
                          key: const ValueKey('profile.goals.start.today'),
                          onPressed: enabled
                              ? () => setState(() {
                                  goal.start = _today();
                                  goal.dirty = true;
                                  _error = null;
                                })
                              : null,
                          icon: const Icon(Icons.today_rounded),
                          label: const Text('Iniciar nova vigência hoje'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  _source.startsWith('scheduled')
                      ? 'Salvar uma meta futura substitui o agendamento deste hábito. A meta do outro hábito permanece igual.'
                      : 'Salvar vale apenas para este hábito. Seu Perfil e os resumos serão atualizados após salvar.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
    );
  }

  @override
  void dispose() {
    _draft?.dispose();
    super.dispose();
  }
}
