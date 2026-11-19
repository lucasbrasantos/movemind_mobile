import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_images.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../../shared/widgets/metric_text.dart';
import '../../home/widgets/home_format.dart';
import '../../home/widgets/home_navigation.dart';
import '../models/insights_models.dart';
import '../providers/insights_store.dart';
import '../widgets/insights_widgets.dart';

class InsightsPage extends StatefulWidget {
  const InsightsPage({required this.active, super.key});
  final bool active;

  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage>
    with WidgetsBindingObserver {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshWhenVisible();
  }

  @override
  void didUpdateWidget(InsightsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _refreshWhenVisible();
  }

  void _refreshWhenVisible() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.active) {
        unawaited(context.read<InsightsStore>().refresh());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.active && mounted) {
      unawaited(context.read<InsightsStore>().refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppFeatureColors>()!;
    final store = context.watch<InsightsStore>();
    final summary = store.summary;
    final today = store.period == InsightsPeriod.today;
    return InsightsContent(
      controller: _scroll,
      shell: true,
      onRefresh: store.refresh,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Image.asset(
            AppImages.logoHorizontal(theme.brightness),
            width: 148,
            height: 40,
            fit: BoxFit.contain,
            semanticLabel: 'MoveMind',
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Insights', style: theme.textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.lg),
        InsightsPeriods(
          selected: store.period,
          onChanged: (period) => unawaited(store.select(period)),
        ),
        if (summary == null)
          InsightsStatus(
            error: store.error,
            onRetry: () => unawaited(store.refresh()),
          )
        else ...[
          const SizedBox(height: AppSpacing.sm),
          Text(insightsDateRange(summary.window), textAlign: TextAlign.center),
          if (store.loading) const LinearProgressIndicator(),
          if (store.error != null)
            InsightsStatus(
              error: store.error,
              onRetry: () => unawaited(store.refresh()),
            ),
          const SizedBox(height: AppSpacing.xl),
          _HabitCard(
            title: 'Água',
            icon: Icons.water_drop_outlined,
            accent: colors.water,
            metric: summary.water,
            value: summary.water.average == null
                ? null
                : HomeFormat.water(summary.water.average!),
            today: today,
            onTap: () =>
                unawaited(showHomeUnavailable(context, 'Insights de Água')),
          ),
          const SizedBox(height: AppSpacing.md),
          _HabitCard(
            title: 'Sono',
            night: true,
            icon: Icons.bedtime_outlined,
            accent: colors.sleep,
            metric: summary.sleep,
            value: summary.sleep.average == null
                ? null
                : HomeFormat.sleep(summary.sleep.average!.round()),
            today: today,
            onTap: () =>
                unawaited(showHomeUnavailable(context, 'Insights de Sono')),
          ),
          const SizedBox(height: AppSpacing.md),
          _HabitCard(
            title: 'Alimentação',
            icon: Icons.restaurant_rounded,
            accent: colors.meal,
            metric: summary.food,
            value: summary.food.average == null
                ? null
                : insightsAmount(summary.food.average, 'kcal'),
            today: today,
            onTap: () => Navigator.pushNamed(
              context,
              AppRoutes.insightsFood,
              arguments: store.period,
            ),
          ),
        ],
      ],
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.title,
    required this.icon,
    required this.accent,
    required this.metric,
    required this.value,
    required this.today,
    required this.onTap,
    this.night = false,
  });
  final String title;
  final IconData icon;
  final Color accent;
  final InsightsMetric metric;
  final String? value;
  final bool today, night;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final scheme = theme.colorScheme;
    final days = metric.knownDays;
    final unitOfTime = night ? 'noite' : 'dia';
    final loggedDays = night
        ? (days == 1 ? 'noite registrada' : 'noites registradas')
        : (days == 1 ? 'dia com registro' : 'dias com registros');
    final coverage = metric.recordedDays == 0
        ? 'Sem registros no período'
        : value == null
        ? 'Registros sem valor informado'
        : today
        ? 'Total registrado hoje'
        : 'Média de $days $loggedDays';
    return DomainSurface(
      accent: accent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: accent.withValues(alpha: .14),
                foregroundColor: accent,
                child: Icon(icon),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.titleLarge),
                    if (value != null)
                      MetricText(
                        today ? value! : '$value por $unitOfTime',
                        style: textTheme.titleMedium,
                      ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      coverage,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    InsightsDataNotes(
                      partial: metric.partial,
                      estimated: metric.estimated,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
