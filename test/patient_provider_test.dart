import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/services/api_service.dart';
import 'package:dashboard_pasien/services/storage_service.dart';
import 'package:dashboard_pasien/providers/patient_provider.dart';
import 'package:dashboard_pasien/models/patient.dart';

import 'helpers/mock_client.dart';

void main() {
  group('PatientProvider', () {
    late StorageService storage;
    late DateTime testDate;
    late List<http.BaseRequest> requests;

    PatientProvider buildProvider({required MockClient client}) {
      final api = ApiService(
        baseUrl: 'https://script.google.com/macros/s/test/exec',
        client: client,
      );
      return PatientProvider(api: api, storage: storage);
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = await StorageService.create();
      testDate = DateTime(2024, 1, 15);
      requests = [];
    });

    Patient makePatient(String id) {
      return Patient(
        id: id,
        name: 'John Doe',
        age: 30,
        complaint: 'Fever',
        phoneNumber: '08123456789',
        registeredAt: DateTime(2024, 1, 15, 9, 0),
        status: QueueStatus.waiting,
        queueNumber: 1,
        queueDate: testDate,
      );
    }

    group('addPatient', () {
      test('creates patient via API when online', () async {
        final patient = makePatient('p1');
        final client = MockClient((request) {
          requests.add(request);
          return {'data': patient.toJson()};
        });
        final provider = buildProvider(client: client);

        final result = await provider.addPatient(patient);

        expect(result.id, equals('p1'));
        expect(provider.pendingCount, equals(0));
        expect(requests.length, equals(1));
        expect(requests.first.method, equals('POST'));
      });

      test('queues patient locally when offline', () async {
        final patient = makePatient('p1');
        final client = MockClient((request) {
          requests.add(request);
          return {'throw': http.ClientException('network down')};
        });
        final provider = buildProvider(client: client);

        final result = await provider.addPatient(patient);

        expect(result.id, equals('p1'));
        expect(provider.pendingCount, equals(1));
        expect(provider.pendingCreates, contains(patient));
        expect(requests.length, equals(1));
      });
    });

    group('updateStatus', () {
      test('updates status via API when online', () async {
        final updated = makePatient('p1').copyWith(status: QueueStatus.called);
        final client = MockClient((request) {
          requests.add(request);
          return {'data': updated.toJson()};
        });
        final provider = buildProvider(client: client);

        await provider.updateStatus('p1', QueueStatus.called);

        expect(provider.pendingCount, equals(0));
        expect(requests.length, equals(1));
        expect(requests.first.method, equals('PUT'));
      });

      test('queues status update when offline', () async {
        final client = MockClient((request) {
          requests.add(request);
          return {'throw': http.ClientException('network down')};
        });
        final provider = buildProvider(client: client);

        await provider.updateStatus('p1', QueueStatus.served);

        expect(provider.pendingCount, equals(1));
        expect(provider.pendingUpdates, hasLength(1));
        expect(provider.pendingUpdates.first.id, equals('p1'));
        expect(
          provider.pendingUpdates.first.status,
          equals(QueueStatus.served),
        );
      });
    });

    group('sync', () {
      test('pushes pending creates and updates, then clears them', () async {
        final client = MockClient((request) {
          requests.add(request);
          if (request.url.path.endsWith('/api/sync')) {
            return {
              'data': {'ok': true},
            };
          }
          return {'throw': http.ClientException('network down')};
        });
        final provider = buildProvider(client: client);

        await provider.addPatient(makePatient('p1'));
        await provider.addPatient(makePatient('p2'));
        await provider.updateStatus('p1', QueueStatus.cancelled);

        expect(provider.pendingCount, equals(3));

        await provider.sync();

        expect(provider.pendingCount, equals(0));
        expect(provider.pendingCreates, isEmpty);
        expect(provider.pendingUpdates, isEmpty);
        final syncRequest = requests.last;
        expect(syncRequest.url.path.endsWith('/api/sync'), isTrue);
      });

      test('records last sync timestamp after successful sync', () async {
        final client = MockClient((request) {
          requests.add(request);
          return {
            'data': {'ok': true},
          };
        });
        final provider = buildProvider(client: client);

        await provider.sync();

        final lastSync = await storage.loadLastSync();
        expect(lastSync, isNotNull);
        expect(provider.isSyncing, isFalse);
      });

      test('isSyncing guards concurrent sync calls', () async {
        final client = MockClient((request) {
          requests.add(request);
          if (request.url.path.endsWith('/api/sync')) {
            return {
              'data': {'ok': true},
            };
          }
          return {'throw': http.ClientException('network down')};
        });
        final provider = buildProvider(client: client);

        await provider.addPatient(makePatient('p1'));
        expect(provider.pendingCount, equals(1));

        final sync1 = provider.sync();
        final sync2 = provider.sync();
        await Future.wait([sync1, sync2]);

        expect(requests.length, equals(2)); // 1 offline create + 1 sync
        expect(provider.pendingCount, equals(0));
      });
    });

    group('persistence', () {
      test('offline add persists pending creates to storage', () async {
        final client = MockClient((request) {
          requests.add(request);
          return {'throw': http.ClientException('network down')};
        });
        final provider = buildProvider(client: client);

        await provider.addPatient(makePatient('p1'));

        final persisted = await storage.loadPendingCreates();
        expect(persisted, hasLength(1));
        expect(persisted.first.id, equals('p1'));
      });

      test(
        'offline updateStatus persists pending updates to storage',
        () async {
          final client = MockClient((request) {
            requests.add(request);
            return {'throw': http.ClientException('network down')};
          });
          final provider = buildProvider(client: client);

          await provider.updateStatus('p1', QueueStatus.cancelled);

          final persisted = await storage.loadPendingUpdates();
          expect(persisted, hasLength(1));
          expect(persisted.first.id, equals('p1'));
          expect(persisted.first.status, equals(QueueStatus.cancelled));
        },
      );

      test('restorePending reloads persisted ops after restart', () async {
        final client = MockClient((request) {
          requests.add(request);
          return {'throw': http.ClientException('network down')};
        });
        final provider = buildProvider(client: client);
        await provider.addPatient(makePatient('p1'));
        await provider.updateStatus('p2', QueueStatus.served);
        expect(provider.pendingCount, equals(2));

        // Simulate app restart: a fresh provider restored from the same storage.
        final restored = buildProvider(client: client);
        expect(restored.pendingCount, equals(0));

        await restored.restorePending();

        expect(restored.pendingCount, equals(2));
        expect(restored.pendingCreates.first.id, equals('p1'));
        expect(restored.pendingUpdates.first.id, equals('p2'));
      });

      test('failed sync keeps pending in memory and storage', () async {
        final client = MockClient((request) {
          requests.add(request);
          if (request.url.path.endsWith('/api/sync')) {
            return {'throw': http.ClientException('still offline')};
          }
          return {'throw': http.ClientException('network down')};
        });
        final provider = buildProvider(client: client);
        await provider.addPatient(makePatient('p1'));

        await provider.sync();

        expect(provider.pendingCount, equals(1));
        final persisted = await storage.loadPendingCreates();
        expect(persisted, hasLength(1));
      });

      test('successful sync clears persisted pending', () async {
        final client = MockClient((request) {
          requests.add(request);
          if (request.url.path.endsWith('/api/sync')) {
            return {
              'data': {'ok': true},
            };
          }
          return {'throw': http.ClientException('network down')};
        });
        final provider = buildProvider(client: client);
        await provider.addPatient(makePatient('p1'));

        await provider.sync();

        expect(provider.pendingCount, equals(0));
        expect(await storage.loadPendingCreates(), isEmpty);
        expect(await storage.loadPendingUpdates(), isEmpty);
      });
    });
  });
}
