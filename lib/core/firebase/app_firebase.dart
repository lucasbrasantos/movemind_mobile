import 'package:firebase_core/firebase_core.dart';

Future<FirebaseApp>? _initializing;

/// Compartilhado pelo login Google e pelo registro de push no isolate principal.
Future<FirebaseApp> initializeAppFirebase() {
  return _initializing ??= Future<FirebaseApp>.sync(
    () => Firebase.apps.isEmpty ? Firebase.initializeApp() : Firebase.app(),
  ).whenComplete(() => _initializing = null);
}
