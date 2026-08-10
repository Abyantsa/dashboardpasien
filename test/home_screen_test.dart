import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/patient_viewmodel.dart';
import 'package:dashboard_pasien/screens/main/home_screen.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

import 'helpers/fake_services.dart';
import 'helpers/test_widget.dart';

void main() {
  late DateTime today;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() {
    today = AppDateUtils.today();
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
      registeredAt: DateTime(today.year, today.month, today.day, 9, 0),
      status: QueueStatus.waiting,
      queueNumber: queueNumber,
      queueDate: today,
    );
  }

  QueueViewModel makeViewModel({List<Patient>? patients, bool fail = false}) {
    return QueueViewModel(
      service: FakeQueueService(patients: patients, fail: fail),
      initialDate: today,
    );
  }

  PatientViewModel makePatientViewModel() {
    return PatientViewModel(service: FakePatientService());
  }

  testWidgets('shows patients in the queue', (tester) async {
    final qvm = makeViewModel(patients: [
      makePatient('p1', name: 'Budi Santoso'),
      makePatient('p2', name: 'Siti Aminah', queueNumber: 2),
    ]);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Siti Aminah'), findsOneWidget);
  });

  testWidgets('shows queue number and status label', (tester) async {
    final qvm = makeViewModel(patients: [makePatient('p1')]);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget); // queue number
    expect(find.text('Menunggu'), findsOneWidget); // status label
  });

  testWidgets('shows empty state when queue is empty', (tester) async {
    final qvm = makeViewModel();

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('kosong', findRichText: true), findsOneWidget);
  });

  testWidgets('shows error message when load fails', (tester) async {
    final qvm = makeViewModel(fail: true);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal', findRichText: true), findsWidgets);
  });

  testWidgets('shows loading indicator while fetching', (tester) async {
    final qvm = QueueViewModel(
      service: FakeQueueService(patients: [], delay: const Duration(
        milliseconds: 100,
      )),
      initialDate: today,
    );

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('FAB navigates to AddPatientScreen', (tester) async {
    final qvm = makeViewModel(patients: [makePatient('p1')]);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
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
    final qvm = makeViewModel(patients: [makePatient('p1')]);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Antrian'), findsOneWidget);
  });
}
