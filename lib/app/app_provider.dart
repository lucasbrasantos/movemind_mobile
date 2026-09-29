import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/storage/theme_preference_storage.dart';

class AppProvider with ChangeNotifier {
  AppProvider({
    required ThemePreferenceStorage themeStorage,
    bool systemEnabled = true,
    bool darkEnabled = true,
    bool lightEnabled = true,
  }) : _themeStorage = themeStorage,
       _systemEnabled = systemEnabled,
       _darkEnabled = darkEnabled,
       _lightEnabled = lightEnabled {
    if (!systemEnabled && !darkEnabled && !lightEnabled) {
      throw ArgumentError('Pelo menos um modo de tema deve estar ativo.');
    }
    _themeMode = enabledThemeModes.first;
  }

  final ThemePreferenceStorage _themeStorage;
  bool _systemEnabled;
  bool _darkEnabled;
  bool _lightEnabled;
  late ThemeMode _themeMode;
  bool _initialized = false;
  Future<void>? _initialization;
  Future<bool> _pendingWrite = Future.value(true);

  bool get initialized => _initialized;
  ThemeMode get themeMode => _themeMode;
  bool get systemEnabled => _systemEnabled;
  bool get darkEnabled => _darkEnabled;
  bool get lightEnabled => _lightEnabled;
  String get brandName => AppConfig.appName;

  List<ThemeMode> get enabledThemeModes => List.unmodifiable([
    if (_systemEnabled) ThemeMode.system,
    if (_darkEnabled) ThemeMode.dark,
    if (_lightEnabled) ThemeMode.light,
  ]);

  bool isThemeModeEnabled(ThemeMode mode) => switch (mode) {
    ThemeMode.system => _systemEnabled,
    ThemeMode.dark => _darkEnabled,
    ThemeMode.light => _lightEnabled,
  };

  Future<void> initialize() => _initialization ??= _loadTheme();

  Future<void> _loadTheme() async {
    String? saved;
    try {
      saved = await _themeStorage.read();
    } catch (_) {
      // Theme preferences must not prevent the application from starting.
      _initialized = true;
      notifyListeners();
      return;
    }
    final requested = switch (saved) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };
    _themeMode = _normalize(requested);
    if (saved != null && saved != _valueOf(_themeMode)) {
      await _persist(_themeMode);
    }
    _initialized = true;
    notifyListeners();
  }

  Future<bool> setThemeMode(ThemeMode mode) {
    if (!isThemeModeEnabled(mode)) return Future.value(false);
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
    }
    // Saving again also allows callers to retry a previous failed write.
    return _persist(mode);
  }

  Future<bool> cycleThemeMode() {
    final modes = enabledThemeModes;
    if (modes.length == 1) return Future.value(true);
    return setThemeMode(modes[(modes.indexOf(_themeMode) + 1) % modes.length]);
  }

  Future<bool> setThemeModeEnabled(ThemeMode mode, bool enabled) {
    if (isThemeModeEnabled(mode) == enabled) return Future.value(true);
    if (!enabled && enabledThemeModes.length == 1) return Future.value(false);
    switch (mode) {
      case ThemeMode.system:
        _systemEnabled = enabled;
      case ThemeMode.dark:
        _darkEnabled = enabled;
      case ThemeMode.light:
        _lightEnabled = enabled;
    }
    final previous = _themeMode;
    _themeMode = _normalize(previous);
    notifyListeners();
    return previous == _themeMode ? Future.value(true) : _persist(_themeMode);
  }

  Future<bool> toggleThemeModeEnabled(ThemeMode mode) =>
      setThemeModeEnabled(mode, !isThemeModeEnabled(mode));

  ThemeMode _normalize(ThemeMode mode) =>
      isThemeModeEnabled(mode) ? mode : enabledThemeModes.first;

  Future<bool> _persist(ThemeMode mode) {
    _pendingWrite = _pendingWrite.then((_) async {
      try {
        await _themeStorage.write(_valueOf(mode));
        return true;
      } catch (_) {
        return false;
      }
    });
    return _pendingWrite;
  }

  static String _valueOf(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'system',
    ThemeMode.dark => 'dark',
    ThemeMode.light => 'light',
  };
}
