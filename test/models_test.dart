import 'package:flutter_test/flutter_test.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/utils/date_utils.dart';

void main() {
  group('QueueStatus', () {
    test('fromString returns correct enum', () {
      expect(QueueStatus.fromString('waiting'), equals(QueueStatus.waiting));
      expect(QueueStatus.fromString('called'), equals(QueueStatus.called));
      expect(QueueStatus.fromString('served'), equals(QueueStatus.served));
      expect(
        QueueStatus.fromString('cancelled'),
        equals(QueueStatus.cancelled),
      );
      expect(QueueStatus.fromString('unknown'), equals(QueueStatus.waiting));
    });

    test('values have correct labels', () {
      expect(QueueStatus.waiting.label, equals('Menunggu'));
      expect(QueueStatus.called.label, equals('Dipanggil'));
      expect(QueueStatus.served.label, equals('Dilayani'));
      expect(QueueStatus.cancelled.label, equals('Batal'));
    });
  });

  group('Patient', () {
    late DateTime testDate;
    late Patient testPatient;

    setUp(() {
      testDate = DateTime(2024, 1, 15);
      testPatient = Patient.create(
        name: 'John Doe',
        age: 30,
        complaint: 'Fever',
        phoneNumber: '08123456789',
        queueNumber: 1,
        queueDate: testDate,
      );
    });

    test('create generates patient with correct defaults', () {
      expect(testPatient.name, equals('John Doe'));
      expect(testPatient.age, equals(30));
      expect(testPatient.complaint, equals('Fever'));
      expect(testPatient.phoneNumber, equals('08123456789'));
      expect(testPatient.queueNumber, equals(1));
      expect(testPatient.queueDate, equals(testDate));
      expect(testPatient.status, equals(QueueStatus.waiting));
      expect(testPatient.id, isNotEmpty);
      expect(testPatient.registeredAt, isNotNull);
    });

    test('create generates unique UUID v4 ids', () {
      final second = Patient.create(
        name: 'Jane Doe',
        age: 25,
        complaint: 'Cough',
        phoneNumber: '081',
        queueNumber: 2,
        queueDate: testDate,
      );

      final uuidPattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      expect(uuidPattern.hasMatch(testPatient.id), isTrue);
      expect(testPatient.id, isNot(equals(second.id)));
    });

    test('toJson and fromJson are symmetric', () {
      final json = testPatient.toJson();
      final restored = Patient.fromJson(json);

      expect(restored.id, equals(testPatient.id));
      expect(restored.name, equals(testPatient.name));
      expect(restored.age, equals(testPatient.age));
      expect(restored.complaint, equals(testPatient.complaint));
      expect(restored.phoneNumber, equals(testPatient.phoneNumber));
      expect(restored.queueNumber, equals(testPatient.queueNumber));
      expect(restored.queueDate, equals(testPatient.queueDate));
      expect(restored.status, equals(testPatient.status));
    });

    test('copyWith updates only specified fields', () {
      final updated = testPatient.copyWith(
        name: 'Jane Doe',
        status: QueueStatus.called,
      );

      expect(updated.name, equals('Jane Doe'));
      expect(updated.status, equals(QueueStatus.called));
      expect(updated.age, equals(testPatient.age));
      expect(updated.complaint, equals(testPatient.complaint));
      expect(updated.id, equals(testPatient.id));
    });

    test('equality works correctly', () {
      final patient1 = Patient.fromJson(testPatient.toJson());
      final patient2 = testPatient.copyWith(name: 'Different');
      final patient3 = testPatient.copyWith(id: 'different-id');

      expect(patient1, equals(testPatient)); // Same ID = equal
      expect(
        patient2,
        equals(testPatient),
      ); // Same ID = equal (copyWith preserves ID)
      expect(patient3, isNot(equals(testPatient))); // Different ID = not equal
    });
  });

  group('DailyQueue', () {
    late DateTime testDate;
    late Patient patient1;
    late Patient patient2;

    setUp(() {
      testDate = DateTime(2024, 1, 15);
      patient1 = Patient(
        id: 'patient-1',
        name: 'John Doe',
        age: 30,
        complaint: 'Fever',
        phoneNumber: '08123456789',
        registeredAt: DateTime(2024, 1, 15, 10, 0),
        status: QueueStatus.waiting,
        queueNumber: 1,
        queueDate: testDate,
      );
      patient2 = Patient(
        id: 'patient-2',
        name: 'Jane Smith',
        age: 25,
        complaint: 'Headache',
        phoneNumber: '08198765432',
        registeredAt: DateTime(2024, 1, 15, 10, 5),
        status: QueueStatus.waiting,
        queueNumber: 2,
        queueDate: testDate,
      );
    });

    test('empty creates empty queue', () {
      final queue = DailyQueue.empty(testDate);

      expect(queue.date, equals(testDate));
      expect(queue.patients, isEmpty);
      expect(queue.nextQueueNumber, equals(1));
      expect(queue.isEmpty, isTrue);
      expect(queue.patientCount, equals(0));
      expect(queue.waitingCount, equals(0));
      expect(queue.servedCount, equals(0));
    });

    test('addPatient adds patient and increments counter', () {
      var queue = DailyQueue.empty(testDate);
      queue = queue.addPatient(patient1);

      expect(queue.patients.length, equals(1));
      expect(queue.nextQueueNumber, equals(2));
      expect(queue.patientCount, equals(1));
      expect(queue.waitingCount, equals(1));
    });

    test('updatePatient updates existing patient', () {
      var queue = DailyQueue.empty(testDate);
      queue = queue.addPatient(patient1);
      final updatedPatient = patient1.copyWith(status: QueueStatus.called);
      queue = queue.updatePatient(updatedPatient);

      expect(queue.patients.length, equals(1));
      expect(queue.patients.first.status, equals(QueueStatus.called));
      expect(queue.nextQueueNumber, equals(2));
    });

    test('removePatient removes patient', () {
      var queue = DailyQueue.empty(testDate);
      queue = queue.addPatient(patient1);
      queue = queue.addPatient(patient2);
      queue = queue.removePatient(patient1.id);

      expect(queue.patients.length, equals(1));
      expect(queue.patients.first.id, equals(patient2.id));
      expect(queue.nextQueueNumber, equals(3)); // Counter not decremented
    });

    test('toJson and fromJson are symmetric', () {
      var queue = DailyQueue.empty(testDate);
      queue = queue.addPatient(patient1);
      queue = queue.addPatient(patient2);

      final json = queue.toJson();
      final restored = DailyQueue.fromJson(json);

      expect(restored.date, equals(queue.date));
      expect(restored.nextQueueNumber, equals(queue.nextQueueNumber));
      expect(restored.patients.length, equals(queue.patients.length));
      expect(restored.patients[0].id, equals(queue.patients[0].id));
      expect(restored.patients[1].id, equals(queue.patients[1].id));
    });

    test('counts work correctly', () {
      var queue = DailyQueue.empty(testDate);
      queue = queue.addPatient(patient1);
      queue = queue.addPatient(patient2.copyWith(status: QueueStatus.served));
      queue = queue.addPatient(
        patient1.copyWith(id: '3', status: QueueStatus.cancelled),
      );

      expect(queue.patientCount, equals(3));
      expect(queue.waitingCount, equals(1));
      expect(queue.servedCount, equals(1));
    });
  });

  group('AppDateUtils', () {
    test('formatForApi formats correctly', () {
      final date = DateTime(2024, 1, 15, 10, 30);
      expect(AppDateUtils.formatForApi(date), equals('2024-01-15'));
    });

    test('parseFromApi parses correctly', () {
      final date = AppDateUtils.parseFromApi('2024-01-15');
      expect(date.year, equals(2024));
      expect(date.month, equals(1));
      expect(date.day, equals(15));
    });

    test('isSameDay works correctly', () {
      final date1 = DateTime(2024, 1, 15, 10, 0);
      final date2 = DateTime(2024, 1, 15, 20, 0);
      final date3 = DateTime(2024, 1, 16, 10, 0);

      expect(AppDateUtils.isSameDay(date1, date2), isTrue);
      expect(AppDateUtils.isSameDay(date1, date3), isFalse);
    });

    test('today returns midnight', () {
      final today = AppDateUtils.today();
      expect(today.hour, equals(0));
      expect(today.minute, equals(0));
      expect(today.second, equals(0));
    });
  });
}
