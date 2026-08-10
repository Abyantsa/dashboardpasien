import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dashboard_pasien/core/theme/app_colors.dart';
import 'package:dashboard_pasien/core/theme/app_theme.dart';

void main() {
  group('AppTheme', () {
    test('light theme uses teal primary and light background', () {
      final theme = AppTheme.lightTheme;

      expect(theme.brightness, equals(Brightness.light));
      expect(theme.colorScheme.primary, equals(AppColors.primary));
      expect(theme.scaffoldBackgroundColor, equals(AppColors.background));
    });

    test('dark theme uses dark palette', () {
      final theme = AppTheme.darkTheme;

      expect(theme.brightness, equals(Brightness.dark));
      expect(theme.colorScheme.primary, equals(AppDarkColors.primary));
      expect(theme.scaffoldBackgroundColor, equals(AppDarkColors.background));
    });

    test('both themes expose material 3 navigation bar theme', () {
      expect(AppTheme.lightTheme.navigationBarTheme, isNotNull);
      expect(AppTheme.darkTheme.navigationBarTheme, isNotNull);
    });
  });
}
