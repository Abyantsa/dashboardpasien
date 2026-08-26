import 'package:flutter_test/flutter_test.dart';
import 'package:dashboard_pasien/viewmodels/stats_viewmodel.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

import 'helpers/fake_services.dart';

void main() {
  late DateTime today;

  setUp(() {
    today = AppDateUtils.today();
  });

  Patient makePatient(String id, {required DateTime queueDate}) {
    return Patient(
      id: id,
      name: 'John Doe',
      nik: '1234567890123456',
      birthPlace: 'Jakarta',
      birthDate: DateTime(1994, 5, 15),
      phoneNumber: '08123456789',
      registeredAt: DateTime(queueDate.year, queueDate.month, queueDate.day, 9),
      status: QueueStatus.waiting,
      queueNumber: 1,
      queueDate: queueDate,
    );
  }

  test('load7Days returns seven days including zero-count days', () async {
    final service = FakeQueueService(patients: [
      makePatient('a', queueDate: today),
      makePatient('b', queueDate: today),
      makePatient('c', queueDate: today.subtract(const Duration(days: 1))),
    ]);
    final viewModel = StatsViewModel(service: service);

    await viewModel.load7Days();

    expect(viewModel.isLoading, isFalse);
    expect(viewModel.error, isNull);
    expect(viewModel.dailyCounts.length, equals(7));
    expect(viewModel.dailyCounts.first.date, equals(today));
    expect(viewModel.dailyCounts.first.count, equals(2));
    expect(viewModel.dailyCounts[1].count, equals(1));
    expect(viewModel.dailyCounts[6].count, equals(0));
    expect(viewModel.total7Days, equals(3));
  });

  test('sets error when fetch fails', () async {
    final viewModel = StatsViewModel(service: FakeQueueService(fail: true));

    await viewModel.load7Days();

    expect(viewModel.error, isNotNull);
    expect(viewModel.dailyCounts, isEmpty);
  });

  test('sets isLoading during load', () async {
    final service = FakeQueueService(
      patients: [],
      delay: const Duration(milliseconds: 50),
    );
    final viewModel = StatsViewModel(service: service);

    final future = viewModel.load7Days();
    expect(viewModel.isLoading, isTrue);
    await future;
    expect(viewModel.isLoading, isFalse);
  });
}
