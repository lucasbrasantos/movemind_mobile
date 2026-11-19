import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_images.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_theme.dart';

/// Editorial photography stays decorative; all metrics below are live data.
class WaterEditorialPhoto extends StatelessWidget {
  const WaterEditorialPhoto({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Photography deliberately uses the same deep, legible scrim in both modes.
    final scheme = AppTheme.dark().colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.hero),
      child: Stack(
        children: [
          SizedBox(
            height: 166,
            width: double.infinity,
            child: Image.asset(
              AppImages.waterEditorial,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    scheme.surface.withValues(alpha: 0.12),
                    scheme.surface.withValues(alpha: 0.94),
                  ],
                  stops: const [0, 0.5, 1],
                ),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: AppSpacing.md,
            child: Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  'No seu ritmo',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Um gole de cada vez',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A ring either renders the server's percentage or is a decorative orbit.
/// A duration is never turned into a goal or clinical score.
class RecordMetricHero extends StatelessWidget {
  const RecordMetricHero({
    required this.metric,
    required this.caption,
    required this.accessibilityLabel,
    required this.accent,
    this.percentage,
    this.orbit = false,
    this.eyebrow,
    this.detail,
    super.key,
  });

  final String metric, caption, accessibilityLabel;
  final Color accent;
  final double? percentage;
  final bool orbit;
  final String? eyebrow;
  final Widget? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppFeatureColors>()!;
    final dark = theme.brightness == Brightness.dark;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: accessibilityLabel,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.hero),
          border: Border.all(
            color: accent.withValues(alpha: dark ? 0.12 : 0.18),
          ),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.surfaceContainerLow,
              Color.alphaBlend(
                accent.withValues(alpha: dark ? 0.07 : 0.08),
                scheme.surfaceContainerLow,
              ),
            ],
          ),
        ),
        child: Stack(
          children: [
            if (orbit)
              Positioned.fill(
                child: Opacity(
                  opacity: dark ? 0.22 : 0.055,
                  child: Image.asset(
                    AppImages.waterMoleculeFull,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.85,
                    colors: [
                      accent.withValues(alpha: dark ? 0.09 : 0.04),
                      scheme.surfaceContainerLow.withValues(
                        alpha: orbit ? 0.35 : 0,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (eyebrow != null)
                    Text(
                      eyebrow!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: accent,
                      ),
                    ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final diameter = math.min(228.0, constraints.maxWidth);
                      final scaled =
                          MediaQuery.textScalerOf(context).scale(16) / 16;
                      final center = ExcludeSemantics(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (orbit) ...[
                              Icon(
                                Icons.bedtime_outlined,
                                color: colors.editorial,
                                size: 24,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                            Text(
                              metric,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineLarge?.copyWith(
                                fontSize: orbit ? 38 : 34,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              caption,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium,
                            ),
                            if (percentage != null) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '${percentage!.toStringAsFixed(0)}% do período',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: accent,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                      // At enlarged type the information flows below the orbit
                      // instead of shrinking or clipping the user's text.
                      if (scaled > 1.2) {
                        return Column(
                          children: [
                            ExcludeSemantics(
                              child: SizedBox(
                                height: 96,
                                width: 96,
                                child: CustomPaint(
                                  painter: _MetricRingPainter(
                                    accent: orbit ? colors.water : accent,
                                    blue: colors.sleep,
                                    warm: colors.editorial,
                                    track: scheme.outlineVariant.withValues(
                                      alpha: 0.45,
                                    ),
                                    progress: percentage == null
                                        ? null
                                        : (percentage! / 100).clamp(0, 1),
                                    orbit: orbit,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            center,
                          ],
                        );
                      }
                      return Center(
                        child: SizedBox(
                          height: diameter,
                          width: diameter,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(
                              begin: 0,
                              end: percentage == null
                                  ? 1
                                  : (percentage! / 100).clamp(0, 1),
                            ),
                            duration: reduced
                                ? Duration.zero
                                : AppMotion.standard,
                            builder: (context, value, child) => CustomPaint(
                              painter: _MetricRingPainter(
                                accent: orbit ? colors.water : accent,
                                blue: colors.sleep,
                                warm: colors.editorial,
                                track: scheme.outlineVariant.withValues(
                                  alpha: 0.45,
                                ),
                                progress: percentage == null ? null : value,
                                orbit: orbit,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.xl),
                                child: Center(child: child),
                              ),
                            ),
                            child: center,
                          ),
                        ),
                      );
                    },
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    detail!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricRingPainter extends CustomPainter {
  const _MetricRingPainter({
    required this.accent,
    required this.blue,
    required this.warm,
    required this.track,
    required this.progress,
    required this.orbit,
  });
  final Color accent, blue, warm, track;
  final double? progress;
  final bool orbit;
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide > 120 ? 10.0 : 5.0;
    final rect = Offset.zero & size;
    final circle = rect.deflate(stroke + 4);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    paint.color = track;
    if (orbit) {
      for (var i = 0; i < 40; i++) {
        canvas.drawArc(
          circle,
          -math.pi / 2 + i * math.pi / 20,
          math.pi / 48,
          false,
          paint,
        );
      }
    } else {
      canvas.drawArc(circle, 0, math.pi * 2, false, paint);
    }
    paint.color = Colors.white;
    paint.shader = SweepGradient(
      transform: const GradientRotation(-math.pi / 2),
      colors: orbit ? [accent, blue, warm] : [accent, blue],
    ).createShader(rect);
    // The sleep arc is an ornamental cycle, with no percent or target implied.
    canvas.drawArc(
      circle,
      -math.pi / 2,
      math.pi * 2 * (orbit ? 0.74 : progress ?? 0),
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_MetricRingPainter old) =>
      accent != old.accent ||
      blue != old.blue ||
      warm != old.warm ||
      track != old.track ||
      progress != old.progress ||
      orbit != old.orbit;
}
