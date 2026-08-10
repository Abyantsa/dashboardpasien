import 'package:flutter/foundation.dart';
import 'package:dashboard_pasien/models/daily_count.dart';
import 'package:dashboard_pasien/services/queue_service.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

/// Aggregates queue statistics for the home dashboard.
class StatsViewModel extends ChangeNotifier {
  StatsViewModel({required this._service});

  final QueueService _service;

  List<DailyCount> _dailyCounts = [];
  bool _isLoading = false;
  String? _error;

  List<DailyCount> get dailyCounts => List.unmodifiable(_dailyCounts);
  bool get isLoading => _isLoading;
  String? get error => _error;

  int get total7Days => _dailyCounts.fold(0, (sum, c) => sum + c.count);

  /// Loads patient counts for the last 7 days.
  Future<void> load7Days() async {
    final to = AppDateUtils.today();
    final from = to.subtract(const Duration(days: 6));
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _dailyCounts = await _service.fetchDailyCounts(from: from, to: to);
    } catch (_) {
      _error = 'Gagal memuat statistik.';
    }
    _isLoading = false;
    notifyListeners();
  }
}
