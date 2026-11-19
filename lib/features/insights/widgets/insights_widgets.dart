import 'package:flutter/material.dart';

import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/metric_text.dart';
import '../../home/widgets/home_format.dart';
import '../models/insights_models.dart';

String insightsAmount(double? value, String unit) =>
    value == null ? '—' : '${HomeFormat.grouped(value)} $unit';

String insightsDateRange(InsightsWindow window) {
  final start = window.start;
  final end = window.end;
  if (start == end) return HomeFormat.date(end);
  if (start.year == end.year && start.month == end.month) {
    return '${start.day} a ${HomeFormat.date(end)}';
  }
  return '${HomeFormat.shortDate(start)} a ${HomeFormat.shortDate(end)}';
}

Color nutrientAccent(AppFeatureColors colors, InsightsNutrient nutrient) =>
    switch (nutrient) {
      InsightsNutrient.protein => colors.protein,
      InsightsNutrient.carbs => colors.carbohydrate,
      InsightsNutrient.fat => colors.fat,
      _ => colors.meal,
    };

IconData nutrientIcon(InsightsNutrient nutrient) => switch (nutrient) {
  InsightsNutrient.energy => Icons.local_fire_department_rounded,
  InsightsNutrient.protein => Icons.fitness_center_rounded,
  InsightsNutrient.carbs => Icons.grain_rounded,
  InsightsNutrient.fat => Icons.opacity_rounded,
  InsightsNutrient.fiber => Icons.eco_rounded,
  InsightsNutrient.sodium => Icons.science_outlined,
  InsightsNutrient.sugar => Icons.icecream_outlined,
};

IconData sleepQualityIcon(int? quality) => switch (quality) {
  4 || 5 => Icons.sentiment_very_satisfied_rounded,
  3 => Icons.sentiment_neutral_rounded,
  1 || 2 => Icons.sentiment_dissatisfied_rounded,
  _ => Icons.help_outline_rounded,
};

class InsightsHeroMetric extends StatelessWidget {
  const InsightsHeroMetric({
    required this.value,
    required this.accent,
    this.caption,
    super.key,
  });
  final String value;
  final String? caption;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MetricText(
          value,
          style: theme.textTheme.displaySmall?.copyWith(color: accent),
        ),
        if (caption case final text?)
          Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class InsightsPeriods extends StatelessWidget {
  const InsightsPeriods({
    required this.selected,
    required this.onChanged,
    super.key,
  });
  final InsightsPeriod selected;
  final ValueChanged<InsightsPeriod> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 250 ||
          MediaQuery.textScalerOf(context).scale(14) > 20) {
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            for (final period in InsightsPeriod.values)
              ChoiceChip(
                label: Text(period.label),
                selected: selected == period,
                onSelected: (_) => onChanged(period),
              ),
          ],
        );
      }
      return SegmentedButton<InsightsPeriod>(
        showSelectedIcon: false,
        segments: [
          for (final period in InsightsPeriod.values)
            ButtonSegment(value: period, label: Text(period.label)),
        ],
        selected: {selected},
        onSelectionChanged: (values) => onChanged(values.single),
      );
    },
  );
}

class InsightsContent extends StatelessWidget {
  const InsightsContent({
    required this.children,
    this.onRefresh,
    this.shell = false,
    this.controller,
    super.key,
  });
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final ScrollController? controller;
  final bool shell;

  @override
  Widget build(BuildContext context) {
    final scroll = SingleChildScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xl + (shell ? MediaQuery.paddingOf(context).bottom : 0),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
    final refresh = onRefresh;
    return BackdropGroup(
      child: SafeArea(
        bottom: !shell,
        child: refresh == null
            ? scroll
            : RefreshIndicator(onRefresh: refresh, child: scroll),
      ),
    );
  }
}

class InsightsStatus extends StatelessWidget {
  const InsightsStatus({this.error, this.onRetry, super.key});
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
    child: error == null
        ? const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Carregando Insights',
            ),
          )
        : Column(
            children: [
              Text(error!, textAlign: TextAlign.center),
              TextButton(
                onPressed: onRetry,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
  );
}

class InsightsDataNotes extends StatelessWidget {
  const InsightsDataNotes({
    required this.partial,
    required this.estimated,
    super.key,
  });
  final bool partial, estimated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final notes = [
      if (partial) 'Dados parciais',
      if (estimated) 'Inclui estimativas',
    ];
    return notes.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              notes.join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          );
  }
}
