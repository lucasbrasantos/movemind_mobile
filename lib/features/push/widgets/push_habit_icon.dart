import 'package:flutter/material.dart';

import '../../../app/theme/app_feature_colors.dart';
import '../models/push_notice.dart';

Color pushAccent(ThemeData theme, PushDestination destination) {
  final colors = theme.extension<AppFeatureColors>();
  return switch (destination) {
        PushDestination.water => colors?.water,
        PushDestination.sleep => colors?.sleep,
        PushDestination.food || PushDestination.mealReady => colors?.meal,
        _ => null,
      } ??
      theme.colorScheme.primary;
}

class PushHabitIcon extends StatelessWidget {
  const PushHabitIcon(this.destination, {this.radius = 21, super.key});

  final PushDestination destination;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = pushAccent(theme, destination);
    final icon = switch (destination) {
      PushDestination.water => Icons.water_drop_outlined,
      PushDestination.sleep => Icons.bedtime_outlined,
      PushDestination.food ||
      PushDestination.mealReady => Icons.restaurant_rounded,
      PushDestination.medication => Icons.medication_outlined,
      PushDestination.custom => Icons.alarm_rounded,
      _ => Icons.notifications_none_rounded,
    };
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: accent.withValues(alpha: .14),
        foregroundColor: accent,
        child: Icon(icon, size: radius + 1),
      ),
    );
  }
}
