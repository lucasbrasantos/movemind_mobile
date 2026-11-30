import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import 'domain_surface.dart';

class InAppNoticeBanner extends StatelessWidget {
  const InAppNoticeBanner({
    required this.title,
    required this.icon,
    required this.accent,
    required this.onOpen,
    required this.onClose,
    this.body,
    super.key,
  });

  final String title;
  final String? body;
  final Widget icon;
  final Color accent;
  final VoidCallback onOpen, onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    return Semantics(
      liveRegion: true,
      child: DomainSurface(
        accent: accent,
        padding: const EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Row(
                    children: [
                      icon,
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: textTheme.titleSmall),
                            if (body case final message?)
                              Text(
                                message,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Semantics(
              label: 'Dispensar aviso',
              child: IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
