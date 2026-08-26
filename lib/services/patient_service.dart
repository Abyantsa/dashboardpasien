import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dashboard_pasien/models/patient.dart';

/// Backend contract for patient operations.
abstract class PatientService {
  /// Inserts a new patient row and returns the persisted patient.
  Future<Patient> createPatient(Patient patient);

  /// Updates the status of an existing patient.
  Future<Patient> updatePatientStatus(String id, QueueStatus status);

  /// Updates the editable fields of a patient.
  Future<Patient> updatePatientData(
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
  });

  /// Permanently deletes a patient row.
  Future<void> deletePatient(String id);
}

/// Supabase-backed implementation using the `patients` table.
class SupabasePatientService implements PatientService {
  SupabasePatientService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<Patient> createPatient(Patient patient) async {
    final data = await _client
        .from('patients')
        .insert(patient.toJson())
        .select()
        .single();

    return Patient.fromJson(data);
  }

  @override
  Future<Patient> updatePatientStatus(String id, QueueStatus status) async {
    final data = await _client
        .from('patients')
        .update({'status': status.value})
        .eq('id', id)
        .select()
        .single();

    return Patient.fromJson(data);
  }

  @override
  Future<Patient> updatePatientData(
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
  }) async {
    final data = await _client
        .from('patients')
        .update({
          'name': name,
          'nik': nik,
          'birth_place': birthPlace,
          'birth_date': birthDate?.toIso8601String().split('T').first,
          'dusun': dusun,
          'rt': rt,
          'rw': rw,
          'desa': desa,
          'kecamatan': kecamatan,
          'phone_number': phoneNumber,
        })
        .eq('id', id)
        .select()
        .single();

    return Patient.fromJson(data);
  }

  @override
  Future<void> deletePatient(String id) async {
    await _client.from('patients').delete().eq('id', id);
  }
}
