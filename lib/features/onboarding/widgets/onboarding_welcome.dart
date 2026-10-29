import 'package:flutter/material.dart';
import '../../../app/app_images.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';

/// Boas-vindas do onboarding.
///
/// A ação permanece fora da rolagem. O conteúdo se adapta à altura real:
/// em telas baixas a imagem encolhe e as descrições saem, de modo que tudo
/// continue visível sem rolar. Se ainda faltar espaço (texto ampliado, por
/// exemplo), só o conteúdo rola e o botão "Começar" segue acessível.
class OnboardingWelcome extends StatelessWidget {
  const OnboardingWelcome({super.key, required this.onBegin});
  final VoidCallback? onBegin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppFeatureColors>()!;
    final scheme = theme.colorScheme;
    final horizontal = MediaQuery.sizeOf(context).width < 380
        ? AppSpacing.lg
        : AppSpacing.xl;

    final features = <_Feature>[
      _Feature(
        icon: Icons.restaurant_rounded,
        title: 'Alimentação',
        description: 'Refeições por foto e dados nutricionais.',
        color: colors.meal,
      ),
      _Feature(
        icon: Icons.water_drop_rounded,
        title: 'Água',
        description: 'Quanto você bebeu e sua meta diária.',
        color: colors.water,
      ),
      _Feature(
        icon: Icons.bedtime_rounded,
        title: 'Sono',
        description: 'Seu descanso e o histórico das noites.',
        color: colors.sleep,
      ),
      _Feature(
        icon: Icons.auto_awesome_rounded,
        title: 'Insights inteligentes',
        description: 'Relatório do seu desempenho no app.',
        color: colors.editorial,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 600;
        final imageHeight = (constraints.maxHeight * (compact ? .15 : .2))
            .clamp(72.0, 168.0);
        final sectionGap = compact ? AppSpacing.md : AppSpacing.xl;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                key: const Key('onboarding.welcome.scroll'),
                padding: EdgeInsets.symmetric(horizontal: horizontal),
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
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    colors.water.withValues(alpha: .12),
                                    colors.sleep.withValues(alpha: .16),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: sectionGap),
                    Text(
                      'Cuide de você, um hábito de cada vez.',
                      style: compact
                          ? theme.textTheme.headlineSmall
                          : theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      compact
                          ? 'Alimentação, água e sono em um só lugar.'
                          : 'Acompanhe sua alimentação, hidratação e sono em um só lugar e construa uma rotina mais saudável no seu ritmo.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: sectionGap),
                    // Um único bloco com divisórias, em vez de quatro cartões
                    // idênticos: lê-se como uma lista do que o app faz.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        border: Border.all(
                          color: scheme.outlineVariant.withValues(alpha: .5),
                        ),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < features.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                thickness: 1,
                                indent:
                                    AppSpacing.lg +
                                    _FeatureRow.iconBox(compact) +
                                    AppSpacing.md,
                                endIndent: AppSpacing.lg,
                                color: scheme.outlineVariant.withValues(
                                  alpha: .4,
                                ),
                              ),
                            _FeatureRow(
                              feature: features[i],
                              compact: compact,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                horizontal,
                AppSpacing.md,
                horizontal,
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
                    'Você pode completar e ajustar depois.',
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

class _Feature {
  const _Feature({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.feature, required this.compact});

  final _Feature feature;
  final bool compact;

  static double iconBox(bool compact) => compact ? 34 : 40;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final box = iconBox(compact);

    return MergeSemantics(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: compact ? 6 : AppSpacing.md,
        ),
        child: Row(
          children: [
            SizedBox(
              width: box,
              height: box,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: feature.color.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(AppRadii.control * .7),
                ),
                child: Icon(
                  feature.icon,
                  color: feature.color,
                  size: compact ? 20 : 22,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    feature.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(height: 2),
                    Text(
                      feature.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
