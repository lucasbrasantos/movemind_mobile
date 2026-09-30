import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_images.dart';
import '../../../app/theme/app_tokens.dart';
import '../providers/auth_store.dart';

class SessionExpiredPage extends StatelessWidget {
  const SessionExpiredPage({this.onEnterAgain, super.key});

  /// Used by a debug preview so inspecting the page never changes auth state.
  final VoidCallback? onEnterAgain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final auth = context.read<AuthStore>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Image.asset(
                              AppImages.logoHorizontal(theme.brightness),
                              width: 200,
                              semanticLabel: 'MoveMind',
                            ),
                          ),
                          const Spacer(flex: 2),
                          _SecurityArtwork(scheme: scheme),
                          const Spacer(),
                          Text(
                            'Sua sessão terminou',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Entre novamente para continuar de onde parou.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(flex: 2),
                          ElevatedButton(
                            onPressed:
                                onEnterAgain ??
                                auth.acknowledgeSessionExpiration,
                            child: const Row(
                              children: [
                                SizedBox(width: 24),
                                Expanded(
                                  child: Text(
                                    'Entrar novamente',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                Icon(Icons.arrow_forward),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                size: 20,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Flexible(
                                child: Text(
                                  'Isso ajuda a manter sua conta protegida.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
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

class _SecurityArtwork extends StatelessWidget {
  const _SecurityArtwork({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        key: const Key('sessionExpired.artwork'),
        height: 240,
        child: Center(
          child: SizedBox(
            width: 240,
            height: 240,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 232,
                  height: 232,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        scheme.primary.withValues(alpha: 0.18),
                        scheme.tertiary.withValues(alpha: 0.12),
                        scheme.surfaceContainerLowest.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
                Container(
                  width: 164,
                  height: 164,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.surfaceContainerHigh,
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                ),
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.surface,
                  ),
                  child: Icon(
                    Icons.lock_rounded,
                    color: scheme.primary,
                    size: 56,
                  ),
                ),
                Positioned(
                  right: 45,
                  bottom: 40,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.tertiary,
                      boxShadow: [
                        BoxShadow(
                          color: scheme.tertiary.withValues(alpha: 0.35),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
