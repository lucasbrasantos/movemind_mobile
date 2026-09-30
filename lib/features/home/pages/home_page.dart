import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/config/app_config.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../auth/providers/auth_store.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = context.watch<AppProvider>();
    final auth = context.watch<AuthStore>();
    final userEmail = auth.userEmail ?? 'Usuario';
    final roles = auth.roles.isEmpty
        ? 'Sem perfil informado'
        : auth.roles.join(', ');

    return AppScaffold(
      title: app.brandName,
      actions: [
        if (AppConfig.debugScreensEnabled)
          IconButton(
            tooltip: 'Visualizar tela de teste',
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.debugPreview),
            icon: const Icon(Icons.visibility_outlined),
          ),
        IconButton(
          tooltip: 'Sair',
          onPressed: auth.logout,
          icon: const Icon(Icons.logout),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bem-vindo, $userEmail',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            const Text('Sua autenticacao foi validada com a API do MoveMind.'),
            const SizedBox(height: 24),
            Card(
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sessao atual', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text('Email: $userEmail'),
                    Text('Perfis: $roles'),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: auth.logout,
                      icon: const Icon(Icons.logout),
                      label: const Text('Sair da conta'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
