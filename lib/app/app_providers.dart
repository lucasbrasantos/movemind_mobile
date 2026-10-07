import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/config/app_config.dart';
import '../core/http/api_client.dart';
import '../core/storage/session_storage.dart';
import '../core/storage/theme_preference_storage.dart';
import '../features/auth/data/auth_service.dart';
import '../features/auth/providers/auth_store.dart';
import '../features/home/data/home_service.dart';
import '../features/home/providers/home_store.dart';
import '../features/onboarding/data/onboarding_service.dart';
import '../features/onboarding/providers/onboarding_gate.dart';
import '../features/onboarding/providers/onboarding_store.dart';
import '../features/profile/data/profile_service.dart';
import '../features/profile/providers/profile_store.dart';
import '../features/records/providers/records_store.dart';
import '../features/sleep/data/sleep_service.dart';
import '../features/water/data/water_service.dart';
import '../core/storage/onboarding_storage.dart';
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

HomeStore createHomeStore(AuthStore authStore) => HomeStore(
  service: HomeService(
    ApiClient(
      baseUrl: AppConfig.apiBaseUrl,
      timeout: AppConfig.apiTimeout,
      tokenProvider: () => authStore.token,
      onUnauthorized: authStore.handleUnauthorized,
    ),
  ),
  authStore: authStore,
);

ProfileStore createProfileStore(AuthStore authStore, HomeStore homeStore) =>
    ProfileStore(
      service: ProfileService(
        ApiClient(
          baseUrl: AppConfig.apiBaseUrl,
          timeout: AppConfig.apiTimeout,
          tokenProvider: () => authStore.token,
          onUnauthorized: authStore.handleUnauthorized,
        ),
      ),
      authStore: authStore,
      onSaved: () => homeStore.refresh(force: true),
    );

OnboardingGate createOnboardingGate(AuthStore authStore) => OnboardingGate(
  authStore: authStore,
  storage: SharedOnboardingStorage(),
  enabled: AppConfig.onboardingEnabled,
  force: AppConfig.onboardingForce,
);

RecordsStore createRecordsStore(AuthStore authStore, HomeStore homeStore) {
  final client = ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    timeout: AppConfig.apiTimeout,
    tokenProvider: () => authStore.token,
    onUnauthorized: authStore.handleUnauthorized,
  );
  return RecordsStore(
    water: WaterService(client),
    sleep: SleepService(client),
    authStore: authStore,
    refreshHome: () async {
      await homeStore.refresh(force: true);
      return homeStore.status == HomeStatus.ready;
    },
  );
}

OnboardingStore createOnboardingStore(AuthStore authStore) => OnboardingStore(
  OnboardingService(
    ApiClient(
      baseUrl: AppConfig.apiBaseUrl,
      timeout: AppConfig.apiTimeout,
      tokenProvider: () => authStore.token,
      onUnauthorized: authStore.handleUnauthorized,
    ),
  ),
);

class AppProviders extends StatelessWidget {
  const AppProviders({
    required this.appProvider,
    required this.authStore,
    required this.homeStore,
    this.profileStore,
    this.recordsStore,
    this.onboardingGate,
    this.onboardingStore,
    required this.child,
    super.key,
  });

  final AppProvider appProvider;
  final AuthStore authStore;
  final HomeStore homeStore;
  final ProfileStore? profileStore;
  final RecordsStore? recordsStore;
  final OnboardingGate? onboardingGate;
  final OnboardingStore? onboardingStore;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appProvider),
        ChangeNotifierProvider.value(value: authStore),
        ChangeNotifierProvider.value(value: homeStore),
        if (recordsStore != null)
          ChangeNotifierProvider.value(value: recordsStore!)
        else
          ChangeNotifierProvider(
            create: (_) => createRecordsStore(authStore, homeStore),
          ),
        if (profileStore != null)
          ChangeNotifierProvider.value(value: profileStore!)
        else
          ChangeNotifierProvider(
            create: (_) => createProfileStore(authStore, homeStore),
          ),
        if (onboardingGate != null)
          ChangeNotifierProvider.value(value: onboardingGate!),
        if (onboardingStore != null)
          ChangeNotifierProvider.value(value: onboardingStore!),
      ],
      child: child,
    );
  }
}
