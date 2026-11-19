import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../home/widgets/home_format.dart';
import '../../water/models/water_record.dart';
import 'insights_chart_tools.dart';

class InsightsWaterSteps extends StatelessWidget {
  const InsightsWaterSteps({
    required this.records,
    required this.day,
    required this.accent,
    this.dailyGoal,
    super.key,
  });

  final List<WaterRecord> records;
  final DateTime day;
  final Color accent;
  final double? dailyGoal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = records.fold(0, (sum, record) => sum + record.volumeMl);
    final scale = InsightsVolumeScale(
      math.max(total.toDouble(), dailyGoal ?? 0),
    );
    final plotHeight = math.max(
      190.0,
      MediaQuery.textScalerOf(context).scale(120),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text('Ao longo do dia', style: theme.textTheme.titleLarge),
            Text(
              HomeFormat.water(total),
              style: theme.textTheme.labelLarge?.copyWith(color: accent),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          image: true,
          label:
              'Volume acumulado: ${HomeFormat.water(total)}. Horários e volumes na lista abaixo.',
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InsightsLitresAxis(scale: scale, height: plotHeight),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: plotHeight,
                      child: CustomPaint(
                        painter: _WaterStepsPainter(
                          records: records,
                          day: day,
                          accent: accent,
                          baseline: scheme.outlineVariant,
                          maximum: scale.ceiling,
                          divisions: scale.divisions,
                          dailyGoal: dailyGoal,
                          labelStyle: theme.textTheme.labelMedium!.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                          labelBackground: scheme.surfaceContainer,
                          textScaler: MediaQuery.textScalerOf(context),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final hour in ['0h', '6h', '12h', '18h', '24h'])
                          Flexible(
                            child: Text(
                              hour,
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WaterStepsPainter extends CustomPainter {
  const _WaterStepsPainter({
    required this.records,
    required this.day,
    required this.accent,
    required this.baseline,
    required this.maximum,
    required this.divisions,
    required this.labelStyle,
    required this.labelBackground,
    required this.textScaler,
    this.dailyGoal,
  });

  final List<WaterRecord> records;
  final DateTime day;
  final Color accent, baseline;
  final double maximum;
  final int divisions;
  final double? dailyGoal;
  final TextStyle labelStyle;
  final Color labelBackground;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = textScaler.scale(12) / 2;
    final bottom = size.height - inset;
    final height = bottom - inset;
    final right = size.width - 2;
    final grid = Paint()..color = baseline;
    for (var i = 0; i <= divisions; i++) {
      final y = bottom - height * i / divisions;
      canvas.drawLine(Offset(2, y), Offset(right, y), grid);
    }
    for (var i = 0; i <= 4; i++) {
      final x = 2 + (right - 2) * i / 4;
      canvas.drawLine(Offset(x, 2), Offset(x, bottom), grid);
    }
    if (dailyGoal case final target?) {
      final y = bottom - height * target / maximum;
      for (var x = 2.0; x < right; x += 9) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 5, right), y),
          Paint()..color = accent,
        );
      }
    }
    var total = 0;
    var end = Offset(2, bottom);
    final path = Path()..moveTo(end.dx, end.dy);
    final points = <(Offset, int)>[];
    for (final record in records) {
      final fraction =
          record.dateTime.difference(day).inMilliseconds /
          Duration.millisecondsPerDay;
      final x = 2 + (right - 2) * fraction;
      path.lineTo(x, end.dy);
      total += record.volumeMl;
      end = Offset(x, bottom - height * total / maximum);
      path.lineTo(end.dx, end.dy);
      if (points.isNotEmpty && points.last.$1.dx == x) points.removeLast();
      points.add((end, total));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final occupied = <Rect>[];
    for (final (point, _) in points) {
      canvas.drawCircle(point, 4, Paint()..color = accent);
    }
    // Prioritise the final total when nearby records would overlap labels.
    for (final (point, total) in points.reversed) {
      final label = TextPainter(
        text: TextSpan(text: HomeFormat.water(total), style: labelStyle),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      final boxWidth = label.width + AppSpacing.sm;
      if (boxWidth <= size.width) {
        final left = (point.dx - boxWidth / 2).clamp(
          0.0,
          size.width - boxWidth,
        );
        final boxHeight = label.height + AppSpacing.xs;
        for (final top in [
          point.dy - boxHeight - AppSpacing.sm,
          point.dy + AppSpacing.sm,
        ]) {
          final rect = Rect.fromLTWH(left, top, boxWidth, boxHeight);
          if (rect.top < 0 ||
              rect.bottom > size.height ||
              occupied.any((r) => r.inflate(2).overlaps(rect))) {
            continue;
          }
          occupied.add(rect);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              rect,
              const Radius.circular(AppRadii.control),
            ),
            Paint()..color = labelBackground,
          );
          label.paint(canvas, rect.topLeft + const Offset(AppSpacing.xs, 2));
          break;
        }
      }
      label.dispose();
    }
  }

  @override
  bool shouldRepaint(_WaterStepsPainter oldDelegate) =>
      oldDelegate.records != records ||
      oldDelegate.day != day ||
      oldDelegate.maximum != maximum ||
      oldDelegate.divisions != divisions ||
      oldDelegate.dailyGoal != dailyGoal ||
      oldDelegate.accent != accent ||
      oldDelegate.baseline != baseline ||
      oldDelegate.labelStyle != labelStyle ||
      oldDelegate.labelBackground != labelBackground ||
      oldDelegate.textScaler != textScaler;
}
