import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static String get appName => dotenv.env['APP_NAME'] ?? 'MoveMind';

  static bool get isDebugEnabled => _parseBool(dotenv.env['APP_DEBUG']);

  /// Previews exist only in debug builds and behind an explicit local flag.
  static bool get debugScreensEnabled =>
      kDebugMode && _parseBool(dotenv.env['DEBUG_SCREENS']);

  static bool get mealsPreviewEnabled =>
      kDebugMode && _parseBool(dotenv.env['MEALS_PREVIEW_ENABLED']);

  static int? get currentDebugScreen =>
      int.tryParse(dotenv.env['CURRENT_SCREEN']?.trim() ?? '');

  static bool get onboardingEnabled =>
      !_parseFalse(dotenv.env['ONBOARDING_ENABLED']);

  static bool get onboardingForce =>
      kDebugMode && _parseBool(dotenv.env['ONBOARDING_FORCE']);

  static String get apiBaseUrl {
    final value = dotenv.env['API_BASE_URL']?.trim();
    if (value == null || value.isEmpty) {
      throw StateError('API_BASE_URL nao foi configurada no arquivo .env.');
    }
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw StateError('API_BASE_URL possui formato invalido.');
    }
    return value.endsWith('/') ? value.substring(0, value.length - 1) : value;
  }

  static Duration get apiTimeout {
    final seconds = int.tryParse(dotenv.env['API_TIMEOUT_SECONDS'] ?? '');
    return Duration(seconds: seconds != null && seconds > 0 ? seconds : 15);
  }

  static Duration get mealUploadTimeout {
    final seconds = int.tryParse(
      dotenv.env['MEALS_UPLOAD_TIMEOUT_SECONDS'] ?? '',
    );
    return Duration(seconds: seconds != null && seconds > 0 ? seconds : 90);
  }

  static bool _parseBool(String? value) {
    final normalized = value?.trim().toLowerCase();
    return normalized == 'true' || normalized == '1' || normalized == 'yes';
  }

  static bool _parseFalse(String? value) {
    final normalized = value?.trim().toLowerCase();
    return normalized == 'false' || normalized == '0' || normalized == 'no';
  }
}
