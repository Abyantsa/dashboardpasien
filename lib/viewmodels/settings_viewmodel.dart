import 'package:flutter/material.dart';
import 'package:dashboard_pasien/core/theme/theme_mode_store.dart';

/// Holds application settings (currently theme mode).
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({required ThemeModeStore store})
    : _store = store,
      _themeMode = store.load();

  final ThemeModeStore _store;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    _store.save(mode);
  }

  void toggleTheme() {
    setThemeMode(
      _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }
}
