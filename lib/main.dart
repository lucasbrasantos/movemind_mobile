import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app/app.dart';
import 'app/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  final authStore = createAuthStore();
  runApp(AppProviders(authStore: authStore, child: const MyApp()));

  await authStore.initialize();
}
