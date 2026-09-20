import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth_store.dart';
import '../providers/app_provider.dart';
import '../widgets/app_scaffold.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final auth = context.watch<AuthStore>();
    final userEmail = auth.userEmail ?? 'Usuario';
    final roles = auth.roles.isEmpty ? 'Sem perfil informado' : auth.roles.join(', ');

    return AppScaffold(
      title: app.brandName,
      actions: [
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
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            const Text(
              'Sua autenticacao foi validada com a API do MoveMind.',
            ),
            const SizedBox(height: 24),
            Card(
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sessao atual',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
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
