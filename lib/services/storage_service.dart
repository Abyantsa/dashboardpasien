import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/utils/constants.dart';
import 'package:dashboard_pasien/utils/date_utils.dart';

/// Local storage service for offline caching using SharedPreferences
class StorageService {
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
    await _prefs.setString('last_sync', time.toIso8601String());
  }

  /// Load the last sync timestamp (null if never synced)
  Future<DateTime?> loadLastSync() async {
    final raw = _prefs.getString('last_sync');
    if (raw == null) return null;
    return DateTime.parse(raw);
  }

  /// Clear all cached data
  Future<void> clear() async {
    final keys = _prefs.getKeys().where(
      (k) => k.startsWith(cachedQueuePrefix) || k == 'last_sync',
    );
    for (final key in keys) {
      await _prefs.remove(key);
    }
  }
}
