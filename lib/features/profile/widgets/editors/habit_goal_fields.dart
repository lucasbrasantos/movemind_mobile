import 'package:flutter/material.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../models/goal_draft.dart';
import '../../../../shared/widgets/metric_text.dart';
import 'goal_value_control.dart';
import 'goal_advanced_controls.dart';

class HabitGoalFields extends StatelessWidget {
  const HabitGoalFields({
    super.key,
    required this.goal,
    required this.accent,
    required this.onChanged,
    required this.onPickDate,
    this.enabled = true,
  });
  final GoalDraft goal;
  final Color accent;
  final bool enabled;
  final VoidCallback onChanged;
  final ValueChanged<bool> onPickDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget adjust(int direction) => IconButton(
      key: ValueKey(
        'goal.${goal.type}.${direction < 0 ? 'decrease' : 'increase'}',
      ),
      tooltip:
          '${direction < 0 ? 'Diminuir' : 'Aumentar'} meta de ${goal.title.toLowerCase()}',
      style: IconButton.styleFrom(
        foregroundColor: accent,
        backgroundColor: accent.withValues(alpha: .10),
        minimumSize: const Size.square(minimumTouchTarget),
      ),
      onPressed: enabled && goal.canAdjust(direction)
          ? () {
              goal.adjust(direction);
              onChanged();
            }
          : null,
      icon: Icon(direction < 0 ? Icons.remove_rounded : Icons.add_rounded),
    );
    final control = GoalValueControl(
      goal: goal,
      accent: accent,
      enabled: enabled,
      onChanged: onChanged,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            if (!MediaQuery.highContrastOf(context))
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: CustomPaint(
                      painter: _GoalMotif(
                        water: goal.type == 'agua',
                        accent: accent,
                      ),
                    ),
                  ),
                ),
              ),
            LayoutBuilder(
              builder: (context, constraints) {
                final valueWidth = MetricText.width(
                  context,
                  '${goal.value.text} ${goal.shortUnit}',
                  theme.textTheme.headlineLarge!.copyWith(
                    fontSize: AppGoalMetrics.valueFontSize,
                  ),
                );
                return valueWidth + minimumTouchTarget * 2 + AppSpacing.xl <=
                        constraints.maxWidth
                    ? Row(
                        children: [
                          adjust(-1),
                          Expanded(child: control),
                          adjust(1),
                        ],
                      )
                    : Column(
                        children: [
                          control,
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              adjust(-1),
                              const SizedBox(width: AppSpacing.xl),
                              adjust(1),
                            ],
                          ),
                        ],
                      );
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          enabled ? 'Toque no valor para editar' : 'Ative para ajustar',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (goal.periodicity == 1) ...[
          Text('Pontos de partida diários', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (final value
                  in goal.type == 'agua' ? [1.5, 2.0, 2.5] : [7.0, 8.0, 9.0])
                ActionChip(
                  key: ValueKey('goal.${goal.type}.preset.$value'),
                  label: Text(
                    '${value.toString().replaceAll('.0', '').replaceAll('.', ',')} ${goal.type == 'agua' ? 'L' : 'h'}',
                  ),
                  onPressed: enabled
                      ? () {
                          goal.useDailyPreset(value);
                          onChanged();
                        }
                      : null,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Modelos editáveis para começar no seu ritmo.',
            style: theme.textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        TextButton.icon(
          onPressed: enabled
              ? () {
                  goal.advanced = !goal.advanced;
                  onChanged();
                }
              : null,
          icon: Icon(
            goal.advanced ? Icons.expand_less_rounded : Icons.tune_rounded,
          ),
          label: Text(goal.advanced ? 'Recolher opções' : 'Período e vigência'),
        ),
        if (goal.advanced)
          GoalAdvancedControls(
            goal: goal,
            enabled: enabled,
            onChanged: onChanged,
            onPickDate: onPickDate,
          ),
      ],
    );
  }
}

class _GoalMotif extends CustomPainter {
  const _GoalMotif({required this.water, required this.accent});
  final bool water;
  final Color accent;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = accent.withValues(alpha: .08);
    if (water) {
      final base = size.height * .72;
      final path = Path()
        ..moveTo(0, base)
        ..cubicTo(
          size.width * .25,
          base - 14,
          size.width * .6,
          base + 18,
          size.width,
          base - 5,
        )
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(path, paint);
    } else {
      final center = Offset(size.width * .75, size.height * .45);
      final radius = size.height.clamp(36, 68) * .42;
      final moon = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
        Path()..addOval(
          Rect.fromCircle(
            center: center + Offset(radius * .6, -radius * .25),
            radius: radius * .9,
          ),
        ),
      );
      canvas.drawPath(moon, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GoalMotif oldDelegate) =>
      oldDelegate.water != water || oldDelegate.accent != accent;
}
