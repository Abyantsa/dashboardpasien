import 'package:flutter_test/flutter_test.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/models/patient.dart';

import 'helpers/fake_services.dart';

void main() {
  late DateTime testDate;

  setUp(() {
    testDate = DateTime(2024, 1, 15);
  });

  Patient makePatient(
    String id, {
    int queueNumber = 1,
    QueueStatus status = QueueStatus.waiting,
    DateTime? queueDate,
  }) {
    final date = queueDate ?? testDate;
    return Patient(
      id: id,
      name: 'John Doe',
      nik: '1234567890123456',
      birthPlace: 'Jakarta',
      birthDate: DateTime(1994, 5, 15),
      phoneNumber: '08123456789',
      registeredAt: DateTime(date.year, date.month, date.day, 9, 0),
      status: status,
      queueNumber: queueNumber,
      queueDate: date,
    );
  }

  group('loadQueue', () {
    test('loads patients into a daily queue on success', () async {
      final service = FakeQueueService(patients: [
        makePatient('p1'),
        makePatient('p2', queueNumber: 2),
      ]);
      final viewModel = QueueViewModel(service: service, initialDate: testDate);

      await viewModel.loadQueue(testDate);

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.error, isNull);
      expect(viewModel.queue, isNotNull);
      expect(viewModel.queue!.date, equals(testDate));
      expect(viewModel.queue!.patientCount, equals(2));
      expect(viewModel.currentDate, equals(testDate));
      expect(service.fetchCount, equals(1));
    });

    test('sets error when fetch fails', () async {
      final viewModel = QueueViewModel(
        service: FakeQueueService(fail: true),
        initialDate: testDate,
      );

      await viewModel.loadQueue(testDate);

      expect(viewModel.queue, isNull);
      expect(viewModel.error, isNotNull);
    });

    test('sets isLoading during load', () async {
      final service = FakeQueueService(
        patients: [],
        delay: const Duration(milliseconds: 50),
      );
      final viewModel = QueueViewModel(service: service, initialDate: testDate);

      final future = viewModel.loadQueue(testDate);
      expect(viewModel.isLoading, isTrue);
      await future;
      expect(viewModel.isLoading, isFalse);
    });

    test('discards stale responses when date changes mid-flight', () async {
      final dayA = DateTime(2024, 1, 14);
      final dayB = DateTime(2024, 1, 15);
      final service = FakeQueueService(patients: [
        makePatient('a', queueDate: dayA),
        makePatient('b', queueDate: dayB),
      ])..slowDates = {dayA};
      final viewModel = QueueViewModel(service: service, initialDate: testDate);

      final slowLoad = viewModel.loadQueue(dayA);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await viewModel.loadQueue(dayB);
      await slowLoad;

      expect(viewModel.currentDate, equals(dayB));
      expect(viewModel.queue!.date, equals(dayB));
      expect(viewModel.queue!.patients.single.id, equals('b'));
      expect(viewModel.isLoading, isFalse);
    });
  });

  group('switchDate', () {
    test('updates currentDate and loads that day queue', () async {
      final tomorrow = DateTime(2024, 1, 16);
      final service = FakeQueueService(patients: [
        makePatient('p1'),
        makePatient('p2', queueNumber: 1, queueDate: tomorrow),
      ]);
      final viewModel = QueueViewModel(service: service, initialDate: testDate);

      await viewModel.loadQueue(testDate);
      await viewModel.switchDate(tomorrow);

      expect(viewModel.currentDate, equals(tomorrow));
      expect(viewModel.queue!.date, equals(tomorrow));
    });
  });

  group('refresh', () {
    test('reloads the current date queue', () async {
      final service = FakeQueueService(patients: [makePatient('p1')]);
      final viewModel = QueueViewModel(service: service, initialDate: testDate);

      await viewModel.loadQueue(testDate);
      await viewModel.refresh();

      expect(service.fetchCount, equals(2));
      expect(viewModel.currentDate, equals(testDate));
    });
  });

  group('loadHistory', () {
    test('returns daily queues for the whole range in descending order', () async {
      final dayA = DateTime(2024, 1, 14);
      final dayB = DateTime(2024, 1, 15);
      final service = FakeQueueService(patients: [
        makePatient('a', queueDate: dayA),
        makePatient('b', queueDate: dayB),
      ]);
      final viewModel = QueueViewModel(service: service, initialDate: testDate);

      final result = await viewModel.loadHistory(from: dayA, to: dayB);

      expect(result.length, equals(2));
      expect(result.first.date, equals(dayB));
      expect(result.last.date, equals(dayA));
    });
  });

  group('addPatientToQueue', () {
    test('adds patient to the loaded queue', () async {
      final service = FakeQueueService(patients: [makePatient('p1')]);
      final viewModel = QueueViewModel(service: service, initialDate: testDate);
      await viewModel.loadQueue(testDate);

      viewModel.addPatientToQueue(makePatient('p2', queueNumber: 2));

      expect(viewModel.queue!.patientCount, equals(2));
      expect(viewModel.nextQueueNumber, equals(3));
    });

    test('is a no-op when the queue is not loaded', () async {
      final viewModel = QueueViewModel(
        service: FakeQueueService(),
        initialDate: testDate,
      );

      viewModel.addPatientToQueue(makePatient('p2'));

      expect(viewModel.queue, isNull);
    });
  });

  group('applyStatusChange', () {
    test('updates patient status in the queue', () async {
      final service = FakeQueueService(patients: [makePatient('p1')]);
      final viewModel = QueueViewModel(service: service, initialDate: testDate);
      await viewModel.loadQueue(testDate);

      viewModel.applyStatusChange('p1', QueueStatus.served);

      expect(
        viewModel.queue!.patients.first.status,
        equals(QueueStatus.served),
      );
    });

    test('is a no-op for unknown patient id', () async {
      final service = FakeQueueService(patients: [makePatient('p1')]);
      final viewModel = QueueViewModel(service: service, initialDate: testDate);
      await viewModel.loadQueue(testDate);

      viewModel.applyStatusChange('unknown-id', QueueStatus.served);

      expect(
        viewModel.queue!.patients.first.status,
        equals(QueueStatus.waiting),
      );
    });
  });

  group('realtime', () {
    test('triggers a silent refresh on change without toggling loading',
        () async {
      final service = FakeQueueService(patients: [makePatient('p1')]);
      final realtime = FakeRealtimeService();
      final viewModel = QueueViewModel(
        service: service,
        initialDate: testDate,
        realtime: realtime,
      );
      addTearDown(viewModel.dispose);

      await viewModel.loadQueue(testDate);
      expect(service.fetchCount, equals(1));

      realtime.emitChange();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(service.fetchCount, equals(2));
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.queue!.patientCount, equals(1));
    });

    test('picks up patients added on another device', () async {
      final service = FakeQueueService(patients: [makePatient('p1')]);
      final realtime = FakeRealtimeService();
      final viewModel = QueueViewModel(
        service: service,
        initialDate: testDate,
        realtime: realtime,
      );
      addTearDown(viewModel.dispose);

      await viewModel.loadQueue(testDate);
      service.seed.add(makePatient('p2', queueNumber: 2));

      realtime.emitChange();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(viewModel.queue!.patientCount, equals(2));
      expect(viewModel.nextQueueNumber, equals(3));
    });

    test('does not refresh when realtime is not provided', () async {
      final service = FakeQueueService(patients: [makePatient('p1')]);
      final viewModel = QueueViewModel(
        service: service,
        initialDate: testDate,
      );

      await viewModel.loadQueue(testDate);
      expect(service.fetchCount, equals(1));
    });
  });
}
