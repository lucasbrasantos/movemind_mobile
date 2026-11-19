import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/metric_text.dart';
import '../../home/widgets/home_format.dart';
import '../../records/models/record_models.dart';
import '../models/insights_models.dart';
import 'insights_chart_tools.dart';
import 'insights_habit_pages.dart';
import 'insights_widgets.dart';

/// The origin of each row is midnight on its start date. End times carry
/// their full day offset, so a 23:40–07:10 session ends at 31:10 on the axis.
double _minutesFrom(DateTime date, DateTime time) =>
    time.difference(date).inMilliseconds / Duration.millisecondsPerMinute;

class InsightsSleepTimeline extends StatefulWidget {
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
  State<InsightsSleepTimeline> createState() => _InsightsSleepTimelineState();
}

class _InsightsSleepTimelineState extends State<InsightsSleepTimeline> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    final selected = widget.selected;
    final accent = widget.accent;
    final onSelected = widget.onSelected;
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
    final rowHeight = math.max(
      minimumTouchTarget,
      MediaQuery.textScalerOf(context).scale(28),
    );
    final dateWidth =
        MetricText.width(context, '31/12', theme.textTheme.labelMedium!) +
        AppSpacing.md;
    final tickStyle = theme.textTheme.labelMedium!;
    final scaler = MediaQuery.textScalerOf(context);
    final bandHeight = math.max(24.0, scaler.scale(16) + AppSpacing.xs);
    final minTickWidth =
        MetricText.width(context, '00h', tickStyle) + AppSpacing.sm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final available = math.max(1.0, constraints.maxWidth - dateWidth);
            final approximateTicks = math.max(
              2,
              (available / minTickWidth).floor(),
            );
            final tickStep = _showAll
                ? math.max(
                    120,
                    (span / (approximateTicks - 1) / 120).ceil() * 120,
                  )
                : math.max(120, (span / 4320).ceil() * 120);
            const nextMidnight = 24 * 60;
            final labelledTicks = <int>{
              for (var tick = spanStart; tick <= spanEnd; tick += tickStep)
                if (tick == 0 || (tick - nextMidnight).abs() >= tickStep / 2)
                  tick,
              nextMidnight,
            };
            final widthForNight = available * span / 600;
            final timeWidth = _showAll
                ? available
                : [
                    available,
                    widthForNight,
                    minTickWidth * span / tickStep,
                  ].reduce(math.max);
            double offset(double minute) =>
                (minute - spanStart) / span * timeWidth;
            final midnightX = offset(nextMidnight.toDouble());
            final focus = offset(
              22 * 60.0,
            ).clamp(0.0, math.max(0.0, timeWidth - available));
            Widget chart(ScrollController? scroll) => SizedBox(
              width: dateWidth + timeWidth,
              child: Column(
                children: [
                  Row(
                    children: [
                      SizedBox(width: dateWidth),
                      SizedBox(
                        width: timeWidth,
                        height: scaler.scale(36) + AppSpacing.sm,
                        child: Stack(
                          children: [
                            for (final minute in labelledTicks)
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
                    height:
                        rowHeight * math.min(_showAll ? 12 : 7, days.length),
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
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Positioned.fill(
                                  left: dateWidth,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Positioned.fill(
                                        left: midnightX,
                                        child: ColoredBox(
                                          color: accent.withValues(
                                            alpha: active ? .14 : .08,
                                          ),
                                        ),
                                      ),
                                      for (final minute in labelledTicks)
                                        Positioned(
                                          left: offset(
                                            minute.toDouble(),
                                          ).clamp(0.0, timeWidth - 1),
                                          width: minute == nextMidnight ? 2 : 1,
                                          top: 0,
                                          bottom: 0,
                                          child: ColoredBox(
                                            color: minute == nextMidnight
                                                ? accent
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
                                          top: (rowHeight - bandHeight) / 2,
                                          height: bandHeight,
                                          left: offset(
                                            _minutesFrom(
                                              day.date,
                                              session.start,
                                            ),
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
                                          child: _SleepBand(
                                            session: session,
                                            selected: active,
                                            fill: active
                                                ? accent
                                                : Color.alphaBlend(
                                                    accent.withValues(
                                                      alpha: .68,
                                                    ),
                                                    scheme.surfaceContainer,
                                                  ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Positioned(
                                  top: 0,
                                  bottom: 0,
                                  left: 0,
                                  width: dateWidth,
                                  child: AnimatedBuilder(
                                    animation:
                                        scroll ??
                                        const AlwaysStoppedAnimation(0),
                                    builder: (context, child) =>
                                        Transform.translate(
                                          offset: Offset(
                                            scroll?.hasClients == true
                                                ? scroll!.offset
                                                : focus.toDouble(),
                                            0,
                                          ),
                                          child: child,
                                        ),
                                    child: ColoredBox(
                                      color: scheme.surfaceContainerLow,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          HomeFormat.shortDate(day.date),
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                                color: active ? accent : null,
                                              ),
                                        ),
                                      ),
                                    ),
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
            );
            if (timeWidth <= available) return chart(null);
            return InsightsChartScroll(
              key: ValueKey((days.first.date, spanStart, spanEnd)),
              hint: 'Deslize na horizontal para ver outros horários',
              hintAbove: true,
              initialOffset: focus.toDouble(),
              builder: chart,
            );
          },
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'A faixa sombreada começa às 00h do dia seguinte. O mesmo dia é a data da linha.',
          style: theme.textTheme.bodySmall,
        ),
        if (span > 600 ||
            days.length > 7 ||
            MediaQuery.textScalerOf(context).scale(14) > 17)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _showAll = !_showAll),
              icon: Icon(
                _showAll
                    ? Icons.close_fullscreen_rounded
                    : Icons.open_in_full_rounded,
              ),
              label: Text(
                _showAll ? 'Voltar ao foco na noite' : 'Ver todo o eixo',
              ),
            ),
          ),
        if (days.length > (_showAll ? 12 : 7))
          Text(
            'Deslize para cima dentro do gráfico para ver mais datas.',
            style: theme.textTheme.bodySmall,
          ),
      ],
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
    final theme = Theme.of(context);
    final subtitle = switch (minute) {
      0 => 'Mesmo dia',
      Duration.minutesPerDay => 'Dia seguinte',
      _ => null,
    };
    final subStyle = theme.textTheme.labelSmall!;
    final labelWidth = math.min(
      width,
      math.max(
        MetricText.width(context, label, style),
        subtitle == null ? 0.0 : MetricText.width(context, subtitle, subStyle),
      ),
    );
    return Positioned(
      left: (x - labelWidth / 2).clamp(0.0, math.max(0.0, width - labelWidth)),
      width: labelWidth,
      child: Column(
        children: [
          Text(label, style: style, softWrap: false),
          if (subtitle != null)
            Text(
              subtitle,
              style: subStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }

  String _tickLabel(int minute) {
    final hour = minute ~/ 60;
    final clock = '${(hour % 24).toString().padLeft(2, '0')}h';
    return hour < 48 ? clock : '$clock (+${hour ~/ 24}d)';
  }
}

class _SleepBand extends StatelessWidget {
  const _SleepBand({
    required this.session,
    required this.fill,
    required this.selected,
  });
  final InsightsSleepSession session;
  final Color fill;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final start = insightsClock(session.start);
    final end = insightsClock(session.end);
    final style = theme.textTheme.labelSmall!.copyWith(
      color: ThemeData.estimateBrightnessForColor(fill) == Brightness.dark
          ? Colors.white
          : Colors.black,
      fontWeight: FontWeight.w700,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final clocksWidth =
              MetricText.width(context, start, style) +
              MetricText.width(context, end, style) +
              AppSpacing.md * 2;
          if (constraints.maxWidth < clocksWidth) {
            return selected && constraints.maxWidth >= 24
                ? Center(
                    child: Icon(
                      sleepQualityIcon(session.quality),
                      size: 16,
                      color: style.color,
                    ),
                  )
                : const SizedBox.expand();
          }
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(start, style: style, softWrap: false),
                if (selected && constraints.maxWidth >= clocksWidth + 20)
                  Icon(
                    sleepQualityIcon(session.quality),
                    size: 16,
                    color: style.color,
                  ),
                Text(end, style: style, softWrap: false),
              ],
            ),
          );
        },
      ),
    );
  }
}
