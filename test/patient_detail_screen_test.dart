import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/services/api_service.dart';
import 'package:dashboard_pasien/services/storage_service.dart';
import 'package:dashboard_pasien/providers/queue_provider.dart';
import 'package:dashboard_pasien/providers/patient_provider.dart';
import 'package:dashboard_pasien/screens/patient_detail_screen.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';

import 'helpers/mock_client.dart';
import 'helpers/test_widget.dart';

void main() {
  late StorageService storage;
  late DateTime today;
  late QueueProvider queueProvider;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await StorageService.create();
    today = DateTime(2024, 1, 15);
  });

  Patient makePatient({QueueStatus status = QueueStatus.waiting}) {
    return Patient(
      id: 'p1',
      name: 'Budi Santoso',
      age: 30,
      complaint: 'Demam tinggi',
      phoneNumber: '08123456789',
      registeredAt: DateTime(2024, 1, 15, 9, 30),
      status: status,
      queueNumber: 3,
      queueDate: today,
    );
  }

  Future<void> pumpScreen(WidgetTester tester, Patient patient) async {
    final client = MockClient((request) {
      if (request.url.path.endsWith('/api/queue')) {
        return {'data': DailyQueue.empty(today).addPatient(patient).toJson()};
      }
      if (request.method == 'PUT') {
        return {'data': jsonDecode((request as http.Request).body)};
      }
      return {'throw': http.ClientException('unexpected')};
    });
    final api = ApiService(
      baseUrl: 'https://script.google.com/macros/s/test/exec',
      client: client,
    );
    queueProvider = QueueProvider(api: api, storage: storage);
    await queueProvider.loadQueue(today);
    final patientProvider = PatientProvider(api: api, storage: storage);

    await tester.pumpWidget(
      wrapWithProviders(
        queueProvider: queueProvider,
        patientProvider: patientProvider,
        child: PatientDetailScreen(patient: patient),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows patient details', (tester) async {
    await pumpScreen(tester, makePatient());

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
    expect(find.text('Demam tinggi'), findsOneWidget);
    expect(find.text('08123456789'), findsOneWidget);
    expect(find.text('3'), findsOneWidget); // queue number
  });

  testWidgets('shows current status and call/skip actions when waiting', (
    tester,
  ) async {
    await pumpScreen(tester, makePatient());

    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.text('Panggil'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);
    expect(find.text('Layani'), findsNothing);
  });

  testWidgets('tapping Panggil updates status to called', (tester) async {
    await pumpScreen(tester, makePatient());

    await tester.tap(find.text('Panggil'));
    await tester.pumpAndSettle();

    expect(find.text('Dipanggil'), findsOneWidget);
    expect(find.text('Layani'), findsOneWidget);
    expect(
      queueProvider.queue!.patients.first.status,
      equals(QueueStatus.called),
    );
  });

  testWidgets('tapping Batal updates status to cancelled', (tester) async {
    await pumpScreen(tester, makePatient());

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(find.text('Batal'), findsOneWidget); // status label
    expect(
      queueProvider.queue!.patients.first.status,
      equals(QueueStatus.cancelled),
    );
    expect(find.text('Panggil'), findsNothing);
  });

  testWidgets('served patient shows served status without actions', (
    tester,
  ) async {
    await pumpScreen(tester, makePatient(status: QueueStatus.served));

    expect(find.text('Dilayani'), findsOneWidget);
    expect(find.text('Panggil'), findsNothing);
    expect(find.text('Layani'), findsNothing);
    expect(find.text('Batal'), findsNothing);
  });
}
