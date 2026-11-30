import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/config/app_config.dart';
import '../core/http/api_client.dart';
import '../core/storage/session_storage.dart';
import '../core/storage/theme_preference_storage.dart';
import '../features/auth/data/auth_service.dart';
import '../features/auth/data/auth_challenge_storage.dart';
import '../features/auth/data/google_auth_service.dart';
import '../features/auth/providers/auth_store.dart';
import '../features/home/data/home_service.dart';
import '../features/home/providers/home_store.dart';
import '../features/home/providers/home_dashboard_store.dart';
import '../features/insights/data/insights_service.dart';
import '../features/insights/providers/insights_store.dart';
import '../features/meals/data/meal_photo_picker.dart';
import '../features/meals/data/simulated_meal_analysis_service.dart';
import '../features/meals/models/meal_models.dart';
import '../features/meals/providers/meal_flow_store.dart';
import '../features/meals/providers/meal_notice_settings.dart';
import '../features/meals/providers/meal_store.dart';
import '../features/meals/data/meal_service.dart';
import '../features/meals/data/meal_draft_storage.dart';
import '../features/meals/data/meal_photo_normalizer.dart';
import '../features/meals/data/meal_camera_service.dart';
import '../features/onboarding/data/onboarding_service.dart';
import '../features/onboarding/providers/onboarding_gate.dart';
import '../features/onboarding/providers/onboarding_store.dart';
import '../features/profile/data/profile_service.dart';
import '../features/profile/providers/profile_store.dart';
import '../features/profile/providers/nutrition_goals_store.dart';
import '../features/push/data/push_api_service.dart';
import '../features/records/providers/records_store.dart';
import '../features/reminders/data/reminder_api_service.dart';
import '../features/reminders/providers/reminder_store.dart';
import '../features/medications/data/medication_store.dart';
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
    challengeStorage: SharedAuthChallengeStorage(),
    googleService: FirebaseGoogleAuthService(),
  );
  return authStore;
}

PushApiService createPushApiService(AuthStore authStore) => PushApiService(
  ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    timeout: AppConfig.apiTimeout,
    tokenProvider: () => authStore.token,
    onUnauthorized: authStore.handleUnauthorized,
  ),
);

MedicationStore createMedicationStore(AuthStore authStore) => MedicationStore(
  ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    timeout: AppConfig.apiTimeout,
    tokenProvider: () => authStore.token,
    onUnauthorized: authStore.handleUnauthorized,
  ),
  authStore,
);

ReminderStore createReminderStore(AuthStore authStore) => ReminderStore(
  ReminderApiService(
    ApiClient(
      baseUrl: AppConfig.apiBaseUrl,
      timeout: AppConfig.apiTimeout,
      tokenProvider: () => authStore.token,
      onUnauthorized: authStore.handleUnauthorized,
    ),
  ),
  authStore,
);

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
    meals: MealService(client),
    authStore: authStore,
    refreshHome: () async {
      await homeStore.refresh(force: true);
      return homeStore.status == HomeStatus.ready;
    },
  );
}

OnboardingStore createOnboardingStore(
  AuthStore authStore, {
  HomeStore? homeStore,
}) => OnboardingStore(
  OnboardingService(
    ApiClient(
      baseUrl: AppConfig.apiBaseUrl,
      timeout: AppConfig.apiTimeout,
      tokenProvider: () => authStore.token,
      onUnauthorized: authStore.handleUnauthorized,
    ),
  ),
  auth: authStore,
  onSaved: homeStore == null ? null : () => homeStore.refresh(force: true),
);

MealFlowStore createMealFlowStore(AuthStore authStore, MealPhotoPicker picker) {
  final settings = MealSimulationSettings();
  return MealFlowStore(
    authStore: authStore,
    photoPicker: picker,
    analysisService: SimulatedMealAnalysisService(settings: settings),
    simulationSettings: settings,
  );
}

MealStore createRealMealStore(
  AuthStore auth,
  RecordsStore records,
  MealPhotoPicker picker,
) => MealStore(
  service: MealService(
    ApiClient(
      baseUrl: AppConfig.apiBaseUrl,
      timeout: AppConfig.apiTimeout,
      tokenProvider: () => auth.token,
      onUnauthorized: auth.handleUnauthorized,
    ),
  ),
  auth: auth,
  storage: SecureMealDraftStorage(),
  picker: picker,
  normalizer: NativeMealPhotoNormalizer(),
  onMutation: records.mealMutationConfirmed,
);

class AppProviders extends StatelessWidget {
  const AppProviders({
    required this.appProvider,
    required this.authStore,
    required this.homeStore,
    this.profileStore,
    this.nutritionGoalsStore,
    this.recordsStore,
    this.insightsService,
    this.mealFlowStore,
    this.realMealStore,
    this.onboardingGate,
    this.onboardingStore,
    required this.child,
    super.key,
  });

  final AppProvider appProvider;
  final AuthStore authStore;
  final HomeStore homeStore;
  final ProfileStore? profileStore;
  final NutritionGoalsStore? nutritionGoalsStore;
  final RecordsStore? recordsStore;
  final InsightsService? insightsService;
  final MealFlowStore? mealFlowStore;
  final MealStore? realMealStore;
  final OnboardingGate? onboardingGate;
  final OnboardingStore? onboardingStore;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<MealPhotoPicker>(create: (_) => NativeMealPhotoPicker()),
        Provider<MealCameraService>(create: (_) => NativeMealCameraService()),
        ChangeNotifierProvider.value(value: appProvider),
        ChangeNotifierProvider.value(value: authStore),
        ChangeNotifierProvider.value(value: homeStore),
        Provider<InsightsService>(
          create: (_) =>
              insightsService ??
              InsightsService(
                ApiClient(
                  baseUrl: AppConfig.apiBaseUrl,
                  timeout: AppConfig.apiTimeout,
                  tokenProvider: () => authStore.token,
                  onUnauthorized: authStore.handleUnauthorized,
                ),
                token: () => authStore.token,
              ),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              InsightsStore(context.read<InsightsService>(), authStore),
        ),
        if (mealFlowStore != null)
          ChangeNotifierProvider.value(value: mealFlowStore!)
        else if (AppConfig.mealsPreviewEnabled)
          ChangeNotifierProvider(
            create: (context) =>
                createMealFlowStore(authStore, context.read<MealPhotoPicker>()),
          ),
        if (recordsStore != null)
          ChangeNotifierProvider.value(value: recordsStore!)
        else
          ChangeNotifierProvider(
            create: (_) => createRecordsStore(authStore, homeStore),
          ),
        if (realMealStore != null)
          ChangeNotifierProvider.value(value: realMealStore!)
        else
          ChangeNotifierProvider(
            create: (context) => createRealMealStore(
              authStore,
              context.read<RecordsStore>(),
              context.read<MealPhotoPicker>(),
            ),
          ),
        ChangeNotifierProvider(create: (_) => MealNoticeSettings()..load()),
        ChangeNotifierProvider(
          create: (context) => HomeDashboardStore(
            home: homeStore,
            meals: context.read<MealStore>(),
            auth: authStore,
          ),
        ),
        if (profileStore != null)
          ChangeNotifierProvider.value(value: profileStore!)
        else
          ChangeNotifierProvider(
            create: (_) => createProfileStore(authStore, homeStore),
          ),
        if (nutritionGoalsStore != null)
          ChangeNotifierProvider.value(value: nutritionGoalsStore!)
        else
          ChangeNotifierProvider(
            create: (context) {
              return NutritionGoalsStore(
                serviceFactory: () => ProfileService(
                  ApiClient(
                    baseUrl: AppConfig.apiBaseUrl,
                    timeout: AppConfig.apiTimeout,
                    tokenProvider: () => authStore.token,
                    onUnauthorized: authStore.handleUnauthorized,
                  ),
                ),
                auth: authStore,
                onSaved: () async {
                  final profile = context.read<ProfileStore>();
                  final meals = context.read<MealStore>();
                  final records = context.read<RecordsStore>();
                  final results = await Future.wait([
                    meals.refreshNutritionGoals(),
                    records.nutritionGoalsChanged(),
                    profile
                        .refresh(force: true)
                        .then(
                          (_) =>
                              profile.status == ProfileStatus.ready &&
                              !profile.isSaving &&
                              profile.refreshWarning == null,
                        ),
                  ]);
                  if (results.any((value) => !value)) {
                    throw StateError('Atualização das metas pendente');
                  }
                },
              );
            },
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
