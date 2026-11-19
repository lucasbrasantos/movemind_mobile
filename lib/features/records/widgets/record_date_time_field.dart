import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/tonal_card.dart';
import '../models/record_models.dart';

String recordDateLabel(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
String recordHourLabel(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
String recordDurationLabel(int minutes) =>
    '${minutes ~/ 60} h ${minutes % 60} min';

class RecordDateTimeField extends StatelessWidget {
  const RecordDateTimeField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.allowNow = false,
    this.compact = false,
    this.accent,
    this.icon = Icons.schedule_rounded,
    super.key,
  });
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final bool allowNow;
  final bool compact;
  final Color? accent;
  final IconData icon;

  // Confirming an unchanged component keeps the original object and allows
  // the draft to forward the server's exact (up to seven-digit) timestamp.
  DateTime _mergeDate(DateTime initial, DateTime selected) {
    if (recordDay(initial) == recordDay(selected)) return initial;
    return DateTime.utc(
      selected.year,
      selected.month,
      selected.day,
      initial.hour,
      initial.minute,
      initial.second,
      initial.millisecond,
      initial.microsecond,
    );
  }

  DateTime _mergeHour(DateTime initial, int hour, int minute) {
    if (initial.hour == hour && initial.minute == minute) return initial;
    return DateTime.utc(
      initial.year,
      initial.month,
      initial.day,
      hour,
      minute,
      initial.second,
      initial.millisecond,
      initial.microsecond,
    );
  }

  Future<void> _date(BuildContext context, DateTime initial) async {
    final today = recordDay(brasiliaNow());
    final selected = Theme.of(context).platform == TargetPlatform.iOS
        ? await _cupertino(context, recordDay(initial), date: true)
        : await showDatePicker(
            context: context,
            initialDate: recordDay(initial),
            firstDate: DateTime(1),
            lastDate: today,
            helpText: label,
          );
    if (selected != null && context.mounted) {
      onChanged(_mergeDate(initial, selected));
    }
  }

  Future<void> _hour(BuildContext context, DateTime initial) async {
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      final selected = await _cupertino(context, initial, date: false);
      if (selected != null && context.mounted) {
        onChanged(_mergeHour(initial, selected.hour, selected.minute));
      }
      return;
    }
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      initialEntryMode: TimePickerEntryMode.input,
      helpText: label,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (selected != null && context.mounted) {
      onChanged(_mergeHour(initial, selected.hour, selected.minute));
    }
  }

  Future<DateTime?> _cupertino(
    BuildContext context,
    DateTime initial, {
    required bool date,
  }) {
    var selected = initial;
    final theme = Theme.of(context);
    return showCupertinoModalPopup<DateTime>(
      context: context,
      builder: (context) => CupertinoTheme(
        data: CupertinoThemeData(brightness: theme.brightness),
        child: Material(
          color: theme.colorScheme.surface,
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 380,
              child: Column(
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        minimumSize: const Size.square(minimumTouchTarget),
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancelar'),
                      ),
                      CupertinoButton(
                        minimumSize: const Size.square(minimumTouchTarget),
                        onPressed: () => Navigator.pop(context, selected),
                        child: const Text('Confirmar'),
                      ),
                    ],
                  ),
                  Expanded(
                    child: CupertinoDatePicker(
                      initialDateTime: initial,
                      mode: date
                          ? CupertinoDatePickerMode.date
                          : CupertinoDatePickerMode.time,
                      use24hFormat: true,
                      maximumDate: date ? recordDay(brasiliaNow()) : null,
                      onDateTimeChanged: (value) => selected = value,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = value ?? brasiliaNow();
    void day(DateTime date) => onChanged(_mergeDate(initial, date));
    if (compact) {
      final color = accent ?? theme.colorScheme.primary;
      return TonalCard(
        accent: color,
        color: theme.colorScheme.surfaceContainer,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ExcludeSemantics(child: Icon(icon, color: color, size: 20)),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(label, style: theme.textTheme.titleSmall)),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              key: ValueKey('records.time.$label'),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurface,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              ),
              onPressed: () => _hour(context, initial),
              child: Text(
                value == null ? 'Escolher horário' : recordHourLabel(value!),
                textAlign: TextAlign.center,
                style: value == null
                    ? theme.textTheme.titleSmall
                    : theme.textTheme.headlineMedium,
              ),
            ),
            TextButton(
              key: ValueKey('records.date.$label'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              ),
              onPressed: () => _date(context, initial),
              child: Text(
                value == null ? 'Escolher data' : recordDateLabel(value!),
                textAlign: TextAlign.center,
              ),
            ),
            if (allowNow)
              TextButton(
                onPressed: () => onChanged(brasiliaNow()),
                child: const Text('Acordei agora'),
              )
            else
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  TextButton(
                    onPressed: () => day(brasiliaNow()),
                    child: const Text('Hoje'),
                  ),
                  TextButton(
                    onPressed: () =>
                        day(brasiliaNow().subtract(const Duration(days: 1))),
                    child: const Text('Ontem'),
                  ),
                ],
              ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          key: ValueKey('records.time.$label'),
          onPressed: () => _hour(context, initial),
          icon: const Icon(Icons.schedule_rounded),
          label: Text(
            value == null ? 'Escolher horário' : recordHourLabel(value!),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: () => _date(context, initial),
          icon: const Icon(Icons.calendar_today_rounded),
          label: Text(recordDateLabel(initial)),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            TextButton(
              onPressed: () => day(brasiliaNow()),
              child: const Text('Hoje'),
            ),
            TextButton(
              onPressed: () =>
                  day(brasiliaNow().subtract(const Duration(days: 1))),
              child: const Text('Ontem'),
            ),
            TextButton(
              onPressed: () => _date(context, initial),
              child: const Text('Outra data'),
            ),
            if (allowNow)
              TextButton(
                onPressed: () => onChanged(brasiliaNow()),
                child: const Text('Acordei agora'),
              ),
          ],
        ),
      ],
    );
  }
}
