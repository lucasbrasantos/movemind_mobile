import 'package:flutter/material.dart';
import '../../../app/app_images.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';

/// A ação permanece fora da rolagem; o conteúdo se adapta à altura real.
class OnboardingWelcome extends StatelessWidget {
  const OnboardingWelcome({super.key, required this.onBegin});
  final VoidCallback? onBegin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppFeatureColors>()!;
    final scheme = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 600;
        final imageHeight = (constraints.maxHeight * .15).clamp(60.0, 148.0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                key: const Key('onboarding.welcome.scroll'),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.hero),
                      child: SizedBox(
                        height: imageHeight,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              AppImages.loginHero,
                              fit: BoxFit.cover,
                              alignment: const Alignment(0, -.2),
                              excludeFromSemantics: true,
                              cacheWidth: 900,
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    colors.water.withValues(alpha: .12),
                                    colors.sleep.withValues(alpha: .14),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? AppSpacing.md : AppSpacing.xl),
                    Text(
                      'Seu cuidado, no seu ritmo.',
                      style: compact
                          ? theme.textTheme.headlineSmall
                          : theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Água, sono e alimentação no seu dia.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: compact ? AppSpacing.md : AppSpacing.xl),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final item in [
                          (Icons.water_drop_rounded, 'Água', colors.water),
                          (Icons.bedtime_rounded, 'Sono', colors.sleep),
                          (
                            Icons.restaurant_rounded,
                            'Alimentação',
                            colors.meal,
                          ),
                        ])
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth:
                                  constraints.maxWidth - AppSpacing.lg * 2,
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: item.$3.withValues(alpha: .13),
                                borderRadius: BorderRadius.circular(
                                  AppRadii.control,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(item.$1, color: item.$3, size: 20),
                                    const SizedBox(width: AppSpacing.sm),
                                    Flexible(
                                      child: Text(
                                        item.$2,
                                        style: theme.textTheme.labelLarge,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    key: const Key('onboarding.begin'),
                    onPressed: onBegin,
                    child: const Text('Começar'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Você pode completar no seu ritmo.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
