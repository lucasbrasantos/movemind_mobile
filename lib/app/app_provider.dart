import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import 'theme/app_theme.dart';

class AppProvider with ChangeNotifier {
  bool _initialized = false;
  final ThemeData _theme = AppTheme.movemind();

  bool get initialized => _initialized;
  ThemeData get theme => _theme;
  String get brandName => AppConfig.appName;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    notifyListeners();
  }
}
