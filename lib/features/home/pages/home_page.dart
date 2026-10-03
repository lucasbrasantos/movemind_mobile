import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_images.dart';
import '../../../app/app_provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/config/app_config.dart';
import '../../auth/providers/auth_store.dart';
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
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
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
    return _store!.refresh();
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

  void _scrollToTop() {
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
    final data = store.data;
    final loading = store.status == HomeStatus.initial || store.isLoading;
    return Scaffold(
      bottomNavigationBar: HomeNavigation(
        onHome: _scrollToTop,
        onUnavailable: _unavailable,
      ),
      body: SafeArea(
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
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.md,
                    AppSpacing.xl,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _HomeHeader(
                        data: data,
                        loading: loading,
                        onUnavailable: _unavailable,
                        onRefresh: () => unawaited(_refresh()),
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
  const _HomeHeader({
    required this.data,
    required this.loading,
    required this.onUnavailable,
    required this.onRefresh,
  });
  final HomeData? data;
  final bool loading;
  final ValueChanged<String> onUnavailable;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final app = context.watch<AppProvider>();
    final auth = context.watch<AuthStore>();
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
              tooltip: 'Notificações (em breve)',
              onPressed: () => onUnavailable('Notificações'),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
            IconButton(
              key: const Key('home.refresh'),
              tooltip: 'Atualizar resumo',
              onPressed: loading ? null : onRefresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
            IconButton(
              tooltip: 'Sair',
              onPressed: auth.logout,
              icon: const Icon(Icons.logout_rounded),
            ),
            if (AppConfig.debugScreensEnabled)
              IconButton(
                tooltip: 'Visualizar tela de teste',
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.debugPreview),
                icon: const Icon(Icons.visibility_outlined),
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
