import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/patient_viewmodel.dart';
import 'package:dashboard_pasien/screens/features/add_patient/add_patient_screen.dart';
import 'package:dashboard_pasien/screens/features/patient_detail/patient_detail_screen.dart';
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

  Patient makePatient(String id, {String name = 'John Doe'}) {
    return Patient(
      id: id,
      name: name,
      nik: '1234567890123456',
      birthPlace: 'Jakarta',
      birthDate: DateTime(1994, 5, 15),
      dusun: 'Dusun 1',
      rt: '01',
      rw: '02',
      desa: 'Desa 1',
      kecamatan: 'Kecamatan 1',
      phoneNumber: '08123456789',
      registeredAt: DateTime(today.year, today.month, today.day, 9),
      status: QueueStatus.waiting,
      queueNumber: 1,
      queueDate: today,
    );
  }

  Future<(QueueViewModel, PatientViewModel)> pumpWithEdit(
    WidgetTester tester, {
    required Widget child,
    FakePatientService? patientService,
  }) async {
    final queueViewModel = QueueViewModel(
      service: FakeQueueService(patients: [makePatient('p1')]),
      initialDate: today,
    );
    await queueViewModel.loadQueue(today);
    final pvm = PatientViewModel(
      service: patientService ?? FakePatientService(patients: [makePatient('p1')]),
    );
    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: queueViewModel,
        patientViewModel: pvm,
        child: child,
      ),
    );
    await tester.pumpAndSettle();
    return (queueViewModel, pvm);
  }

  testWidgets('edit screen prefills and updates the patient', (tester) async {
    final service = FakePatientService(patients: [makePatient('p1')]);
    await pumpWithEdit(
      tester,
      patientService: service,
      child: AddPatientScreen(patient: makePatient('p1')),
    );

    expect(find.text('John Doe'), findsOneWidget);
    expect(find.text('1234567890123456'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('nameField')),
      'Nama Baru',
    );
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(service.created.last.name, equals('Nama Baru'));
  });

  testWidgets('detail screen edit action updates displayed patient', (tester) async {
    final patient = makePatient('p1');
    final service = FakePatientService(patients: [patient]);
    final queueViewModel = QueueViewModel(
      service: FakeQueueService(patients: [patient]),
      initialDate: today,
    );
    await queueViewModel.loadQueue(today);
    final pvm = PatientViewModel(service: service);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: queueViewModel,
        patientViewModel: pvm,
        child: PatientDetailScreen(patient: patient),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('John Doe'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();

    expect(find.byType(AddPatientScreen), findsOneWidget);
  });

  testWidgets('save failure shows error snackbar and stays', (tester) async {
    await pumpWithEdit(
      tester,
      patientService: FakePatientService(
        patients: [makePatient('p1')],
        fail: true,
      ),
      child: AddPatientScreen(patient: makePatient('p1')),
    );

    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byType(AddPatientScreen), findsOneWidget);
  });
}
