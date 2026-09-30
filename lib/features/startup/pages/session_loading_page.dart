import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_images.dart';
import '../../../app/theme/app_tokens.dart';

class SessionLoadingPage extends StatefulWidget {
  const SessionLoadingPage({super.key});

  @override
  State<SessionLoadingPage> createState() => _SessionLoadingPageState();
}

class _SessionLoadingPageState extends State<SessionLoadingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulseScale = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _pulseController.stop();
      _pulseController.value = 0.5;
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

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
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Image.asset(
                            AppImages.mark(theme.brightness),
                            width: 96,
                            semanticLabel: 'MoveMind',
                          ),
                          const Spacer(flex: 3),
                          ScaleTransition(
                            key: const Key('startup.pulse'),
                            scale: _pulseScale,
                            child: Image.asset(
                              AppImages.waterMolecule,
                              key: const Key('startup.molecule'),
                              width: math.min(280, constraints.maxWidth - 48),
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                            ),
                          ),
                          const Spacer(),
                          Semantics(
                            label: 'Restaurando sessão',
                            liveRegion: true,
                            child: ExcludeSemantics(
                              child: SizedBox(
                                width: math.min(192, constraints.maxWidth - 48),
                                child: reduceMotion
                                    ? Container(
                                        key: const Key(
                                          'startup.staticProgress',
                                        ),
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: scheme.primary,
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                        ),
                                      )
                                    : const LinearProgressIndicator(
                                        key: Key('startup.progress'),
                                        minHeight: 4,
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                          Text(
                            'Preparando seu dia',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Restaurando sua sessão com segurança.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(flex: 4),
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
