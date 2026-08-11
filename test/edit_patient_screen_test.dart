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
      age: 30,
      complaint: 'Fever',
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
    final (qvm, _) = await pumpWithEdit(
      tester,
      child: AddPatientScreen(patient: makePatient('p1')),
    );

    expect(find.text('Edit Pasien'), findsOneWidget);
    expect(find.text('John Doe'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
    expect(find.text('Fever'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('nameField')),
      'Budi Baru',
    );
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(qvm.queue!.patients.first.name, equals('Budi Baru'));
    expect(find.byType(AddPatientScreen), findsNothing);
  });

  testWidgets('detail screen edit action updates displayed patient', (
    tester,
  ) async {
    final (_, _) = await pumpWithEdit(
      tester,
      child: PatientDetailScreen(patient: makePatient('p1')),
    );

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();

    expect(find.text('Edit Pasien'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('nameField')),
      'Nama Baru',
    );
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.text('Nama Baru'), findsOneWidget);
    expect(find.text('John Doe'), findsNothing);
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
