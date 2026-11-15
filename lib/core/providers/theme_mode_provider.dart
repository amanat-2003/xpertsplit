import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/app_logger.dart';

/// App-wide light / dark / system choice, remembered between launches.
class ThemeModeProvider extends ChangeNotifier {
  ThemeModeProvider._(this._mode);

  static const String _key = 'theme_mode';

  ThemeMode _mode;
  ThemeMode get mode => _mode;

  /// Reads the saved choice before the first frame, so there is no flash of
  /// the wrong theme. Falls back to system if storage is unavailable.
  static Future<ThemeModeProvider> load() async {
    var mode = ThemeMode.system;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key);
      mode = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
      appLogger.logGreen('ThemeModeProvider: loaded ${mode.name}');
    } catch (e) {
      appLogger.logYellow('ThemeModeProvider: could not read saved mode: $e');
    }
    return ThemeModeProvider._(mode);
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, mode.name);
    } catch (e) {
      appLogger.logYellow('ThemeModeProvider: could not save mode: $e');
    }
  }
}
