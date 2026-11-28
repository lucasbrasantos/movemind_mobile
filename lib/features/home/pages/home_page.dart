import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_images.dart';
import '../../../app/app_provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/metric_text.dart';
import '../../auth/providers/auth_store.dart';
import '../../meals/widgets/meal_home_summary.dart';
import '../../push/providers/push_store.dart';
import '../../push/providers/push_inbox_store.dart';
import '../../records/models/record_editor_outcome.dart';
import '../../records/models/quick_record_action.dart';
import '../../records/models/record_models.dart';
import '../../records/models/record_review_request.dart';
import '../../records/widgets/record_feedback.dart';
import '../providers/home_dashboard_store.dart';
import '../models/home_greeting.dart';
import '../widgets/home_latest_meal.dart';
import '../widgets/home_format.dart';
import '../widgets/home_habit_cards.dart';
import '../widgets/home_navigation.dart';
import '../widgets/home_quick_register.dart';
import '../widgets/home_agenda_shortcuts.dart';
import '../widgets/home_inspiration.dart';

class HomePage extends StatefulWidget {
  const HomePage({this.clock, this.onRegister, this.onInsights, super.key});
  final ValueChanged<QuickRecordAction>? onRegister;
  final VoidCallback? onInsights;
  final DateTime Function()? clock;
  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final _scrollController = ScrollController();
  HomeDashboardStore? _dashboard;
  bool _loadQueued = false, _opening = false;
  Timer? _greetingTimer;
  late DateTime _greetingTime;
  void _scheduleGreeting() {
    _greetingTimer?.cancel();
    _greetingTime = widget.clock?.call() ?? brasiliaNow();
    _greetingTimer = Timer(
      HomeGreeting.nextBoundary(_greetingTime).difference(_greetingTime),
      () {
        if (!mounted) return;
        setState(_scheduleGreeting);
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _scheduleGreeting();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dashboard = context.read<HomeDashboardStore>();
    _dashboard = dashboard;
    if (dashboard.initial && !_loadQueued) {
      _loadQueued = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadQueued = false;
        if (mounted && identical(_dashboard, dashboard) && dashboard.initial) {
          unawaited(dashboard.refresh());
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(_scheduleGreeting);
      unawaited(_dashboard!.refresh());
    }
  }

  void scrollToTop() {
    if (!_scrollController.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _scrollController.jumpTo(0);
    } else {
      unawaited(
        _scrollController.animateTo(
          0,
          duration: AppMotion.standard,
          curve: Curves.easeOut,
        ),
      );
    }
  }

  Future<void> _open(String route, {Object? arguments}) async {
    if (_opening) return;
    _opening = true;
    final token = context.read<AuthStore>().token;
    try {
      final result = await Navigator.pushNamed(
        context,
        route,
        arguments: arguments,
      );
      if (mounted &&
          context.read<AuthStore>().token == token &&
          result is RecordEditorOutcome) {
        showRecordFeedback(context, result);
      }
    } finally {
      _opening = false;
    }
  }

  void _register(QuickRecordAction action) {
    if (widget.onRegister case final callback?) {
      callback(action);
      return;
    }
    unawaited(
      _open(switch (action) {
        QuickRecordAction.water => AppRoutes.waterEditor,
        QuickRecordAction.sleep => AppRoutes.sleepEditor,
        QuickRecordAction.meal => AppRoutes.mealEntry,
        QuickRecordAction.reminders => AppRoutes.reminders,
        QuickRecordAction.medications => AppRoutes.medications,
      }),
    );
  }

  VoidCallback? _review(RecordHabit habit, DateTime? day) => day == null
      ? null
      : () => unawaited(
          _open(
            switch (habit) {
              RecordHabit.water => AppRoutes.waterRecords,
              RecordHabit.sleep => AppRoutes.sleepRecords,
              RecordHabit.meal => AppRoutes.mealRecords,
            },
            arguments: RecordReviewRequest(
              habit,
              day,
              byWakeDate: habit == RecordHabit.sleep,
            ),
          ),
        );
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    _greetingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<HomeDashboardStore>();
    final home = dashboard.home;
    final padding = MediaQuery.sizeOf(context).width < 380
        ? AppSpacing.lg
        : AppSpacing.xl;
    return BackdropGroup(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: dashboard.refresh,
          child: SingleChildScrollView(
            key: const Key('home.scroll'),
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    padding,
                    AppSpacing.sm,
                    padding,
                    AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _HomeHeader(dashboard: dashboard, time: _greetingTime),
                      const SizedBox(height: AppSpacing.xxl),
                      MealHomeSummary(
                        showRegister: false,
                        data: dashboard.nutrition,
                        loading: dashboard.mealLoading,
                        updating:
                            dashboard.updating ||
                            dashboard.meals.summaryUpdating,
                        error: dashboard.meals.summaryError,
                        onRetry: () => unawaited(dashboard.retryMeals()),
                        onRegister: () => _register(QuickRecordAction.meal),
                        onReview: _review(RecordHabit.meal, dashboard.date),
                        onDefineGoals: () => unawaited(
                          _open(
                            AppRoutes.goalsEditor,
                            arguments: 'alimentacao',
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final compact = homeHabitsFit(
                            context,
                            constraints.maxWidth,
                            dashboard.water,
                            dashboard.sleep,
                          );
                          final water = HomeWaterCard(
                            showRegister: false,
                            summary: dashboard.water,
                            date: dashboard.date,
                            loading: dashboard.waterLoading,
                            updating: dashboard.updating,
                            error: home.waterError,
                            compact: compact,
                            onRetry: () =>
                                unawaited(dashboard.refresh(force: true)),
                            onRegister: () =>
                                _register(QuickRecordAction.water),
                            onReview: _review(
                              RecordHabit.water,
                              dashboard.date,
                            ),
                          );
                          final sleep = HomeSleepCard(
                            byWakeDate: true,
                            showRegister: false,
                            summary: dashboard.sleep,
                            date: dashboard.date,
                            loading: dashboard.sleepLoading,
                            updating: dashboard.updating,
                            error: home.sleepError,
                            compact: compact,
                            onRetry: () => unawaited(dashboard.retrySleep()),
                            onRegister: () =>
                                _register(QuickRecordAction.sleep),
                            onReview: _review(
                              RecordHabit.sleep,
                              dashboard.date,
                            ),
                          );
                          return compact
                              ? Row(
                                  key: const Key('home.habits.row'),
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: water),
                                    const SizedBox(
                                      width: AppGoalMetrics.compactCardGap,
                                    ),
                                    Expanded(child: sleep),
                                  ],
                                )
                              : Column(
                                  key: const Key('home.habits.column'),
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    water,
                                    const SizedBox(height: AppSpacing.xl),
                                    sleep,
                                  ],
                                );
                        },
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      HomeQuickRegister(onRegister: _register),
                      if (widget.onInsights case final onInsights?) ...[
                        const SizedBox(height: AppSpacing.lg),
                        OutlinedButton.icon(
                          onPressed: onInsights,
                          icon: const Icon(Icons.insights_outlined),
                          label: const Text('Ver evolução'),
                        ),
                      ],
                      const HomeAgendaShortcuts(),
                      const SizedBox(height: AppSpacing.xxl),
                      const HomeInspiration(),
                      HomeLatestMeal(
                        dashboard: dashboard,
                        scrollController: _scrollController,
                        onOpen: (id) => unawaited(
                          _open(AppRoutes.mealDetail, arguments: id),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.dashboard, required this.time});
  final DateTime time;
  final HomeDashboardStore dashboard;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final app = context.watch<AppProvider>();
    final scheme = theme.colorScheme;
    final name =
        dashboard.home.user?.displayName ??
        context.watch<AuthStore>().user?.displayName;
    final day = dashboard.date;
    final unread = context.select(
      (PushInboxStore? inbox) => inbox?.unread ?? 0,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Image.asset(
                  AppImages.logoHorizontal(theme.brightness),
                  width: 148,
                  height: 40,
                  fit: BoxFit.contain,
                  semanticLabel: app.brandName,
                ),
              ),
            ),
            IconButton(
              tooltip: switch (unread) {
                0 => 'Notificações',
                1 => 'Notificações, 1 não lida',
                _ => 'Notificações, $unread não lidas',
              },
              onPressed: () {
                if (context.read<PushStore?>() == null) {
                  unawaited(showHomeUnavailable(context, 'Notificações'));
                  return;
                }
                unawaited(Navigator.pushNamed(context, AppRoutes.pushSettings));
              },
              icon: Badge.count(
                count: unread,
                maxCount: 9,
                isLabelVisible: unread > 0,
                backgroundColor: scheme.primary,
                textColor: scheme.onPrimary,
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        LayoutBuilder(
          builder: (context, constraints) {
            final welcome = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  HomeGreeting.text(time, name),
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Que tal cuidar de você hoje?',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            );
            final dateStyle = textTheme.bodySmall!.copyWith(
              color: scheme.onSurfaceVariant,
            );
            final dateWidth = day == null
                ? 0.0
                : [
                    MetricText.width(
                      context,
                      HomeFormat.weekday(day),
                      dateStyle,
                    ),
                    MetricText.width(context, HomeFormat.date(day), dateStyle),
                  ].reduce((a, b) => a > b ? a : b);
            final date = Column(
              key: const Key('home.date'),
              crossAxisAlignment: CrossAxisAlignment.end,
              children: day == null
                  ? [Text('Seus registros de hoje', style: dateStyle)]
                  : [
                      Text(HomeFormat.weekday(day), style: dateStyle),
                      const SizedBox(height: AppSpacing.xs),
                      Text(HomeFormat.date(day), style: dateStyle),
                    ],
            );
            if (constraints.maxWidth - dateWidth - AppSpacing.lg >= 190 &&
                MediaQuery.textScalerOf(context).scale(16) <= 20 &&
                day != null) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(child: welcome),
                  const SizedBox(width: AppSpacing.lg),
                  date,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                welcome,
                const SizedBox(height: AppSpacing.lg),
                date,
              ],
            );
          },
        ),
        if (dashboard.home.userError != null)
          TextButton(
            onPressed: () => unawaited(dashboard.refresh(force: true)),
            child: const Text('Atualizar identificação'),
          ),
      ],
    );
  }
}
