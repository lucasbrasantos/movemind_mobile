import 'package:flutter/material.dart';
import '../../../app/app_images.dart';

class GoogleAuthButton extends StatelessWidget {
  const GoogleAuthButton({
    super.key,
    required this.onPressed,
    this.label = 'Continuar com Google',
  });
  final VoidCallback? onPressed;
  final String label;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        backgroundColor: dark ? const Color(0xff131314) : Colors.white,
        foregroundColor: dark
            ? const Color(0xffe3e3e3)
            : const Color(0xff1f1f1f),
        side: BorderSide(
          color: dark ? const Color(0xff8e918f) : const Color(0xff747775),
        ),
        shape: const StadiumBorder(),
      ),
      icon: ExcludeSemantics(
        // Recorta somente a marca do PNG oficial @4x; o SVG oficial usa filtros
        // que não são suportados pelo renderizador SVG do Flutter.
        child: ClipRect(
          child: SizedBox(
            width: 20,
            height: 20,
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: 40,
              maxWidth: 40,
              minHeight: 40,
              maxHeight: 40,
              child: Transform.translate(
                offset: const Offset(-10, -10),
                child: Image.asset(
                  dark ? AppImages.googleIconDark : AppImages.googleIconLight,
                  width: 40,
                  height: 40,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ),
      ),
      label: Text(
        label,
        textAlign: TextAlign.center,
        style: theme.textTheme.labelLarge?.copyWith(
          fontFamily: 'Roboto',
          color: dark ? const Color(0xffe3e3e3) : const Color(0xff1f1f1f),
        ),
      ),
    );
  }
}
