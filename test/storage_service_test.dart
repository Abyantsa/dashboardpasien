import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/services/storage_service.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';

void main() {
  group('StorageService', () {
    late StorageService storageService;
    late DateTime testDate;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storageService = await StorageService.create();
      testDate = DateTime(2024, 1, 15);
    });

    group('queue caching', () {
      test('saves and loads queue for a date', () async {
        final patient = Patient(
          id: 'p1',
          name: 'John Doe',
          age: 30,
          complaint: 'Fever',
          phoneNumber: '08123456789',
          registeredAt: DateTime(2024, 1, 15, 9, 0),
          status: QueueStatus.waiting,
          queueNumber: 1,
          queueDate: testDate,
        );
        final queue = DailyQueue.empty(testDate).addPatient(patient);

        await storageService.saveQueue(queue);
        final loaded = await storageService.loadQueue(testDate);

        expect(loaded, isNotNull);
        expect(loaded!.date, equals(testDate));
        expect(loaded.patients.length, equals(1));
        expect(loaded.patients.first.name, equals('John Doe'));
        expect(loaded.nextQueueNumber, equals(2));
      });

      test('returns null when queue not cached for date', () async {
        final loaded = await storageService.loadQueue(testDate);
        expect(loaded, isNull);
      });

      test('isolates queues by date', () async {
        final today = testDate;
        final yesterday = DateTime(2024, 1, 14);
        final queueToday = DailyQueue.empty(today).addPatient(
          Patient(
            id: 'p1',
            name: 'Today Patient',
            age: 30,
            complaint: 'Fever',
            phoneNumber: '08123456789',
            registeredAt: DateTime(2024, 1, 15, 9, 0),
            status: QueueStatus.waiting,
            queueNumber: 1,
            queueDate: today,
          ),
        );

        await storageService.saveQueue(queueToday);

        final todayLoaded = await storageService.loadQueue(today);
        final yesterdayLoaded = await storageService.loadQueue(yesterday);

        expect(todayLoaded, isNotNull);
        expect(yesterdayLoaded, isNull);
      });

      test('overwrites existing queue for same date', () async {
        final first = DailyQueue.empty(testDate).addPatient(
          Patient(
            id: 'p1',
            name: 'First',
            age: 20,
            complaint: 'A',
            phoneNumber: '1',
            registeredAt: DateTime(2024, 1, 15, 9, 0),
            status: QueueStatus.waiting,
            queueNumber: 1,
            queueDate: testDate,
          ),
        );
        final second = DailyQueue.empty(testDate).addPatient(
          Patient(
            id: 'p2',
            name: 'Second',
            age: 40,
            complaint: 'B',
            phoneNumber: '2',
            registeredAt: DateTime(2024, 1, 15, 10, 0),
            status: QueueStatus.called,
            queueNumber: 1,
            queueDate: testDate,
          ),
        );

        await storageService.saveQueue(first);
        await storageService.saveQueue(second);
        final loaded = await storageService.loadQueue(testDate);

        expect(loaded!.patients.length, equals(1));
        expect(loaded.patients.first.name, equals('Second'));
      });
    });

    group('last sync tracking', () {
      test('saves and loads last sync timestamp', () async {
        final syncTime = DateTime(2024, 1, 15, 12, 30);
        await storageService.saveLastSync(syncTime);
        final loaded = await storageService.loadLastSync();
        expect(loaded, equals(syncTime));
      });

      test('returns null when no sync recorded', () async {
        final loaded = await storageService.loadLastSync();
        expect(loaded, isNull);
      });
    });

    group('clear', () {
      test('clears all cached data', () async {
        final queue = DailyQueue.empty(testDate);
        await storageService.saveQueue(queue);
        await storageService.saveLastSync(DateTime(2024, 1, 15));

        await storageService.clear();

        expect(await storageService.loadQueue(testDate), isNull);
        expect(await storageService.loadLastSync(), isNull);
      });
    });
  });
}
