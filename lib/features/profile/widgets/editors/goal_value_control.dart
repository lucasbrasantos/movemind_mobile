import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../models/goal_draft.dart';
import 'editor_feature_surface.dart';

class GoalValueControl extends StatelessWidget {
  const GoalValueControl({
    super.key,
    required this.goal,
    required this.accent,
    required this.enabled,
    required this.onChanged,
  });
  final GoalDraft goal;
  final Color accent;
  final bool enabled;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valueStyle = theme.textTheme.headlineLarge!.copyWith(
      fontSize: AppGoalMetrics.valueFontSize,
    );
    final unitStyle = theme.textTheme.titleLarge!.copyWith(color: accent);
    return LayoutBuilder(
      builder: (context, constraints) {
        final unitWidth = editorTextWidth(context, goal.shortUnit, unitStyle);
        final valueWidth = editorTextWidth(
          context,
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
                    onChanged: (_) {
                      goal.dirty = true;
                      onChanged();
                    },
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
                    ],
                    textAlign: TextAlign.center,
                    style: valueStyle,
                    decoration: const InputDecoration(
                      isCollapsed: true,
                      hintText: '0',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      filled: false,
                    ),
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
}
