import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../features/auth/pages/login_page.dart';
import '../../features/auth/pages/session_expired_page.dart';
import '../../features/auth/providers/auth_store.dart';
import '../../features/home/pages/home_page.dart';
import '../../features/onboarding/pages/onboarding_page.dart';
import '../../features/startup/pages/session_loading_page.dart';
import '../debug/debug_screen_preview_page.dart';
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
            : settings.name == AppRoutes.debugPreview &&
                  AppConfig.debugScreensEnabled
            ? const DebugScreenPreviewPage()
            : const HomePage(),
    };
    return MaterialPageRoute(settings: settings, builder: (_) => page);
  }
}
