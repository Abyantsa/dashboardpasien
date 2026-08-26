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
    String? nik,
    String? birthPlace,
    DateTime? birthDate,
    String? dusun,
    String? rt,
    String? rw,
    String? desa,
    String? kecamatan,
    required String phoneNumber,
  }) {
    return _service.updatePatientData(
      id,
      name: name,
      nik: nik,
      birthPlace: birthPlace,
      birthDate: birthDate,
      dusun: dusun,
      rt: rt,
      rw: rw,
      desa: desa,
      kecamatan: kecamatan,
      phoneNumber: phoneNumber,
    );
  }

  /// Permanently deletes a patient on the backend.
  Future<void> deletePatient(String id) {
    return _service.deletePatient(id);
  }
}
