import 'package:flutter/material.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../records/widgets/record_date_time_field.dart';
import '../models/water_record.dart';

class WaterHistoryEntry extends StatelessWidget {
  const WaterHistoryEntry({
    required this.record,
    required this.onEdit,
    required this.actions,
    super.key,
  });
  final WaterRecord record;
  final VoidCallback onEdit;
  final Widget actions;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = theme.extension<AppFeatureColors>()!.water;
    return Column(
      children: [
        InkWell(
          onTap: onEdit,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(Icons.water_drop_outlined, color: accent),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${record.volumeMl} mL',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        recordHourLabel(record.dateTime),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (record.notes?.isNotEmpty == true)
                        Text(record.notes!, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
                actions,
              ],
            ),
          ),
        ),
        Divider(height: 1, color: scheme.outlineVariant),
      ],
    );
  }
}
