import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app/app.dart';
import 'app/app_providers.dart';
import 'app/theme/app_font_licenses.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerAppFontLicenses();
  await dotenv.load(fileName: '.env');

  final appProvider = createAppProvider();
  await appProvider.initialize();
  final authStore = createAuthStore();
  final homeStore = createHomeStore(authStore);
  final onboardingGate = createOnboardingGate(authStore);
  final onboardingStore = createOnboardingStore(
    authStore,
    homeStore: homeStore,
  );
  runApp(
    AppProviders(
      appProvider: appProvider,
      authStore: authStore,
      homeStore: homeStore,
      onboardingGate: onboardingGate,
      onboardingStore: onboardingStore,
      child: const MyApp(),
    ),
  );

  await authStore.initialize();
}
