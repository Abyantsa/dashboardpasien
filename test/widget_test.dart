import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/main.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/patient_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/settings_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/stats_viewmodel.dart';
import 'package:dashboard_pasien/core/theme/theme_mode_store.dart';
import 'package:dashboard_pasien/core/constants/app_constants.dart';

import 'helpers/fake_services.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('app boots and shows home screen title', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final queueViewModel = QueueViewModel(service: FakeQueueService());
    final patientViewModel = PatientViewModel(service: FakePatientService());
    final statsViewModel = StatsViewModel(service: FakeQueueService());
    final settingsViewModel = SettingsViewModel(store: ThemeModeStore(prefs));

    await tester.pumpWidget(
      DashboardPasienApp(
        queueViewModel: queueViewModel,
        patientViewModel: patientViewModel,
        statsViewModel: statsViewModel,
        settingsViewModel: settingsViewModel,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(appName), findsOneWidget);
  });
}
