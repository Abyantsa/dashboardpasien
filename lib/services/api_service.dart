import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/services/redirect_preserving_client.dart';
import 'package:dashboard_pasien/utils/date_utils.dart';

/// API Service for communicating with Google Apps Script backend
class ApiService {
  final String baseUrl;
  final http.Client _client;
  final Duration timeout;

  ApiService({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
  }) : _client = client ?? buildApiClient();

  /// Get today's queue
  Future<DailyQueue> getQueue(DateTime date) async {
    final uri = Uri.parse(
      '$baseUrl/api/queue',
    ).replace(queryParameters: {'date': AppDateUtils.formatForApi(date)});
    final response = await _get(uri);
    return DailyQueue.fromJson(response);
  }

  /// Create a new patient
  Future<Patient> createPatient(Patient patient) async {
    final uri = Uri.parse('$baseUrl/api/patients');
    final response = await _post(uri, patient.toJson());
    return Patient.fromJson(response);
  }

  /// Get patient by ID
  Future<Patient> getPatient(String id) async {
    final uri = Uri.parse('$baseUrl/api/patients/$id');
    final response = await _get(uri);
    return Patient.fromJson(response);
  }

  /// Update patient status
  Future<Patient> updatePatientStatus(String id, QueueStatus status) async {
    final uri = Uri.parse('$baseUrl/api/patients/$id/status');
    final response = await _put(uri, {'status': status.value});
    return Patient.fromJson(response);
  }

  /// Get historical queues
  Future<List<DailyQueue>> getHistory({
    required DateTime from,
    required DateTime to,
  }) async {
    final uri = Uri.parse('$baseUrl/api/history').replace(
      queryParameters: {
        'from': AppDateUtils.formatForApi(from),
        'to': AppDateUtils.formatForApi(to),
      },
    );
    final response = await _get(uri);
    return (response as List)
        .map((json) => DailyQueue.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Batch sync for offline support
  Future<Map<String, dynamic>> sync({
    List<Patient> patientsToCreate = const [],
    List<({String id, String status})> statusUpdates = const [],
  }) async {
    final uri = Uri.parse('$baseUrl/api/sync');
    final body = {
      'create': patientsToCreate.map((p) => p.toJson()).toList(),
      'update': statusUpdates
          .map((u) => {'id': u.id, 'status': u.status})
          .toList(),
    };
    return await _post(uri, body);
  }

  /// Generic GET request
  Future<dynamic> _get(Uri uri) async {
    final response = await _client.get(uri, headers: _headers).timeout(timeout);
    return _handleResponse(response);
  }

  /// Generic POST request
  Future<dynamic> _post(Uri uri, Map<String, dynamic> body) async {
    final response = await _client
        .post(uri, headers: _headers, body: jsonEncode(body))
        .timeout(timeout);
    return _handleResponse(response);
  }

  /// Generic PUT request
  Future<dynamic> _put(Uri uri, Map<String, dynamic> body) async {
    final response = await _client
        .put(uri, headers: _headers, body: jsonEncode(body))
        .timeout(timeout);
    return _handleResponse(response);
  }

  /// Default headers
  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// Handle HTTP response
  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) {
        throw ApiException(statusCode: 0, message: 'Respons API kosong');
      }
      return jsonDecode(response.body);
    }
    throw ApiException(
      statusCode: response.statusCode,
      message: 'API Error: ${response.statusCode}',
      body: response.body,
    );
  }

  /// Close the HTTP client
  void dispose() {
    _client.close();
  }
}

/// API Exception
class ApiException implements Exception {
  final int statusCode;
  final String message;
  final String? body;

  ApiException({required this.statusCode, required this.message, this.body});

  @override
  String toString() => 'ApiException: $message (status: $statusCode)';
}
