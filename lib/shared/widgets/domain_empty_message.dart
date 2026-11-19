import 'package:flutter/material.dart';
import '../../app/theme/app_tokens.dart';

class DomainEmptyMessage extends StatelessWidget {
  const DomainEmptyMessage({
    super.key,
    required this.title,
    required this.message,
    required this.accent,
  });
  final String title, message;
  final Color accent;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(color: accent),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(message, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
