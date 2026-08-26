import 'package:flutter_test/flutter_test.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

import 'helpers/fake_services.dart';

void main() {
  late DateTime today;

  setUp(() {
    today = AppDateUtils.today();
  });

  Patient makePatient(String id, {
    String name = 'John Doe',
    String phone = '08123456789',
    int queueNumber = 1,
    QueueStatus status = QueueStatus.waiting,
  }) {
    return Patient(
      id: id,
      name: name,
      nik: '1234567890123456',
      birthPlace: 'Jakarta',
      birthDate: DateTime(1994, 5, 15),
      phoneNumber: phone,
      registeredAt: DateTime(today.year, today.month, today.day, 9),
      status: status,
      queueNumber: queueNumber,
      queueDate: today,
    );
  }

  test('filteredPatients applies search + status filter', () async {
    final vm = QueueViewModel(
      service: FakeQueueService(patients: [
        makePatient('a', name: 'Budi', queueNumber: 1),
        makePatient('b', name: 'Siti', queueNumber: 2, status: QueueStatus.served),
        makePatient('c', name: 'Budi', queueNumber: 3, status: QueueStatus.cancelled),
      ]),
      initialDate: today,
    );

    await vm.loadQueue(today);

    // no filter -> all 3
    expect(vm.filteredPatients.length, equals(3));

    // search "Budi" -> 2
    vm.searchQuery = 'Budi';
    expect(vm.filteredPatients.length, equals(2));

    // search "Budi" + filter served -> 0 (only waiting)
    vm.statusFilter = QueueStatus.served;
    expect(vm.filteredPatients.length, equals(0));

    // filter served without search -> 1
    vm.searchQuery = '';
    expect(vm.filteredPatients.length, equals(1));
    expect(vm.filteredPatients.single.id, equals('b'));

    // filter cancelled -> 1
    vm.statusFilter = QueueStatus.cancelled;
    expect(vm.filteredPatients.single.id, equals('c'));
  });

  test('search is case-insensitive', () async {
    final vm = QueueViewModel(
      service: FakeQueueService(patients: [makePatient('a', name: 'Budi')]),
      initialDate: today,
    );

    await vm.loadQueue(today);

    vm.searchQuery = 'budi';
    expect(vm.filteredPatients.length, equals(1));

    vm.searchQuery = 'BUDI';
    expect(vm.filteredPatients.length, equals(1));
  });

  test('search matches phone number and queue number', () async {
    final vm = QueueViewModel(
      service: FakeQueueService(patients: [
        makePatient('a', phone: '081111', queueNumber: 5),
        makePatient('b', phone: '082222', queueNumber: 10),
      ]),
      initialDate: today,
    );

    await vm.loadQueue(today);

    vm.searchQuery = '081111';
    expect(vm.filteredPatients.length, equals(1));
    expect(vm.filteredPatients.single.id, equals('a'));

    vm.searchQuery = '10';
    expect(vm.filteredPatients.length, equals(1));
    expect(vm.filteredPatients.single.id, equals('b'));
  });
}