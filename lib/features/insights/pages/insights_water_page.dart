import 'package:flutter/material.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../home/models/home_models.dart';
import '../../home/widgets/home_format.dart';
import '../../records/models/record_models.dart';
import '../../records/models/record_review_request.dart';
import '../../water/models/water_record.dart';
import '../models/insights_models.dart';
import '../widgets/insights_daily_bars.dart';
import '../widgets/insights_habit_pages.dart';
import '../widgets/insights_water_steps.dart';
import '../widgets/insights_widgets.dart';

class InsightsWaterPage extends StatelessWidget {
  const InsightsWaterPage({required this.initialPeriod, super.key});
  final InsightsPeriod initialPeriod;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.extension<AppFeatureColors>()!.water;
    return InsightsHabitPeriod<InsightsWater>(
      initialPeriod: initialPeriod,
      title: 'Água',
      icon: Icons.water_drop_outlined,
      accent: accent,
      read: (service, period) => service.water(period),
      window: (data) => data.window,
      content: (data) => data.window.period == InsightsPeriod.today
          ? _WaterDayContent(
              request: InsightsWaterDayRequest(
                data.days.single,
                data.weeklyGoalOn(data.window.start),
              ),
            )
          : _WaterPeriodContent(data: data, accent: accent),
    );
  }
}

class _WaterPeriodContent extends StatefulWidget {
  const _WaterPeriodContent({required this.data, required this.accent});
  final InsightsWater data;
  final Color accent;

  @override
  State<_WaterPeriodContent> createState() => _WaterPeriodContentState();
}

class _WaterPeriodContentState extends State<_WaterPeriodContent> {
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final data = widget.data;
    final accent = widget.accent;
    final day = data.days.firstWhere(
      (day) => day.date == _selected,
      orElse: () => data.days.firstWhere(
        (day) => day.volume != null,
        orElse: () => data.days.first,
      ),
    );
    final weekly = data.weeklyGoalOn(day.date);
    final constant = data.constantGoal;
    final count = data.metric.recordedDays;
    final average = data.metric.average;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (average != null) ...[
          InsightsHeroMetric(
            value: HomeFormat.water(average),
            caption: 'Volume médio por dia',
            accent: accent,
          ),
          Text(
            'Média de $count ${count == 1 ? 'dia com registro' : 'dias com registros'}',
          ),
        ] else
          const Text('Sem registros de água no período.'),
        const SizedBox(height: AppSpacing.lg),
        DomainSurface(
          accent: accent,
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md,
            horizontal: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Volume por dia', style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              InsightsDailyBars(
                domain: 'water',
                showLitresAxis: true,
                days: [
                  for (final day in data.days)
                    (
                      date: day.date,
                      value: day.volume,
                      recorded: day.count > 0,
                    ),
                ],
                selected: day.date,
                accent: accent,
                onSelected: (date) => setState(() => _selected = date),
                formatValue: HomeFormat.water,
                goal: constant?.target,
                goalLabel: constant == null ? null : _dailyGoalLabel(constant),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (data.days.any((day) => day.goal?.isDefault == false))
          Text(
            'Meta alcançada em ${data.daysAtGoal} ${data.daysAtGoal == 1 ? 'dia' : 'dias'}',
          ),
        if (day.goal case final goal? when constant == null)
          Text(_dailyGoalLabel(goal)),
        if (day.goal == null && weekly != null) _WeeklyWaterGoal(goal: weekly),
        const SizedBox(height: AppSpacing.md),
        InsightsOpenDay(
          accent: accent,
          label:
              '${HomeFormat.shortDate(day.date)} · ${day.volume == null ? 'Sem registro' : HomeFormat.water(day.volume!)}',
          onPressed: () => Navigator.pushNamed(
            context,
            AppRoutes.insightsWaterDay,
            arguments: InsightsWaterDayRequest(day, weekly),
          ),
        ),
        _WaterHistory(date: day.date),
      ],
    );
  }
}

class InsightsWaterDayPage extends StatelessWidget {
  const InsightsWaterDayPage({required this.request, super.key});
  final InsightsWaterDayRequest request;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(insightsDayTitle(request.day.date))),
    body: InsightsContent(children: [_WaterDayContent(request: request)]),
  );
}

class _WaterDayContent extends StatelessWidget {
  const _WaterDayContent({required this.request});
  final InsightsWaterDayRequest request;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final accent = theme.extension<AppFeatureColors>()!.water;
    final day = request.day;
    final goal = day.goal;
    final weekly = request.weeklyGoal;
    return InsightsDayRecords<WaterRecord>(
      read: (service) => service.waterOn(day.date),
      content: (records) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Água registrada', style: textTheme.titleMedium),
          if (records.isEmpty)
            const Text('Sem registros de água neste dia.')
          else
            InsightsHeroMetric(
              value: HomeFormat.water(
                records.fold(0, (sum, record) => sum + record.volumeMl),
              ),
              accent: accent,
            ),
          if (goal != null) Text(_dailyGoalLabel(goal)),
          if (goal == null && weekly != null) _WeeklyWaterGoal(goal: weekly),
          if (records.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            DomainSurface(
              accent: accent,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: InsightsWaterSteps(
                records: records,
                day: day.date,
                dailyGoal: goal?.target,
                accent: accent,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Registros do dia', style: textTheme.titleLarge),
            for (final record in records)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: DomainSurface(
                  accent: theme.colorScheme.outline,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: AppSpacing.sm,
                        children: [
                          Text(insightsClock(record.dateTime)),
                          Text(
                            '${HomeFormat.grouped(record.volumeMl)} mL',
                            style: textTheme.titleSmall,
                          ),
                        ],
                      ),
                      if (record.notes case final notes?
                          when notes.trim().isNotEmpty)
                        Text(notes, style: textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
          ],
          _WaterHistory(date: day.date),
        ],
      ),
    );
  }
}

String _dailyGoalLabel(InsightsDailyGoal goal) =>
    '${goal.isDefault ? 'Referência diária' : 'Meta diária'} · ${HomeFormat.water(goal.target)}';

class _WeeklyWaterGoal extends StatelessWidget {
  const _WeeklyWaterGoal({required this.goal});
  final HomeGoalPeriod goal;

  @override
  Widget build(BuildContext context) => Text(
    '${HomeFormat.goalLabel(goal)} (${HomeFormat.goalDates(goal)}) · '
    '${HomeFormat.water(goal.achieved)} de ${HomeFormat.water(goal.target)}'
    '${goal.defaultGoalApplied ? ' · Inclui referência padrão' : ''}',
  );
}

class _WaterHistory extends StatelessWidget {
  const _WaterHistory({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => Navigator.pushNamed(
      context,
      AppRoutes.waterRecords,
      arguments: RecordReviewRequest(RecordHabit.water, date),
    ),
    child: const Text('Ver histórico de água'),
  );
}
