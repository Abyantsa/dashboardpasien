import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/models/daily_count.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

/// Backend contract for queue data operations.
abstract class QueueService {
  Future<List<Patient>> fetchPatients(DateTime date);

  Future<List<DailyQueue>> fetchHistory({
    required DateTime from,
    required DateTime to,
  });

  /// Patient count per day within [from, to] (inclusive, newest first).
  Future<List<DailyCount>> fetchDailyCounts({
    required DateTime from,
    required DateTime to,
  });
}

/// Supabase-backed implementation using the `patients` table.
class SupabaseQueueService implements QueueService {
  SupabaseQueueService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<List<Patient>> fetchPatients(DateTime date) async {
    final data = await _client
        .from('patients')
        .select()
        .eq('queue_date', AppDateUtils.formatForApi(date))
        .order('queue_number', ascending: true);

    return data.map((json) => Patient.fromJson(json)).toList();
  }

  @override
  Future<List<DailyQueue>> fetchHistory({
    required DateTime from,
    required DateTime to,
  }) async {
    final data = await _client
        .from('patients')
        .select()
        .gte('queue_date', AppDateUtils.formatForApi(from))
        .lte('queue_date', AppDateUtils.formatForApi(to))
        .order('queue_date', ascending: true)
        .order('queue_number', ascending: true);

    final grouped = <String, List<Patient>>{};
    for (final row in data) {
      final patient = Patient.fromJson(row);
      grouped.putIfAbsent(patient.queueDate.toString(), () => []).add(patient);
    }

    final queues = <DailyQueue>[];
    for (var date = AppDateUtils.startOfDay(to);
        !date.isBefore(from);
        date = date.subtract(const Duration(days: 1))) {
      final patients = grouped[date.toString()] ?? const <Patient>[];
      queues.add(DailyQueue.fromPatients(date, patients));
    }
    return queues;
  }

  @override
  Future<List<DailyCount>> fetchDailyCounts({
    required DateTime from,
    required DateTime to,
  }) async {
    final data = await _client
        .from('patients')
        .select('queue_date')
        .gte('queue_date', AppDateUtils.formatForApi(from))
        .lte('queue_date', AppDateUtils.formatForApi(to));

    final counts = <String, int>{};
    for (final row in data) {
      final date = row['queue_date'] as String;
      counts[date] = (counts[date] ?? 0) + 1;
    }

    final result = <DailyCount>[];
    for (var date = AppDateUtils.startOfDay(to);
        !date.isBefore(from);
        date = date.subtract(const Duration(days: 1))) {
      final key = AppDateUtils.formatForApi(date);
      result.add(DailyCount(date: date, count: counts[key] ?? 0));
    }
    return result;
  }
}
