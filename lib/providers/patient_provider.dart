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

  /// Restores queued offline changes from storage (call at startup).
  Future<void> restorePending() async {
    final creates = await _storage.loadPendingCreates();
    final updates = await _storage.loadPendingUpdates();
    _pendingCreates.addAll(creates);
    _pendingUpdates.addAll(updates);
    if (creates.isNotEmpty || updates.isNotEmpty) {
      notifyListeners();
    }
  }

  /// Creates a patient on the backend, or queues it locally when offline.
  ///
  /// Always returns a [Patient] (the server response when online, or the
  /// input when offline).
  Future<Patient> addPatient(Patient patient) async {
    try {
      return await _api.createPatient(patient);
    } catch (_) {
      _pendingCreates.add(patient);
      await _storage.savePendingCreates(_pendingCreates);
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
      await _storage.savePendingUpdates(_pendingUpdates);
      notifyListeners();
    }
  }

  /// Pushes queued offline changes to the backend and records sync time.
  ///
  /// On failure the pending lists are kept (and remain persisted) so a later
  /// [sync] can retry. Failures are not rethrown: being offline is expected.
  Future<void> sync() async {
    if (_isSyncing) return;
    _isSyncing = true;
    notifyListeners();
    try {
      if (hasPending) {
        try {
          await _api.sync(
            patientsToCreate: _pendingCreates,
            statusUpdates: _pendingUpdates
                .map((u) => (id: u.id, status: u.status.value))
                .toList(),
          );
        } catch (_) {
          return;
        }
        _pendingCreates.clear();
        _pendingUpdates.clear();
        await _storage.savePendingCreates(_pendingCreates);
        await _storage.savePendingUpdates(_pendingUpdates);
      }
      _lastSync = DateTime.now();
      await _storage.saveLastSync(_lastSync!);
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}
