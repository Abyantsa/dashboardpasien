import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/patient_viewmodel.dart';
import 'package:dashboard_pasien/screens/features/patient_detail/patient_detail_screen.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

import 'helpers/fake_services.dart';
import 'helpers/test_widget.dart';

void main() {
  late DateTime today;
  late QueueViewModel queueViewModel;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    today = AppDateUtils.today();
  });

  Patient makePatient({QueueStatus status = QueueStatus.waiting}) {
    return Patient(
      id: 'p1',
      name: 'Budi Santoso',
      nik: '1234567890123456',
      birthPlace: 'Jakarta',
      birthDate: DateTime(1994, 5, 15),
      phoneNumber: '08123456789',
      registeredAt: DateTime(today.year, today.month, today.day, 9, 30),
      status: status,
      queueNumber: 3,
      queueDate: today,
    );
  }

  Future<void> pumpScreen(WidgetTester tester, Patient patient) async {
    final queueService = FakeQueueService(patients: [patient]);
    queueViewModel = QueueViewModel(service: queueService, initialDate: today);
    await queueViewModel.loadQueue(today);

    final patientService = FakePatientService(patients: [patient]);
    final patientViewModel = PatientViewModel(service: patientService);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: queueViewModel,
        patientViewModel: patientViewModel,
        child: PatientDetailScreen(patient: patient),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows patient details', (tester) async {
    await pumpScreen(tester, makePatient());

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('1234567890123456'), findsOneWidget);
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
      queueViewModel.queue!.patients.first.status,
      equals(QueueStatus.called),
    );
  });

  testWidgets('tapping Batal updates status to cancelled', (tester) async {
    await pumpScreen(tester, makePatient());

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(find.text('Batal'), findsOneWidget); // status label
    expect(
      queueViewModel.queue!.patients.first.status,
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

  testWidgets('confirming delete removes patient from queue and pops', (
    tester,
  ) async {
    await pumpScreen(tester, makePatient());

    await tester.tap(find.byIcon(Icons.delete));
    await tester.pumpAndSettle();

    expect(find.text('Hapus Pasien'), findsOneWidget);
    expect(find.textContaining('dihapus', findRichText: true), findsOneWidget);

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.byType(PatientDetailScreen), findsNothing);
    expect(queueViewModel.queue!.isEmpty, isTrue);
  });

  testWidgets('cancelling delete keeps the patient', (tester) async {
    await pumpScreen(tester, makePatient());

    await tester.tap(find.byIcon(Icons.delete));
    await tester.pumpAndSettle();

    expect(find.text('Hapus Pasien'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Batal'));
    await tester.pumpAndSettle();

    expect(find.byType(PatientDetailScreen), findsOneWidget);
    expect(queueViewModel.queue!.patients.length, equals(1));
  });
}
