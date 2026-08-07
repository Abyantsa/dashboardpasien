import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:dashboard_pasien/services/api_service.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';

// Mock HTTP client for testing
class MockClient extends http.BaseClient {
  final Map<String, dynamic> Function(http.BaseRequest) _handler;

  MockClient(this._handler);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final responseData = _handler(request);
    final statusCode = responseData['statusCode'] as int? ?? 200;
    final body = responseData['body'] as String? ?? jsonEncode(responseData['data']);

    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode(body)]),
      statusCode,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  group('ApiService', () {
    late String baseUrl;
    late ApiService apiService;
    late DateTime testDate;

    setUp(() {
      baseUrl = 'https://script.google.com/macros/s/test/exec';
      testDate = DateTime(2024, 1, 15);
    });

    group('getQueue', () {
      test('returns DailyQueue on success', () async {
        final mockQueue = DailyQueue.empty(testDate);
        final mockPatient = Patient(
          id: '1',
          name: 'Test',
          age: 25,
          complaint: 'Test',
          phoneNumber: '08123456789',
          registeredAt: DateTime.now(),
          status: QueueStatus.waiting,
          queueNumber: 1,
          queueDate: testDate,
        );
        var queueWithPatient = mockQueue.addPatient(mockPatient);

        final client = MockClient((request) {
          expect(request.method, equals('GET'));
          expect(request.url.path, endsWith(''));
          expect(request.url.queryParameters['date'], equals('2024-01-15'));
          return {
            'statusCode': 200,
            'data': queueWithPatient.toJson(),
          };
        });

        apiService = ApiService(baseUrl: baseUrl, client: client);
        final result = await apiService.getQueue(testDate);

        expect(result.date, equals(testDate));
        expect(result.patients.length, equals(1));
        expect(result.patients.first.name, equals('Test'));
      });

      test('throws ApiException on 404', () async {
        final client = MockClient((request) {
          return {'statusCode': 404, 'body': 'Not Found'};
        });

        apiService = ApiService(baseUrl: baseUrl, client: client);

        expect(
          () => apiService.getQueue(testDate),
          throwsA(isA<ApiException>()),
        );
      });
    });

    group('createPatient', () {
      test('creates patient and returns created patient', () async {
        final patient = Patient(
          id: 'new-id',
          name: 'New Patient',
          age: 30,
          complaint: 'Cough',
          phoneNumber: '08111111111',
          registeredAt: DateTime.now(),
          status: QueueStatus.waiting,
          queueNumber: 5,
          queueDate: testDate,
        );

        final client = MockClient((request) {
          expect(request.method, equals('POST'));
          expect(request.url.path, endsWith(''));
          return {
            'statusCode': 200,
            'data': patient.toJson(),
          };
        });

        apiService = ApiService(baseUrl: baseUrl, client: client);
        final result = await apiService.createPatient(patient);

        expect(result.id, equals('new-id'));
        expect(result.name, equals('New Patient'));
        expect(result.queueNumber, equals(5));
      });
    });

    group('updatePatientStatus', () {
      test('updates status and returns updated patient', () async {
        final updatedPatient = Patient(
          id: 'patient-1',
          name: 'Test',
          age: 25,
          complaint: 'Test',
          phoneNumber: '08123456789',
          registeredAt: DateTime.now(),
          status: QueueStatus.called,
          queueNumber: 1,
          queueDate: testDate,
        );

        final client = MockClient((request) {
          expect(request.method, equals('PUT'));
          expect(request.url.path, endsWith(''));
          return {
            'statusCode': 200,
            'data': updatedPatient.toJson(),
          };
        });

        apiService = ApiService(baseUrl: baseUrl, client: client);
        final result = await apiService.updatePatientStatus('patient-1', QueueStatus.called);

        expect(result.status, equals(QueueStatus.called));
      });
    });

    group('getHistory', () {
      test('returns list of daily queues', () async {
        final queue1 = DailyQueue.empty(DateTime(2024, 1, 14));
        final queue2 = DailyQueue.empty(DateTime(2024, 1, 13));

        final client = MockClient((request) {
          expect(request.method, equals('GET'));
          expect(request.url.path, endsWith(''));
          return {
            'statusCode': 200,
            'data': [queue1.toJson(), queue2.toJson()],
          };
        });

        apiService = ApiService(baseUrl: baseUrl, client: client);
        final result = await apiService.getHistory(
          from: DateTime(2024, 1, 13),
          to: DateTime(2024, 1, 14),
        );

        expect(result.length, equals(2));
        expect(result[0].date, equals(DateTime(2024, 1, 14)));
        expect(result[1].date, equals(DateTime(2024, 1, 13)));
      });
    });
  });
}