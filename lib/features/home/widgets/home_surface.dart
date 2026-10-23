import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';

/// Material comum dos resumos da Home. O recorte limita a área filtrada.
/// As ações pertencem ao conteúdo, para manter os controles independentes.
class HomeSurface extends StatelessWidget {
  const HomeSurface({
    required this.child,
    required this.accent,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final Widget child;
  final Color accent;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final highContrast = MediaQuery.highContrastOf(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = scheme.surfaceContainerLow.withValues(
      alpha: highContrast
          ? 1
          : dark
          ? AppGlass.darkOpacity
          : AppGlass.lightOpacity,
    );
    final radius = BorderRadius.circular(AppRadii.card);
    final content = Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(
                accent.withValues(alpha: AppGlass.tintOpacity),
                surface,
              ),
              surface,
            ],
          ),
          border: Border.all(
            color: highContrast
                ? scheme.outline
                : scheme.outlineVariant.withValues(
                    alpha: AppGlass.borderOpacity,
                  ),
          ),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
    return ClipRRect(
      borderRadius: radius,
      child: highContrast
          ? content
          : BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: AppGlass.blur,
                sigmaY: AppGlass.blur,
              ),
              child: content,
            ),
    );
  }
}
