import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/metric_text.dart';
import '../../home/widgets/home_format.dart';
import 'insights_chart_tools.dart';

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
    this.showLitresAxis = false,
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
  final bool showLitresAxis;

  static const double _plotHeight = 176;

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
    final scale = showLitresAxis ? InsightsVolumeScale(maximum) : null;
    final ceiling = scale?.ceiling ?? (maximum == 0 ? 1.0 : maximum * 1.1);
    final valueStyle = textTheme.labelMedium!.copyWith(
      fontWeight: FontWeight.w700,
    );
    final labelHeight =
        MediaQuery.textScalerOf(context).scale(18) + AppSpacing.md;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (goalLabel != null)
          MetricText(
            goalLabel!,
            style: textTheme.labelLarge?.copyWith(color: accent),
          ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (scale != null)
              Padding(
                padding: EdgeInsets.only(
                  top: labelHeight - AppSpacing.sm,
                  right: AppSpacing.sm,
                ),
                child: InsightsLitresAxis(
                  scale: scale,
                  height: _plotHeight + AppSpacing.lg,
                ),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final dayStyle = textTheme.labelMedium!;
                  final labelWidth = days
                      .where((day) => day.value != null)
                      .fold(
                        0.0,
                        (width, day) => math.max(
                          width,
                          MetricText.width(
                            context,
                            _number(day.value!),
                            valueStyle,
                          ),
                        ),
                      );
                  final slot = math.max(
                    minimumTouchTarget,
                    labelWidth + AppSpacing.lg,
                  );
                  final width = math.max(
                    constraints.maxWidth,
                    days.length * slot,
                  );
                  final chart = SizedBox(
                    width: width,
                    child: Stack(
                      children: [
                        Positioned(
                          top: labelHeight,
                          left: 0,
                          right: 0,
                          height: _plotHeight,
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _ChartLines(
                                baseline: scheme.outlineVariant,
                                goal: goal == null ? null : goal / ceiling,
                                accent: accent,
                                divisions: scale?.divisions ?? 0,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (final day in days)
                              Expanded(
                                child: _slot(
                                  context,
                                  day,
                                  ceiling,
                                  dayStyle,
                                  valueStyle,
                                  labelHeight,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                  return width > constraints.maxWidth
                      ? InsightsChartScroll(
                          key: ValueKey(days.first.date),
                          hint: 'Deslize para ver mais dias',
                          builder: (_) => chart,
                        )
                      : chart;
                },
              ),
            ),
          ],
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
    TextStyle valueStyle,
    double labelHeight,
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
    final barColor = active ? accent : accent.withValues(alpha: .64);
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
              height: _plotHeight + labelHeight,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: value == null
                    ? Text(
                        marker,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: active ? accent : scheme.surfaceContainer,
                              borderRadius: BorderRadius.circular(
                                AppRadii.control,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: 2,
                              ),
                              child: Text(
                                _number(value),
                                style: valueStyle.copyWith(
                                  color: active
                                      ? (ThemeData.estimateBrightnessForColor(
                                                  accent,
                                                ) ==
                                                Brightness.dark
                                            ? Colors.white
                                            : Colors.black)
                                      : scheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          FractionallySizedBox(
                            widthFactor: .74,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: barColor,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(AppSpacing.sm),
                                ),
                              ),
                              child: SizedBox(
                                height: math.max(
                                  2,
                                  value / maximum * _plotHeight,
                                ),
                              ),
                            ),
                          ),
                        ],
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

  String _number(double value) =>
      HomeFormat.grouped(showLitresAxis ? value / 1000 : value);
}

class _ChartLines extends CustomPainter {
  const _ChartLines({
    required this.baseline,
    required this.goal,
    required this.accent,
    required this.divisions,
  });
  final Color baseline, accent;
  final double? goal;
  final int divisions;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      Paint()..color = baseline,
    );
    for (var i = 1; i <= divisions; i++) {
      final y = size.height * (1 - i / divisions);
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()..color = baseline,
      );
    }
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
      oldDelegate.divisions != divisions ||
      oldDelegate.accent != accent;
}
