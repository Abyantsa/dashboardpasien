import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/services/api_service.dart';
import 'package:dashboard_pasien/services/storage_service.dart';
import 'package:dashboard_pasien/providers/queue_provider.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/utils/date_utils.dart';

import 'helpers/mock_client.dart';

void main() {
  group('QueueProvider', () {
    late StorageService storage;
    late DateTime testDate;
    late List<http.BaseRequest> requests;

    QueueProvider buildProvider({required MockClient client}) {
      final api = ApiService(
        baseUrl: 'https://script.google.com/macros/s/test/exec',
        client: client,
      );
      return QueueProvider(api: api, storage: storage);
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = await StorageService.create();
      testDate = DateTime(2024, 1, 15);
      requests = [];
    });

    Patient makePatient(
      String id, {
      int queueNumber = 1,
      QueueStatus status = QueueStatus.waiting,
    }) {
      return Patient(
        id: id,
        name: 'John Doe',
        age: 30,
        complaint: 'Fever',
        phoneNumber: '08123456789',
        registeredAt: DateTime(2024, 1, 15, 9, 0),
        status: status,
        queueNumber: queueNumber,
        queueDate: testDate,
      );
    }

    DailyQueue makeQueue() {
      return DailyQueue.empty(testDate).addPatient(makePatient('p1'));
    }

    group('loadQueue', () {
      test('loads queue from API on success', () async {
        final queue = makeQueue();
        final client = MockClient((request) {
          requests.add(request);
          return {'data': queue.toJson()};
        });
        final provider = buildProvider(client: client);

        await provider.loadQueue(testDate);

        expect(provider.isLoading, isFalse);
        expect(provider.error, isNull);
        expect(provider.queue, isNotNull);
        expect(provider.queue!.date, equals(testDate));
        expect(provider.queue!.patientCount, equals(1));
        expect(provider.currentDate, equals(testDate));
      });

      test('falls back to cached queue when API fails', () async {
        final cachedQueue = makeQueue();
        await storage.saveQueue(cachedQueue);

        final client = MockClient((request) {
          requests.add(request);
          return {'throw': http.ClientException('network down')};
        });
        final provider = buildProvider(client: client);

        await provider.loadQueue(testDate);

        expect(provider.queue, isNotNull);
        expect(provider.queue!.patientCount, equals(1));
        expect(provider.error, isNull);
      });

      test('sets error when API fails and no cache exists', () async {
        final client = MockClient((request) {
          requests.add(request);
          return {'throw': http.ClientException('network down')};
        });
        final provider = buildProvider(client: client);

        await provider.loadQueue(testDate);

        expect(provider.queue, isNull);
        expect(provider.error, isNotNull);
      });

      test('sets isLoading during load', () async {
        final queue = makeQueue();
        final client = MockClient((request) {
          requests.add(request);
          return {'data': queue.toJson()};
        });
        final provider = buildProvider(client: client);

        final future = provider.loadQueue(testDate);
        expect(provider.isLoading, isTrue);
        await future;
        expect(provider.isLoading, isFalse);
      });

      test('discards stale responses when date changes mid-flight', () async {
        final dayA = DateTime(2024, 1, 14);
        final queueA = DailyQueue.empty(dayA).addPatient(makePatient('a'));
        final dayB = DateTime(2024, 1, 15);
        final queueB = DailyQueue.empty(dayB).addPatient(makePatient('b'));

        final client = MockClient((request) {
          requests.add(request);
          final date = AppDateUtils.parseFromApi(
            request.url.queryParameters['date']!,
          );
          if (date == dayA) {
            return {
              'data': queueA.toJson(),
              'delay': const Duration(milliseconds: 50),
            };
          }
          return {'data': queueB.toJson()};
        });
        final provider = buildProvider(client: client);

        final slowLoad = provider.loadQueue(dayA);
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await provider.loadQueue(dayB);
        await slowLoad;

        expect(provider.currentDate, equals(dayB));
        expect(provider.queue, isNotNull);
        expect(provider.queue!.date, equals(dayB));
        expect(provider.isLoading, isFalse);
      });
    });

    group('switchDate', () {
      test('updates currentDate and loads that day queue', () async {
        final tomorrow = DateTime(2024, 1, 16);
        final queue = DailyQueue.empty(tomorrow).addPatient(
          makePatient('p1', queueNumber: 1).copyWith(queueDate: tomorrow),
        );
        final client = MockClient((request) {
          requests.add(request);
          expect(request.url.queryParameters['date'], equals('2024-01-16'));
          return {'data': queue.toJson()};
        });
        final provider = buildProvider(client: client);

        await provider.loadQueue(testDate);
        await provider.switchDate(tomorrow);

        expect(provider.currentDate, equals(tomorrow));
        expect(provider.queue!.date, equals(tomorrow));
      });
    });

    group('refresh', () {
      test('reloads the current date queue', () async {
        final queue = makeQueue();
        var callCount = 0;
        final client = MockClient((request) {
          requests.add(request);
          callCount++;
          return {'data': queue.toJson()};
        });
        final provider = buildProvider(client: client);

        await provider.loadQueue(testDate);
        await provider.refresh();

        expect(callCount, equals(2));
        expect(provider.currentDate, equals(testDate));
      });
    });

    group('loadHistory', () {
      test('returns list of daily queues for range', () async {
        final q1 = DailyQueue.empty(DateTime(2024, 1, 14));
        final q2 = DailyQueue.empty(DateTime(2024, 1, 13));
        final client = MockClient((request) {
          requests.add(request);
          return {
            'data': [q1.toJson(), q2.toJson()],
          };
        });
        final provider = buildProvider(client: client);

        final result = await provider.loadHistory(
          from: DateTime(2024, 1, 13),
          to: DateTime(2024, 1, 14),
        );

        expect(result.length, equals(2));
      });
    });

    group('addPatientToQueue', () {
      test('adds patient to queue and persists to cache', () async {
        final client = MockClient((request) {
          requests.add(request);
          return {'data': makeQueue().toJson()};
        });
        final provider = buildProvider(client: client);

        await provider.loadQueue(testDate);
        await provider.addPatientToQueue(makePatient('p2', queueNumber: 2));

        expect(provider.queue!.patientCount, equals(2));

        final cached = await storage.loadQueue(testDate);
        expect(cached!.patientCount, equals(2));
      });
    });

    group('applyStatusChange', () {
      test('updates patient status and persists to cache', () async {
        final client = MockClient((request) {
          requests.add(request);
          return {'data': makeQueue().toJson()};
        });
        final provider = buildProvider(client: client);

        await provider.loadQueue(testDate);
        await provider.applyStatusChange('p1', QueueStatus.served);

        expect(
          provider.queue!.patients.first.status,
          equals(QueueStatus.served),
        );

        final cached = await storage.loadQueue(testDate);
        expect(cached!.patients.first.status, equals(QueueStatus.served));
      });

      test('is a no-op for unknown patient id', () async {
        final client = MockClient((request) {
          requests.add(request);
          return {'data': makeQueue().toJson()};
        });
        final provider = buildProvider(client: client);

        await provider.loadQueue(testDate);
        await provider.applyStatusChange('unknown-id', QueueStatus.served);

        expect(
          provider.queue!.patients.first.status,
          equals(QueueStatus.waiting),
        );
      });
    });
  });
}
