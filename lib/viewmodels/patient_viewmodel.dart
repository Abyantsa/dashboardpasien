import 'package:flutter/foundation.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/services/patient_service.dart';

/// Handles patient CRUD against the backend.
class PatientViewModel extends ChangeNotifier {
  PatientViewModel({required this._service});

  final PatientService _service;

  /// Creates a patient on the backend and returns the persisted patient.
  Future<Patient> addPatient(Patient patient) {
    return _service.createPatient(patient);
  }

  /// Updates a patient's status on the backend.
  Future<Patient> updateStatus(String id, QueueStatus status) {
    return _service.updatePatientStatus(id, status);
  }

  /// Updates the editable fields of a patient on the backend.
  Future<Patient> editPatient(
    String id, {
    required String name,
    required int age,
    required String complaint,
    required String phoneNumber,
  }) {
    return _service.updatePatientData(
      id,
      name: name,
      age: age,
      complaint: complaint,
      phoneNumber: phoneNumber,
    );
  }

  /// Permanently deletes a patient on the backend.
  Future<void> deletePatient(String id) {
    return _service.deletePatient(id);
  }
}
