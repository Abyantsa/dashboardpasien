import 'package:flutter_test/flutter_test.dart';
import 'package:dashboard_pasien/viewmodels/patient_viewmodel.dart';
import 'package:dashboard_pasien/models/patient.dart';

import 'helpers/fake_services.dart';

void main() {
  late DateTime testDate;

  setUp(() {
    testDate = DateTime(2024, 1, 15);
  });

  Patient makePatient(String id, {QueueStatus status = QueueStatus.waiting}) {
    return Patient(
      id: id,
      name: 'John Doe',
      age: 30,
      complaint: 'Fever',
      phoneNumber: '08123456789',
      registeredAt: DateTime(testDate.year, testDate.month, testDate.day, 9),
      status: status,
      queueNumber: 1,
      queueDate: testDate,
    );
  }

  group('addPatient', () {
    test('creates patient via the service', () async {
      final service = FakePatientService();
      final viewModel = PatientViewModel(service: service);
      final patient = makePatient('p1');

      final created = await viewModel.addPatient(patient);

      expect(created.id, equals('p1'));
      expect(service.createCount, equals(1));
      expect(service.created, contains(patient));
    });

    test('rethrows service failures', () async {
      final service = FakePatientService(fail: true);
      final viewModel = PatientViewModel(service: service);

      expect(
        () => viewModel.addPatient(makePatient('p1')),
        throwsException,
      );
    });
  });

  group('updateStatus', () {
    test('updates patient status via the service', () async {
      final service = FakePatientService(patients: [makePatient('p1')]);
      final viewModel = PatientViewModel(service: service);

      final updated = await viewModel.updateStatus('p1', QueueStatus.called);

      expect(updated.status, equals(QueueStatus.called));
      expect(service.created.first.status, equals(QueueStatus.called));
    });

    test('rethrows service failures', () async {
      final service = FakePatientService(fail: true);
      final viewModel = PatientViewModel(service: service);

      expect(
        () => viewModel.updateStatus('p1', QueueStatus.served),
        throwsException,
      );
    });
  });
}
