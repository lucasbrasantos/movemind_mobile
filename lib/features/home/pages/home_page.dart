import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_images.dart';
import '../../../app/app_provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../meals/providers/meal_store.dart';
import '../../meals/widgets/meal_home_summary.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/home_models.dart';
import '../providers/home_store.dart';
import '../widgets/home_content.dart';
import '../widgets/home_format.dart';
import '../widgets/home_navigation.dart';
import '../widgets/home_states.dart';
import '../widgets/home_summary.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final _scrollController = ScrollController();
  final _summaryKey = GlobalKey();
  final _habitKeys = {for (final habit in HomeHabit.values) habit: GlobalKey()};
  HomeStore? _store;
  bool _loadQueued = false;
  bool _errorDismissed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = context.read<HomeStore>();
    _store = store;
    if (store.status == HomeStatus.initial && !_loadQueued) {
      _loadQueued = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadQueued = false;
        if (mounted &&
            identical(_store, store) &&
            store.status == HomeStatus.initial) {
          unawaited(_refresh());
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) unawaited(_refresh());
  }

  Future<void> _refresh() {
    if (!mounted) return Future.value();
    if (_errorDismissed) setState(() => _errorDismissed = false);
    return Future.wait([
      _store!.refresh(),
      if (context.read<MealStore?>() case final meals?) meals.loadSummary(),
    ]).then((_) {});
  }

  void _scrollTo(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    unawaited(
      Scrollable.ensureVisible(
        target,
        alignment: 0.05,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppMotion.standard,
        curve: Curves.easeOut,
      ),
    );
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

  void _unavailable(String feature) =>
      unawaited(showHomeUnavailable(context, feature));

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HomeStore>();
    final horizontalPadding = MediaQuery.sizeOf(context).width < 380
        ? AppSpacing.lg
        : AppSpacing.xl;
    final data = store.data;
    final loading = store.status == HomeStatus.initial || store.isLoading;
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _refresh,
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
                  horizontalPadding,
                  AppSpacing.md,
                  horizontalPadding,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HomeHeader(
                      data: data,
                      loading: loading,
                      onUnavailable: _unavailable,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (loading)
                      const HomeLoading(key: Key('home.loading'))
                    else if (store.status == HomeStatus.error) ...[
                      if (!_errorDismissed) ...[
                        HomeErrorBanner(
                          message: store.errorMessage!,
                          onRetry: () => unawaited(_refresh()),
                          onDismiss: () =>
                              setState(() => _errorDismissed = true),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                      ],
                      HomeUnavailableSummary(
                        onRetry: () => unawaited(_refresh()),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      HomeInsightCard(
                        onUnavailable: () => _unavailable('Insights'),
                      ),
                    ] else if (data != null) ...[
                      HomeHero(
                        empty: !data.hasRecords,
                        onSummary: () => _scrollTo(_summaryKey),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      HomeQuickCards(
                        data: data,
                        onMeal: () =>
                            Navigator.pushNamed(context, AppRoutes.mealEntry),
                        onHabit: (habit) => _scrollTo(_habitKeys[habit]!),
                        onUnavailable: _unavailable,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      HomeContextCard(
                        habit: data.priorities.visibleHabits.first,
                        onSummary: () => _scrollTo(
                          _habitKeys[data.priorities.visibleHabits.first]!,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      HomeSummary(
                        key: _summaryKey,
                        data: data,
                        habitKeys: _habitKeys,
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      HomeInsightCard(
                        onUnavailable: () => _unavailable('Insights'),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    const MealHomeSummary(),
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
  const _HomeHeader({
    required this.data,
    required this.loading,
    required this.onUnavailable,
  });
  final HomeData? data;
  final bool loading;
  final ValueChanged<String> onUnavailable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final app = context.watch<AppProvider>();
    final name = data?.user.displayName.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Image.asset(
                  AppImages.logoHorizontal(theme.brightness),
                  width: 176,
                  height: 48,
                  fit: BoxFit.contain,
                  semanticLabel: app.brandName,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Notificações',
              onPressed: () => onUnavailable('Notificações'),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (loading)
          const HomeHeaderSkeleton()
        else if (data != null) ...[
          Text(
            name == null || name.isEmpty
                ? 'Seu dia, no seu ritmo'
                : 'Olá, ${name.split(RegExp(r'\s+')).first}',
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(HomeFormat.today(data!.date), style: textTheme.bodyMedium),
        ] else
          Text('Seu dia, no seu ritmo', style: textTheme.titleMedium),
      ],
    );
  }
}
