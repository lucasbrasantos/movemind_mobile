import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../features/auth/pages/login_page.dart';
import '../../features/auth/pages/session_expired_page.dart';
import '../../features/auth/providers/auth_store.dart';
import '../../features/onboarding/pages/onboarding_page.dart';
import '../../features/startup/pages/session_loading_page.dart';
import '../../features/profile/pages/health_editor_page.dart';
import '../../features/profile/pages/priorities_editor_page.dart';
import '../../features/profile/pages/goals_editor_page.dart';
import '../../features/profile/pages/settings_page.dart';
import '../debug/debug_screen_preview_page.dart';
import '../shell/app_shell.dart';
import 'app_routes.dart';

class RouteGenerator {
  static Route<dynamic> generateRoute(
    RouteSettings settings, {
    required AuthStatus authStatus,
    bool onboardingRequired = false,
  }) {
    final page = switch (authStatus) {
      AuthStatus.initializing => const SessionLoadingPage(),
      AuthStatus.sessionExpired => const SessionExpiredPage(),
      AuthStatus.unauthenticated ||
      AuthStatus.authenticating => const LoginPage(),
      AuthStatus.authenticated =>
        onboardingRequired
            ? const OnboardingPage()
            : _authenticatedPage(settings),
    };
    return MaterialPageRoute(settings: settings, builder: (_) => page);
  }

  static Widget _authenticatedPage(RouteSettings settings) =>
      switch (settings.name) {
        AppRoutes.profile => const AppShell(startOnProfile: true),
        AppRoutes.settings => const SettingsPage(),
        AppRoutes.healthEditor => const HealthEditorPage(),
        AppRoutes.prioritiesEditor => const PrioritiesEditorPage(),
        AppRoutes.goalsEditor => GoalsEditorPage(
          initialHabit: settings.arguments is String
              ? settings.arguments as String
              : null,
        ),
        AppRoutes.debugPreview when AppConfig.debugScreensEnabled =>
          const DebugScreenPreviewPage(),
        _ => const AppShell(),
      };
}
