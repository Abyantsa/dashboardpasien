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
    String nik = '1234567890123456',
    String birthPlace = 'Jakarta',
    String rt = '01',
    String rw = '02',
    String desa = 'Desa 1',
    String kecamatan = 'Kecamatan 1',
    String phone = '08123456789',
  }) async {
    await tester.enterText(find.byKey(const ValueKey('nameField')), name);
    await tester.enterText(find.byKey(const ValueKey('nikField')), nik);
    await tester.enterText(find.byKey(const ValueKey('birthPlaceField')), birthPlace);
    await tester.enterText(find.byKey(const ValueKey('rtField')), rt);
    await tester.enterText(find.byKey(const ValueKey('rwField')), rw);
    await tester.enterText(find.byKey(const ValueKey('desaField')), desa);
    await tester.enterText(find.byKey(const ValueKey('kecamatanField')), kecamatan);
    await tester.enterText(find.byKey(const ValueKey('phoneField')), phone);
  }

  testWidgets('renders manual form and template tabs', (tester) async {
    await pumpScreen(tester, makePatientViewModel());

    expect(find.text('Form Manual'), findsOneWidget);
    expect(find.text('Template Teks'), findsOneWidget);
    expect(find.byKey(const ValueKey('nameField')), findsOneWidget);
    expect(find.byKey(const ValueKey('nikField')), findsOneWidget);
    expect(find.byKey(const ValueKey('birthPlaceField')), findsOneWidget);
    expect(find.byKey(const ValueKey('birthDateField')), findsOneWidget);
    expect(find.byKey(const ValueKey('dusunField')), findsOneWidget);
    expect(find.byKey(const ValueKey('rtField')), findsOneWidget);
    expect(find.byKey(const ValueKey('rwField')), findsOneWidget);
    expect(find.byKey(const ValueKey('desaField')), findsOneWidget);
    expect(find.byKey(const ValueKey('kecamatanField')), findsOneWidget);
    expect(find.byKey(const ValueKey('phoneField')), findsOneWidget);
  });

  testWidgets('validates name is required', (tester) async {
    await pumpScreen(tester, makePatientViewModel());
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.text('Nama wajib diisi'), findsOneWidget);
  });

  testWidgets('validates NIK format when provided', (tester) async {
    await pumpScreen(tester, makePatientViewModel());
    await tester.enterText(find.byKey(const ValueKey('nameField')), 'Budi');
    await tester.enterText(find.byKey(const ValueKey('nikField')), '123');
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(find.text('NIK harus 16 digit'), findsOneWidget);
  });

  testWidgets('manual submit adds patient and pops the screen', (tester) async {
    final service = FakePatientService();
    final pvm = makePatientViewModel(service: service);

    await pumpScreen(tester, pvm);

    await fillManualForm(tester);
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(service.createCount, equals(1));
    expect(service.created.last.name, equals('Budi Santoso'));
    expect(service.created.last.nik, equals('1234567890123456'));
    expect(service.created.last.birthPlace, equals('Jakarta'));
    expect(service.created.last.kecamatan, equals('Kecamatan 1'));
  });

  testWidgets('template tab shows parse preview for valid template', (tester) async {
    await pumpScreen(tester, makePatientViewModel());

    await tester.tap(find.text('Template Teks'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('templateField')),
      'Nama: Budi, NIK: 1234567890123456, Tempat Lahir: Jakarta, Tanggal Lahir: 15/05/1994, Telp: 08123456789',
    );
    await tester.tap(find.byKey(const ValueKey('parseButton')));
    await tester.pumpAndSettle();

    expect(find.text('Data terdeteksi:'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('1234567890123456'), findsOneWidget);
  });

  testWidgets('template tab shows errors for invalid template', (tester) async {
    await pumpScreen(tester, makePatientViewModel());

    await tester.tap(find.text('Template Teks'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('templateField')),
      'NIK: 1234567890123456',
    );
    await tester.tap(find.byKey(const ValueKey('parseButton')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nama'), findsWidgets);
  });

  testWidgets('template submit adds patient and pops the screen', (tester) async {
    final service = FakePatientService();
    final pvm = makePatientViewModel(service: service);

    await pumpScreen(tester, pvm);

    await tester.tap(find.text('Template Teks'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('templateField')),
      'Nama: Dewi Lestari, NIK: 6543210987654321, Tempat Lahir: Bandung, Tanggal Lahir: 20/10/1999, Telp: 082111',
    );
    await tester.tap(find.byKey(const ValueKey('parseButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('submitButton')));
    await tester.pumpAndSettle();

    expect(service.createCount, equals(1));
    expect(service.created.last.name, equals('Dewi Lestari'));
    expect(service.created.last.nik, equals('6543210987654321'));
    expect(service.created.last.birthPlace, equals('Bandung'));
  });
}
