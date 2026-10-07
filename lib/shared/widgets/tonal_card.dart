import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';

/// Superfície compartilhada pelos fluxos de Perfil e seus editores.
class TonalCard extends StatelessWidget {
  const TonalCard({
    required this.child,
    this.onTap,
    this.accent,
    this.color,
    this.borderColor,
    this.glow = false,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? accent;
  final Color? color;
  final Color? borderColor;
  final bool glow;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(AppRadii.card);
    final surface = color ?? scheme.surfaceContainerLow;
    final content = Padding(padding: padding, child: child);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: glow && accent != null
            ? [
                BoxShadow(
                  color: accent!.withValues(alpha: 0.08),
                  blurRadius: 24,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Material(
        color: surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color:
                borderColor ??
                accent?.withValues(alpha: 0.22) ??
                scheme.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? content
            : Semantics(
                button: true,
                child: InkWell(
                  onTap: onTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: minimumTouchTarget,
                    ),
                    child: content,
                  ),
                ),
              ),
      ),
    );
  }
}

class TonalIcon extends StatelessWidget {
  const TonalIcon({
    required this.icon,
    required this.color,
    this.size = 48,
    this.iconSize = 24,
    super.key,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: Icon(icon, color: color, size: iconSize),
    ),
  );
}
