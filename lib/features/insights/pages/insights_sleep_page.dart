import 'package:flutter/material.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/domain_surface.dart';
import '../../home/widgets/home_format.dart';
import '../../records/models/record_models.dart';
import '../../records/models/record_review_request.dart';
import '../../sleep/models/sleep_record.dart';
import '../models/insights_models.dart';
import '../widgets/insights_habit_pages.dart';
import '../widgets/insights_sleep_timeline.dart';
import '../widgets/insights_widgets.dart';

class InsightsSleepPage extends StatelessWidget {
  const InsightsSleepPage({required this.initialPeriod, super.key});
  final InsightsPeriod initialPeriod;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.extension<AppFeatureColors>()!.sleep;
    return InsightsHabitPeriod<InsightsSleep>(
      initialPeriod: initialPeriod,
      title: 'Sono',
      icon: Icons.bedtime_outlined,
      accent: accent,
      read: (service, period) => service.sleep(period),
      window: (data) => data.window,
      content: (data) => data.window.period == InsightsPeriod.today
          ? _SleepDayContent(date: data.window.start)
          : _SleepPeriodContent(data: data, accent: accent),
    );
  }
}

class _SleepPeriodContent extends StatefulWidget {
  const _SleepPeriodContent({required this.data, required this.accent});
  final InsightsSleep data;
  final Color accent;

  @override
  State<_SleepPeriodContent> createState() => _SleepPeriodContentState();
}

class _SleepPeriodContentState extends State<_SleepPeriodContent> {
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final data = widget.data;
    final accent = widget.accent;
    final day = data.days.firstWhere(
      (value) => value.date == _selected,
      orElse: () => data.days.firstWhere(
        (day) => day.minutes != null,
        orElse: () => data.days.first,
      ),
    );
    final count = data.metric.recordedDays;
    final average = data.metric.average;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (average != null) ...[
          InsightsHeroMetric(
            value: HomeFormat.sleep(average.round()),
            caption: 'Duração média por dia',
            accent: accent,
          ),
          Text(
            'Média de $count ${count == 1 ? 'dia com registro' : 'dias com registros'}',
          ),
        ] else
          const Text('Sem registros de sono no período.'),
        const SizedBox(height: AppSpacing.lg),
        DomainSurface(
          accent: accent,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Horários de sono', style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              InsightsSleepTimeline(
                days: data.days,
                selected: day.date,
                accent: accent,
                onSelected: (date) => setState(() => _selected = date),
              ),
              Text('Datas pelo início do sono', style: textTheme.bodySmall),
              if (day.sessions.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _SelectedSleepDay(day: day, accent: accent),
              ],
              const SizedBox(height: AppSpacing.sm),
              InsightsOpenDay(
                accent: accent,
                label:
                    '${HomeFormat.shortDate(day.date)} · '
                    '${day.minutes == null ? 'Sem registro' : HomeFormat.sleep(day.minutes!)}',
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.insightsSleepDay,
                  arguments: day,
                ),
              ),
            ],
          ),
        ),
        if (data.metric.recordedDays > 0) ...[
          const SizedBox(height: AppSpacing.md),
          _SleepQualitySummary(data: data, accent: accent),
        ],
      ],
    );
  }
}

class _SelectedSleepDay extends StatelessWidget {
  const _SelectedSleepDay({required this.day, required this.accent});
  final InsightsSleepDay day;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer.withValues(alpha: .75),
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Sono de ${HomeFormat.date(day.date)}',
              style: textTheme.titleSmall,
            ),
            for (final session in day.sessions)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      sleepQualityIcon(session.quality),
                      color: accent,
                      size: 26,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${insightsClock(session.start)}–${insightsClock(session.end)}'
                            '${recordDay(session.end) == day.date ? '' : ' · termina em ${HomeFormat.shortDate(session.end)}'}',
                            style: textTheme.labelLarge,
                          ),
                          Text(
                            '${HomeFormat.sleep(session.minutes)} · '
                            '${session.quality == null ? 'Sem avaliação' : sleepQualityLabels[session.quality! - 1]}',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SleepQualitySummary extends StatelessWidget {
  const _SleepQualitySummary({required this.data, required this.accent});
  final InsightsSleep data;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final q = data.qualityCounts;
    return DomainSurface(
      accent: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Como você acordou', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          for (final (icon, label, count) in [
            (sleepQualityIcon(4), 'Bem ou Renovado', q[3] + q[4]),
            (sleepQualityIcon(3), 'Regular', q[2]),
            (sleepQualityIcon(2), 'Cansado ou Muito cansado', q[0] + q[1]),
            if (data.unassessed > 0)
              (sleepQualityIcon(null), 'Sem avaliação', data.unassessed),
          ])
            Semantics(
              label: '$label: $count',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: accent.withValues(alpha: .14),
                      foregroundColor: accent,
                      child: Icon(icon, size: 23),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: Text(label, style: textTheme.bodyMedium)),
                    const SizedBox(width: AppSpacing.md),
                    Text('$count', style: textTheme.titleLarge),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class InsightsSleepDayPage extends StatelessWidget {
  const InsightsSleepDayPage({required this.day, super.key});
  final InsightsSleepDay day;

  String get _title {
    if (day.sessions.length == 1) {
      final end = recordDay(day.sessions.single.end);
      if (end.difference(day.date).inDays == 1) {
        if (end.month == day.date.month && end.year == day.date.year) {
          return 'Noite de ${day.date.day} para ${HomeFormat.date(end)}';
        }
        return 'Noite de ${HomeFormat.shortDate(day.date)} para ${HomeFormat.shortDate(end)}';
      }
    }
    return 'Sono de ${HomeFormat.date(day.date)}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_title)),
    body: InsightsContent(children: [_SleepDayContent(date: day.date)]),
  );
}

class _SleepDayContent extends StatelessWidget {
  const _SleepDayContent({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final accent = theme.extension<AppFeatureColors>()!.sleep;
    return InsightsDayRecords<SleepRecord>(
      read: (service) => service.sleepOn(date),
      content: (records) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (records.isEmpty)
            const Text('Sem registros de sono iniciados neste dia.')
          else ...[
            if (records.length > 1) ...[
              Text('Total de sono registrado', style: textTheme.titleMedium),
              InsightsHeroMetric(
                value: HomeFormat.sleep(
                  records.fold(
                    0,
                    (sum, record) => sum + record.durationMinutes,
                  ),
                ),
                accent: accent,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            for (final record in records)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: _SleepSession(record: record, accent: accent),
              ),
          ],
          OutlinedButton(
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.sleepRecords,
              arguments: RecordReviewRequest(RecordHabit.sleep, date),
            ),
            child: const Text('Ver registros no histórico'),
          ),
        ],
      ),
    );
  }
}

class _SleepSession extends StatelessWidget {
  const _SleepSession({required this.record, required this.accent});
  final SleepRecord record;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final scheme = theme.colorScheme;
    final quality = record.quality;
    final notes = record.notes?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DomainSurface(
          accent: accent,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.bedtime_outlined, color: accent, size: 32),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Duração registrada',
                      style: textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              InsightsHeroMetric(
                value: HomeFormat.sleep(record.durationMinutes),
                accent: accent,
              ),
              const SizedBox(height: AppSpacing.lg),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                ),
                child: const SizedBox(height: 10),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final time in [record.start, record.end])
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          insightsClock(time),
                          style: textTheme.headlineSmall,
                        ),
                        Text(HomeFormat.date(time), style: textTheme.bodySmall),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DomainSurface(
          accent: scheme.outline,
          child: ListTile(
            leading: Icon(sleepQualityIcon(quality), color: accent, size: 34),
            title: const Text('Como você acordou'),
            subtitle: Text(
              quality == null
                  ? 'Sem avaliação'
                  : sleepQualityLabels[quality - 1],
            ),
          ),
        ),
        if (notes != null && notes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          DomainSurface(
            accent: scheme.outline,
            child: ListTile(
              leading: Icon(Icons.notes_rounded, color: accent, size: 34),
              title: const Text('Observação'),
              subtitle: Text(notes),
            ),
          ),
        ],
      ],
    );
  }
}
