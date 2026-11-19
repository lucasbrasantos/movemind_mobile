import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/metric_text.dart';

/// Long labels use the full width before the control, preserving word breaks.
class GoalSelectionToggle extends StatelessWidget {
  const GoalSelectionToggle({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
  });
  final Widget title;
  final bool value;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = title is Text ? (title as Text).data ?? '' : '';
    return LayoutBuilder(
      builder: (context, constraints) {
        final longest = label
            .split(' ')
            .map(
              (word) =>
                  MetricText.width(context, word, theme.textTheme.bodyLarge!),
            )
            .reduce(math.max);
        final control = Switch.adaptive(value: value, onChanged: onChanged);
        final vertical = constraints.maxWidth - 76 < longest;
        return MergeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: vertical
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      title,
                      Align(alignment: Alignment.centerRight, child: control),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: title),
                      const SizedBox(width: AppSpacing.md),
                      control,
                    ],
                  ),
          ),
        );
      },
    );
  }
}
