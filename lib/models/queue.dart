import 'package:dashboard_pasien/models/patient.dart';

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

  /// Build a queue from the patients belonging to a date.
  ///
  /// The next queue number is derived from the highest assigned number,
  /// so it stays correct even after cancelled patients are removed.
  factory DailyQueue.fromPatients(DateTime date, List<Patient> patients) {
    var next = 1;
    for (final patient in patients) {
      if (patient.queueNumber >= next) {
        next = patient.queueNumber + 1;
      }
    }
    return DailyQueue(date: date, patients: patients, nextQueueNumber: next);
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
    return 'DailyQueue(date: $date, patients: ${patients.length}, next: $nextQueueNumber)';
  }
}
