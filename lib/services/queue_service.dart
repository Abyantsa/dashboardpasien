import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

/// Backend contract for queue operations.
abstract class QueueService {
  /// Fetches all patients registered on [date], ordered by queue number.
  Future<List<Patient>> fetchPatients(DateTime date);

  /// Fetches patients across [from]..[to], grouped into daily queues.
  Future<List<DailyQueue>> fetchHistory({
    required DateTime from,
    required DateTime to,
  });
}

/// Supabase-backed implementation querying the `patients` table.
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
}
