import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_images.dart';
import '../../../app/app_provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../auth/providers/auth_store.dart';
import '../../meals/widgets/meal_home_summary.dart';
import '../../records/models/record_editor_outcome.dart';
import '../../records/models/record_models.dart';
import '../../records/models/record_review_request.dart';
import '../../records/widgets/record_feedback.dart';
import '../providers/home_dashboard_store.dart';
import '../widgets/home_format.dart';
import '../widgets/home_habit_cards.dart';
import '../widgets/home_navigation.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final _scrollController = ScrollController();
  HomeDashboardStore? _dashboard;
  bool _loadQueued = false, _opening = false;
  @override
  void initState() {
    super.initState();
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

  VoidCallback? _review(RecordHabit habit, DateTime? day) => day == null
      ? null
      : () => unawaited(
          _open(
            AppRoutes.recordsReview,
            arguments: RecordReviewRequest(habit, day),
          ),
        );
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<HomeDashboardStore>();
    final home = dashboard.home;
    final padding = MediaQuery.sizeOf(context).width < 380
        ? AppSpacing.lg
        : AppSpacing.xl;
    return SafeArea(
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
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HomeHeader(dashboard: dashboard),
                    const SizedBox(height: AppSpacing.xl),
                    HomeWaterCard(
                      summary: dashboard.water,
                      date: dashboard.date,
                      loading: dashboard.waterLoading,
                      updating: dashboard.updating,
                      error: home.waterError,
                      onRetry: () => unawaited(dashboard.refresh(force: true)),
                      onRegister: () => unawaited(_open(AppRoutes.waterEditor)),
                      onReview: _review(RecordHabit.water, dashboard.date),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    HomeSleepCard(
                      summary: dashboard.sleep,
                      date: dashboard.date,
                      loading: dashboard.sleepLoading,
                      updating: dashboard.updating,
                      error: home.sleepError,
                      onRetry: () => unawaited(dashboard.retrySleep()),
                      onRegister: () => unawaited(_open(AppRoutes.sleepEditor)),
                      onReview: _review(RecordHabit.sleep, dashboard.date),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    MealHomeSummary(
                      data: dashboard.nutrition,
                      loading: dashboard.mealLoading,
                      updating:
                          dashboard.updating || dashboard.meals.summaryUpdating,
                      error: dashboard.meals.summaryError,
                      onRetry: () => unawaited(dashboard.retryMeals()),
                      onRegister: () => unawaited(_open(AppRoutes.mealEntry)),
                      onReview: _review(RecordHabit.meal, dashboard.date),
                    ),
                  ],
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
  const _HomeHeader({required this.dashboard});
  final HomeDashboardStore dashboard;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final app = context.watch<AppProvider>();
    final name = dashboard.home.user?.displayName.trim();
    final day = dashboard.date;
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
              tooltip: 'Notificações',
              onPressed: () =>
                  unawaited(showHomeUnavailable(context, 'Notificações')),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          name == null || name.isEmpty
              ? 'Seu dia, no seu ritmo'
              : 'Olá, ${name.split(RegExp(r'\s+')).first}',
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          day == null ? 'Seus registros de hoje' : HomeFormat.today(day),
          style: textTheme.bodyMedium,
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
