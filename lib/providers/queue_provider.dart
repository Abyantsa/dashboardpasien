import 'package:flutter/foundation.dart';
import 'package:dashboard_pasien/services/api_service.dart';
import 'package:dashboard_pasien/services/storage_service.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/utils/date_utils.dart';

/// Manages the daily queue state: current date, queue loading, history,
/// and optimistic local updates to the active queue.
class QueueProvider extends ChangeNotifier {
  QueueProvider({required this._api, required this._storage});

  final ApiService _api;
  final StorageService _storage;

  DateTime _currentDate = AppDateUtils.today();
  DailyQueue? _queue;
  bool _isLoading = false;
  String? _error;
  int _loadToken = 0;

  DateTime get currentDate => _currentDate;

  DailyQueue? get queue => _queue;

  bool get isLoading => _isLoading;

  String? get error => _error;

  /// Next queue number to assign for the current queue
  int get nextQueueNumber => _queue?.nextQueueNumber ?? 1;

  /// Loads the queue for [date], falling back to the local cache offline.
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
      final queue = await _api.getQueue(date);
      if (token != _loadToken) return;
      _queue = queue;
      await _storage.saveQueue(queue);
    } catch (_) {
      final cached = await _storage.loadQueue(date);
      if (token != _loadToken) return;
      if (cached != null) {
        _queue = cached;
      } else {
        _error = 'Gagal memuat antrian. Periksa koneksi internet.';
      }
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Switches the active queue to another date.
  Future<void> switchDate(DateTime date) => loadQueue(date);

  /// Reloads the queue for the current date.
  Future<void> refresh() => loadQueue(_currentDate);

  /// Loads a range of historical queues.
  Future<List<DailyQueue>> loadHistory({
    required DateTime from,
    required DateTime to,
  }) {
    return _api.getHistory(from: from, to: to);
  }

  /// Adds a patient to the current queue and persists to cache.
  Future<void> addPatientToQueue(Patient patient) async {
    final queue = _queue;
    if (queue == null) return;
    _queue = queue.addPatient(patient);
    notifyListeners();
    await _storage.saveQueue(_queue!);
  }

  /// Applies a status change to the current queue and persists to cache.
  /// No-op when the patient id is not in the current queue.
  Future<void> applyStatusChange(String id, QueueStatus status) async {
    final queue = _queue;
    if (queue == null) return;
    final index = queue.patients.indexWhere((p) => p.id == id);
    if (index == -1) return;
    _queue = queue.updatePatient(
      queue.patients[index].copyWith(status: status),
    );
    notifyListeners();
    await _storage.saveQueue(_queue!);
  }
}
