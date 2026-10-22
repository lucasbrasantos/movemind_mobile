import 'package:flutter/material.dart';
import '../../../app/theme/app_tokens.dart';

class AuthFeedback extends StatelessWidget {
  const AuthFeedback({super.key, this.error, this.notice});
  final String? error;
  final String? notice;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in [(error, true), (notice, false)])
          if (entry.$1 != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  entry.$1!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: entry.$2 ? scheme.error : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
