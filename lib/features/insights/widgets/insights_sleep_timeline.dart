import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/metric_text.dart';
import '../../home/widgets/home_format.dart';
import '../../records/models/record_models.dart';
import '../models/insights_models.dart';
import 'insights_habit_pages.dart';

/// The origin of each row is midnight on its start date. End times carry
/// their full day offset, so a 23:40–07:10 session ends at 31:10 on the axis.
double _minutesFrom(DateTime date, DateTime time) =>
    time.difference(date).inMilliseconds / Duration.millisecondsPerMinute;

class InsightsSleepTimeline extends StatelessWidget {
  const InsightsSleepTimeline({
    required this.days,
    required this.selected,
    required this.accent,
    required this.onSelected,
    super.key,
  });

  final List<InsightsSleepDay> days;
  final DateTime selected;
  final Color accent;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    var start = 22 * 60.0;
    var end = 32 * 60.0;
    for (final day in days) {
      for (final session in day.sessions) {
        start = math.min(start, _minutesFrom(day.date, session.start));
        end = math.max(end, _minutesFrom(day.date, session.end));
      }
    }
    final spanStart = (start / 120).floor() * 120;
    final spanEnd = (end / 120).ceil() * 120;
    final span = spanEnd - spanStart;
    final tickStep = math.max(120, (span / 720).ceil() * 120);
    final ticks = [
      for (var tick = spanStart; tick <= spanEnd; tick += tickStep) tick,
    ];
    final rowHeight = math.max(
      minimumTouchTarget,
      MediaQuery.textScalerOf(context).scale(28),
    );
    const dateWidth = 70.0;
    final tickStyle = theme.textTheme.labelSmall!;
    final minTickWidth =
        MetricText.width(context, '0h +1d', tickStyle) + AppSpacing.xs;
    return LayoutBuilder(
      builder: (context, constraints) {
        final timeWidth = [
          constraints.maxWidth - dateWidth,
          200.0,
          minTickWidth * span / tickStep,
        ].reduce(math.max);
        double offset(double minute) => (minute - spanStart) / span * timeWidth;
        return SingleChildScrollView(
          key: ValueKey(days.first.date),
          scrollDirection: Axis.horizontal,
          primary: false,
          child: SizedBox(
            width: dateWidth + timeWidth,
            child: Column(
              children: [
                Row(
                  children: [
                    const SizedBox(width: dateWidth),
                    SizedBox(
                      width: timeWidth,
                      height:
                          MediaQuery.textScalerOf(context).scale(18) +
                          AppSpacing.xs,
                      child: Stack(
                        children: [
                          for (final minute in ticks)
                            _tick(
                              context,
                              minute,
                              tickStyle,
                              offset(minute.toDouble()),
                              timeWidth,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: rowHeight * math.min(7, days.length),
                  child: ListView.builder(
                    primary: false,
                    padding: EdgeInsets.zero,
                    itemExtent: rowHeight,
                    itemCount: days.length,
                    itemBuilder: (context, index) {
                      final day = days[index];
                      final active = selected == day.date;
                      final intervals = day.sessions.map(
                        (s) =>
                            '${insightsClock(s.start)} a ${insightsClock(s.end)}'
                            '${recordDay(s.end) == day.date ? '' : ' de ${HomeFormat.date(s.end)}'}',
                      );
                      final label = day.sessions.isEmpty
                          ? 'Sem registro'
                          : intervals.join(', ');
                      return Semantics(
                        label: '${HomeFormat.date(day.date)}. $label',
                        selected: active,
                        button: true,
                        onTap: () => onSelected(day.date),
                        excludeSemantics: true,
                        child: InkWell(
                          key: ValueKey(
                            'insights.sleep.row.${day.date.toIso8601String()}',
                          ),
                          onTap: () => onSelected(day.date),
                          child: Row(
                            children: [
                              SizedBox(
                                width: dateWidth,
                                child: Text(
                                  HomeFormat.shortDate(day.date),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: active ? accent : null,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    for (final minute in ticks)
                                      Positioned(
                                        left: offset(
                                          minute.toDouble(),
                                        ).clamp(0.0, timeWidth - 1),
                                        width: 1,
                                        top: 0,
                                        bottom: 0,
                                        child: ColoredBox(
                                          color: minute % (24 * 60) == 0
                                              ? scheme.outline
                                              : scheme.outlineVariant,
                                        ),
                                      ),
                                    if (day.sessions.isEmpty)
                                      Align(
                                        alignment: Alignment.center,
                                        child: Text(
                                          'Sem registro',
                                          style: theme.textTheme.labelSmall,
                                        ),
                                      ),
                                    for (final session in day.sessions)
                                      Positioned(
                                        key: ValueKey(
                                          'insights.sleep.session.${session.id}',
                                        ),
                                        top: (rowHeight - 16) / 2,
                                        height: 16,
                                        left: offset(
                                          _minutesFrom(day.date, session.start),
                                        ),
                                        width:
                                            offset(
                                              _minutesFrom(
                                                day.date,
                                                session.end,
                                              ),
                                            ) -
                                            offset(
                                              _minutesFrom(
                                                day.date,
                                                session.start,
                                              ),
                                            ),
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: active
                                                ? accent
                                                : accent.withValues(alpha: .55),
                                            borderRadius: BorderRadius.circular(
                                              AppRadii.control,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tick(
    BuildContext context,
    int minute,
    TextStyle style,
    double x,
    double width,
  ) {
    final label = _tickLabel(minute);
    final labelWidth = MetricText.width(context, label, style);
    return Positioned(
      left: (x - labelWidth / 2).clamp(0.0, math.max(0.0, width - labelWidth)),
      child: Text(label, style: style),
    );
  }

  String _tickLabel(int minute) {
    final hour = minute ~/ 60;
    if (hour < 24 || (hour < 48 && hour != 24)) return '${hour % 24}h';
    return '${hour % 24}h +${hour ~/ 24}d';
  }
}
