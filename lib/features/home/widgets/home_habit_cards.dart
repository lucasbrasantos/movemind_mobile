import 'package:flutter/material.dart';

import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/home_models.dart';
import 'home_format.dart';
import 'home_surface.dart';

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
    super.key,
  });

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
      title: 'Água',
      icon: Icons.water_drop_outlined,
      accent: color,
      loading: loading,
      hasSummary: value != null,
      error: error,
      updating: updating,
      onRetry: onRetry,
      onRegister: onRegister,
      onReview: day == null ? null : onReview,
      registerLabel: 'Registrar água',
      reviewLabel: 'Ver registros de água',
      child: value == null
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final metric = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          HomeFormat.water(value.consumedMl),
                          style: textTheme.headlineLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          value.recordCount == 0
                              ? 'Ainda sem registros'
                              : '${value.recordCount} ${value.recordCount == 1 ? 'registro' : 'registros'} no dia',
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    );
                    final ring = _WaterRing(period: period, color: color);
                    final stacked =
                        MediaQuery.textScalerOf(context).scale(16) > 24 ||
                        constraints.maxWidth < 240;
                    if (stacked) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          metric,
                          const SizedBox(height: AppSpacing.lg),
                          ring,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: metric),
                        const SizedBox(width: AppSpacing.lg),
                        ring,
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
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
    super.key,
  });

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
    final period = value == null
        ? null
        : _periodForDay(value.goalPeriods, date);
    return _HabitCardFrame(
      id: 'sleep',
      title: 'Sono',
      icon: Icons.nightlight_outlined,
      accent: color,
      loading: loading,
      hasSummary: value != null,
      error: error,
      updating: updating,
      onRetry: onRetry,
      onRegister: onRegister,
      onReview: date == null ? null : onReview,
      registerLabel: 'Registrar sono',
      reviewLabel: 'Ver registros de sono',
      child: value == null
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  HomeFormat.sleep(value.totalMinutes),
                  style: textTheme.headlineLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  value.recordCount == 0
                      ? 'Ainda sem registros'
                      : '${value.recordCount} ${value.recordCount == 1 ? 'registro iniciado' : 'registros iniciados'} neste dia',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (period != null) ...[
                  ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: period.percentage.clamp(0, 100) / 100,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(AppSpacing.xs),
                      color: color,
                      backgroundColor: color.withValues(alpha: 0.12),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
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
  DateTime day(DateTime value) => DateTime.utc(value.year, value.month, value.day);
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

class _WaterRing extends StatelessWidget {
  const _WaterRing({required this.period, required this.color});
  final HomeGoalPeriod? period;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 76,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (period != null)
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: period!.percentage.clamp(0, 100) / 100,
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: color.withValues(alpha: 0.12),
              ),
            ),
          Icon(Icons.water_drop_rounded, color: color, size: 30),
        ],
      ),
    ),
  );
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
          style: textTheme.labelLarge?.copyWith(color: color),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${format(value.achieved)} de ${format(value.target)}'
          '${value.periodicity == GoalPeriodicity.daily ? '' : ' · ${HomeFormat.goalDates(value)}'}',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        if (value.defaultGoalApplied) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            HomeFormat.goalSource(value),
            style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

class _HabitCardFrame extends StatelessWidget {
  const _HabitCardFrame({
    required this.id,
    required this.title,
    required this.icon,
    required this.accent,
    required this.loading,
    required this.hasSummary,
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
  final IconData icon;
  final Color accent;
  final bool loading, hasSummary, updating;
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
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(child: Icon(icon, color: accent, size: 22)),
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
                    size: 22,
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
    return HomeSurface(
      key: Key('home.$id.card'),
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
                key: Key('home.$id.review'),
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
                        key: Key('home.$id.retry'),
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Tentar novamente'),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: TextButton.icon(
              key: Key('home.$id.register'),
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
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(registerLabel, textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
    );
  }
}
