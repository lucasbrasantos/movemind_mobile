import '../core/app_config.dart';
import '../core/auth_store.dart';

class AuthService {
  Future<bool> debugLogin({
    required String email,
    required String password,
  }) async {
    if (!AppConfig.isDebugAuthEnabled) {
      return false;
    }

    final normalizedEmail = email.trim().toLowerCase();
    final expectedEmail = AppConfig.mockUserEmail.trim().toLowerCase();

    final isValid =
        normalizedEmail == expectedEmail &&
        password == AppConfig.mockUserPassword;

    if (isValid) {
      AuthStore.instance.signIn(email: email.trim());
    }

    return isValid;
  }
}
