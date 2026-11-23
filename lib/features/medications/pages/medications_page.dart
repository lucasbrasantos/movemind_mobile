import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../reminders/models/reminder.dart';
import '../data/medication_store.dart';

class MedicationsPage extends StatefulWidget {
  const MedicationsPage({super.key});

  @override
  State<MedicationsPage> createState() => _MedicationsPageState();
}

class _MedicationsPageState extends State<MedicationsPage> {
  bool _archived = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<MedicationStore?>()?.refresh());
    });
  }

  void _open([Medication? item]) => unawaited(
    Navigator.pushNamed(context, AppRoutes.medicationEditor, arguments: item),
  );

  @override
  Widget build(BuildContext context) {
    final store = context.watch<MedicationStore?>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    if (store == null) {
      return const AppScaffold(
        title: 'Medicamentos',
        child: Center(child: Text('Disponível no Android.')),
      );
    }
    final next = store.nextInRoutine;
    final items = store.items
        ?.where(
          (item) =>
              item.active != _archived &&
              item.name.toLowerCase().contains(_query),
        )
        .toList();
    return AppScaffold(
      title: 'Medicamentos',
      child: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: store.refresh,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (!_archived &&
                      next?.nextRoutine != null &&
                      store.loadError == null)
                    DomainSurface(
                      accent: scheme.primary,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.schedule_rounded),
                        title: Text(
                          'Próximo horário · ${_when(context, next!.nextRoutine!)}',
                          style: text.titleSmall,
                        ),
                        subtitle: Text('${next.name} · ${next.nextDose}'),
                        onTap: () => _open(next),
                      ),
                    ),
                  if (store.items?.isNotEmpty == true) ...[
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      onChanged: (value) =>
                          setState(() => _query = value.trim().toLowerCase()),
                      decoration: const InputDecoration(
                        labelText: 'Buscar por nome',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        ChoiceChip(
                          label: const Text('Ativos'),
                          selected: !_archived,
                          onSelected: (_) => setState(() => _archived = false),
                        ),
                        ChoiceChip(
                          label: const Text('Arquivados'),
                          selected: _archived,
                          onSelected: (_) => setState(() => _archived = true),
                        ),
                      ],
                    ),
                  ],
                  if (store.loadError case final error?) ...[
                    Text(error),
                    TextButton(
                      onPressed: store.refresh,
                      child: const Text('Atualizar'),
                    ),
                  ] else if (items == null)
                    const Center(child: CircularProgressIndicator())
                  else if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xl,
                      ),
                      child: Text(
                        _query.isNotEmpty
                            ? 'Nenhum resultado para a busca.'
                            : _archived
                            ? 'Nenhum medicamento arquivado.'
                            : 'Nenhum medicamento cadastrado.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  for (final item in items ?? const <Medication>[])
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.control),
                        ),
                        tileColor: scheme.surfaceContainerLow,
                        leading: Icon(
                          Icons.medication_outlined,
                          color: scheme.primary,
                        ),
                        title: Text(item.name),
                        subtitle: Text(
                          '${item.nextDose}\n${medicationAlertState(item, store.paused)}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _open(item),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: store.items == null ? null : () => _open(),
                icon: const Icon(Icons.add),
                label: const Text('Adicionar medicamento'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _when(BuildContext context, DateTime time) {
    final locale = MaterialLocalizations.of(context);
    return '${locale.formatShortDate(time)} às ${locale.formatTimeOfDay(TimeOfDay.fromDateTime(time), alwaysUse24HourFormat: true)}';
  }
}

String medicationAlertState(Medication item, bool paused) {
  if (!item.active) return 'Arquivado';
  if (!item.alertsEnabled) return 'Lembretes desativados';
  return paused ? 'Pausado pela agenda' : 'Lembretes ativados';
}

class MedicationEditorPage extends StatefulWidget {
  const MedicationEditorPage({this.item, super.key});

  final Medication? item;

  @override
  State<MedicationEditorPage> createState() => _MedicationEditorPageState();
}

class _MedicationEditorPageState extends State<MedicationEditorPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?.name);
  late final _dose = TextEditingController(text: widget.item?.dose);
  late final _description = TextEditingController(
    text: widget.item?.description,
  );
  late final _slots = [...?widget.item?.slots];
  late final _days = widget.item?.days.toSet() ?? {1, 2, 3, 4, 5, 6, 7};
  late bool _alerts = widget.item?.alertsEnabled ?? false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _chooseTime([MedicationSlot? original]) async {
    final parts = original?.time.split(':');
    final selected = await showTimePicker(
      context: context,
      initialTime: parts == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay(
              hour: int.parse(parts.first),
              minute: int.parse(parts.last),
            ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (!mounted || selected == null) return;
    final time =
        '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (original?.time != time && _slots.any((slot) => slot.time == time)) {
        _error = 'Esse horário já foi adicionado.';
        return;
      }
      final index = _slots.indexWhere((slot) => slot.time == original?.time);
      final dose = index < 0 ? null : _slots.removeAt(index).dose;
      _slots.add((time: time, dose: dose));
      _slots.sort((a, b) => a.time.compareTo(b.time));
      _error = null;
    });
  }

  Future<void> _save(MedicationStore store) async {
    if (!_form.currentState!.validate()) return;
    if (_days.isEmpty || (_alerts && _slots.isEmpty)) {
      setState(
        () => _error = _days.isEmpty
            ? 'Escolha os dias da semana.'
            : 'Adicione um horário para ativar os lembretes.',
      );
      return;
    }
    setState(() => _error = null);
    final ok = await store.save(
      id: widget.item?.id,
      name: _name.text.trim(),
      dose: _dose.text.trim(),
      description: _description.text.trim(),
      slots: List.of(_slots),
      days: _days.toList()..sort(),
      alerts: _alerts,
    );
    if (mounted && ok && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    }
  }

  Future<void> _archive(MedicationStore store, int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Arquivar medicamento?'),
        content: const Text(
          'O cadastro irá para Arquivados e os avisos serão desligados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Arquivar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final ok = await store.archive(id);
    if (mounted && ok && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<MedicationStore?>();
    final item = widget.item;
    final canEdit = item?.active != false && store != null && !store.saving;
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final error = _error ?? store?.writeError;
    return AppScaffold(
      title: item == null
          ? 'Novo medicamento'
          : item.active
          ? 'Editar medicamento'
          : 'Medicamento arquivado',
      child: Column(
        children: [
          Expanded(
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  if (item != null) ...[
                    Text(
                      item.createdAt == null
                          ? 'Data de cadastro indisponível'
                          : 'Cadastrado em ${MaterialLocalizations.of(context).formatFullDate(item.createdAt!)}',
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _field(_name, 'Nome', canEdit, 255, required: true),
                  const SizedBox(height: AppSpacing.md),
                  _field(_description, 'Descrição (opcional)', canEdit, 512),
                  const SizedBox(height: AppSpacing.xl),
                  Text('Rotina', style: text.titleLarge),
                  const SizedBox(height: AppSpacing.md),
                  _field(_dose, 'Dose padrão', canEdit, 128, required: true),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Dias da semana', style: text.titleSmall),
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      for (final (index, day) in reminderDayLabels.indexed)
                        FilterChip(
                          label: Text(day),
                          selected: _days.contains(index + 1),
                          onSelected: !canEdit
                              ? null
                              : (selected) => setState(() {
                                  selected
                                      ? _days.add(index + 1)
                                      : _days.remove(index + 1);
                                }),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text('Horários de Brasília', style: text.titleSmall),
                  for (final slot in _slots)
                    Padding(
                      key: ValueKey(slot.time),
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: Row(
                        children: [
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(
                                minimumTouchTarget,
                                minimumTouchTarget,
                              ),
                            ),
                            onPressed: canEdit ? () => _chooseTime(slot) : null,
                            child: Text(slot.time),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _SlotDoseField(
                              enabled: canEdit,
                              defaultDose: _dose,
                              overrideDose: slot.dose,
                              onChanged: (value) {
                                final index = _slots.indexWhere(
                                  (entry) => entry.time == slot.time,
                                );
                                if (index < 0) return;
                                setState(
                                  () => _slots[index] = (
                                    time: slot.time,
                                    dose: value,
                                  ),
                                );
                              },
                            ),
                          ),
                          if (canEdit)
                            IconButton(
                              tooltip: 'Remover ${slot.time}',
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(
                                () => _slots.removeWhere(
                                  (entry) => entry.time == slot.time,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: canEdit ? () => _chooseTime() : null,
                      icon: const Icon(Icons.add),
                      label: const Text('Adicionar horário'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Ativar lembretes'),
                    subtitle: Text(
                      store?.paused == true && _alerts
                          ? 'Pausado pela agenda'
                          : 'Avise nos dias e horários da rotina.',
                    ),
                    value: _alerts,
                    onChanged: canEdit
                        ? (value) => setState(() => _alerts = value)
                        : null,
                  ),
                  if (item?.active == true && store != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: canEdit
                            ? () => _archive(store, item!.id)
                            : null,
                        child: const Text('Arquivar medicamento'),
                      ),
                    ),
                  if (error != null)
                    Text(
                      error,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                ],
              ),
            ),
          ),
          if (item?.active != false && store != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: canEdit ? () => _save(store) : null,
                  child: Text(store.saving ? 'Salvando…' : 'Salvar'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    bool enabled,
    int limit, {
    bool required = false,
  }) => TextFormField(
    controller: controller,
    enabled: enabled,
    maxLength: limit,
    decoration: InputDecoration(labelText: label, counterText: ''),
    validator: required
        ? (value) =>
              value?.trim().isNotEmpty == true ? null : 'Preencha este campo.'
        : null,
  );
}

class _SlotDoseField extends StatefulWidget {
  const _SlotDoseField({
    required this.enabled,
    required this.defaultDose,
    required this.overrideDose,
    required this.onChanged,
  });

  final bool enabled;
  final TextEditingController defaultDose;
  final String? overrideDose;
  final ValueChanged<String?> onChanged;

  @override
  State<_SlotDoseField> createState() => _SlotDoseFieldState();
}

class _SlotDoseFieldState extends State<_SlotDoseField> {
  late bool _inheritsDefault = widget.overrideDose == null;
  late final _controller = TextEditingController(
    text: widget.overrideDose ?? widget.defaultDose.text.trim(),
  );
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.defaultDose.addListener(_updateInheritedDose);
    _focus.addListener(_restoreWhenUnfocused);
  }

  void _updateInheritedDose() {
    if (!_inheritsDefault) return;
    final dose = widget.defaultDose.text.trim();
    if (_controller.text != dose) _controller.text = dose;
  }

  void _restoreWhenUnfocused() {
    if (!_focus.hasFocus) _updateInheritedDose();
  }

  @override
  void dispose() {
    widget.defaultDose.removeListener(_updateInheritedDose);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: _controller,
    focusNode: _focus,
    enabled: widget.enabled,
    maxLength: 128,
    decoration: const InputDecoration(
      labelText: 'Dose neste horário',
      hintText: 'Igual à padrão',
      counterText: '',
    ),
    onChanged: (value) {
      final dose = value.trim();
      _inheritsDefault = dose.isEmpty || dose == widget.defaultDose.text.trim();
      widget.onChanged(_inheritsDefault ? null : dose);
    },
  );
}
