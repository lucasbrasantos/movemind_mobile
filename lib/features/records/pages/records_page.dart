import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/tonal_card.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../auth/providers/auth_store.dart';
import '../../sleep/models/sleep_record.dart';
import '../../water/models/water_record.dart';
import '../../meals/models/nutrition_models.dart';
import '../../meals/providers/meal_store.dart';
import '../../meals/widgets/nutrition_widgets.dart';
import '../models/record_editor_outcome.dart';
import '../models/record_models.dart';
import '../models/record_review_request.dart';
import '../providers/records_store.dart';
import '../widgets/record_date_time_field.dart';
import '../widgets/record_feedback.dart';

enum _RecordFilter { today, week, month, custom }

class RecordsPage extends StatefulWidget {
  const RecordsPage({
    this.initialHabit = RecordHabit.water,
    this.reviewDate,
    super.key,
  });
  final RecordHabit initialHabit;
  final DateTime? reviewDate;
  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  late RecordHabit _habit;
  final _scrolls = {
    for (final habit in RecordHabit.values) habit: ScrollController(),
  };
  bool _selectingRange = false;
  @override
  void initState() {
    super.initState();
    _habit = widget.initialHabit;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = context.read<RecordsStore>();
      if (widget.reviewDate != null) {
        store.setRange(
          _habit,
          RecordRange(widget.reviewDate!, widget.reviewDate!),
        );
      } else {
        store.ensureLoaded(_habit);
      }
    });
  }

  _RecordFilter _filter(RecordsStore store) {
    final range = store.feed(_habit).range;
    if (range.end == store.today) {
      final days = range.end.difference(range.start).inDays + 1;
      if (days == 1) return _RecordFilter.today;
      if (days == 7) return _RecordFilter.week;
      if (days == 30) return _RecordFilter.month;
    }
    return _RecordFilter.custom;
  }

  Future<void> _selectFilter(_RecordFilter value) async {
    final store = context.read<RecordsStore>();
    RecordRange? range;
    if (value == _RecordFilter.custom) {
      if (_selectingRange) return;
      _selectingRange = true;
      final selected = await showDateRangePicker(
        context: context,
        firstDate: DateTime(1),
        lastDate: recordDay(brasiliaNow()),
        initialDateRange: DateTimeRange(
          start: store.feed(_habit).range.start,
          end: store.feed(_habit).range.end,
        ),
        helpText: 'Consultar registros',
        saveText: 'Aplicar',
      );
      _selectingRange = false;
      if (!mounted || selected == null) return;
      range = RecordRange(selected.start, selected.end);
    } else {
      range = RecordRange.days(store.today, switch (value) {
        _RecordFilter.today => 1,
        _RecordFilter.week => 7,
        _ => 30,
      });
    }
    if (_scrolls[_habit]!.hasClients) _scrolls[_habit]!.jumpTo(0);
    await store.setRange(_habit, range);
  }

  void _selectHabit(RecordHabit habit) {
    if (_habit == habit) return;
    setState(() => _habit = habit);
    context.read<RecordsStore>().ensureLoaded(habit);
  }

  Future<void> _edit(HabitRecord record) async {
    if (record is MealNutrition) {
      final meals = context.read<MealStore>();
      await meals.restore();
      if (meals.hasDraft && mounted) {
        if (!await confirmMealAction(
          context,
          'Há um rascunho em andamento',
          'Descartar para editar esta refeição?',
        )) {
          return;
        }
        await meals.discard();
      }
      if (meals.hasDraft) return;
      if (await meals.beginEdit(record) && mounted) {
        await Navigator.pushNamed(context, AppRoutes.mealReview);
      }
      return;
    }
    final result = await Navigator.pushNamed(
      context,
      record.habit == RecordHabit.water
          ? AppRoutes.waterEditor
          : AppRoutes.sleepEditor,
      arguments: record,
    );
    if (mounted && result is RecordEditorOutcome) {
      showRecordFeedback(context, result);
    }
  }

  Future<void> _delete(HabitRecord record) async {
    final store = context.read<RecordsStore>();
    final auth = context.read<AuthStore>();
    final token = auth.token;
    bool current() => mounted && auth.isAuthenticated && auth.token == token;
    if (store.isBusy(record.habit, record.id)) return;
    final description = record is WaterRecord
        ? '${record.volumeMl} mL em ${recordDateLabel(record.dateTime)} às ${recordHourLabel(record.dateTime)}'
        : '${recordDateLabel(record.dateTime)} às ${recordHourLabel(record.dateTime)}';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir registro?'),
        content: Text('Excluir o registro de $description?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (!current() || confirm != true) return;
    if (!mounted) return;
    if (record is MealNutrition) {
      final meals = context.read<MealStore>();
      await meals.restore();
      final removed = await meals.deleteMeal(record);
      if (mounted && current()) {
        AppFeedback.show(
          context,
          removed
              ? 'Refeição excluída.'
              : meals.error ??
                    'Consulte a operação pendente em Registrar → Refeição.',
          kind: removed ? AppFeedbackKind.success : AppFeedbackKind.error,
          isCurrent: current,
        );
      }
      return;
    }
    final result = await store.delete(record);
    if (!mounted || !current()) return;
    AppFeedback.show(
      context,
      result.confirmed
          ? result.refreshPending
                ? 'Registro excluído. Atualização pendente.'
                : 'Registro excluído.'
          : result.error ?? 'Não foi possível excluir o registro.',
      kind: !result.confirmed
          ? AppFeedbackKind.error
          : result.refreshPending
          ? AppFeedbackKind.warning
          : AppFeedbackKind.success,
      isCurrent: current,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppFeatureColors>()!;
    final accent = switch (_habit) {
      RecordHabit.water => colors.water,
      RecordHabit.sleep => colors.sleep,
      RecordHabit.meal => colors.editorial,
    };
    final store = context.watch<RecordsStore>();
    final feed = store.feed(_habit);
    final entries = <Widget>[];
    DateTime? previousDay;
    for (final record in feed.items) {
      final day = recordDay(record.dateTime);
      if (day != previousDay) {
        entries.add(
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.xl,
              bottom: AppSpacing.md,
            ),
            child: Text(
              recordDateLabel(day),
              style: theme.textTheme.titleMedium,
            ),
          ),
        );
        previousDay = day;
      }
      entries.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: TonalCard(
            accent: accent,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TonalIcon(
                  icon: switch (record.habit) {
                    RecordHabit.water => Icons.water_drop_rounded,
                    RecordHabit.sleep => Icons.bedtime_rounded,
                    RecordHabit.meal => Icons.restaurant_outlined,
                  },
                  color: accent,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record is MealNutrition
                            ? record.description
                            : record is WaterRecord
                            ? '${record.volumeMl} mL'
                            : recordDurationLabel(
                                (record as SleepRecord).durationMinutes,
                              ),
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      if (record is MealNutrition) ...[
                        Text(
                          '${record.total('ENERGIA_KCAL')?.display ?? '— kcal'}${record.complete ? '' : ' · Parcial'}',
                        ),
                        TextButton(
                          onPressed: () => Navigator.pushNamed(
                            context,
                            AppRoutes.mealDetail,
                            arguments: record.id,
                          ),
                          child: const Text('Ver refeição'),
                        ),
                      ],
                      if (record is SleepRecord) ...[
                        Text(
                          'Dormiu: ${recordDateLabel(record.start)} · ${recordHourLabel(record.start)}',
                          style: theme.textTheme.bodyMedium,
                        ),
                        Text(
                          'Acordou: ${recordDateLabel(record.end)} · ${recordHourLabel(record.end)}',
                          style: theme.textTheme.bodyMedium,
                        ),
                        if (record.quality != null)
                          Text(
                            sleepQualityLabels[record.quality! - 1],
                            style: theme.textTheme.bodyMedium,
                          ),
                      ] else
                        Text(
                          recordHourLabel(record.dateTime),
                          style: theme.textTheme.bodyMedium,
                        ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  key: ValueKey(
                    'records.menu.${record.habit.name}.${record.id}',
                  ),
                  tooltip: 'Ações do registro',
                  enabled: !store.isBusy(record.habit, record.id),
                  constraints: const BoxConstraints(
                    minWidth: minimumTouchTarget,
                  ),
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (value) {
                    if (value == 'edit') {
                      _edit(record);
                    } else {
                      _delete(record);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Editar')),
                    PopupMenuItem(value: 'delete', child: Text('Excluir')),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }
    return SafeArea(
      top: widget.reviewDate == null,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: RefreshIndicator(
            onRefresh: () async {
              await store.refresh(_habit, force: true);
            },
            child: CustomScrollView(
              key: ValueKey('records.scroll.${_habit.name}'),
              controller: _scrolls[_habit],
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  sliver: SliverList.list(
                    children: [
                      if (widget.reviewDate == null)
                        Text(
                          'Registros',
                          style: theme.textTheme.headlineMedium,
                        ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Consulte e ajuste seus registros.',
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final habit in RecordHabit.values)
                            ChoiceChip(
                              key: ValueKey('records.habit.${habit.name}'),
                              selected: _habit == habit,
                              showCheckmark: false,
                              avatar: Icon(
                                switch (habit) {
                                  RecordHabit.water => Icons.water_drop_rounded,
                                  RecordHabit.sleep => Icons.bedtime_rounded,
                                  RecordHabit.meal => Icons.restaurant_outlined,
                                },
                                color: switch (habit) {
                                  RecordHabit.water => colors.water,
                                  RecordHabit.sleep => colors.sleep,
                                  RecordHabit.meal => colors.editorial,
                                },
                              ),
                              label: Text(switch (habit) {
                                RecordHabit.water => 'Água',
                                RecordHabit.sleep => 'Sono',
                                RecordHabit.meal => 'Refeições',
                              }),
                              onSelected: (_) => _selectHabit(habit),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final filter in _RecordFilter.values)
                            ChoiceChip(
                              key: ValueKey('records.filter.${filter.name}'),
                              selected: _filter(store) == filter,
                              label: Text(switch (filter) {
                                _RecordFilter.today => 'Hoje',
                                _RecordFilter.week => '7 dias',
                                _RecordFilter.month => '30 dias',
                                _RecordFilter.custom => 'Personalizado',
                              }),
                              onSelected: (_) => _selectFilter(filter),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        '${recordDateLabel(feed.range.start)} – ${recordDateLabel(feed.range.end)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      if (feed.status == RecordsStatus.ready && !feed.dirty)
                        Text(
                          '${feed.totalItems} ${feed.totalItems == 1 ? 'registro' : 'registros'}',
                          style: theme.textTheme.bodySmall,
                        ),
                      if (store.refreshWarning != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            store.refreshWarning!,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () => store.retryUpdates(),
                          child: const Text('Atualizar dados'),
                        ),
                      ],
                      if (feed.status == RecordsStatus.loading ||
                          feed.loadingMore)
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Semantics(
                            liveRegion: true,
                            label: 'Carregando registros',
                            child: Center(
                              child: MediaQuery.disableAnimationsOf(context)
                                  ? const Icon(Icons.hourglass_top_rounded)
                                  : const CircularProgressIndicator(),
                            ),
                          ),
                        ),
                      if (feed.error != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          feed.error!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.error,
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () =>
                              feed.hasMore &&
                                  feed.items.isNotEmpty &&
                                  !feed.dirty
                              ? store.loadMore(_habit)
                              : store.refresh(_habit, force: true),
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                      if (feed.status == RecordsStatus.ready &&
                          feed.items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xxl,
                          ),
                          child: TonalCard(
                            accent: accent,
                            child: Column(
                              children: [
                                TonalIcon(
                                  icon: Icons.history_rounded,
                                  color: accent,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  'Nenhum registro neste período.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Escolha outro período ou use Registrar para começar.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ...entries,
                      if (feed.hasMore &&
                          !feed.loadingMore &&
                          feed.status != RecordsStatus.loading)
                        OutlinedButton(
                          onPressed: () => store.loadMore(_habit),
                          child: const Text('Carregar mais'),
                        ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in _scrolls.values) {
      controller.dispose();
    }
    super.dispose();
  }
}

class RecordsReviewPage extends StatelessWidget {
  const RecordsReviewPage({required this.request, super.key});
  final RecordReviewRequest request;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight:
            MediaQuery.textScalerOf(
                  context,
                ).scale(theme.textTheme.titleLarge!.fontSize!) *
                2 +
            AppSpacing.md,
        title: const Text('Consultar registros'),
        leading: IconButton(
          tooltip: 'Voltar',
          style: IconButton.styleFrom(
            minimumSize: const Size.square(minimumTouchTarget),
          ),
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: RecordsPage(initialHabit: request.habit, reviewDate: request.date),
    );
  }
}
