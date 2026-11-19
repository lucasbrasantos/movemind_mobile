import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_tokens.dart';
import '../providers/nutrition_goals_store.dart';
import '../providers/profile_store.dart';
import '../widgets/profile_content.dart';
import '../widgets/profile_states.dart';

/// Conteúdo do destino Perfil. A estrutura de navegação pertence ao AppShell.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    required this.onHealth,
    required this.onPriorities,
    required this.onGoals,
    required this.onSettings,
    super.key,
  });

  final VoidCallback onHealth;
  final VoidCallback onPriorities;
  final ValueChanged<String?> onGoals;
  final VoidCallback onSettings;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _scrollController = ScrollController();
  ProfileStore? _store;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = context.read<ProfileStore>();
    if (identical(_store, store)) return;
    _store = store;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(_store, store)) {
        unawaited(store.ensureLoaded());
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final store = context.watch<ProfileStore>();
    final nutrition = context.watch<NutritionGoalsStore?>();
    final data = store.data;
    final horizontalPadding = MediaQuery.sizeOf(context).width < 380
        ? AppSpacing.lg
        : AppSpacing.xl;
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: store.refresh,
        child: SingleChildScrollView(
          key: const Key('profile.scroll'),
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
                  AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              'Perfil',
                              style: textTheme.headlineMedium,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('profile.settings'),
                          tooltip: 'Configurações',
                          onPressed: widget.onSettings,
                          icon: const Icon(Icons.settings_outlined),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (nutrition != null &&
                        nutrition.refreshWarning != null) ...[
                      ProfileUpdateWarning(
                        key: const Key('profile.nutrition.pending'),
                        retryKey: const Key('profile.nutrition.refresh.saved'),
                        message: [
                          nutrition.refreshWarning!,
                          if (nutrition.error != null) nutrition.error!,
                        ].join(' '),
                        updating:
                            nutrition.loading ||
                            nutrition.saving ||
                            nutrition.updating,
                        onRetry:
                            nutrition.loading ||
                                nutrition.saving ||
                                nutrition.updating
                            ? null
                            : () => unawaited(nutrition.retryUpdates()),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    if (data == null)
                      store.errorMessage == null
                          ? const ProfileLoading()
                          : ProfileError(
                              message: store.errorMessage!,
                              onRetry: () => unawaited(store.refresh()),
                            )
                    else ...[
                      if (store.isLoading) ...[
                        const ProfileRefreshing(),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      if (store.errorMessage != null) ...[
                        ProfileError(
                          message: store.errorMessage!,
                          onRetry: () => unawaited(store.refresh()),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      if (store.refreshWarning != null) ...[
                        ProfileUpdateWarning(
                          message: store.refreshWarning!,
                          onRetry: () => unawaited(store.refresh()),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      ProfileIdentity(
                        user: data.user,
                        onHealth: widget.onHealth,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ProfileHealthStatus(
                        exists: data.health != null,
                        onHealth: widget.onHealth,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      ProfileGoalsOverview(
                        goals: data.goals,
                        onGoals: widget.onGoals,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      const ProfileEditorial(),
                      const SizedBox(height: AppSpacing.xl),
                      ProfileAdjustments(
                        onHealth: widget.onHealth,
                        onPriorities: widget.onPriorities,
                        onGoals: () => widget.onGoals(null),
                        onSettings: widget.onSettings,
                      ),
                    ],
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
