import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/tonal_card.dart';

class ProfileRefreshing extends StatelessWidget {
  const ProfileRefreshing({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Atualizando seu perfil…', style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.sm),
          if (MediaQuery.disableAnimationsOf(context))
            const Align(
              alignment: Alignment.centerLeft,
              child: Icon(Icons.hourglass_top_rounded),
            )
          else
            const LinearProgressIndicator(),
        ],
      ),
    );
  }
}

class ProfileLoading extends StatelessWidget {
  const ProfileLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      key: const Key('profile.loading'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProfileRefreshing(),
        const SizedBox(height: AppSpacing.xl),
        ExcludeSemantics(
          child: Column(
            children: [
              for (final height in [290.0, 96.0, 230.0]) ...[
                Container(
                  height: height,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class ProfileError extends StatelessWidget {
  const ProfileError({required this.message, required this.onRetry, super.key});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    return Semantics(
      liveRegion: true,
      child: TonalCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Não foi possível atualizar seu perfil',
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(message, style: textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              key: const Key('profile.retry'),
              onPressed: onRetry,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileUpdateWarning extends StatelessWidget {
  const ProfileUpdateWarning({
    required this.message,
    required this.onRetry,
    this.retryKey = const Key('profile.refresh.saved'),
    this.updating = false,
    super.key,
  });

  final String message;
  final VoidCallback? onRetry;
  final Key retryKey;
  final bool updating;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: TonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            key: retryKey,
            onPressed: onRetry,
            child: Text(updating ? 'Atualizando…' : 'Atualizar dados'),
          ),
        ],
      ),
    ),
  );
}
