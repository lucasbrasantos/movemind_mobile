import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../home/widgets/home_format.dart';
import '../../water/models/water_record.dart';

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
    final maximum = math.max(total.toDouble(), dailyGoal ?? 0) * 1.1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text('Ao longo do dia', style: theme.textTheme.titleMedium),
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
          child: SizedBox(
            height: 116,
            child: CustomPaint(
              painter: _WaterStepsPainter(
                records: records,
                day: day,
                accent: accent,
                baseline: scheme.outlineVariant,
                maximum: maximum,
                dailyGoal: dailyGoal,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final hour in ['0h', '6h', '12h', '18h', '24h'])
              Text(hour, style: theme.textTheme.labelSmall),
          ],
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
    this.dailyGoal,
  });

  final List<WaterRecord> records;
  final DateTime day;
  final Color accent, baseline;
  final double maximum;
  final double? dailyGoal;

  @override
  void paint(Canvas canvas, Size size) {
    final bottom = size.height - 2;
    final right = size.width - 2;
    final grid = Paint()..color = baseline;
    canvas.drawLine(Offset(2, bottom), Offset(right, bottom), grid);
    for (var i = 0; i <= 4; i++) {
      final x = 2 + (right - 2) * i / 4;
      canvas.drawLine(Offset(x, 2), Offset(x, bottom), grid);
    }
    if (dailyGoal case final target?) {
      final y = bottom * (1 - target / maximum);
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
    for (final record in records) {
      final fraction =
          record.dateTime.difference(day).inMilliseconds /
          Duration.millisecondsPerDay;
      final x = 2 + (right - 2) * fraction;
      path.lineTo(x, end.dy);
      total += record.volumeMl;
      end = Offset(x, bottom * (1 - total / maximum));
      path.lineTo(end.dx, end.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(end, 3, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(_WaterStepsPainter oldDelegate) =>
      oldDelegate.records != records ||
      oldDelegate.day != day ||
      oldDelegate.maximum != maximum ||
      oldDelegate.dailyGoal != dailyGoal ||
      oldDelegate.accent != accent ||
      oldDelegate.baseline != baseline;
}
