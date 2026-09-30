import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../features/auth/pages/session_expired_page.dart';
import '../../features/startup/pages/session_loading_page.dart';
import '../theme/app_tokens.dart';

/// Temporary visual previews; they never change the real authentication state.
class DebugScreenPreviewPage extends StatelessWidget {
  const DebugScreenPreviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final preview = switch (AppConfig.currentDebugScreen) {
      1 => SessionExpiredPage(onEnterAgain: () => Navigator.of(context).pop()),
      2 => const SessionLoadingPage(),
      _ => null,
    };

    if (preview == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Prévia indisponível')),
        body: const SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Text(
                'CURRENT_SCREEN inválido. Use 1 para Sessão expirada ou '
                '2 para Startup no arquivo .env.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        Positioned.fill(child: preview),
        Positioned(
          top: 0,
          right: AppSpacing.lg,
          child: SafeArea(
            child: IconButton.filledTonal(
              tooltip: 'Fechar prévia',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ),
        ),
      ],
    );
  }
}
