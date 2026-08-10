import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/patient_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/settings_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/stats_viewmodel.dart';
import 'package:dashboard_pasien/core/theme/theme_mode_store.dart';
import 'package:dashboard_pasien/core/constants/app_constants.dart';
import 'package:dashboard_pasien/screens/main/main_navigation_screen.dart';
import 'package:dashboard_pasien/screens/features/queue_history/queue_history_screen.dart';
import 'package:dashboard_pasien/screens/features/settings/settings_screen.dart';

import 'helpers/fake_services.dart';

void main() {
  late SettingsViewModel settings;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    settings = SettingsViewModel(store: ThemeModeStore(prefs));
  });

  Future<Widget> buildApp() async {
    final queueViewModel = QueueViewModel(service: FakeQueueService());
    final patientViewModel = PatientViewModel(service: FakePatientService());
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: queueViewModel),
        ChangeNotifierProvider.value(value: patientViewModel),
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: StatsViewModel(service: FakeQueueService())),
      ],
      child: MaterialApp(home: const MainNavigationScreen()),
    );
  }

  testWidgets('shows three bottom navigation destinations', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Antrian'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
  });

  testWidgets('starts on the Antrian tab (home screen)', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();

    expect(find.text(appName), findsOneWidget);
  });

  testWidgets('tapping Riwayat opens the history screen', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();

    expect(find.byType(QueueHistoryScreen), findsOneWidget);
    expect(find.text('Riwayat Antrian'), findsOneWidget);
  });

  testWidgets('tapping Pengaturan opens the settings screen', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Mode Gelap'), findsOneWidget);
  });
}
