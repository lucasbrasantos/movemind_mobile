import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/config/app_config.dart';

enum HomeProfileAction { logout, debugPreview }

Future<HomeProfileAction?> showHomeProfile(BuildContext context) =>
    showDialog<HomeProfileAction>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('home.profile.dialog'),
        title: const Text('Perfil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (AppConfig.debugScreensEnabled) ...[
              OutlinedButton.icon(
                key: const Key('home.profile.debug'),
                onPressed: () => Navigator.of(
                  dialogContext,
                ).pop(HomeProfileAction.debugPreview),
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('Visualizar tela de teste'),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            FilledButton.icon(
              key: const Key('home.profile.logout'),
              onPressed: () =>
                  Navigator.of(dialogContext).pop(HomeProfileAction.logout),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sair da conta'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
