import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../models/goal_draft.dart';
import 'editor_feature_surface.dart';

class GoalAdvancedControls extends StatelessWidget {
  const GoalAdvancedControls({
    super.key,
    required this.goal,
    required this.onChanged,
    required this.onPickDate,
    this.enabled = true,
  });
  final GoalDraft goal;
  final VoidCallback onChanged;
  final ValueChanged<bool> onPickDate;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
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
          onChanged: enabled
              ? (value) {
                  if (value != null) {
                    goal.changeUnit(value);
                    goal.dirty = true;
                    onChanged();
                  }
                }
              : null,
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final width =
                editorTextWidth(
                  context,
                  'Diária',
                  theme.textTheme.labelLarge!,
                ) +
                editorTextWidth(
                  context,
                  'Semanal',
                  theme.textTheme.labelLarge!,
                ) +
                112;
            void change(int value) {
              goal.changePeriod(value);
              goal.dirty = true;
              onChanged();
            }

            return width <= constraints.maxWidth
                ? SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 1, label: Text('Diária')),
                      ButtonSegment(value: 2, label: Text('Semanal')),
                    ],
                    selected: {goal.periodicity},
                    onSelectionChanged: enabled
                        ? (value) => change(value.first)
                        : null,
                  )
                : Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final item in const [(1, 'Diária'), (2, 'Semanal')])
                        ChoiceChip(
                          label: Text(item.$2),
                          selected: goal.periodicity == item.$1,
                          onSelected: enabled ? (_) => change(item.$1) : null,
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                        ),
                    ],
                  );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton.icon(
          onPressed: enabled ? () => onPickDate(false) : null,
          icon: const Icon(Icons.event_outlined),
          label: Text('Início: ${editorDate(goal.start)}'),
        ),
        TextButton.icon(
          onPressed: enabled ? () => onPickDate(true) : null,
          icon: const Icon(Icons.event_busy_outlined),
          label: Text(
            goal.end == null
                ? 'Sem término'
                : 'Término: ${editorDate(goal.end!)}',
          ),
        ),
        if (goal.end != null)
          TextButton(
            onPressed: enabled
                ? () {
                    goal.end = null;
                    goal.dirty = true;
                    onChanged();
                  }
                : null,
            child: const Text('Remover término'),
          ),
      ],
    );
  }
}

String editorDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
