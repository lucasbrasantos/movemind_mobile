import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static String get appName => dotenv.env['APP_NAME'] ?? 'MoveMind';

  static bool get isDebugEnabled => _parseBool(dotenv.env['APP_DEBUG']);

  static bool get isDebugAuthEnabled =>
      isDebugEnabled && _parseBool(dotenv.env['APP_DEBUG_AUTH']);

  static String get mockUserEmail =>
      dotenv.env['MOCK_USER_EMAIL'] ?? 'admin@movemind.com';

  static String get mockUserPassword =>
      dotenv.env['MOCK_USER_PASSWORD'] ?? '123456';

  static bool _parseBool(String? value) {
    final normalized = value?.trim().toLowerCase();
    return normalized == 'true' || normalized == '1' || normalized == 'yes';
  }
}
