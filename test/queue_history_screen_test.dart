import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/patient_viewmodel.dart';
import 'package:dashboard_pasien/screens/features/queue_history/queue_history_screen.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

import 'helpers/fake_services.dart';
import 'helpers/test_widget.dart';

void main() {
  late DateTime today;
  late DateTime yesterday;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() {
    today = AppDateUtils.today();
    yesterday = today.subtract(const Duration(days: 1));
  });

  Patient makePatient(
    String id, {
    required DateTime queueDate,
    String name = 'John Doe',
  }) {
    return Patient(
      id: id,
      name: name,
      age: 30,
      complaint: 'Fever',
      phoneNumber: '08123456789',
      registeredAt: DateTime(queueDate.year, queueDate.month, queueDate.day, 9),
      status: QueueStatus.waiting,
      queueNumber: 1,
      queueDate: queueDate,
    );
  }

  QueueViewModel makeViewModel({List<Patient>? patients, bool fail = false}) {
    return QueueViewModel(
      service: FakeQueueService(patients: patients, fail: fail),
      initialDate: today,
    );
  }

  PatientViewModel makePatientViewModel() {
    return PatientViewModel(service: FakePatientService());
  }

  Future<void> pumpScreen(WidgetTester tester, QueueViewModel qvm) async {
    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        child: const QueueHistoryScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows history days with patient counts', (tester) async {
    final qvm = makeViewModel(patients: [
      makePatient('p1', queueDate: today, name: 'Budi'),
    ]);

    await pumpScreen(tester, qvm);

    expect(find.text(AppDateUtils.formatForDisplay(today)), findsOneWidget);
    expect(find.text('1 pasien'), findsOneWidget);
    expect(
      find.text(AppDateUtils.formatForDisplay(yesterday)),
      findsOneWidget,
    );
    expect(find.text('0 pasien'), findsWidgets);
  });

  testWidgets('shows error state when load fails', (tester) async {
    final qvm = makeViewModel(fail: true);

    await pumpScreen(tester, qvm);

    expect(find.textContaining('Gagal', findRichText: true), findsWidgets);
  });

  testWidgets('tapping a day shows that day queue in a sheet', (tester) async {
    final qvm = makeViewModel(patients: [
      makePatient('p1', queueDate: yesterday, name: 'Siti Aminah'),
      makePatient('p2', queueDate: yesterday, name: 'Dewi Lestari'),
    ]);

    await pumpScreen(tester, qvm);

    await tester.tap(find.text(AppDateUtils.formatForDisplay(yesterday)));
    await tester.pumpAndSettle();

    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('Dewi Lestari'), findsOneWidget);
  });
}
