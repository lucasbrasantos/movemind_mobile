import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../features/auth/pages/auth_flow_page.dart';
import '../../features/auth/pages/access_methods_page.dart';
import '../../features/auth/pages/session_expired_page.dart';
import '../../features/auth/providers/auth_store.dart';
import '../../features/meals/pages/meal_entry_page.dart';
import '../../features/meals/pages/meal_analysis_page.dart';
import '../../features/meals/pages/meal_register_page.dart';
import '../../features/meals/pages/meal_processing_page.dart';
import '../../features/meals/pages/meal_review_page.dart';
import '../../features/meals/pages/meal_catalog_page.dart';
import '../../features/meals/pages/meal_manual_page.dart';
import '../../features/meals/pages/meal_detail_page.dart';
import '../../features/meals/pages/meal_camera_page.dart';
import '../../features/meals/data/meal_camera_service.dart';
import '../../features/meals/data/meal_photo_picker.dart';
import '../../features/meals/providers/meal_camera_store.dart';
import '../../features/meals/models/meal_models.dart';
import '../../features/onboarding/pages/onboarding_page.dart';
import '../../features/privacy/pages/privacy_policy_page.dart';
import '../../features/startup/pages/session_loading_page.dart';
import '../../features/startup/pages/session_recovery_page.dart';
import '../../features/profile/pages/health_editor_page.dart';
import '../../features/profile/pages/priorities_editor_page.dart';
import '../../features/profile/pages/goals_editor_page.dart';
import '../../features/profile/pages/food_goals_editor_page.dart';
import '../../features/profile/pages/settings_page.dart';
import '../../features/push/pages/push_settings_page.dart';
import '../../features/push/models/push_notice.dart';
import '../../features/reminders/models/reminder.dart';
import '../../features/reminders/pages/reminder_editor_page.dart';
import '../../features/medications/pages/medications_page.dart';
import '../../features/medications/data/medication_store.dart';
import '../../features/records/models/record_review_request.dart';
import '../../features/insights/models/insights_models.dart';
import '../../features/insights/pages/insights_food_page.dart';
import '../../features/insights/pages/insights_food_day_page.dart';
import '../../features/insights/pages/insights_sleep_page.dart';
import '../../features/insights/pages/insights_water_page.dart';
import '../../features/records/models/record_models.dart';
import '../../features/records/pages/records_page.dart';
import '../../features/sleep/models/sleep_record.dart';
import '../../features/sleep/pages/sleep_editor_page.dart';
import '../../features/water/models/water_record.dart';
import '../../features/water/pages/water_editor_page.dart';
import '../debug/debug_screen_preview_page.dart';
import '../shell/app_shell.dart';
import 'app_routes.dart';

class RouteGenerator {
  static Route<dynamic> generateRoute(
    RouteSettings settings, {
    required AuthStatus authStatus,
    bool onboardingRequired = false,
  }) {
    if (settings.name == AppRoutes.privacyPolicy) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PrivacyPolicyPage(),
      );
    }
    final page = switch (authStatus) {
      AuthStatus.initializing => const SessionLoadingPage(),
      AuthStatus.initializationFailed => const SessionRecoveryPage(),
      AuthStatus.sessionExpired => const SessionExpiredPage(),
      AuthStatus.unauthenticated ||
      AuthStatus.authenticating => _publicPage(settings),
      AuthStatus.authenticated =>
        onboardingRequired
            ? const OnboardingPage()
            : _authenticatedPage(settings),
    };
    if (settings.name == AppRoutes.mealCamera) {
      return MaterialPageRoute<MealPhoto>(
        settings: settings,
        builder: (_) => page,
      );
    }
    return MaterialPageRoute(settings: settings, builder: (_) => page);
  }

  static Widget _publicPage(RouteSettings settings) => switch (settings.name) {
    AppRoutes.register => const AuthFlowPage(initialStep: AuthStep.register),
    AppRoutes.emailConfirmation => const AuthFlowPage(
      initialStep: AuthStep.confirmEmail,
    ),
    AppRoutes.forgotPassword => const AuthFlowPage(
      initialStep: AuthStep.forgotPassword,
    ),
    AppRoutes.resetPassword => const AuthFlowPage(
      initialStep: AuthStep.resetPassword,
    ),
    _ => const AuthFlowPage(),
  };

  static Widget _authenticatedPage(
    RouteSettings settings,
  ) => switch (settings.name) {
    AppRoutes.insightsWater when settings.arguments is InsightsPeriod =>
      InsightsWaterPage(initialPeriod: settings.arguments as InsightsPeriod),
    AppRoutes.insightsWaterDay
        when settings.arguments is InsightsWaterDayRequest =>
      InsightsWaterDayPage(
        request: settings.arguments as InsightsWaterDayRequest,
      ),
    AppRoutes.insightsSleep when settings.arguments is InsightsPeriod =>
      InsightsSleepPage(initialPeriod: settings.arguments as InsightsPeriod),
    AppRoutes.insightsSleepDay when settings.arguments is InsightsSleepDay =>
      InsightsSleepDayPage(day: settings.arguments as InsightsSleepDay),
    AppRoutes.insightsFood when settings.arguments is InsightsPeriod =>
      InsightsFoodPage(initialPeriod: settings.arguments as InsightsPeriod),
    AppRoutes.insightsFood when settings.arguments is InsightsFoodRequest =>
      _insightsFood(settings.arguments as InsightsFoodRequest),
    AppRoutes.insightsFoodDay
        when settings.arguments is InsightsFoodDayRequest =>
      InsightsFoodDayPage(
        request: settings.arguments as InsightsFoodDayRequest,
      ),
    AppRoutes.mealEntry => const MealRegisterPage(),
    AppRoutes.mealCamera => ChangeNotifierProvider(
      create: (context) => MealCameraStore(
        service: context.read<MealCameraService>(),
        auth: context.read<AuthStore>(),
        picker: context.read<MealPhotoPicker>(),
      ),
      child: const MealCameraPage(),
    ),
    AppRoutes.mealAnalysis => const MealProcessingPage(),
    AppRoutes.mealReview => const MealReviewPage(),
    AppRoutes.mealCatalog => MealCatalogPage(
      replacing: settings.arguments is String
          ? settings.arguments as String
          : null,
    ),
    AppRoutes.mealManual => MealManualPage(
      replacing: settings.arguments is String
          ? settings.arguments as String
          : null,
    ),
    AppRoutes.mealDetail when settings.arguments is int => MealDetailPage(
      id: settings.arguments as int,
    ),
    AppRoutes.mealPreviewEntry when AppConfig.mealsPreviewEnabled =>
      const MealEntryPage(),
    AppRoutes.mealPreviewAnalysis when AppConfig.mealsPreviewEnabled =>
      const MealAnalysisPage(),
    AppRoutes.profile => const AppShell(startOnProfile: true),
    AppRoutes.settings => const SettingsPage(),
    AppRoutes.pushSettings => PushSettingsPage(
      notice: settings.arguments is PushNotice
          ? settings.arguments as PushNotice
          : null,
    ),
    AppRoutes.reminderEditor => ReminderEditorPage(
      reminder: settings.arguments is Reminder
          ? settings.arguments as Reminder
          : null,
    ),
    AppRoutes.reminders => const PushSettingsPage(openReminders: true),
    AppRoutes.medications => const MedicationsPage(),
    AppRoutes.medicationEditor => MedicationEditorPage(
      item: settings.arguments is Medication
          ? settings.arguments as Medication
          : null,
    ),
    AppRoutes.accessMethods => const AccessMethodsPage(),
    AppRoutes.waterEditor => WaterEditorPage(
      record: settings.arguments is WaterRecord
          ? settings.arguments as WaterRecord
          : null,
    ),
    AppRoutes.sleepEditor => SleepEditorPage(
      record: settings.arguments is SleepRecord
          ? settings.arguments as SleepRecord
          : null,
    ),
    AppRoutes.recordsReview when settings.arguments is RecordReviewRequest =>
      RecordsReviewPage(request: settings.arguments as RecordReviewRequest),
    AppRoutes.waterRecords => _records(RecordHabit.water, settings.arguments),
    AppRoutes.sleepRecords => _records(RecordHabit.sleep, settings.arguments),
    AppRoutes.mealRecords => _records(RecordHabit.meal, settings.arguments),
    AppRoutes.healthEditor => const HealthEditorPage(),
    AppRoutes.prioritiesEditor => const PrioritiesEditorPage(),
    AppRoutes.goalsEditor when settings.arguments == 'alimentacao' =>
      const FoodGoalsEditorPage(),
    AppRoutes.goalsEditor => GoalsEditorPage(
      initialHabit: settings.arguments is String
          ? settings.arguments as String
          : null,
    ),
    AppRoutes.debugPreview when AppConfig.debugScreensEnabled =>
      const DebugScreenPreviewPage(),
    _ => const AppShell(),
  };

  static InsightsFoodPage _insightsFood(InsightsFoodRequest request) =>
      InsightsFoodPage(
        initialPeriod: request.period,
        initialNutrient: request.nutrient,
      );

  static Widget _records(RecordHabit habit, Object? args) => RecordsModulePage(
    habit: habit,
    review: args is RecordReviewRequest && args.habit == habit ? args : null,
  );
}
