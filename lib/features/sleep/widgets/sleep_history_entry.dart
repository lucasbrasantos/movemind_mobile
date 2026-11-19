import 'package:flutter/material.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../records/widgets/record_date_time_field.dart';
import '../models/sleep_record.dart';

class SleepHistoryEntry extends StatelessWidget {
  const SleepHistoryEntry({
    required this.record,
    required this.onEdit,
    required this.actions,
    super.key,
  });
  final SleepRecord record;
  final VoidCallback onEdit;
  final Widget actions;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.extension<AppFeatureColors>()!.sleep;
    return DomainSurface(
      accent: accent,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      recordDurationLabel(record.durationMinutes),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: accent,
                      ),
                    ),
                  ),
                  actions,
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Dormiu: ${recordDateLabel(record.start)} · ${recordHourLabel(record.start)}',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Acordou: ${recordDateLabel(record.end)} · ${recordHourLabel(record.end)}',
                style: theme.textTheme.bodyMedium,
              ),
              if (record.quality != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  sleepQualityLabels[record.quality! - 1],
                  style: theme.textTheme.labelLarge?.copyWith(color: accent),
                ),
              ],
              if (record.notes?.isNotEmpty == true) ...[
                const SizedBox(height: AppSpacing.md),
                Text(record.notes!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
