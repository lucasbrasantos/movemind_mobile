import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/metric_text.dart';
import '../../records/models/quick_record_action.dart';

class HomeQuickRegister extends StatelessWidget {
  const HomeQuickRegister({super.key, required this.onRegister});
  final ValueChanged<QuickRecordAction> onRegister;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppFeatureColors>()!;
    final items = [
      (QuickRecordAction.water, 'Água', Icons.water_drop_rounded, colors.water),
      (
        QuickRecordAction.meal,
        'Refeição',
        Icons.restaurant_rounded,
        colors.meal,
      ),
      (QuickRecordAction.sleep, 'Sono', Icons.bedtime_rounded, colors.sleep),
    ];
    return Column(
      key: const Key('home.quick-register'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        const SizedBox(height: AppSpacing.lg),
        Text('Registro rápido', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final minWidth =
                items
                    .map(
                      (i) => MetricText.width(
                        context,
                        i.$2,
                        theme.textTheme.labelLarge!,
                      ),
                    )
                    .reduce(math.max) +
                AppSpacing.md * 2;
            final columns =
                ((constraints.maxWidth + AppSpacing.md) /
                        (minWidth + AppSpacing.md))
                    .floor()
                    .clamp(1, 3);
            final width =
                (constraints.maxWidth - AppSpacing.md * (columns - 1)) /
                columns;
            return Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final item in items)
                  SizedBox(
                    width: width,
                    child: OutlinedButton(
                      key: Key('home.quick.${item.$1.name}'),
                      onPressed: () => onRegister(item.$1),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: item.$4,
                        backgroundColor: item.$4.withValues(alpha: .1),
                        side: BorderSide(color: item.$4.withValues(alpha: .45)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.lg,
                        ),
                        minimumSize: const Size(
                          minimumTouchTarget,
                          minimumTouchTarget,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(item.$3, size: 28),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            item.$2,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: item.$4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
