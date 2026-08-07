import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/services/api_service.dart';
import 'package:dashboard_pasien/services/storage_service.dart';
import 'package:dashboard_pasien/providers/queue_provider.dart';
import 'package:dashboard_pasien/providers/patient_provider.dart';
import 'package:dashboard_pasien/screens/queue_history_screen.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';

import 'helpers/mock_client.dart';
import 'helpers/test_widget.dart';

void main() {
  late StorageService storage;
  late DateTime today;
  late DateTime yesterday;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await StorageService.create();
    today = DateTime(2024, 1, 15);
    yesterday = DateTime(2024, 1, 14);
  });

  Patient makePatient(String id, {String name = 'John Doe'}) {
    return Patient(
      id: id,
      name: name,
      age: 30,
      complaint: 'Fever',
      phoneNumber: '08123456789',
      registeredAt: DateTime(2024, 1, 14, 9, 0),
      status: QueueStatus.waiting,
      queueNumber: 1,
      queueDate: yesterday,
    );
  }

  QueueProvider makeProvider({
    required List<DailyQueue> history,
    bool fail = false,
  }) {
    final client = MockClient((request) {
      if (fail) {
        return {'throw': http.ClientException('network down')};
      }
      return {'data': history.map((q) => q.toJson()).toList()};
    });
    return QueueProvider(
      api: ApiService(
        baseUrl: 'https://script.google.com/macros/s/test/exec',
        client: client,
      ),
      storage: storage,
    );
  }

  PatientProvider makePatientProvider() {
    return PatientProvider(
      api: ApiService(
        baseUrl: 'https://script.google.com/macros/s/test/exec',
        client: MockClient(
          (request) => {
            'data': {'ok': true},
          },
        ),
      ),
      storage: storage,
    );
  }

  Future<void> pumpScreen(WidgetTester tester, QueueProvider qp) async {
    await tester.pumpWidget(
      wrapWithProviders(
        queueProvider: qp,
        patientProvider: makePatientProvider(),
        child: const QueueHistoryScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows history days with patient counts', (tester) async {
    final qToday = DailyQueue.empty(
      today,
    ).addPatient(makePatient('p1', name: 'Budi'));
    final qYesterday = DailyQueue.empty(yesterday);
    final qp = makeProvider(history: [qToday, qYesterday]);

    await pumpScreen(tester, qp);

    expect(find.text('15 Januari 2024'), findsOneWidget);
    expect(find.text('1 pasien'), findsOneWidget);
    expect(find.text('14 Januari 2024'), findsOneWidget);
    expect(find.text('0 pasien'), findsOneWidget);
  });

  testWidgets('shows empty state when no history', (tester) async {
    final qp = makeProvider(history: []);

    await pumpScreen(tester, qp);

    expect(find.textContaining('kosong', findRichText: true), findsOneWidget);
  });

  testWidgets('shows error state when load fails', (tester) async {
    final qp = makeProvider(history: [], fail: true);

    await pumpScreen(tester, qp);

    expect(find.textContaining('Gagal', findRichText: true), findsWidgets);
  });

  testWidgets('tapping a day shows that day queue in a sheet', (tester) async {
    final qYesterday = DailyQueue.empty(yesterday)
        .addPatient(makePatient('p1', name: 'Siti Aminah'))
        .addPatient(makePatient('p2', name: 'Dewi Lestari'));
    final qp = makeProvider(history: [qYesterday]);

    await pumpScreen(tester, qp);

    await tester.tap(find.text('14 Januari 2024'));
    await tester.pumpAndSettle();

    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('Dewi Lestari'), findsOneWidget);
  });
}
