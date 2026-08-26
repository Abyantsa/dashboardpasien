import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/patient_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/stats_viewmodel.dart';
import 'package:dashboard_pasien/screens/main/home_screen.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/widgets/common/stat_card.dart';
import 'package:dashboard_pasien/widgets/patients/patient_card.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';
import 'package:dashboard_pasien/core/theme/app_colors.dart';
import 'package:dashboard_pasien/core/theme/app_theme.dart';

import 'helpers/fake_services.dart';
import 'helpers/test_widget.dart';

void main() {
  late DateTime today;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() {
    today = AppDateUtils.today();
  });

  Patient makePatient(
    String id, {
    String name = 'John Doe',
    int queueNumber = 1,
    QueueStatus status = QueueStatus.waiting,
  }) {
    return Patient(
      id: id,
      name: name,
      nik: '1234567890123456',
      birthPlace: 'Jakarta',
      birthDate: DateTime(1994, 5, 15),
      phoneNumber: '08123456789',
      registeredAt: DateTime(today.year, today.month, today.day, 9, 0),
      status: status,
      queueNumber: queueNumber,
      queueDate: today,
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

  StatsViewModel makeStatsViewModel({List<Patient>? patients}) {
    return StatsViewModel(
      service: FakeQueueService(patients: patients ?? const []),
    );
  }

  testWidgets('shows patients in the queue', (tester) async {
    final qvm = makeViewModel(patients: [
      makePatient('p1', name: 'Budi Santoso'),
      makePatient('p2', name: 'Siti Aminah', queueNumber: 2),
    ]);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        statsViewModel: makeStatsViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Siti Aminah'), findsOneWidget);
  });

  testWidgets('shows queue number and status label', (tester) async {
    final qvm = makeViewModel(patients: [makePatient('p1')]);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        statsViewModel: makeStatsViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(PatientCard),
        matching: find.text('1'),
      ),
      findsOneWidget, // queue number in circle avatar
    );
    expect(
      find.descendant(
        of: find.byType(PatientCard),
        matching: find.text('Menunggu'),
      ),
      findsOneWidget, // status label in StatusChip
    );
  });

  testWidgets('shows today summary stat cards', (tester) async {
    final qvm = makeViewModel(patients: [
      makePatient('p1'),
      makePatient('p2', queueNumber: 2),
    ]);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        statsViewModel: makeStatsViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final cards = tester
        .widgetList<StatCard>(find.byType(StatCard))
        .map((c) => (c.label, c.value))
        .toList();

    expect(cards, contains(('Total', 2)));
    expect(cards, contains(('Menunggu', 2)));
    expect(cards, contains(('Dilayani', 0)));
    expect(cards, contains(('Batal', 0)));
  });

  testWidgets('shows filter chips and search field', (tester) async {
    final qvm = makeViewModel(patients: [
      makePatient('p1', name: 'Budi Santoso'),
      makePatient('p2', name: 'Siti Aminah', queueNumber: 2),
    ]);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        statsViewModel: makeStatsViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Semua'), findsOneWidget);
    expect(
      find.widgetWithText(FilterChip, 'Menunggu'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(FilterChip, 'Dipanggil'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(FilterChip, 'Dilayani'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(FilterChip, 'Batal'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('filter by status updates list', (tester) async {
    final qvm = makeViewModel(patients: [
      makePatient('p1', name: 'Budi', status: QueueStatus.waiting),
      makePatient('p2', name: 'Siti', status: QueueStatus.served),
    ]);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        statsViewModel: makeStatsViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Filter to 'Dilayani' - find the FilterChip by its label
    await tester.tap(
      find.widgetWithText(FilterChip, 'Dilayani'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Siti'), findsOneWidget);
    expect(find.text('Budi'), findsNothing);

    // Back to 'Semua'
    await tester.tap(
      find.widgetWithText(FilterChip, 'Semua'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Siti'), findsOneWidget);
  });

  testWidgets('search filters by name', (tester) async {
    final qvm = makeViewModel(patients: [
      makePatient('p1', name: 'Budi Santoso'),
      makePatient('p2', name: 'Siti Aminah'),
    ]);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        statsViewModel: makeStatsViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Budi');
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Siti Aminah'), findsNothing);
  });

  testWidgets('shows empty state when queue is empty', (tester) async {
    final qvm = makeViewModel();

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        statsViewModel: makeStatsViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('kosong', findRichText: true), findsOneWidget);
  });

  testWidgets('shows a no-results message when filter matches nothing',
      (tester) async {
    final qvm = makeViewModel(patients: [
      makePatient('p1', name: 'Budi Santoso'),
    ]);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        statsViewModel: makeStatsViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Tidak Ada');
    await tester.pumpAndSettle();

    expect(find.textContaining('cocok', findRichText: true), findsOneWidget);
    expect(find.text('Budi Santoso'), findsNothing);
  });

  testWidgets('uses dark mode stat colors for icon contrast', (tester) async {
    final qvm = makeViewModel(patients: [
      makePatient('p1'),
      makePatient('p2', queueNumber: 2),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: qvm),
            ChangeNotifierProvider.value(
              value: makePatientViewModel(),
            ),
            ChangeNotifierProvider.value(
              value: makeStatsViewModel(),
            ),
          ],
          child: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final card = tester.widget<StatCard>(
      find.byWidgetPredicate(
        (w) => w is StatCard && w.label == 'Total',
      ),
    );
    expect(card.color, isNot(equals(AppColors.primary)));
  });

  testWidgets('shows error message when load fails', (tester) async {
    final qvm = makeViewModel(fail: true);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        statsViewModel: makeStatsViewModel(patients: []),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal', findRichText: true), findsWidgets);
  });

  testWidgets('shows loading indicator while fetching', (tester) async {
    final qvm = QueueViewModel(
      service: FakeQueueService(patients: [], delay: const Duration(
        milliseconds: 100,
      )),
      initialDate: today,
    );

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        statsViewModel: makeStatsViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('FAB navigates to AddPatientScreen', (tester) async {
    final qvm = makeViewModel(patients: [makePatient('p1')]);

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm,
        patientViewModel: makePatientViewModel(),
        statsViewModel: makeStatsViewModel(),
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Tambah Pasien'),
      ),
      findsOneWidget,
    );
  });
}
