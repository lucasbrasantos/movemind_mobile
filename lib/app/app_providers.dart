import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/config/app_config.dart';
import '../core/http/api_client.dart';
import '../core/storage/session_storage.dart';
import '../core/storage/theme_preference_storage.dart';
import '../features/auth/data/auth_service.dart';
import '../features/auth/providers/auth_store.dart';
import 'app_provider.dart';

AppProvider createAppProvider({
  bool systemEnabled = true,
  bool darkEnabled = true,
  bool lightEnabled = true,
}) => AppProvider(
  themeStorage: SharedThemePreferenceStorage(),
  systemEnabled: systemEnabled,
  darkEnabled: darkEnabled,
  lightEnabled: lightEnabled,
);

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
  const AppProviders({
    required this.appProvider,
    required this.authStore,
    required this.child,
    super.key,
  });

  final AppProvider appProvider;
  final AuthStore authStore;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appProvider),
        ChangeNotifierProvider.value(value: authStore),
      ],
      child: child,
    );
  }
}
