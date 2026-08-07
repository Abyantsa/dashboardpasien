import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/services/api_service.dart';
import 'package:dashboard_pasien/services/storage_service.dart';
import 'package:dashboard_pasien/providers/queue_provider.dart';
import 'package:dashboard_pasien/providers/patient_provider.dart';
import 'package:dashboard_pasien/screens/home_screen.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';

import 'helpers/mock_client.dart';
import 'helpers/test_widget.dart';

void main() {
  late StorageService storage;
  late DateTime today;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = await StorageService.create();
    today = DateTime(2024, 1, 15);
  });

  Patient makePatient(
    String id, {
    String name = 'John Doe',
    int queueNumber = 1,
  }) {
    return Patient(
      id: id,
      name: name,
      age: 30,
      complaint: 'Fever',
      phoneNumber: '08123456789',
      registeredAt: DateTime(2024, 1, 15, 9, 0),
      status: QueueStatus.waiting,
      queueNumber: queueNumber,
      queueDate: today,
    );
  }

  QueueProvider makeProvider({required DailyQueue? queue, bool fail = false}) {
    final client = MockClient((request) {
      if (fail) {
        return {'throw': http.ClientException('network down')};
      }
      return {'data': queue!.toJson()};
    });
    final api = ApiService(
      baseUrl: 'https://script.google.com/macros/s/test/exec',
      client: client,
    );
    return QueueProvider(api: api, storage: storage);
  }

  PatientProvider makePatientProvider() {
    final client = MockClient(
      (request) => {
        'data': {'ok': true},
      },
    );
    final api = ApiService(
      baseUrl: 'https://script.google.com/macros/s/test/exec',
      client: client,
    );
    return PatientProvider(api: api, storage: storage);
  }

  testWidgets('shows patients in the queue', (tester) async {
    final queue = DailyQueue.empty(today)
        .addPatient(makePatient('p1', name: 'Budi Santoso'))
        .addPatient(makePatient('p2', name: 'Siti Aminah', queueNumber: 2));
    final qp = makeProvider(queue: queue);

    await tester.pumpWidget(
      wrapWithProviders(
        queueProvider: qp,
        patientProvider: makePatientProvider(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Siti Aminah'), findsOneWidget);
  });

  testWidgets('shows queue number and status label', (tester) async {
    final queue = DailyQueue.empty(today).addPatient(makePatient('p1'));
    final qp = makeProvider(queue: queue);

    await tester.pumpWidget(
      wrapWithProviders(
        queueProvider: qp,
        patientProvider: makePatientProvider(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget); // queue number
    expect(find.text('Menunggu'), findsOneWidget); // status label
  });

  testWidgets('shows empty state when queue is empty', (tester) async {
    final qp = makeProvider(queue: DailyQueue.empty(today));

    await tester.pumpWidget(
      wrapWithProviders(
        queueProvider: qp,
        patientProvider: makePatientProvider(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('kosong', findRichText: true), findsOneWidget);
  });

  testWidgets('shows error message when load fails', (tester) async {
    final qp = makeProvider(queue: null, fail: true);

    await tester.pumpWidget(
      wrapWithProviders(
        queueProvider: qp,
        patientProvider: makePatientProvider(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal', findRichText: true), findsWidgets);
  });

  testWidgets('shows loading indicator while fetching', (tester) async {
    final queue = DailyQueue.empty(today);
    final qp = QueueProvider(
      api: ApiService(
        baseUrl: 'https://script.google.com/macros/s/test/exec',
        client: MockClient(
          (request) => {
            'data': queue.toJson(),
            'delay': const Duration(milliseconds: 100),
          },
        ),
      ),
      storage: storage,
    );

    await tester.pumpWidget(
      wrapWithProviders(
        queueProvider: qp,
        patientProvider: makePatientProvider(),
        child: const HomeScreen(),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('FAB navigates to AddPatientScreen', (tester) async {
    final queue = DailyQueue.empty(today).addPatient(makePatient('p1'));
    final qp = makeProvider(queue: queue);

    await tester.pumpWidget(
      wrapWithProviders(
        queueProvider: qp,
        patientProvider: makePatientProvider(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Tambah Pasien'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('history action navigates to QueueHistoryScreen', (tester) async {
    final queue = DailyQueue.empty(today).addPatient(makePatient('p1'));
    final qp = makeProvider(queue: queue);

    await tester.pumpWidget(
      wrapWithProviders(
        queueProvider: qp,
        patientProvider: makePatientProvider(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Antrian'), findsOneWidget);
  });
}
