import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/utils/constants.dart';
import 'package:dashboard_pasien/utils/date_utils.dart';

/// Local storage service for offline caching using SharedPreferences
class StorageService {
  static const _lastSyncKey = 'last_sync';
  static const _pendingCreatesKey = 'pending_sync_creates';
  static const _pendingUpdatesKey = 'pending_sync_updates';

  final SharedPreferences _prefs;

  StorageService._(this._prefs);

  /// Load prefs instance (async factory)
  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService._(prefs);
  }

  /// Save a queue for a specific date
  Future<void> saveQueue(DailyQueue queue) async {
    final key = '$cachedQueuePrefix${AppDateUtils.formatForApi(queue.date)}';
    await _prefs.setString(key, jsonEncode(queue.toJson()));
  }

  /// Load a cached queue for a date (null if not cached)
  Future<DailyQueue?> loadQueue(DateTime date) async {
    final key = '$cachedQueuePrefix${AppDateUtils.formatForApi(date)}';
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return DailyQueue.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Save the last successful sync timestamp
  Future<void> saveLastSync(DateTime time) async {
    await _prefs.setString(_lastSyncKey, time.toIso8601String());
  }

  /// Load the last sync timestamp (null if never synced)
  Future<DateTime?> loadLastSync() async {
    final raw = _prefs.getString(_lastSyncKey);
    if (raw == null) return null;
    return DateTime.parse(raw);
  }

  /// Persist the list of patients created while offline.
  Future<void> savePendingCreates(List<Patient> patients) async {
    await _prefs.setString(
      _pendingCreatesKey,
      jsonEncode(patients.map((p) => p.toJson()).toList()),
    );
  }

  /// Load patients created while offline (empty when none).
  Future<List<Patient>> loadPendingCreates() async {
    final raw = _prefs.getString(_pendingCreatesKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => Patient.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Persist the list of queued status updates.
  Future<void> savePendingUpdates(
    List<({String id, QueueStatus status})> updates,
  ) async {
    await _prefs.setString(
      _pendingUpdatesKey,
      jsonEncode(
        updates.map((u) => {'id': u.id, 'status': u.status.value}).toList(),
      ),
    );
  }

  /// Load queued status updates (empty when none).
  Future<List<({String id, QueueStatus status})>> loadPendingUpdates() async {
    final raw = _prefs.getString(_pendingUpdatesKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) {
        final map = e as Map<String, dynamic>;
        return (
          id: map['id'] as String,
          status: QueueStatus.fromString(map['status'] as String),
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  /// Clear all cached data
  Future<void> clear() async {
    final keys = _prefs.getKeys().where(
      (k) =>
          k.startsWith(cachedQueuePrefix) ||
          k == _lastSyncKey ||
          k == _pendingCreatesKey ||
          k == _pendingUpdatesKey,
    );
    for (final key in keys) {
      await _prefs.remove(key);
    }
  }
}
