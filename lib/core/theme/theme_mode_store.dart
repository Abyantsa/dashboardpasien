import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the user's theme choice in local storage.
class ThemeModeStore {
  ThemeModeStore(this._prefs);

  static const String key = 'theme_mode';

  final SharedPreferences _prefs;

  ThemeMode load() {
    return _prefs.getString(key) == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> save(ThemeMode mode) async {
    await _prefs.setString(key, mode.name);
  }
}
