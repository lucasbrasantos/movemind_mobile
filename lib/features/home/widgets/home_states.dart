import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import 'home_content.dart';

class HomeLoading extends StatelessWidget {
  const HomeLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Atualizando seu dia',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Atualizando seu dia…', style: textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.md),
          if (reduceMotion)
            const Align(
              alignment: Alignment.centerLeft,
              child: Icon(Icons.hourglass_top_rounded),
            )
          else
            const LinearProgressIndicator(),
          const SizedBox(height: AppSpacing.xl),
          const ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Skeleton(height: 330, radius: AppRadii.hero),
                SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(child: _Skeleton(height: 190)),
                    SizedBox(width: AppSpacing.lg),
                    Expanded(child: _Skeleton(height: 190)),
                  ],
                ),
                SizedBox(height: AppSpacing.xl),
                _Skeleton(height: 200),
                SizedBox(height: AppSpacing.xl),
                _Skeleton(height: 300),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HomeHeaderSkeleton extends StatelessWidget {
  const HomeHeaderSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 200,
          child: _Skeleton(height: 20, radius: AppSpacing.sm),
        ),
        SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: 160,
          child: _Skeleton(height: 16, radius: AppSpacing.sm),
        ),
      ],
    ),
  );
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.height, this.radius = AppRadii.card});
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: scheme.outlineVariant),
      ),
    );
  }
}

class HomeErrorBanner extends StatelessWidget {
  const HomeErrorBanner({
    required this.message,
    required this.onRetry,
    required this.onDismiss,
    super.key,
  });
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return Semantics(
      liveRegion: true,
      child: HomeCard(
        color: scheme.surfaceContainer,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    'Não foi possível atualizar seu dia',
                    style: textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Dispensar aviso',
                  onPressed: onDismiss,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(message, style: textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              key: const Key('home.retry'),
              onPressed: onRetry,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeUnavailableSummary extends StatelessWidget {
  const HomeUnavailableSummary({required this.onRetry, super.key});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return HomeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Icon(
              Icons.cloud_off_outlined,
              size: 32,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Dados temporariamente indisponíveis',
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Atualize para consultar seus resumos de hoje.'),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton(
            key: const Key('home.retry.fallback'),
            onPressed: onRetry,
            child: const Text('Atualizar resumo'),
          ),
        ],
      ),
    );
  }
}
