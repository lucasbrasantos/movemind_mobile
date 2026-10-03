import 'package:flutter/material.dart';
import '../../../../app/theme/app_tokens.dart';

double editorTextWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: MediaQuery.boldTextOf(context)
          ? style.copyWith(fontWeight: FontWeight.bold)
          : style,
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

class EditorFeatureSurface extends StatelessWidget {
  const EditorFeatureSurface({
    super.key,
    required this.accent,
    required this.active,
    required this.child,
  });
  final Color accent;
  final bool active;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedContainer(
      duration: reducedMotion ? Duration.zero : AppMotion.standard,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.card),
        color: Color.alphaBlend(
          accent.withValues(alpha: active ? 0.07 : 0.025),
          scheme.surfaceContainerLow,
        ),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            child: Container(
              width: 5,
              color: accent.withValues(alpha: active ? 1 : 0.55),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
