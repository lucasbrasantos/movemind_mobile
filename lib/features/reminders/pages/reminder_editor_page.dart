import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../push/widgets/push_habit_icon.dart';
import '../models/reminder.dart';
import '../providers/reminder_store.dart';

enum _Repeat {
  once('Uma vez'),
  daily('Todos os dias'),
  weekdays('Dias úteis'),
  selectedDays('Escolher dias');

  const _Repeat(this.label);
  final String label;
}

class ReminderEditorPage extends StatefulWidget {
  const ReminderEditorPage({this.reminder, super.key});

  final Reminder? reminder;

  @override
  State<ReminderEditorPage> createState() => _ReminderEditorPageState();
}

class _ReminderEditorPageState extends State<ReminderEditorPage> {
  final _form = GlobalKey<FormState>();
  final _creationKey = const Uuid().v4();
  late final TextEditingController _title, _message;
  late ReminderKind _kind;
  late List<String> _times;
  late Set<int> _days;
  late _Repeat _repeat;
  DateTime? _date;
  String? _validation;

  @override
  void initState() {
    super.initState();
    final draft = widget.reminder?.draft;
    _kind = draft?.kind ?? ReminderKind.water;
    _title = TextEditingController(text: draft?.title ?? _kind.defaultTitle);
    _message = TextEditingController(text: draft?.message);
    _times = [...?draft?.times];
    _days = draft?.days.toSet() ?? {1, 2, 3, 4, 5, 6, 7};
    _date = draft?.onceOn;
    _repeat = _date != null
        ? _Repeat.once
        : _days.length == 7
        ? _Repeat.daily
        : _days.length == 5 && !_days.contains(6) && !_days.contains(7)
        ? _Repeat.weekdays
        : _Repeat.selectedDays;
  }

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  void _chooseKind(ReminderKind value) {
    setState(() {
      if (_title.text.trim().isEmpty || _title.text == _kind.defaultTitle) {
        _title.text = value.defaultTitle;
      }
      _kind = value;
    });
  }

  Future<void> _chooseTime([String? current]) async {
    final parts = current?.split(':');
    final time = await showTimePicker(
      context: context,
      initialTime: parts == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (!mounted || time == null) return;
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    final value = '$hour:$minute';
    setState(() {
      if (_times.contains(value) && current != value) {
        _validation = 'Esse horário já foi adicionado.';
        return;
      }
      if (current != null) _times.remove(current);
      _times.add(value);
      _times.sort();
      _validation = null;
    });
  }

  Future<void> _chooseDate(DateTime today) async {
    final answer = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(9999, 12, 31),
      initialDate: _date != null && !_date!.isBefore(today) ? _date : today,
    );
    if (mounted && answer != null) {
      setState(() {
        _date = answer;
        _validation = null;
      });
    }
  }

  Future<void> _save(ReminderStore store) async {
    if (!_form.currentState!.validate()) return;
    final days = switch (_repeat) {
      _Repeat.once => <int>[],
      _Repeat.daily => [1, 2, 3, 4, 5, 6, 7],
      _Repeat.weekdays => [1, 2, 3, 4, 5],
      _Repeat.selectedDays => _days.toList()..sort(),
    };
    final error = _times.isEmpty
        ? 'Adicione pelo menos um horário.'
        : _repeat == _Repeat.once && _date == null
        ? 'Escolha a data do lembrete.'
        : _repeat == _Repeat.selectedDays && days.isEmpty
        ? 'Escolha pelo menos um dia.'
        : null;
    setState(() => _validation = error);
    if (error != null) return;
    final result = await store.save(
      ReminderDraft(
        kind: _kind,
        title: _title.text.trim(),
        message: _message.text.trim().isEmpty ? null : _message.text.trim(),
        times: List.of(_times),
        days: days,
        onceOn: _repeat == _Repeat.once ? _date : null,
        creationKey: widget.reminder == null ? _creationKey : null,
      ),
      id: widget.reminder?.id,
    );
    if (mounted && result && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    }
  }

  Future<void> _remove(ReminderStore store, Reminder reminder) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir lembrete?'),
        content: Text('“${reminder.draft.title}” será removido da agenda.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true) return;
    final removed = await store.remove(reminder);
    if (mounted && removed && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ReminderStore?>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final title = widget.reminder == null ? 'Novo lembrete' : 'Editar lembrete';
    if (store == null) {
      return AppScaffold(
        title: title,
        child: const Center(child: Text('Disponível no Android.')),
      );
    }
    final today = store.agenda?.today ?? DateUtils.dateOnly(DateTime.now());
    final error = _validation ?? store.writeError;
    return AppScaffold(
      title: title,
      child: Column(
        children: [
          Expanded(
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Text('Tipo de lembrete', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final kind in ReminderKind.values)
                        ChoiceChip(
                          label: Text(kind.label),
                          avatar: PushHabitIcon(kind.destination, radius: 12),
                          selected: _kind == kind,
                          onSelected: store.saving
                              ? null
                              : (_) => _chooseKind(kind),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  TextFormField(
                    controller: _title,
                    enabled: !store.saving,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 255,
                    decoration: const InputDecoration(
                      labelText: 'Nome',
                      counterText: '',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Dê um nome ao lembrete.'
                        : null,
                  ),
                  if (_kind == ReminderKind.custom ||
                      _message.text.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _message,
                      enabled: !store.saving,
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 512,
                      minLines: 1,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Mensagem (opcional)',
                        counterText: '',
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  Text('Horários', style: textTheme.titleMedium),
                  Text(
                    'Horário de Brasília',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (_times.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final time in _times)
                          InputChip(
                            label: Text(time),
                            avatar: const Icon(
                              Icons.schedule_rounded,
                              size: 18,
                            ),
                            onPressed: store.saving
                                ? null
                                : () => _chooseTime(time),
                            deleteButtonTooltipMessage: 'Remover horário $time',
                            onDeleted: store.saving
                                ? null
                                : () => setState(() => _times.remove(time)),
                          ),
                      ],
                    ),
                  ],
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: store.saving ? null : () => _chooseTime(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Adicionar horário'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DropdownButtonFormField<_Repeat>(
                    isExpanded: true,
                    initialValue: _repeat,
                    decoration: const InputDecoration(labelText: 'Repetição'),
                    items: [
                      for (final repeat in _Repeat.values)
                        DropdownMenuItem(
                          value: repeat,
                          child: Text(repeat.label),
                        ),
                    ],
                    onChanged: store.saving
                        ? null
                        : (value) {
                            if (value == null) return;
                            setState(() {
                              if (value == _Repeat.selectedDays) {
                                if (_repeat == _Repeat.weekdays) {
                                  _days = {1, 2, 3, 4, 5};
                                } else if (_repeat == _Repeat.daily) {
                                  _days = {1, 2, 3, 4, 5, 6, 7};
                                }
                              }
                              _repeat = value;
                              _validation = null;
                            });
                          },
                  ),
                  if (_repeat == _Repeat.selectedDays) ...[
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final (index, label) in reminderDayLabels.indexed)
                          FilterChip(
                            selected: _days.contains(index + 1),
                            label: Text(label),
                            onSelected: store.saving
                                ? null
                                : (selected) => setState(() {
                                    if (selected) {
                                      _days.add(index + 1);
                                    } else {
                                      _days.remove(index + 1);
                                    }
                                    _validation = null;
                                  }),
                          ),
                      ],
                    ),
                  ],
                  if (_repeat == _Repeat.once) ...[
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: store.saving ? null : () => _chooseDate(today),
                      icon: const Icon(Icons.calendar_today_outlined, size: 18),
                      label: Text(
                        _date == null
                            ? 'Escolher data'
                            : MaterialLocalizations.of(
                                context,
                              ).formatFullDate(_date!),
                      ),
                    ),
                  ],
                  if (widget.reminder case final reminder?) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.error,
                        ),
                        onPressed: store.saving
                            ? null
                            : () => _remove(store, reminder),
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Excluir lembrete'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                FilledButton(
                  onPressed: store.saving ? null : () => _save(store),
                  child: Text(store.saving ? 'Salvando…' : 'Salvar lembrete'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
