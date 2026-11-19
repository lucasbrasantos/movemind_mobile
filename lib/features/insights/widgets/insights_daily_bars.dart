import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/metric_text.dart';
import '../../home/widgets/home_format.dart';

typedef InsightsBarPoint = ({DateTime date, double? value, bool recorded});

class InsightsDailyBars extends StatelessWidget {
  const InsightsDailyBars({
    required this.days,
    required this.selected,
    required this.accent,
    required this.onSelected,
    required this.formatValue,
    required this.domain,
    this.goal,
    this.goalLabel,
    this.showUnavailable = false,
    super.key,
  });

  final List<InsightsBarPoint> days;
  final DateTime selected;
  final Color accent;
  final ValueChanged<DateTime> onSelected;
  final String Function(double) formatValue;
  final String domain;
  final double? goal;
  final String? goalLabel;
  final bool showUnavailable;

  static const double _plotHeight = 112;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final scheme = theme.colorScheme;
    final goal = this.goal;
    final maximum = days.fold(
      goal ?? 0.0,
      (max, day) => math.max(max, day.value ?? 0),
    );
    final ceiling = maximum == 0 ? 1.0 : maximum * 1.1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (goalLabel != null)
          MetricText(
            goalLabel!,
            style: textTheme.labelMedium?.copyWith(color: accent),
          ),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final dayStyle = textTheme.labelSmall!;
            final slot = math.max(
              minimumTouchTarget,
              MetricText.width(context, '30', dayStyle) + AppSpacing.md,
            );
            final width = math.max(constraints.maxWidth, days.length * slot);
            return SingleChildScrollView(
              key: ValueKey(days.first.date),
              scrollDirection: Axis.horizontal,
              primary: false,
              child: SizedBox(
                width: width,
                child: Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: _plotHeight,
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _ChartLines(
                            baseline: scheme.outlineVariant,
                            goal: goal == null ? null : goal / ceiling,
                            accent: accent,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (final day in days)
                          Expanded(
                            child: _slot(context, day, ceiling, dayStyle),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          showUnavailable
              ? '– Sem registro     · Valor indisponível'
              : '– Sem registro',
          style: textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _slot(
    BuildContext context,
    InsightsBarPoint day,
    double maximum,
    TextStyle style,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final value = day.value;
    final active = day.date == selected;
    final marker = day.recorded ? '·' : '–';
    final label = value != null
        ? formatValue(value)
        : day.recorded
        ? 'Valor indisponível'
        : 'Sem registro';
    final barColor = active ? accent : accent.withValues(alpha: .55);
    return Semantics(
      button: true,
      selected: active,
      label: '${HomeFormat.date(day.date)}, $label',
      excludeSemantics: true,
      onTap: () => onSelected(day.date),
      child: InkWell(
        key: ValueKey('insights.$domain.bar.${day.date.toIso8601String()}'),
        onTap: () => onSelected(day.date),
        child: Column(
          children: [
            SizedBox(
              height: _plotHeight,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: value == null
                    ? Text(
                        marker,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      )
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(AppSpacing.xs),
                          ),
                        ),
                        child: SizedBox(
                          width: 24,
                          height: value == 0
                              ? 2
                              : math.max(2, value / maximum * _plotHeight),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${day.date.day}',
              style: style.copyWith(
                color: active ? accent : scheme.onSurfaceVariant,
              ),
            ),
            if (active)
              Container(width: 12, height: 2, color: accent)
            else
              const SizedBox(height: 2),
          ],
        ),
      ),
    );
  }
}

class _ChartLines extends CustomPainter {
  const _ChartLines({
    required this.baseline,
    required this.goal,
    required this.accent,
  });
  final Color baseline, accent;
  final double? goal;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      Paint()..color = baseline,
    );
    final target = goal;
    if (target == null) return;
    final y = size.height * (1 - target);
    final dash = Paint()..color = accent;
    for (var x = 0.0; x < size.width; x += 9) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 5, size.width), y),
        dash,
      );
    }
  }

  @override
  bool shouldRepaint(_ChartLines oldDelegate) =>
      oldDelegate.baseline != baseline ||
      oldDelegate.goal != goal ||
      oldDelegate.accent != accent;
}
