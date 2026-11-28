import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';

import '../../../core/firebase/app_firebase.dart';

@pragma('vm:entry-point')
Future<void> _handlePushInBackground(RemoteMessage message) async {
  await initializeAppFirebase();
  // O Android apresenta o payload notification. O isolate não abre telas.
}

void registerPushBackgroundHandler() {
  FirebaseMessaging.onBackgroundMessage(_handlePushInBackground);
}

class FirebasePushService {
  static const _sound = MethodChannel(
    'com.movemind.app.movemind/notifications',
  );
  final _subscriptions = <StreamSubscription<dynamic>>[];
  Future<void>? _starting;
  bool _started = false;
  bool _disposed = false;

  Future<void> start({
    required void Function(RemoteMessage) onForeground,
    required void Function(RemoteMessage) onOpened,
    required void Function(String?) onRegistration,
    required void Function() onError,
  }) async {
    if (_disposed || _started) return;
    await (_starting ??= _start(
      onForeground: onForeground,
      onOpened: onOpened,
      onRegistration: onRegistration,
      onError: onError,
    ));
  }

  Future<void> _start({
    required void Function(RemoteMessage) onForeground,
    required void Function(RemoteMessage) onOpened,
    required void Function(String?) onRegistration,
    required void Function() onError,
  }) async {
    try {
      await initializeAppFirebase();
      if (_disposed) return;
      final messaging = FirebaseMessaging.instance;
      void report(Object error, StackTrace stack) => onError();
      _subscriptions.addAll([
        FirebaseMessaging.onMessage.listen(onForeground, onError: report),
        FirebaseMessaging.onMessageOpenedApp.listen(onOpened, onError: report),
        messaging.onRegistered.listen(onRegistration, onError: report),
        messaging.onUnregistered.listen(
          (_) => onRegistration(null),
          onError: report,
        ),
      ]);
      final initial = await messaging.getInitialMessage();
      if (_disposed) return;
      if (initial != null) onOpened(initial);
      _started = true;
    } catch (_) {
      await _cancelListeners();
      rethrow;
    } finally {
      _starting = null;
    }
  }

  Future<AuthorizationStatus> permission({required bool request}) async {
    final messaging = FirebaseMessaging.instance;
    final settings = request
        ? await messaging.requestPermission()
        : await messaging.getNotificationSettings();
    return settings.authorizationStatus;
  }

  Future<void> updateRegistration({required bool allowed}) async {
    final messaging = FirebaseMessaging.instance;
    await messaging.setAutoInitEnabled(allowed);
    if (allowed && !_disposed) await messaging.register();
  }

  Future<void> unregister() async {
    final messaging = FirebaseMessaging.instance;
    await messaging.setAutoInitEnabled(false);
    await messaging.unregister();
  }

  Future<void> playForegroundSound() async {
    try {
      await _sound.invokeMethod<void>('playForegroundSound');
    } on PlatformException {
      // O banner continua disponível quando o toque do Android não pode ser reproduzido.
    } on MissingPluginException {
      // A ponte é registrada pelo Android.
    }
  }

  Future<void> _cancelListeners() async {
    final subscriptions = List<StreamSubscription<dynamic>>.of(_subscriptions);
    _subscriptions.clear();
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await _cancelListeners();
  }
}
