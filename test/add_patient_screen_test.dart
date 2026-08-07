import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/services/api_service.dart';
import 'package:dashboard_pasien/services/storage_service.dart';
import 'package:dashboard_pasien/providers/queue_provider.dart';
import 'package:dashboard_pasien/providers/patient_provider.dart';
import 'package:dashboard_pasien/screens/add_patient_screen.dart';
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
    queueProvider = QueueProvider(
      api: ApiService(
        baseUrl: 'https://script.google.com/macros/s/test/exec',
        client: MockClient((request) {
          if (request.url.path.endsWith('/api/queue')) {
            return {'data': DailyQueue.empty(today).toJson()};
          }
          return {'data': jsonDecode((request as http.Request).body)};
        }),
      ),
      storage: storage,
    );
    await queueProvider.loadQueue(today);
  });

  PatientProvider makePatientProvider() {
    return PatientProvider(
      api: ApiService(
        baseUrl: 'https://script.google.com/macros/s/test/exec',
        client: MockClient((request) {
          if (request.url.path.endsWith('/api/sync')) {
            return {
              'data': {'ok': true},
            };
          }
          if (request.method == 'POST') {
            return {'data': jsonDecode((request as http.Request).body)};
          }
          return {'throw': http.ClientException('unexpected')};
        }),
      ),
      storage: storage,
    );
  }

  Future<void> pumpScreen(WidgetTester tester, PatientProvider pp) async {
    await tester.pumpWidget(
      wrapWithProviders(
        queueProvider: queueProvider,
        patientProvider: pp,
        child: const AddPatientScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillManualForm(
    WidgetTester tester, {
    String name = 'Budi Santoso',
    String age = '30',
    String complaint = 'Demam',
    String phone = '08123456789',
  }) async {
    await tester.enterText(find.byKey(const ValueKey('nameField')), name);
    await tester.enterText(find.byKey(const ValueKey('ageField')), age);
    await tester.enterText(
      find.byKey(const ValueKey('complaintField')),
      complaint,
    );
    await tester.enterText(find.byKey(const ValueKey('phoneField')), phone);
  }

  testWidgets('renders manual form and template tabs', (tester) async {
    await pumpScreen(tester, makePatientProvider());

    expect(find.text('Form Manual'), findsOneWidget);
    expect(find.text('Template Teks'), findsOneWidget);
    expect(find.byKey(const ValueKey('nameField')), findsOneWidget);
  });

  testWidgets('manual form shows validation errors when empty', (tester) async {
    await pumpScreen(tester, makePatientProvider());

    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.text('Nama wajib diisi'), findsOneWidget);
    expect(find.text('Umur wajib diisi'), findsOneWidget);
    expect(find.text('Keluhan wajib diisi'), findsOneWidget);
  });

  testWidgets('manual form adds patient and pops the screen', (tester) async {
    final pp = makePatientProvider();
    await pumpScreen(tester, pp);

    await fillManualForm(tester);
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.byType(AddPatientScreen), findsNothing);
    expect(queueProvider.queue!.patientCount, equals(1));
    expect(queueProvider.queue!.patients.first.name, equals('Budi Santoso'));
    expect(queueProvider.queue!.patients.first.age, equals(30));
  });

  testWidgets('template tab shows parse preview for valid template', (
    tester,
  ) async {
    await pumpScreen(tester, makePatientProvider());

    await tester.tap(find.text('Template Teks'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('templateField')),
      'Nama: Siti Aminah, Umur: 25, Keluhan: Sakit kepala, Telp: 082111',
    );
    await tester.tap(find.byKey(const ValueKey('parseButton')));
    await tester.pumpAndSettle();

    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
    expect(find.text('Sakit kepala'), findsOneWidget);
  });

  testWidgets('template tab shows errors for invalid template', (tester) async {
    await pumpScreen(tester, makePatientProvider());

    await tester.tap(find.text('Template Teks'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('templateField')),
      'Umur: 25, Keluhan: Sakit kepala',
    );
    await tester.tap(find.byKey(const ValueKey('parseButton')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nama'), findsWidgets);
  });

  testWidgets('template submit adds patient and pops the screen', (
    tester,
  ) async {
    final pp = makePatientProvider();
    await pumpScreen(tester, pp);

    await tester.tap(find.text('Template Teks'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('templateField')),
      'Nama: Dewi Lestari, Umur: 40, Keluhan: Batuk',
    );
    await tester.tap(find.byKey(const ValueKey('parseButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.byType(AddPatientScreen), findsNothing);
    expect(queueProvider.queue!.patientCount, equals(1));
    expect(queueProvider.queue!.patients.first.name, equals('Dewi Lestari'));
  });

  testWidgets('manual form rejects age above 120', (tester) async {
    await pumpScreen(tester, makePatientProvider());

    await fillManualForm(tester, age: '200');
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.text('Umur tidak masuk akal'), findsOneWidget);
    expect(find.byType(AddPatientScreen), findsOneWidget);
  });

  testWidgets('blocks submit with a message when queue is not loaded', (
    tester,
  ) async {
    final unloadedQueue = QueueProvider(
      api: ApiService(
        baseUrl: 'https://script.google.com/macros/s/test/exec',
        client: MockClient(
          (request) => {'throw': http.ClientException('offline')},
        ),
      ),
      storage: storage,
    );

    await tester.pumpWidget(
      wrapWithProviders(
        queueProvider: unloadedQueue,
        patientProvider: makePatientProvider(),
        child: const AddPatientScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await fillManualForm(tester);
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(
      find.text('Antrian belum dimuat. Silakan muat ulang halaman.'),
      findsOneWidget,
    );
    expect(find.byType(AddPatientScreen), findsOneWidget);
  });

  testWidgets('double tap on submit only creates one patient', (tester) async {
    final delayedPatientProvider = PatientProvider(
      api: ApiService(
        baseUrl: 'https://script.google.com/macros/s/test/exec',
        client: MockClient((request) {
          if (request.method == 'POST') {
            return {
              'data': jsonDecode((request as http.Request).body),
              'delay': const Duration(milliseconds: 100),
            };
          }
          return {'throw': http.ClientException('unexpected')};
        }),
      ),
      storage: storage,
    );
    await pumpScreen(tester, delayedPatientProvider);

    await fillManualForm(tester);
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.byType(AddPatientScreen), findsNothing);
    expect(queueProvider.queue!.patientCount, equals(1));
  });

  testWidgets('template submit parses inline and proceeds without parse tap', (
    tester,
  ) async {
    await pumpScreen(tester, makePatientProvider());

    await tester.tap(find.text('Template Teks'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('templateField')),
      'Nama: Rina, Umur: 22, Keluhan: Pusing',
    );
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.byType(AddPatientScreen), findsNothing);
    expect(queueProvider.queue!.patients.first.name, equals('Rina'));
  });
}
