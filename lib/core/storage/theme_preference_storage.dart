import 'package:shared_preferences/shared_preferences.dart';

abstract class ThemePreferenceStorage {
  Future<String?> read();
  Future<void> write(String mode);
}

class SharedThemePreferenceStorage implements ThemePreferenceStorage {
  SharedThemePreferenceStorage({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const storageKey = 'movemind_theme_mode';
  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read() => _preferences.getString(storageKey);

  @override
  Future<void> write(String mode) => _preferences.setString(storageKey, mode);
}
