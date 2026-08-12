import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/services/queue_service.dart';
import 'package:dashboard_pasien/services/realtime_service.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

/// Manages the daily queue state: current date, queue loading, history,
/// and optimistic local updates to the active queue.
class QueueViewModel extends ChangeNotifier {
  QueueViewModel({
    required this._service,
    DateTime? initialDate,
    RealtimeService? realtime,
  }) : _currentDate = initialDate ?? AppDateUtils.today() {
    _realtimeSub = realtime?.onPatientsChanged.listen(
      (_) => _silentRefresh(),
    );
  }

  final QueueService _service;
  StreamSubscription<void>? _realtimeSub;

  DateTime _currentDate;
  DailyQueue? _queue;
  bool _isLoading = false;
  String? _error;
  int _loadToken = 0;

  String _searchQuery = '';
  QueueStatus? _statusFilter;

  DateTime get currentDate => _currentDate;

  DailyQueue? get queue => _queue;

  bool get isLoading => _isLoading;

  String? get error => _error;

  /// Next queue number to assign for the current queue
  int get nextQueueNumber => _queue?.nextQueueNumber ?? 1;

  String get searchQuery => _searchQuery;

  QueueStatus? get statusFilter => _statusFilter;

  set searchQuery(String value) {
    if (_searchQuery == value) return;
    _searchQuery = value;
    notifyListeners();
  }

  set statusFilter(QueueStatus? value) {
    if (_statusFilter == value) return;
    _statusFilter = value;
    notifyListeners();
  }

  /// Patients filtered by search query and status filter.
  List<Patient> get filteredPatients {
    final queue = _queue;
    if (queue == null) return const <Patient>[];
    final q = _searchQuery.trim().toLowerCase();
    final f = _statusFilter;
    if (q.isEmpty && f == null) return queue.patients;
    return queue.patients.where((p) {
      final matchSearch = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.phoneNumber.contains(q) ||
          p.queueNumber.toString().contains(q);
      final matchStatus = f == null || p.status == f;
      return matchSearch && matchStatus;
    }).toList();
  }

  /// Loads the queue for [date].
  ///
  /// A token guards against out-of-order responses when the date is changed
  /// while a request is still in flight: stale responses are discarded.
  Future<void> loadQueue(DateTime date) async {
    final switchingDate = !AppDateUtils.isSameDay(date, _currentDate);
    _currentDate = AppDateUtils.startOfDay(date);
    final token = ++_loadToken;
    if (switchingDate) {
      _queue = null;
    }
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final patients = await _service.fetchPatients(date);
      if (token != _loadToken) return;
      _queue = DailyQueue.fromPatients(date, patients);
    } catch (_) {
      if (token != _loadToken) return;
      _error = 'Gagal memuat antrian. Periksa koneksi internet.';
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Switches the active queue to another date.
  Future<void> switchDate(DateTime date) => loadQueue(date);

  /// Reloads the queue for the current date.
  Future<void> refresh() => loadQueue(_currentDate);

  /// Reloads the current queue without toggling the loading state, so a
  /// realtime change on another device does not flash a loader over the UI.
  Future<void> _silentRefresh() async {
    final date = _currentDate;
    final token = ++_loadToken;
    try {
      final patients = await _service.fetchPatients(date);
      if (token != _loadToken) return;
      _queue = DailyQueue.fromPatients(date, patients);
      _error = null;
      notifyListeners();
    } catch (_) {
      // Silent refresh must not disturb the staff: keep showing current data.
    }
  }

  /// Loads a range of historical queues.
  Future<List<DailyQueue>> loadHistory({
    required DateTime from,
    required DateTime to,
  }) {
    return _service.fetchHistory(from: from, to: to);
  }

  /// Adds a patient to the current queue.
  void addPatientToQueue(Patient patient) {
    final queue = _queue;
    if (queue == null) return;
    _queue = queue.addPatient(patient);
    notifyListeners();
  }

  /// Applies a status change to the current queue.
  /// No-op when the patient id is not in the current queue.
  void applyStatusChange(String id, QueueStatus status) {
    final queue = _queue;
    if (queue == null) return;
    final index = queue.patients.indexWhere((p) => p.id == id);
    if (index == -1) return;
    _queue = queue.updatePatient(
      queue.patients[index].copyWith(status: status),
    );
    notifyListeners();
  }

  /// Replaces a patient in the current queue with the updated version.
  /// No-op when the patient id is not in the current queue.
  void updatePatientInQueue(Patient updated) {
    final queue = _queue;
    if (queue == null) return;
    if (queue.patients.indexWhere((p) => p.id == updated.id) == -1) return;
    _queue = queue.updatePatient(updated);
    notifyListeners();
  }

  /// Removes a patient from the current queue.
  /// No-op when the patient id is not in the current queue.
  void removePatientFromQueue(String id) {
    final queue = _queue;
    if (queue == null) return;
    if (queue.patients.indexWhere((p) => p.id == id) == -1) return;
    _queue = queue.removePatient(id);
    notifyListeners();
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    super.dispose();
  }
}
