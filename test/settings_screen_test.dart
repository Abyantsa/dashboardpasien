import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/core/theme/app_theme.dart';
import 'package:dashboard_pasien/core/theme/theme_mode_store.dart';
import 'package:dashboard_pasien/screens/features/settings/settings_screen.dart';
import 'package:dashboard_pasien/viewmodels/settings_viewmodel.dart';

Widget harness(SettingsViewModel settings) {
  return MultiProvider(
    providers: [ChangeNotifierProvider.value(value: settings)],
    child: Builder(builder: (context) {
      final s = context.watch<SettingsViewModel>();
      return MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: s.themeMode,
        home: const SettingsScreen(),
      );
    }),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows app info and dark mode switch', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsViewModel(store: ThemeModeStore(prefs));

    await tester.pumpWidget(harness(settings));

    expect(find.text('Mode Gelap'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
  });

  testWidgets('toggling the switch switches to dark theme', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsViewModel(store: ThemeModeStore(prefs));

    await tester.pumpWidget(harness(settings));

    final context = tester.element(find.byType(SettingsScreen));
    expect(Theme.of(context).brightness, equals(Brightness.light));

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    final contextAfter = tester.element(find.byType(SettingsScreen));
    expect(Theme.of(contextAfter).brightness, equals(Brightness.dark));
  });
}
