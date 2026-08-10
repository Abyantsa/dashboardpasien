import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dashboard_pasien/models/patient.dart';

/// Backend contract for patient operations.
abstract class PatientService {
  /// Inserts a new patient row and returns the persisted patient.
  Future<Patient> createPatient(Patient patient);

  /// Updates the status of an existing patient.
  Future<Patient> updatePatientStatus(String id, QueueStatus status);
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
}
