import 'package:flutter/material.dart';

import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/metric_text.dart';
import '../../../shared/widgets/domain_empty_message.dart';
import '../models/home_models.dart';
import 'home_format.dart';
import '../../../shared/widgets/domain_surface.dart';

class HomeWaterCard extends StatelessWidget {
  const HomeWaterCard({
    required this.summary,
    required this.date,
    required this.loading,
    required this.error,
    required this.updating,
    required this.onRetry,
    required this.onRegister,
    this.onReview,
    this.compact = false,
    this.showRegister = true,
    this.scope = 'home',
    super.key,
  });

  final bool compact, showRegister;
  final String scope;
  final HomeWaterSummary? summary;
  final DateTime? date;
  final bool loading;
  final String? error;
  final bool updating;
  final VoidCallback onRetry, onRegister;
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final color = theme.extension<AppFeatureColors>()!.water;
    final value = summary;
    final day = date ?? value?.date;
    final period = value == null
        ? null
        : _periodForDay([value.goalPeriod], day);
    return _HabitCardFrame(
      id: 'water',
      compact: compact,
      showRegister: showRegister,
      scope: scope,
      title: 'Água',
      icon: Icons.water_drop_outlined,
      accent: color,
      loading: loading,
      hasSummary: value != null,
      empty: scope == 'home' && value?.recordCount == 0,
      error: error,
      updating: updating,
      onRetry: onRetry,
      onRegister: onRegister,
      onReview: day == null ? null : onReview,
      registerLabel: 'Registrar água',
      reviewLabel: 'Ver registros de água',
      child: value == null
          ? const SizedBox.shrink()
          : scope == 'home' && value.recordCount == 0
          ? DomainEmptyMessage(
              title: 'Que tal um gole?',
              message: 'Registre a água deste dia.',
              accent: color,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MetricText(
                  HomeFormat.water(value.consumedMl),
                  style: habitMetricStyle(context, compact),
                  semanticLabel:
                      'Volume registrado: ${HomeFormat.number(value.consumedMl / 1000)} litros',
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  value.recordCount == 0
                      ? 'Ainda sem registros'
                      : '${value.recordCount} ${value.recordCount == 1 ? 'registro' : 'registros'} no dia',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _GoalBar(period: period, color: color),
                const SizedBox(height: AppSpacing.md),
                _GoalCopy(
                  period: period,
                  color: color,
                  format: HomeFormat.water,
                ),
              ],
            ),
    );
  }
}

class HomeSleepCard extends StatelessWidget {
  const HomeSleepCard({
    required this.summary,
    required this.date,
    required this.loading,
    required this.error,
    required this.updating,
    required this.onRetry,
    required this.onRegister,
    this.onReview,
    this.compact = false,
    this.showRegister = true,
    this.byWakeDate = false,
    this.scope = 'home',
    super.key,
  });

  final bool compact, showRegister, byWakeDate;
  final String scope;
  final HomeSleepSummary? summary;
  final DateTime? date;
  final bool loading;
  final String? error;
  final bool updating;
  final VoidCallback onRetry, onRegister;
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final color = theme.extension<AppFeatureColors>()!.sleep;
    final value = summary;
    final singular = value?.recordCount == 1;
    final records = singular ? 'registro' : 'registros';
    final dateLabel = byWakeDate
        ? 'com despertar no dia'
        : '${singular ? 'iniciado' : 'iniciados'} neste dia';
    final period = value == null
        ? null
        : _periodForDay(value.goalPeriods, date);
    return _HabitCardFrame(
      id: 'sleep',
      compact: compact,
      showRegister: showRegister,
      scope: scope,
      title: 'Sono',
      icon: Icons.nightlight_outlined,
      accent: color,
      loading: loading,
      hasSummary: value != null,
      empty: scope == 'home' && value?.recordCount == 0,
      error: error,
      updating: updating,
      onRetry: onRetry,
      onRegister: onRegister,
      onReview: date == null ? null : onReview,
      registerLabel: 'Registrar sono',
      reviewLabel: 'Ver registros de sono',
      child: value == null
          ? const SizedBox.shrink()
          : scope == 'home' && value.recordCount == 0
          ? DomainEmptyMessage(
              title: 'Como foi seu sono?',
              message: 'Seu descanso também conta.',
              accent: color,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MetricText(
                  HomeFormat.sleep(value.totalMinutes),
                  style: habitMetricStyle(context, compact),
                  semanticLabel:
                      'Duração registrada: ${value.totalMinutes ~/ 60} horas e ${value.totalMinutes % 60} minutos',
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  value.recordCount == 0
                      ? 'Ainda sem registros'
                      : compact
                      ? '${value.recordCount} $records'
                      : '${value.recordCount} $records $dateLabel',
                  style: (compact ? textTheme.bodySmall : textTheme.bodyMedium)
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.lg),
                _GoalBar(period: period, color: color),
                const SizedBox(height: AppSpacing.md),
                _GoalCopy(
                  period: period,
                  color: color,
                  format: HomeFormat.sleep,
                ),
              ],
            ),
    );
  }
}

/// Não escolhe uma meta arbitrária quando a API trouxer períodos sobrepostos.
HomeGoalPeriod? _periodForDay(
  Iterable<HomeGoalPeriod> periods,
  DateTime? date,
) {
  if (date == null) return null;
  DateTime day(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);
  final selected = day(date);
  HomeGoalPeriod? result;
  for (final period in periods) {
    if (!selected.isBefore(day(period.start)) &&
        !selected.isAfter(day(period.end))) {
      if (result != null) return null;
      result = period;
    }
  }
  return result;
}

class _GoalBar extends StatelessWidget {
  const _GoalBar({required this.period, required this.color});
  final HomeGoalPeriod? period;
  final Color color;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LinearProgressIndicator(
      value: period == null ? 0 : period!.percentage.clamp(0, 100) / 100,
      minHeight: 8,
      borderRadius: BorderRadius.circular(AppRadii.control),
      color: color,
      backgroundColor: color.withValues(alpha: .14),
    ),
  );
}

/// Verifica os valores reais na tipografia compacta antes de dividir o espaço.
/// Texto ampliado e valores longos promovem ambos os cards a largura inteira.
TextStyle habitMetricStyle(BuildContext context, bool compact) =>
    Theme.of(context).textTheme.headlineSmall!.copyWith(
      fontSize: compact ? AppGoalMetrics.compactValueFontSize : null,
    );

bool homeHabitsFit(
  BuildContext context,
  double width,
  HomeWaterSummary? water,
  HomeSleepSummary? sleep,
) {
  final theme = Theme.of(context);
  final metricStyle = habitMetricStyle(context, true);
  final inner =
      (width - AppGoalMetrics.compactCardGap) / 2 -
      AppGoalMetrics.compactCardPadding * 2;
  final headerWidth =
      32 +
      AppSpacing.sm +
      18 +
      ['Água', 'Sono']
          .map(
            (label) =>
                MetricText.width(context, label, theme.textTheme.titleMedium!),
          )
          .reduce((a, b) => a > b ? a : b);
  if (inner < headerWidth) return false;
  return [
    HomeFormat.water(water?.consumedMl ?? 0),
    HomeFormat.sleep(sleep?.totalMinutes ?? 0),
  ].every((text) => MetricText.width(context, text, metricStyle) <= inner);
}

class _GoalCopy extends StatelessWidget {
  const _GoalCopy({
    required this.period,
    required this.color,
    required this.format,
  });
  final HomeGoalPeriod? period;
  final Color color;
  final String Function(num) format;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final value = period;
    if (value == null) {
      return Text(
        'Sem meta disponível para este dia',
        style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${HomeFormat.goalLabel(value)} · ${HomeFormat.percentage(value.percentage)}',
          style: textTheme.labelMedium?.copyWith(color: color),
        ),
        const SizedBox(height: AppSpacing.xs),
        MetricText(
          value.periodicity == GoalPeriodicity.daily
              ? 'Meta: ${format(value.target)}'
              : '${format(value.achieved)} / ${format(value.target)}',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        if (value.periodicity != GoalPeriodicity.daily)
          Text(HomeFormat.goalDates(value), style: textTheme.bodySmall),
        if (value.defaultGoalApplied) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            HomeFormat.goalSource(value),
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _HabitCardFrame extends StatelessWidget {
  const _HabitCardFrame({
    required this.id,
    this.compact = false,
    this.showRegister = true,
    this.scope = 'home',
    required this.title,
    required this.icon,
    required this.accent,
    required this.loading,
    required this.hasSummary,
    this.empty = false,
    required this.error,
    required this.updating,
    required this.onRetry,
    required this.onRegister,
    required this.onReview,
    required this.registerLabel,
    required this.reviewLabel,
    required this.child,
  });
  final String id, title, registerLabel, reviewLabel;
  final bool compact, showRegister;
  final String scope;
  final IconData icon;
  final Color accent;
  final bool loading, hasSummary, updating, empty;
  final String? error;
  final VoidCallback onRetry, onRegister;
  final VoidCallback? onReview;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final pending = hasSummary && (updating || loading);
    final body = Padding(
      padding: EdgeInsets.all(
        compact ? AppGoalMetrics.compactCardPadding : AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: compact ? 32 : 34,
                  height: compact ? 32 : 34,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: accent, size: 22),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: textTheme.titleMedium),
                ),
              ),
              if (onReview != null)
                ExcludeSemantics(
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant,
                    size: compact ? 18 : 22,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (hasSummary)
            child
          else if (loading)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(Icons.hourglass_top_rounded, color: accent),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Carregando ${title.toLowerCase()}…',
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Text(
              error ?? 'Resumo de ${title.toLowerCase()} indisponível.',
              style: textTheme.bodyMedium,
            ),
          if (pending) ...[
            const SizedBox(height: AppSpacing.md),
            Semantics(
              liveRegion: true,
              child: Text(
                'Atualizando…',
                style: textTheme.bodySmall?.copyWith(color: accent),
              ),
            ),
          ],
        ],
      ),
    );
    return DomainSurface(
      key: Key('$scope.$id.card'),
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onReview == null)
            body
          else
            Semantics(
              label: reviewLabel,
              button: true,
              child: InkWell(
                key: Key('$scope.$id.review'),
                onTap: onReview,
                child: body,
              ),
            ),
          if (!pending && (!hasSummary || error != null))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasSummary && error != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        'Atualização pendente. $error',
                        style: textTheme.bodySmall,
                      ),
                    ),
                  if (!loading)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: Key('$scope.$id.retry'),
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Tentar novamente'),
                      ),
                    ),
                ],
              ),
            ),
          if (showRegister || (empty && !loading && !updating && error == null))
            Padding(
              padding: EdgeInsets.fromLTRB(
                compact ? AppGoalMetrics.compactCardPadding : AppSpacing.lg,
                0,
                compact ? AppGoalMetrics.compactCardPadding : AppSpacing.lg,
                compact ? AppGoalMetrics.compactCardPadding : AppSpacing.lg,
              ),
              child: TextButton.icon(
                key: Key('$scope.$id.register'),
                onPressed: onRegister,
                style: TextButton.styleFrom(
                  foregroundColor: accent,
                  backgroundColor: accent.withValues(alpha: 0.1),
                  minimumSize: const Size.fromHeight(minimumTouchTarget),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.control),
                  ),
                ),
                icon: empty && compact
                    ? null
                    : const Icon(Icons.add_rounded, size: 20),
                label: Semantics(
                  label: registerLabel,
                  child: Text(
                    empty
                        ? 'Fazer primeiro registro'
                        : compact
                        ? 'Registrar'
                        : registerLabel,
                    textAlign: TextAlign.center,
                    style: empty && compact ? textTheme.labelMedium : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
