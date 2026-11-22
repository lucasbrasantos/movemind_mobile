import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../home/widgets/home_format.dart';
import '../data/insights_service.dart';
import '../models/insights_models.dart';
import '../widgets/insights_daily_bars.dart';
import '../widgets/insights_habit_pages.dart';
import '../widgets/insights_widgets.dart';
import 'insights_food_day_page.dart';

class InsightsFoodPage extends StatefulWidget {
  const InsightsFoodPage({
    required this.initialPeriod,
    this.initialNutrient = InsightsNutrient.energy,
    super.key,
  });
  final InsightsPeriod initialPeriod;
  final InsightsNutrient initialNutrient;

  @override
  State<InsightsFoodPage> createState() => _InsightsFoodPageState();
}

class _InsightsFoodPageState extends State<InsightsFoodPage>
    with WidgetsBindingObserver {
  late InsightsPeriod _period;
  late InsightsNutrient _nutrient;
  late Future<InsightsFood> _reading;
  DateTime? _selected;
  bool _moreSources = false;
  int _refreshCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _period = widget.initialPeriod;
    _nutrient = widget.initialNutrient;
    _reading = _read();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        mounted &&
        ModalRoute.of(context)?.isCurrent == true) {
      unawaited(_refresh());
    }
  }

  Future<InsightsFood> _read() =>
      context.read<InsightsService>().food(_period, _nutrient);

  Future<void> _refresh() async {
    setState(() {
      _refreshCount++;
      _reading = _read();
    });
    await _reading.then<void>((_) {}, onError: (Object _) {});
  }

  void _periodChanged(InsightsPeriod period) {
    if (_period == period) return;
    setState(() {
      _period = period;
      _selected = null;
      _moreSources = false;
      _reading = _read();
    });
  }

  void _nutrientChanged(InsightsNutrient nutrient) {
    if (_nutrient == nutrient) return;
    setState(() {
      _nutrient = nutrient;
      _moreSources = false;
      _reading = _read();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppFeatureColors>()!;
    final accent = nutrientAccent(colors, _nutrient);
    const primary = [
      InsightsNutrient.energy,
      InsightsNutrient.protein,
      InsightsNutrient.carbs,
      InsightsNutrient.fat,
    ];
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.restaurant_rounded, color: colors.meal),
            const SizedBox(width: AppSpacing.sm),
            const Flexible(child: Text('Alimentação')),
          ],
        ),
      ),
      body: FutureBuilder<InsightsFood>(
        future: _reading,
        builder: (context, snapshot) {
          final food = snapshot.connectionState == ConnectionState.done
              ? snapshot.data
              : null;
          return InsightsContent(
            onRefresh: _refresh,
            children: [
              InsightsPeriods(selected: _period, onChanged: _periodChanged),
              if (food != null && _period == InsightsPeriod.today) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  insightsDateRange(food.window),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final nutrient in primary)
                    ChoiceChip(
                      label: Text(nutrient.label),
                      selected: nutrient == _nutrient,
                      selectedColor: accent.withValues(alpha: .16),
                      onSelected: (_) => _nutrientChanged(nutrient),
                    ),
                  PopupMenuButton<InsightsNutrient>(
                    tooltip: 'Mais nutrientes',
                    onSelected: _nutrientChanged,
                    itemBuilder: (_) => [
                      for (final nutrient in const [
                        InsightsNutrient.fiber,
                        InsightsNutrient.sodium,
                        InsightsNutrient.sugar,
                      ])
                        PopupMenuItem(
                          value: nutrient,
                          child: Text(nutrient.label),
                        ),
                    ],
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: minimumTouchTarget,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                          horizontal: AppSpacing.sm,
                        ),
                        child: Text(
                          primary.contains(_nutrient)
                              ? 'Mais nutrientes ▾'
                              : '${_nutrient.label} ▾',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (food == null)
                InsightsStatus(
                  error:
                      snapshot.connectionState == ConnectionState.done &&
                          snapshot.hasError
                      ? FailureMessages.message(
                          snapshot.error!,
                          operation: FailureOperation.load,
                          subject: 'a evolução da alimentação',
                        )
                      : null,
                  onRetry: () => unawaited(_refresh()),
                )
              else if (_period == InsightsPeriod.today)
                InsightsFoodDayContent(
                  key: ValueKey((food.window.start, _refreshCount)),
                  request: InsightsFoodDayRequest(food.days.single, _nutrient),
                  mealsFirst: true,
                )
              else
                ..._periodContent(context, food, accent),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _periodContent(
    BuildContext context,
    InsightsFood food,
    Color accent,
  ) {
    final theme = Theme.of(context);
    final metric = food.metric;
    final selected = food.days.firstWhere(
      (day) => day.date == _selected,
      orElse: () => food.days.firstWhere(
        (day) => day.value != null,
        orElse: () => food.days.first,
      ),
    );
    final coverage = metric.recordedDays == 0
        ? 'Sem refeições registradas no período'
        : metric.knownDays == 0
        ? 'Nenhum valor informado para ${_nutrient.label.toLowerCase()}'
        : 'Média de ${metric.knownDays} ${metric.knownDays == 1 ? 'dia com valor' : 'dias com valor'}';
    return [
      if (metric.average != null)
        InsightsHeroMetric(
          value: insightsAmount(metric.average, metric.unit),
          caption: '${_nutrient.label} · Média por dia',
          accent: accent,
        ),
      Text(coverage),
      InsightsDataNotes(partial: metric.partial, estimated: metric.estimated),
      const SizedBox(height: AppSpacing.lg),
      DomainSurface(
        accent: accent,
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.lg,
          horizontal: AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: accent.withValues(alpha: .15),
                    foregroundColor: accent,
                    child: Icon(nutrientIcon(food.nutrient)),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${food.nutrient.label} por dia',
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          'Período · ${insightsDateRange(food.window)}',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            InsightsDailyBars(
              domain: 'food',
              days: [
                for (final day in food.days)
                  (date: day.date, value: day.value, recorded: day.meals > 0),
              ],
              goal: food.constantGoal,
              goalLabel: food.constantGoal == null
                  ? null
                  : 'Meta diária · ${insightsAmount(food.constantGoal, metric.unit)}',
              formatValue: (value) => insightsAmount(value, metric.unit),
              showUnavailable: true,
              selected: selected.date,
              accent: accent,
              onSelected: (day) => setState(() => _selected = day),
            ),
            const SizedBox(height: AppSpacing.md),
            InsightsOpenDay(
              accent: accent,
              label:
                  '${HomeFormat.shortDate(selected.date)} · ${insightsAmount(selected.value, metric.unit)}',
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.insightsFoodDay,
                arguments: InsightsFoodDayRequest(selected, _nutrient),
              ),
            ),
            if (selected.goal != null && food.constantGoal == null)
              Text(
                'Meta do dia · ${insightsAmount(selected.goal, metric.unit)}',
              ),
          ],
        ),
      ),
      if (food.sources.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xl),
        Text('Principais fontes no período', style: theme.textTheme.titleLarge),
        for (final source in _moreSources ? food.sources : food.sources.take(3))
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: AppSpacing.md,
                  children: [
                    Text(source.name),
                    Text(insightsAmount(source.value, metric.unit)),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                LinearProgressIndicator(
                  value: food.sources.first.value == 0
                      ? 0
                      : source.value / food.sources.first.value,
                  color: accent,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                ),
              ],
            ),
          ),
        if (food.sources.length > 3)
          TextButton(
            onPressed: () => setState(() => _moreSources = !_moreSources),
            child: Text(
              _moreSources ? 'Ver menos alimentos' : 'Ver mais alimentos',
            ),
          ),
      ],
    ];
  }
}
