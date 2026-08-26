import 'dart:async';

import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/models/daily_count.dart';
import 'package:dashboard_pasien/services/patient_service.dart';
import 'package:dashboard_pasien/services/queue_service.dart';
import 'package:dashboard_pasien/services/realtime_service.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

/// In-memory [QueueService] for tests.
class FakeQueueService implements QueueService {
  FakeQueueService({List<Patient>? patients, this.fail = false, this.delay})
    : seed = [...?patients];

  /// Patients served to every fetch; filtered by requested date.
  final List<Patient> seed;
  bool fail;
  Duration? delay;

  /// Dates that respond slowly, to exercise out-of-order response guards.
  Set<DateTime> slowDates = {};
  int fetchCount = 0;
  final List<DateTime> requestedDates = [];

  @override
  Future<List<Patient>> fetchPatients(DateTime date) async {
    fetchCount++;
    if (slowDates.any((d) => AppDateUtils.isSameDay(d, date))) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    } else if (delay != null) {
      await Future<void>.delayed(delay!);
    }
    if (fail) throw Exception('network down');
    requestedDates.add(date);
    return seed
        .where((p) => AppDateUtils.isSameDay(p.queueDate, date))
        .toList();
  }

  @override
  Future<List<DailyQueue>> fetchHistory({
    required DateTime from,
    required DateTime to,
  }) async {
    if (fail) throw Exception('network down');
    final queues = <DailyQueue>[];
    for (var d = AppDateUtils.startOfDay(to);
        !d.isBefore(from);
        d = d.subtract(const Duration(days: 1))) {
      final patients = seed
          .where((p) => AppDateUtils.isSameDay(p.queueDate, d))
          .toList();
      queues.add(DailyQueue.fromPatients(d, patients));
    }
    return queues;
  }

  /// Optional explicit result for [fetchDailyCounts].
  List<DailyCount>? dailyCountsOverride;

  @override
  Future<List<DailyCount>> fetchDailyCounts({
    required DateTime from,
    required DateTime to,
  }) async {
    if (fail) throw Exception('network down');
    if (dailyCountsOverride != null) return dailyCountsOverride!;
    final counts = <DailyCount>[];
    for (var d = AppDateUtils.startOfDay(to);
        !d.isBefore(from);
        d = d.subtract(const Duration(days: 1))) {
      final count = seed
          .where((p) => AppDateUtils.isSameDay(p.queueDate, d))
          .length;
      counts.add(DailyCount(date: d, count: count));
    }
    return counts;
  }
}

/// In-memory [RealtimeService] for tests.
class FakeRealtimeService implements RealtimeService {
  final StreamController<void> _controller = StreamController<void>.broadcast();

  @override
  Stream<void> get onPatientsChanged => _controller.stream;

  /// Emits a change notification as if a patient row changed elsewhere.
  void emitChange() => _controller.add(null);

  @override
  void dispose() {
    _controller.close();
  }
}

/// In-memory [PatientService] for tests.
class FakePatientService implements PatientService {
  FakePatientService({this.fail = false, this.delay, List<Patient>? patients})
    : created = [...?patients];

  bool fail;
  Duration? delay;
  int createCount = 0;
  final List<Patient> created;

  @override
  Future<Patient> createPatient(Patient patient) async {
    createCount++;
    if (delay != null) await Future<void>.delayed(delay!);
    if (fail) throw Exception('network down');
    created.add(patient);
    return patient;
  }

  @override
  Future<Patient> updatePatientStatus(String id, QueueStatus status) async {
    if (fail) throw Exception('network down');
    final index = created.indexWhere((p) => p.id == id);
    if (index == -1) {
      throw StateError('Patient $id not found');
    }
    final updated = created[index].copyWith(status: status);
    created[index] = updated;
    return updated;
  }

  @override
  Future<Patient> updatePatientData(
    String id, {
    required String name,
    String? nik,
    String? birthPlace,
    DateTime? birthDate,
    String? dusun,
    String? rt,
    String? rw,
    String? desa,
    String? kecamatan,
    required String phoneNumber,
  }) async {
    if (fail) throw Exception('network down');
    final index = created.indexWhere((p) => p.id == id);
    if (index == -1) {
      throw StateError('Patient $id not found');
    }
    final updated = created[index].copyWith(
      name: name,
      nik: nik,
      birthPlace: birthPlace,
      birthDate: birthDate,
      dusun: dusun,
      rt: rt,
      rw: rw,
      desa: desa,
      kecamatan: kecamatan,
      phoneNumber: phoneNumber,
    );
    created[index] = updated;
    return updated;
  }

  @override
  Future<void> deletePatient(String id) async {
    if (fail) throw Exception('network down');
    created.removeWhere((p) => p.id == id);
  }
}

/// Helper function to create test patients with new KTP fields
Patient createTestPatient({
  String? id,
  String name = 'Test Patient',
  String? nik,
  String? birthPlace,
  DateTime? birthDate,
  String? dusun,
  String? rt,
  String? rw,
  String? desa,
  String? kecamatan,
  String phoneNumber = '08123456789',
  DateTime? registeredAt,
  QueueStatus status = QueueStatus.waiting,
  int queueNumber = 1,
  required DateTime queueDate,
}) {
  return Patient(
    id: id ?? 'test-${DateTime.now().millisecondsSinceEpoch}',
    name: name,
    nik: nik,
    birthPlace: birthPlace,
    birthDate: birthDate,
    dusun: dusun,
    rt: rt,
    rw: rw,
    desa: desa,
    kecamatan: kecamatan,
    phoneNumber: phoneNumber,
    registeredAt: registeredAt ?? DateTime.now(),
    status: status,
    queueNumber: queueNumber,
    queueDate: queueDate,
  );
}
