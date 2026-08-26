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
      nik: '1234567890123456',
      birthPlace: 'Jakarta',
      birthDate: DateTime(1994, 5, 15),
      dusun: 'Dusun 1',
      rt: '01',
      rw: '02',
      desa: 'Desa 1',
      kecamatan: 'Kecamatan 1',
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

  group('editPatient', () {
    test('updates editable fields via the service', () async {
      final service = FakePatientService(patients: [makePatient('p1')]);
      final viewModel = PatientViewModel(service: service);

      final updated = await viewModel.editPatient(
        'p1',
        name: 'Budi Santoso',
        nik: '6543210987654321',
        birthPlace: 'Bandung',
        birthDate: DateTime(1999, 10, 20),
        dusun: 'Dusun 2',
        rt: '03',
        rw: '04',
        desa: 'Desa 2',
        kecamatan: 'Kecamatan 2',
        phoneNumber: '081222222',
      );

      expect(updated.name, equals('Budi Santoso'));
      expect(updated.nik, equals('6543210987654321'));
      expect(updated.birthPlace, equals('Bandung'));
      expect(updated.birthDate, equals(DateTime(1999, 10, 20)));
      expect(updated.dusun, equals('Dusun 2'));
      expect(updated.rt, equals('03'));
      expect(updated.rw, equals('04'));
      expect(updated.desa, equals('Desa 2'));
      expect(updated.kecamatan, equals('Kecamatan 2'));
      expect(updated.phoneNumber, equals('081222222'));
      expect(service.created.single.name, equals('Budi Santoso'));
    });

    test('rethrows service failures', () async {
      final service = FakePatientService(fail: true);
      final viewModel = PatientViewModel(service: service);

      expect(
        () => viewModel.editPatient(
          'p1',
          name: 'X',
          nik: '1234567890123456',
          birthPlace: 'Jakarta',
          birthDate: DateTime(1994, 5, 15),
          dusun: 'Dusun 1',
          rt: '01',
          rw: '02',
          desa: 'Desa 1',
          kecamatan: 'Kecamatan 1',
          phoneNumber: 'Z',
        ),
        throwsException,
      );
    });
  });

  group('deletePatient', () {
    test('removes the patient via the service', () async {
      final service = FakePatientService(patients: [
        makePatient('p1'),
        makePatient('p2'),
      ]);
      final viewModel = PatientViewModel(service: service);

      await viewModel.deletePatient('p1');

      expect(service.created.length, equals(1));
      expect(service.created.single.id, equals('p2'));
    });

    test('rethrows service failures', () async {
      final service = FakePatientService(fail: true);
      final viewModel = PatientViewModel(service: service);

      expect(
        () => viewModel.deletePatient('p1'),
        throwsException,
      );
    });
  });
}
