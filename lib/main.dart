import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';

import 'core/app_config.dart';
import 'core/auth_store.dart';
import 'core/http/api_client.dart';
import 'core/storage/session_storage.dart';
import 'pages/home.dart';
import 'pages/login.dart';
import 'providers/app_provider.dart';
import 'routes.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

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

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()..initialize()),
        ChangeNotifierProvider.value(value: authStore),
      ],
      child: const MyApp(),
    ),
  );

  await authStore.initialize();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<AppProvider, AuthStore>(
      builder: (context, app, auth, _) {
        return MaterialApp(
          title: app.brandName,
          debugShowCheckedModeBanner: false,
          theme: app.theme,
          home: switch (auth.status) {
            AuthStatus.initializing => const _SessionLoadingPage(),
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

class _SessionLoadingPage extends StatelessWidget {
  const _SessionLoadingPage();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
