import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/patient_viewmodel.dart';
import 'package:dashboard_pasien/screens/features/add_patient/add_patient_screen.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

import 'helpers/fake_services.dart';
import 'helpers/test_widget.dart';

void main() {
  late DateTime today;
  late QueueViewModel queueViewModel;
  late FakeQueueService queueService;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    today = AppDateUtils.today();
    queueService = FakeQueueService();
    queueViewModel = QueueViewModel(
      service: queueService,
      initialDate: today,
    );
    await queueViewModel.loadQueue(today);
  });

  PatientViewModel makePatientViewModel({FakePatientService? service}) {
    return PatientViewModel(service: service ?? FakePatientService());
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    PatientViewModel pvm, {
    QueueViewModel? qvm,
  }) async {
    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: qvm ?? queueViewModel,
        patientViewModel: pvm,
        child: const AddPatientScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillManualForm(
    WidgetTester tester, {
    String name = 'Budi Santoso',
    String age = '30',
    String complaint = 'Demam',
    String phone = '08123456789',
  }) async {
    await tester.enterText(find.byKey(const ValueKey('nameField')), name);
    await tester.enterText(find.byKey(const ValueKey('ageField')), age);
    await tester.enterText(
      find.byKey(const ValueKey('complaintField')),
      complaint,
    );
    await tester.enterText(find.byKey(const ValueKey('phoneField')), phone);
  }

  testWidgets('renders manual form and template tabs', (tester) async {
    await pumpScreen(tester, makePatientViewModel());

    expect(find.text('Form Manual'), findsOneWidget);
    expect(find.text('Template Teks'), findsOneWidget);
    expect(find.byKey(const ValueKey('nameField')), findsOneWidget);
  });

  testWidgets('manual form shows validation errors when empty', (tester) async {
    await pumpScreen(tester, makePatientViewModel());

    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.text('Nama wajib diisi'), findsOneWidget);
    expect(find.text('Umur wajib diisi'), findsOneWidget);
    expect(find.text('Keluhan wajib diisi'), findsOneWidget);
  });

  testWidgets('manual form adds patient and pops the screen', (tester) async {
    await pumpScreen(tester, makePatientViewModel());

    await fillManualForm(tester);
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.byType(AddPatientScreen), findsNothing);
    expect(queueViewModel.queue!.patientCount, equals(1));
    expect(queueViewModel.queue!.patients.first.name, equals('Budi Santoso'));
    expect(queueViewModel.queue!.patients.first.age, equals(30));
  });

  testWidgets('template tab shows parse preview for valid template', (
    tester,
  ) async {
    await pumpScreen(tester, makePatientViewModel());

    await tester.tap(find.text('Template Teks'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('templateField')),
      'Nama: Siti Aminah, Umur: 25, Keluhan: Sakit kepala, Telp: 082111',
    );
    await tester.tap(find.byKey(const ValueKey('parseButton')));
    await tester.pumpAndSettle();

    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
    expect(find.text('Sakit kepala'), findsOneWidget);
  });

  testWidgets('template tab shows errors for invalid template', (tester) async {
    await pumpScreen(tester, makePatientViewModel());

    await tester.tap(find.text('Template Teks'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('templateField')),
      'Umur: 25, Keluhan: Sakit kepala',
    );
    await tester.tap(find.byKey(const ValueKey('parseButton')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nama'), findsWidgets);
  });

  testWidgets('template submit adds patient and pops the screen', (
    tester,
  ) async {
    await pumpScreen(tester, makePatientViewModel());

    await tester.tap(find.text('Template Teks'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('templateField')),
      'Nama: Dewi Lestari, Umur: 40, Keluhan: Batuk',
    );
    await tester.tap(find.byKey(const ValueKey('parseButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.byType(AddPatientScreen), findsNothing);
    expect(queueViewModel.queue!.patientCount, equals(1));
    expect(queueViewModel.queue!.patients.first.name, equals('Dewi Lestari'));
  });

  testWidgets('manual form rejects age above 120', (tester) async {
    await pumpScreen(tester, makePatientViewModel());

    await fillManualForm(tester, age: '200');
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.text('Umur tidak masuk akal'), findsOneWidget);
    expect(find.byType(AddPatientScreen), findsOneWidget);
  });

  testWidgets('blocks submit with a message when queue is not loaded', (
    tester,
  ) async {
    final unloadedQueue = QueueViewModel(service: FakeQueueService());

    await tester.pumpWidget(
      wrapWithViewModels(
        queueViewModel: unloadedQueue,
        patientViewModel: makePatientViewModel(),
        child: const AddPatientScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await fillManualForm(tester);
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(
      find.text('Antrian belum dimuat. Silakan muat ulang halaman.'),
      findsOneWidget,
    );
    expect(find.byType(AddPatientScreen), findsOneWidget);
  });

  testWidgets('double tap on submit only creates one patient', (tester) async {
    final service = FakePatientService(delay: const Duration(milliseconds: 100));
    await pumpScreen(tester, makePatientViewModel(service: service));

    await fillManualForm(tester);
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.byType(AddPatientScreen), findsNothing);
    expect(queueViewModel.queue!.patientCount, equals(1));
    expect(service.createCount, equals(1));
  });

  testWidgets('template submit parses inline and proceeds without parse tap', (
    tester,
  ) async {
    await pumpScreen(tester, makePatientViewModel());

    await tester.tap(find.text('Template Teks'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('templateField')),
      'Nama: Rina, Umur: 22, Keluhan: Pusing',
    );
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.byType(AddPatientScreen), findsNothing);
    expect(queueViewModel.queue!.patients.first.name, equals('Rina'));
  });
}
