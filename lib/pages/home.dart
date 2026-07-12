import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_routes.dart';
import '../core/auth_store.dart';
import '../providers/app_provider.dart';
import '../widgets/app_scaffold.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final userEmail = AuthStore.instance.userEmail ?? 'Usuario';

    return AppScaffold(
      title: app.brandName,
      actions: [
        IconButton(
          tooltip: 'Sair',
          onPressed: () {
            AuthStore.instance.signOut();
            Navigator.pushReplacementNamed(context, AppRoutes.login);
          },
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
              'Esta e a base inicial do MoveMind. O fluxo de autenticacao atual e mockado e controlado por variaveis no arquivo .env.',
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
                      'Proximos passos previstos',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text('- Definir modelagem do backend'),
                    const Text('- Integrar autenticacao real'),
                    const Text('- Adicionar novas telas por necessidade real'),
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
