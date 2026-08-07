import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/main.dart';
import 'package:dashboard_pasien/services/api_service.dart';
import 'package:dashboard_pasien/services/storage_service.dart';
import 'package:dashboard_pasien/providers/queue_provider.dart';
import 'package:dashboard_pasien/providers/patient_provider.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/utils/constants.dart';

import 'helpers/mock_client.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('app boots and shows home screen title', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();
    final today = DateTime(2024, 1, 15);
    final client = MockClient((request) {
      return {'data': DailyQueue.empty(today).toJson()};
    });
    final api = ApiService(
      baseUrl: 'https://script.google.com/macros/s/test/exec',
      client: client,
    );

    await tester.pumpWidget(
      DashboardPasienApp(
        queueProvider: QueueProvider(api: api, storage: storage),
        patientProvider: PatientProvider(api: api, storage: storage),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(appName), findsOneWidget);
  });
}
