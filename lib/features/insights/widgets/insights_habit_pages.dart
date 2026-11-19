import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/errors/failure_messages.dart';
import '../../home/widgets/home_format.dart';
import '../data/insights_service.dart';
import '../models/insights_models.dart';
import 'insights_widgets.dart';

String insightsClock(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

String insightsDayTitle(DateTime date) =>
    '${HomeFormat.weekday(date)}, ${HomeFormat.date(date)}';

class InsightsHabitPeriod<T> extends StatefulWidget {
  const InsightsHabitPeriod({
    required this.initialPeriod,
    required this.title,
    required this.icon,
    required this.accent,
    required this.read,
    required this.window,
    required this.content,
    super.key,
  });

  final InsightsPeriod initialPeriod;
  final String title;
  final IconData icon;
  final Color accent;
  final Future<T> Function(InsightsService, InsightsPeriod) read;
  final InsightsWindow Function(T) window;
  final Widget Function(T) content;

  @override
  State<InsightsHabitPeriod<T>> createState() => _InsightsHabitPeriodState<T>();
}

class _InsightsHabitPeriodState<T> extends State<InsightsHabitPeriod<T>>
    with WidgetsBindingObserver {
  late InsightsPeriod _period;
  late Future<T> _reading;

  @override
  void initState() {
    super.initState();
    _period = widget.initialPeriod;
    _reading = _read();
    WidgetsBinding.instance.addObserver(this);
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

  Future<T> _read() => widget.read(context.read<InsightsService>(), _period);

  Future<void> _refresh() async {
    setState(() => _reading = _read());
    await _reading.then<void>((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        children: [
          Icon(widget.icon, color: widget.accent),
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: Text(widget.title)),
        ],
      ),
    ),
    body: FutureBuilder<T>(
      future: _reading,
      builder: (context, snapshot) {
        final done = snapshot.connectionState == ConnectionState.done;
        final detail = done ? snapshot.data : null;
        return InsightsContent(
          onRefresh: _refresh,
          children: [
            InsightsPeriods(
              selected: _period,
              onChanged: (period) {
                if (period == _period) return;
                setState(() {
                  _period = period;
                  _reading = _read();
                });
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            if (detail != null) ...[
              Text(
                insightsDateRange(widget.window(detail)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              widget.content(detail),
            ] else
              InsightsStatus(
                error: done && snapshot.hasError
                    ? FailureMessages.message(
                        snapshot.error!,
                        operation: FailureOperation.load,
                        subject: 'a evolução',
                      )
                    : null,
                onRetry: () => unawaited(_refresh()),
              ),
          ],
        );
      },
    ),
  );
}

class InsightsDayRecords<T> extends StatefulWidget {
  const InsightsDayRecords({
    required this.read,
    required this.content,
    super.key,
  });
  final Future<List<T>> Function(InsightsService) read;
  final Widget Function(List<T>) content;

  @override
  State<InsightsDayRecords<T>> createState() => _InsightsDayRecordsState<T>();
}

class _InsightsDayRecordsState<T> extends State<InsightsDayRecords<T>> {
  late Future<List<T>> _records;

  @override
  void initState() {
    super.initState();
    _records = _read();
  }

  Future<List<T>> _read() => widget.read(context.read<InsightsService>());

  @override
  Widget build(BuildContext context) => FutureBuilder<List<T>>(
    future: _records,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const InsightsStatus();
      }
      if (snapshot.hasError) {
        return InsightsStatus(
          error: FailureMessages.message(
            snapshot.error!,
            operation: FailureOperation.load,
            subject: 'os registros do dia',
          ),
          onRetry: () => setState(() => _records = _read()),
        );
      }
      return widget.content(snapshot.requireData);
    },
  );
}

class InsightsOpenDay extends StatelessWidget {
  const InsightsOpenDay({
    required this.label,
    required this.onPressed,
    required this.accent,
    super.key,
  });
  final String label;
  final VoidCallback onPressed;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FilledButton.tonal(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Color.alphaBlend(
          accent.withValues(alpha: .14),
          theme.colorScheme.surfaceContainerLow,
        ),
        foregroundColor: theme.colorScheme.onSurface,
        minimumSize: const Size.fromHeight(56),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_today_outlined, color: accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ver detalhes do dia'),
                Text(label, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
