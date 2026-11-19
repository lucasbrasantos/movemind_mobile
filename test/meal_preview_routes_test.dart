import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/app/shell/app_shell.dart';
import 'package:movemind/features/auth/pages/auth_flow_page.dart';
import 'package:movemind/features/auth/pages/session_expired_page.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/meals/pages/meal_analysis_page.dart';
import 'package:movemind/features/meals/pages/meal_entry_page.dart';
import 'package:movemind/features/onboarding/pages/onboarding_page.dart';

void main() {
  for (final name in [AppRoutes.mealPreviewEntry, AppRoutes.mealPreviewAnalysis]) {
    testWidgets(
      '$name obeys preview flag, authentication and onboarding guards',
      (tester) async {
        late BuildContext context;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (value) {
                context = value;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        Widget page(AuthStatus auth, {bool onboarding = false}) {
          final route =
              RouteGenerator.generateRoute(
                    RouteSettings(name: name),
                    authStatus: auth,
                    onboardingRequired: onboarding,
                  )
                  as MaterialPageRoute;
          return route.builder(context);
        }

        dotenv.loadFromString(envString: 'MEALS_PREVIEW_ENABLED=true');
        expect(page(AuthStatus.unauthenticated), isA<AuthFlowPage>());
        expect(page(AuthStatus.sessionExpired), isA<SessionExpiredPage>());
        expect(
          page(AuthStatus.authenticated, onboarding: true),
          isA<OnboardingPage>(),
        );
        expect(
          page(AuthStatus.authenticated),
          name == AppRoutes.mealPreviewEntry
              ? isA<MealEntryPage>()
              : isA<MealAnalysisPage>(),
        );
        dotenv.loadFromString(envString: 'MEALS_PREVIEW_ENABLED=false');
        expect(page(AuthStatus.authenticated), isA<AppShell>());
      },
    );
  }
}
