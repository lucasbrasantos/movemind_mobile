import 'package:flutter/material.dart';
import '../../../app/app_images.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';

class AuthShell extends StatelessWidget {
  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.keyPrefix = 'auth',
    this.onBack,
  });
  final String title;
  final String subtitle;
  final Widget child;
  final String keyPrefix;
  final VoidCallback? onBack;
  static const _formOverlap = 4.0;
  static const _photoFadeIntoForm = 84.0;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final isDark = theme.brightness == Brightness.dark;
    final scrimAlphas = isDark
        ? const [0.48, 0.60, 1.0]
        : const [0.72, 0.80, 1.0];
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            final minimumHeroHeight = 260.0 + (textScale - 1).clamp(0, 2) * 300;
            final heroHeight = (constraints.maxHeight * 0.42).clamp(
              minimumHeroHeight,
              minimumHeroHeight > 360 ? minimumHeroHeight : 360.0,
            );
            final formOverlap = (heroHeight - minimumHeroHeight).clamp(
              0.0,
              _formOverlap,
            );
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Stack(
                        children: [
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: heroHeight + _photoFadeIntoForm,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: Image.asset(
                                    AppImages.loginHero,
                                    key: ValueKey('$keyPrefix.hero'),
                                    fit: BoxFit.cover,
                                    alignment: Alignment.topCenter,
                                    excludeFromSemantics: true,
                                  ),
                                ),
                                Positioned.fill(
                                  child: DecoratedBox(
                                    key: ValueKey('$keyPrefix.scrim'),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          theme.scaffoldBackgroundColor
                                              .withValues(
                                                alpha: scrimAlphas[0],
                                              ),
                                          theme.scaffoldBackgroundColor
                                              .withValues(
                                                alpha: scrimAlphas[1],
                                              ),
                                          theme.scaffoldBackgroundColor
                                              .withValues(
                                                alpha: scrimAlphas[2],
                                              ),
                                        ],
                                        // Ajuste o ponto intermediario para antecipar ou atrasar o fade.
                                        stops: const [0, 0.55, 1],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (onBack != null)
                            Positioned(
                              top: 0,
                              left: 0,
                              child: BackButton(onPressed: onBack),
                            ),
                          Column(
                            children: [
                              IntrinsicHeight(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: heroHeight - formOverlap,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      AppSpacing.xl,
                                      AppSpacing.xl,
                                      AppSpacing.xl,
                                      AppSpacing.lg,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Align(
                                          alignment: Alignment.topCenter,
                                          child: Image.asset(
                                            AppImages.logoHorizontal(
                                              theme.brightness,
                                            ),
                                            key: ValueKey('$keyPrefix.logo'),
                                            width: 200,
                                            fit: BoxFit.contain,
                                            semanticLabel: 'MoveMind',
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          title,
                                          style: theme.textTheme.headlineMedium,
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        Text(
                                          subtitle,
                                          style: theme.textTheme.bodyLarge
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Container(
                                key: ValueKey('$keyPrefix.form'),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xl,
                                ),
                                padding: const EdgeInsets.all(AppSpacing.xl),
                                decoration: BoxDecoration(
                                  color: scheme.surface.withValues(alpha: 0.96),
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.card,
                                  ),
                                  border: Border.all(
                                    color: scheme.outlineVariant,
                                  ),
                                ),
                                child: child,
                              ),
                            ],
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          AppSpacing.xxl,
                          AppSpacing.xl,
                          AppSpacing.xl,
                        ),
                        child: Center(
                          child: TextButton(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              AppRoutes.privacyPolicy,
                            ),
                            child: const Text(
                              'Política de Privacidade',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
