import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../models/push_notice.dart';
import 'push_habit_icon.dart';

class PushDetailsDialog extends StatelessWidget {
  const PushDetailsDialog({
    required this.destination,
    required this.title,
    required this.body,
    required this.sentAt,
    this.actionLabel,
    this.footer,
    super.key,
  });

  final PushDestination destination;
  final String title, body;
  final DateTime? sentAt;
  final String? actionLabel;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accent = pushAccent(theme, destination);
    final category = switch (destination) {
      PushDestination.water => 'Água',
      PushDestination.sleep => 'Sono',
      PushDestination.food || PushDestination.mealReady => 'Alimentação',
      PushDestination.medication => 'Medicamentos',
      PushDestination.custom => 'Lembrete personalizado',
      PushDestination.test => 'Aviso de teste',
      PushDestination.general => 'Notificação',
    };
    final sent = sentAt;
    final dates = MaterialLocalizations.of(context);
    return Dialog(
      elevation: 0,
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      constraints: const BoxConstraints(maxWidth: 440),
      child: DomainSurface(
        accent: accent,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  PushHabitIcon(destination, radius: 24),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      category,
                      style: textTheme.labelLarge?.copyWith(color: accent),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar detalhes',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                header: true,
                child: Text(title, style: textTheme.headlineSmall),
              ),
              if (body.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(body, style: textTheme.bodyLarge),
              ],
              if (sent != null) ...[
                const SizedBox(height: AppSpacing.lg),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        Icons.schedule_rounded,
                        size: 20,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Enviada em ${dates.formatShortDate(sent)} às '
                        '${dates.formatTimeOfDay(TimeOfDay.fromDateTime(sent), alwaysUse24HourFormat: true)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (actionLabel case final label?) ...[
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                  label: Text(label, textAlign: TextAlign.center),
                ),
              ],
              if (footer case final content?) ...[
                const SizedBox(height: AppSpacing.lg),
                content,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
