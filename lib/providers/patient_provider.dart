import 'package:flutter/foundation.dart';
import 'package:dashboard_pasien/services/api_service.dart';
import 'package:dashboard_pasien/services/storage_service.dart';
import 'package:dashboard_pasien/models/patient.dart';

/// Manages patient CRUD operations with offline-first sync.
///
/// When the network is unavailable, creates and status updates are queued
/// locally and pushed to the backend on the next [sync].
class PatientProvider extends ChangeNotifier {
  PatientProvider({required this._api, required this._storage});
  final ApiService _api;
  final StorageService _storage;

  final List<Patient> _pendingCreates = [];
  final List<({String id, QueueStatus status})> _pendingUpdates = [];
  bool _isSyncing = false;
  DateTime? _lastSync;

  /// Patients created while offline, awaiting sync
  List<Patient> get pendingCreates => List.unmodifiable(_pendingCreates);

  /// Status updates queued while offline, awaiting sync
  List<({String id, QueueStatus status})> get pendingUpdates =>
      List.unmodifiable(_pendingUpdates);

  bool get isSyncing => _isSyncing;

  DateTime? get lastSync => _lastSync;

  /// Total number of pending changes awaiting sync
  int get pendingCount => _pendingCreates.length + _pendingUpdates.length;

  bool get hasPending => pendingCount > 0;

  /// Creates a patient on the backend, or queues it locally when offline.
  ///
  /// Always returns a [Patient] (the server response when online, or the
  /// input when offline).
  Future<Patient> addPatient(Patient patient) async {
    try {
      return await _api.createPatient(patient);
    } catch (_) {
      _pendingCreates.add(patient);
      notifyListeners();
      return patient;
    }
  }

  /// Updates a patient's status on the backend, or queues it when offline.
  Future<void> updateStatus(String id, QueueStatus status) async {
    try {
      await _api.updatePatientStatus(id, status);
    } catch (_) {
      _pendingUpdates.add((id: id, status: status));
      notifyListeners();
    }
  }

  /// Pushes queued offline changes to the backend and records sync time.
  Future<void> sync() async {
    if (_isSyncing) return;
    _isSyncing = true;
    notifyListeners();
    try {
      if (hasPending) {
        await _api.sync(
          patientsToCreate: _pendingCreates,
          statusUpdates: _pendingUpdates
              .map((u) => (id: u.id, status: u.status.value))
              .toList(),
        );
        _pendingCreates.clear();
        _pendingUpdates.clear();
      }
      _lastSync = DateTime.now();
      await _storage.saveLastSync(_lastSync!);
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}
