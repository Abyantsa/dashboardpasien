import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/core/theme/theme_mode_store.dart';
import 'package:dashboard_pasien/viewmodels/settings_viewmodel.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('starts with light theme when nothing stored', () async {
    final prefs = await SharedPreferences.getInstance();
    final vm = SettingsViewModel(store: ThemeModeStore(prefs));

    expect(vm.themeMode, equals(ThemeMode.light));
  });

  test('restores saved dark theme on startup', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
    final prefs = await SharedPreferences.getInstance();
    final vm = SettingsViewModel(store: ThemeModeStore(prefs));

    expect(vm.themeMode, equals(ThemeMode.dark));
  });

  test('setThemeMode notifies listeners and persists', () async {
    final prefs = await SharedPreferences.getInstance();
    final vm = SettingsViewModel(store: ThemeModeStore(prefs));
    var notified = 0;
    vm.addListener(() => notified++);

    vm.setThemeMode(ThemeMode.dark);

    expect(vm.themeMode, equals(ThemeMode.dark));
    expect(notified, equals(1));
    expect(prefs.getString('theme_mode'), equals('dark'));
  });

  test('toggleTheme flips between light and dark', () async {
    final prefs = await SharedPreferences.getInstance();
    final vm = SettingsViewModel(store: ThemeModeStore(prefs));

    vm.toggleTheme();
    expect(vm.themeMode, equals(ThemeMode.dark));

    vm.toggleTheme();
    expect(vm.themeMode, equals(ThemeMode.light));
  });
}
