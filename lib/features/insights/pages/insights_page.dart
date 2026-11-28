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
import '../models/insights_models.dart';
import '../providers/insights_store.dart';
import '../widgets/insights_widgets.dart';
import '../widgets/insights_recommendations.dart';

class InsightsPage extends StatefulWidget {
  const InsightsPage({
    required this.active,
    this.evolutionRequests = 0,
    super.key,
  });
  final bool active;
  final int evolutionRequests;

  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage>
    with WidgetsBindingObserver {
  final _scroll = ScrollController();
  final _recommendationsScroll = ScrollController();
  bool _showRecommendations = false;

  Future<void> _refresh() {
    final store = context.read<InsightsStore>();
    return _showRecommendations
        ? store.refreshRecommendations()
        : store.refresh();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshWhenVisible();
  }

  @override
  void didUpdateWidget(InsightsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.evolutionRequests != widget.evolutionRequests) {
      _showRecommendations = false;
    }
    if (widget.active && !oldWidget.active) _refreshWhenVisible();
  }

  void _refreshWhenVisible() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.active) {
        unawaited(_refresh());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.active && mounted) {
      unawaited(_refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.dispose();
    _recommendationsScroll.dispose();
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
      key: PageStorageKey(_showRecommendations),
      controller: _showRecommendations ? _recommendationsScroll : _scroll,
      shell: true,
      onRefresh: _refresh,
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
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            ChoiceChip(
              label: const Text('Evolução'),
              selected: !_showRecommendations,
              onSelected: (_) => _selectSection(false),
            ),
            ChoiceChip(
              label: const Text('Recomendações'),
              selected: _showRecommendations,
              onSelected: (_) => _selectSection(true),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (_showRecommendations)
          InsightsRecommendationsContent(store: store)
        else ...[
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
            Text(
              insightsDateRange(summary.window),
              textAlign: TextAlign.center,
            ),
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
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.insightsWater,
                arguments: store.period,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _HabitCard(
              title: 'Sono',
              icon: Icons.bedtime_outlined,
              accent: colors.sleep,
              metric: summary.sleep,
              value: summary.sleep.average == null
                  ? null
                  : HomeFormat.sleep(summary.sleep.average!.round()),
              today: today,
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.insightsSleep,
                arguments: store.period,
              ),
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
      ],
    );
  }

  void _selectSection(bool recommendations) {
    if (recommendations == _showRecommendations) return;
    setState(() => _showRecommendations = recommendations);
    unawaited(_refresh());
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
  });
  final String title;
  final IconData icon;
  final Color accent;
  final InsightsMetric metric;
  final String? value;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final scheme = theme.colorScheme;
    final days = metric.knownDays;
    final loggedDays = days == 1 ? 'dia com registro' : 'dias com registros';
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
                        today ? value! : '$value por dia',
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
