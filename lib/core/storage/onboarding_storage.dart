import 'package:shared_preferences/shared_preferences.dart';

abstract class OnboardingStorage {
  Future<bool> isComplete(int userId);
  Future<void> markComplete(int userId);
}

class SharedOnboardingStorage implements OnboardingStorage {
  SharedOnboardingStorage({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;
  String _key(int userId) => 'movemind_onboarding_v1_$userId';

  @override
  Future<bool> isComplete(int userId) async =>
      await _preferences.getBool(_key(userId)) ?? false;

  @override
  Future<void> markComplete(int userId) =>
      _preferences.setBool(_key(userId), true);
}
