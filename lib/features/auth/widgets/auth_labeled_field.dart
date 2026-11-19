import 'package:flutter/material.dart';
import '../../../app/theme/app_tokens.dart';

class AuthLabeledField extends StatelessWidget {
  const AuthLabeledField({super.key, required this.label, required this.child});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: Text(label, style: theme.textTheme.labelLarge)),
        const SizedBox(height: AppSpacing.sm),
        Semantics(label: label, child: child),
      ],
    );
  }
}
