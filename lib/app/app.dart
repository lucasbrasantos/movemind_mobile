import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../features/auth/pages/login_page.dart';
import '../features/auth/providers/auth_store.dart';
import '../features/home/pages/home_page.dart';
import '../features/startup/pages/session_loading_page.dart';
import 'app_provider.dart';
import 'routes/route_generator.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<AppProvider, AuthStore>(
      builder: (context, app, auth, _) {
        return MaterialApp(
          title: app.brandName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: app.themeMode,
          themeAnimationDuration:
              (MediaQuery.maybeOf(context)?.disableAnimations ?? false)
              ? Duration.zero
              : AppMotion.standard,
          builder: (context, child) {
            final theme = Theme.of(context);
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: AppTheme.systemOverlayStyle(theme.brightness),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: switch (auth.status) {
            AuthStatus.initializing => const SessionLoadingPage(),
            AuthStatus.unauthenticated ||
            AuthStatus.authenticating => const LoginPage(),
            AuthStatus.authenticated => const HomePage(),
          },
          onGenerateRoute: (settings) => RouteGenerator.generateRoute(
            settings,
            isAuthenticated: auth.isAuthenticated,
          ),
        );
      },
    );
  }
}
