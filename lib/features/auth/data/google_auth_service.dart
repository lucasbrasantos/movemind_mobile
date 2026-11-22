import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/firebase/app_firebase.dart';

abstract interface class GoogleAuthService {
  Future<String?> authenticate();
}

class FirebaseGoogleAuthService implements GoogleAuthService {
  Future<void> _queue = Future.value();
  Future<void>? _initializing;
  Future<void> _initialize() async {
    await initializeAppFirebase();
    await GoogleSignIn.instance.initialize();
  }

  @override
  Future<String?> authenticate() {
    final next = _queue.then((_) => _authenticate());
    _queue = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<String?> _authenticate() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw const ApiException(
        type: ApiErrorType.validation,
        message: 'A entrada com Google está disponível no Android.',
      );
    }
    try {
      try {
        await (_initializing ??= _initialize());
      } catch (_) {
        _initializing = null;
        rethrow;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw StateError('Google não retornou uma credencial.');
      }
      final result = await FirebaseAuth.instance.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      final token = await result.user?.getIdToken(true);
      if (token == null) {
        throw StateError('Firebase não retornou uma credencial.');
      }
      return token;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw const ApiException(
        type: ApiErrorType.connection,
        message:
            'Não foi possível abrir o Google. Tente novamente ou entre com sua senha.',
      );
    } catch (_) {
      throw const ApiException(
        type: ApiErrorType.connection,
        message: 'Google indisponível. Tente novamente ou entre com sua senha.',
      );
    } finally {
      // Não manter uma segunda sessão de aplicativo nos SDKs.
      try {
        if (Firebase.apps.isNotEmpty) await FirebaseAuth.instance.signOut();
      } catch (_) {}
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
  }
}
