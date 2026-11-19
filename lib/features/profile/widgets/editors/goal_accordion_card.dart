import 'package:flutter/material.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/widgets/domain_surface.dart';
import '../../../../shared/widgets/metric_text.dart';

enum GoalCardStatus { optional, selected, active, scheduled }

class GoalAccordionCard extends StatelessWidget {
  const GoalAccordionCard({
    super.key,
    required this.type,
    required this.title,
    required this.summary,
    required this.accent,
    required this.icon,
    required this.expanded,
    required this.onToggle,
    required this.child,
    this.enabled = true,
    this.status,
  });
  final String type, title, summary;
  final GoalCardStatus? status;
  final Color accent;
  final IconData icon;
  final bool expanded, enabled;
  final VoidCallback onToggle;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    void toggle() {
      FocusManager.instance.primaryFocus?.unfocus();
      onToggle();
    }

    final badge = ExcludeSemantics(
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: .12),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: accent),
      ),
    );
    final arrow = ExcludeSemantics(
      child: Icon(
        expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
        color: accent,
      ),
    );
    final statusLabel = switch (status) {
      GoalCardStatus.optional => 'Opcional',
      GoalCardStatus.selected => 'Selecionada',
      GoalCardStatus.active => 'Ativa',
      GoalCardStatus.scheduled => 'Agendada',
      null => null,
    };
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        if (statusLabel != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              Icon(
                status == GoalCardStatus.optional
                    ? Icons.radio_button_unchecked_rounded
                    : status == GoalCardStatus.scheduled
                    ? Icons.schedule_rounded
                    : Icons.check_circle_rounded,
                size: 18,
                color: status == GoalCardStatus.optional
                    ? scheme.onSurfaceVariant
                    : accent,
              ),
              Text(
                statusLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: status == GoalCardStatus.optional
                      ? scheme.onSurfaceVariant
                      : accent,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        Text(
          summary,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    return DomainSurface(
      accent: accent,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              expanded: expanded,
              label: '$title, ${statusLabel ?? ''}, $summary',
              excludeSemantics: true,
              onTap: enabled ? toggle : null,
              child: InkWell(
                key: ValueKey('goals.expand.$type'),
                excludeFromSemantics: true,
                onTap: enabled ? toggle : null,
                borderRadius: BorderRadius.circular(AppRadii.card),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final needed =
                          MetricText.width(
                            context,
                            title,
                            theme.textTheme.titleMedium!,
                          ) +
                          44 +
                          24 +
                          AppSpacing.md +
                          AppSpacing.sm;
                      return needed <= constraints.maxWidth
                          ? Row(
                              children: [
                                badge,
                                const SizedBox(width: AppSpacing.md),
                                Expanded(child: copy),
                                const SizedBox(width: AppSpacing.sm),
                                arrow,
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(children: [badge, const Spacer(), arrow]),
                                const SizedBox(height: AppSpacing.md),
                                copy,
                              ],
                            );
                    },
                  ),
                ),
              ),
            ),
            Visibility(
              visible: expanded,
              maintainState: true,
              child: ExcludeFocus(
                excluding: !expanded,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
