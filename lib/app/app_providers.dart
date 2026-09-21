import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/config/app_config.dart';
import '../core/http/api_client.dart';
import '../core/storage/session_storage.dart';
import '../features/auth/data/auth_service.dart';
import '../features/auth/providers/auth_store.dart';
import 'app_provider.dart';

AuthStore createAuthStore() {
  final sessionStorage = SecureSessionStorage();
  AuthStore? authStore;
  final apiClient = ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    timeout: AppConfig.apiTimeout,
    tokenProvider: () => authStore?.token,
    onUnauthorized: () => authStore?.handleUnauthorized() ?? Future.value(),
  );
  authStore = AuthStore(
    authService: AuthService(apiClient),
    sessionStorage: sessionStorage,
  );
  return authStore;
}

class AppProviders extends StatelessWidget {
  const AppProviders({required this.authStore, required this.child, super.key});

  final AuthStore authStore;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()..initialize()),
        ChangeNotifierProvider.value(value: authStore),
      ],
      child: child,
    );
  }
}
