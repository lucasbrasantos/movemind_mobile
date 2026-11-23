import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'app/app_providers.dart';
import 'app/theme/app_font_licenses.dart';
import 'features/push/data/firebase_push_service.dart';
import 'features/push/data/push_api_service.dart';
import 'features/push/providers/push_inbox_store.dart';
import 'features/push/providers/push_store.dart';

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
  final pushEnabled =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  if (pushEnabled) registerPushBackgroundHandler();
  final app = AppProviders(
    appProvider: appProvider,
    authStore: authStore,
    homeStore: homeStore,
    onboardingGate: onboardingGate,
    onboardingStore: onboardingStore,
    child: const MyApp(),
  );
  runApp(
    pushEnabled
        ? MultiProvider(
            providers: [
              Provider(create: (_) => createPushApiService(authStore)),
              ChangeNotifierProvider(
                create: (context) => PushStore(
                  FirebasePushService(),
                  authStore,
                  context.read<PushApiService>(),
                ),
              ),
              ChangeNotifierProvider(
                create: (context) =>
                    PushInboxStore(context.read<PushApiService>(), authStore),
              ),
              ChangeNotifierProvider(
                create: (_) => createReminderStore(authStore),
              ),
              ChangeNotifierProvider(
                create: (_) => createMedicationStore(authStore),
              ),
            ],
            child: app,
          )
        : app,
  );

  await authStore.initialize();
}
