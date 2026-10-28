import 'package:flutter/material.dart';

/// Uma medida nunca se divide entre número e unidade. Valores excepcionais
/// podem ser percorridos horizontalmente, sem reduzir a escala de texto.
class MetricText extends StatelessWidget {
  const MetricText(this.text, {this.style, this.semanticLabel, super.key});

  final String text;
  final TextStyle? style;
  final String? semanticLabel;

  static double width(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: MediaQuery.boldTextOf(context)
            ? style.copyWith(fontWeight: FontWeight.bold)
            : style,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    final result = painter.width;
    painter.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, constraints) {
        final exceeds = width(context, text, effective) > constraints.maxWidth;
        final label = Text(text, style: style, softWrap: false, maxLines: 1);
        return Semantics(
          label: semanticLabel ?? text,
          hint: exceeds
              ? 'Deslize horizontalmente para ler o valor completo'
              : null,
          excludeSemantics: true,
          child: exceeds
              ? Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        primary: false,
                        child: label,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const ExcludeSemantics(
                      child: Icon(Icons.swipe_rounded, size: 16),
                    ),
                  ],
                )
              : label,
        );
      },
    );
  }
}
