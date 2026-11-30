import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MealNoticeSettings extends ChangeNotifier {
  MealNoticeSettings({SharedPreferencesAsync? preferences})
    : _preferences = preferences;

  static const _key = 'movemind_meal_analysis_notice';
  SharedPreferencesAsync? _preferences;
  SharedPreferencesAsync get _storage =>
      _preferences ??= SharedPreferencesAsync();
  bool _disposed = false;
  bool _enabled = false;
  bool _loaded = false;
  bool _saving = false;
  bool _saveFailed = false;

  bool get enabled => _enabled;
  bool get loaded => _loaded;
  bool get saving => _saving;
  bool get saveFailed => _saveFailed;

  Future<void> load() async {
    var enabled = true;
    try {
      enabled = await _storage.getBool(_key) ?? true;
    } catch (_) {
      // A preferência local não impede a abertura do aplicativo.
    }
    if (_disposed) return;
    _enabled = enabled;
    _loaded = true;
    notifyListeners();
  }

  Future<void> setEnabled(bool value) async {
    if (!_loaded || _saving) return;
    _enabled = value;
    _saving = true;
    _saveFailed = false;
    notifyListeners();
    try {
      await _storage.setBool(_key, value);
    } catch (_) {
      _saveFailed = true;
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
