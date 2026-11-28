import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/tonal_card.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../auth/providers/auth_store.dart';
import '../../sleep/models/sleep_record.dart';
import '../../sleep/widgets/sleep_history_entry.dart';
import '../../water/models/water_record.dart';
import '../../water/widgets/water_history_entry.dart';
import '../../meals/models/nutrition_models.dart';
import '../../meals/providers/meal_store.dart';
import '../../meals/widgets/nutrition_widgets.dart';
import '../../meals/widgets/meal_history_entry.dart';
import '../models/record_editor_outcome.dart';
import '../models/record_models.dart';
import '../models/record_review_request.dart';
import '../providers/records_store.dart';
import '../widgets/record_date_time_field.dart';
import '../widgets/record_feedback.dart';
import '../widgets/module_day_summary.dart';

enum _RecordFilter { today, week, month, custom }

class RecordsPage extends StatefulWidget {
  const RecordsPage({
    this.initialHabit = RecordHabit.water,
    this.review,
    super.key,
  });
  final RecordHabit initialHabit;
  final RecordReviewRequest? review;
  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> with WidgetsBindingObserver {
  late RecordHabit _habit;
  late RecordsStore _store;
  late RecordsFeed _view;
  late ScrollController _scroll;
  bool _initialized = false;
  bool _selectingRange = false;
  @override
  void initState() {
    super.initState();
    _habit = widget.initialHabit;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _store = context.read<RecordsStore>();
    final review = widget.review;
    _view = review == null
        ? _store.feed(_habit)
        : _store.openReview(_habit, review.date, byWakeDate: review.byWakeDate);
    _scroll = ScrollController(initialScrollOffset: _view.scrollOffset)
      ..addListener(_rememberScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load();
    });
  }

  void _rememberScroll() => _view.scrollOffset = _scroll.offset;

  Future<void> _load({bool force = false}) async {
    // ensureLoaded rolls a remembered relative period before starting the reads.
    final list = _store.ensureLoaded(_habit, view: _view, force: force);
    await Future.wait([
      list,
      _store.loadDaySummary(_habit, view: _view, force: force),
    ]);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) _load(force: true);
  }

  _RecordFilter _filter(RecordsStore store) {
    final range = _view.range;
    if (range.end == store.today && _view.rollingDays != null) {
      final days = _view.rollingDays;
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
          start: _view.range.start,
          end: _view.range.end,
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
    if (_scroll.hasClients) _scroll.jumpTo(0);
    final list = store.setRange(
      _habit,
      range,
      view: _view,
      rollingDays: switch (value) {
        _RecordFilter.today => 1,
        _RecordFilter.week => 7,
        _RecordFilter.month => 30,
        _RecordFilter.custom => null,
      },
    );
    await Future.wait([list, store.loadDaySummary(_habit, view: _view)]);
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
      RecordHabit.meal => colors.meal,
    };
    final store = context.watch<RecordsStore>();
    final feed = _view;
    final entries = <Widget>[];
    DateTime? previousDay;
    for (final record in feed.items) {
      final day = recordDay(feed.dateTimeFor(record));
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
      final actions = PopupMenuButton<String>(
        key: ValueKey('records.menu.${record.habit.name}.${record.id}'),
        tooltip: 'Ações do registro',
        enabled: !store.isBusy(record.habit, record.id),
        constraints: const BoxConstraints(minWidth: minimumTouchTarget),
        icon: const Icon(Icons.more_vert_rounded),
        onSelected: (value) =>
            value == 'edit' ? _edit(record) : _delete(record),
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'edit', child: Text('Editar')),
          PopupMenuItem(value: 'delete', child: Text('Excluir')),
        ],
      );
      entries.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: switch (record) {
            WaterRecord() => WaterHistoryEntry(
              record: record,
              actions: actions,
              onEdit: () => _edit(record),
            ),
            SleepRecord() => SleepHistoryEntry(
              record: record,
              actions: actions,
              onEdit: () => _edit(record),
            ),
            MealNutrition() => MealHistoryEntry(
              meal: record,
              actions: actions,
              scrollController: _scroll,
              onOpen: () => Navigator.pushNamed(
                context,
                AppRoutes.mealDetail,
                arguments: record.id,
              ),
            ),
            _ => const SizedBox.shrink(),
          },
        ),
      );
    }
    return BackdropGroup(
      child: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: RefreshIndicator(
              onRefresh: () => _load(force: true),
              child: CustomScrollView(
                key: ValueKey('records.scroll.${_habit.name}'),
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    sliver: SliverList.list(
                      children: [
                        Text(
                          'Consulte e ajuste seus registros.',
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: AppSpacing.xl),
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
                        if (feed.byWakeDate)
                          Text(
                            'Datas pelo despertar',
                            style: theme.textTheme.bodySmall,
                          ),
                        if (feed.range.start == feed.range.end) ...[
                          const SizedBox(height: AppSpacing.xl),
                          ModuleDaySummary(
                            habit: _habit,
                            feed: feed,
                            onRetry: () => store.loadDaySummary(
                              _habit,
                              view: feed,
                              force: true,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xl),
                        Text('Histórico', style: theme.textTheme.titleLarge),
                        const SizedBox(height: AppSpacing.sm),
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
                                ? store.loadMore(_habit, view: feed)
                                : store.refresh(
                                    _habit,
                                    force: true,
                                    view: feed,
                                  ),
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
                            onPressed: () => store.loadMore(_habit, view: feed),
                            child: const Text('Carregar mais'),
                          ),
                        const SizedBox(height: 96),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_initialized) {
      _scroll.removeListener(_rememberScroll);
      _scroll.dispose();
      if (widget.review != null) _store.closeReview(_habit, _view);
    }
    super.dispose();
  }
}

/// A focused module route has no main navigation bar. Its history state remains
/// owned by RecordsStore; a Home entry receives a separate day-scoped feed.
class RecordsModulePage extends StatefulWidget {
  const RecordsModulePage({required this.habit, this.review, super.key});
  final RecordHabit habit;
  final RecordReviewRequest? review;

  @override
  State<RecordsModulePage> createState() => _RecordsModulePageState();
}

class _RecordsModulePageState extends State<RecordsModulePage> {
  bool _opening = false;
  RecordHabit get habit => widget.habit;

  Future<void> _register(BuildContext context) async {
    if (_opening) return;
    final token = context.read<AuthStore>().token;
    setState(() => _opening = true);
    try {
      final result = await Navigator.pushNamed(context, switch (habit) {
        RecordHabit.water => AppRoutes.waterEditor,
        RecordHabit.sleep => AppRoutes.sleepEditor,
        RecordHabit.meal => AppRoutes.mealEntry,
      });
      if (context.mounted &&
          context.read<AuthStore>().token == token &&
          result is RecordEditorOutcome) {
        showRecordFeedback(context, result);
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppFeatureColors>()!;
    final accent = switch (habit) {
      RecordHabit.water => colors.water,
      RecordHabit.sleep => colors.sleep,
      RecordHabit.meal => colors.meal,
    };
    final name = switch (habit) {
      RecordHabit.water => 'Água',
      RecordHabit.sleep => 'Sono',
      RecordHabit.meal => 'Alimentação',
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        toolbarHeight:
            MediaQuery.textScalerOf(
                  context,
                ).scale(theme.textTheme.titleLarge!.fontSize!) *
                2 +
            AppSpacing.md,
        leading: IconButton(
          tooltip: 'Voltar',
          style: IconButton.styleFrom(
            minimumSize: const Size.square(minimumTouchTarget),
          ),
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: RecordsPage(initialHabit: habit, review: widget.review),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('module.register'),
        backgroundColor: accent,
        foregroundColor: theme.colorScheme.surface,
        tooltip: 'Registrar ${name.toLowerCase()}',
        onPressed: _opening ? null : () => _register(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Registrar'),
      ),
    );
  }
}

class RecordsReviewPage extends StatelessWidget {
  const RecordsReviewPage({required this.request, super.key});
  final RecordReviewRequest request;
  @override
  Widget build(BuildContext context) =>
      RecordsModulePage(habit: request.habit, review: request);
}
