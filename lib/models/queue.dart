import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/utils/date_utils.dart';

/// Daily queue model
class DailyQueue {
  final DateTime date;
  final List<Patient> patients;
  final int nextQueueNumber;

  DailyQueue({
    required this.date,
    required this.patients,
    this.nextQueueNumber = 1,
  });

  /// Create empty queue for a date
  factory DailyQueue.empty(DateTime date) {
    return DailyQueue(date: date, patients: [], nextQueueNumber: 1);
  }

  /// Create from JSON
  factory DailyQueue.fromJson(Map<String, dynamic> json) {
    return DailyQueue(
      date: DateTime.parse(json['date'] as String),
      patients: (json['patients'] as List)
          .map((p) => Patient.fromJson(p as Map<String, dynamic>))
          .toList(),
      nextQueueNumber: json['nextQueueNumber'] as int? ?? 1,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'date': AppDateUtils.formatForApi(date),
      'patients': patients.map((p) => p.toJson()).toList(),
      'nextQueueNumber': nextQueueNumber,
    };
  }

  /// Get patient count
  int get patientCount => patients.length;

  /// Get waiting patients count
  int get waitingCount =>
      patients.where((p) => p.status == QueueStatus.waiting).length;

  /// Get served patients count
  int get servedCount =>
      patients.where((p) => p.status == QueueStatus.served).length;

  /// Check if queue is empty
  bool get isEmpty => patients.isEmpty;

  /// Get next queue number and increment
  int getAndIncrementQueueNumber() {
    return nextQueueNumber;
  }

  /// Add a patient to the queue
  DailyQueue addPatient(Patient patient) {
    return DailyQueue(
      date: date,
      patients: [...patients, patient],
      nextQueueNumber: nextQueueNumber + 1,
    );
  }

  /// Update a patient in the queue
  DailyQueue updatePatient(Patient updatedPatient) {
    return DailyQueue(
      date: date,
      patients: patients
          .map((p) => p.id == updatedPatient.id ? updatedPatient : p)
          .toList(),
      nextQueueNumber: nextQueueNumber,
    );
  }

  /// Remove a patient from the queue
  DailyQueue removePatient(String patientId) {
    return DailyQueue(
      date: date,
      patients: patients.where((p) => p.id != patientId).toList(),
      nextQueueNumber: nextQueueNumber,
    );
  }

  @override
  String toString() {
    return 'DailyQueue(date: ${AppDateUtils.formatForApi(date)}, patients: ${patients.length}, next: $nextQueueNumber)';
  }
}
