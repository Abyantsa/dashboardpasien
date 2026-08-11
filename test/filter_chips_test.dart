import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:dashboard_pasien/widgets/common/filter_chips.dart';
import 'package:dashboard_pasien/models/patient.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('renders all status chips', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FilterChips(
            selectedFilter: null,
            onFilterChanged: null,
            searchQuery: '',
            onSearchChanged: null,
          ),
        ),
      ),
    );

    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.text('Dipanggil'), findsOneWidget);
    expect(find.text('Dilayani'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);
  });

  testWidgets('highlights selected filter', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FilterChips(
            selectedFilter: QueueStatus.waiting,
            onFilterChanged: null,
            searchQuery: '',
            onSearchChanged: null,
          ),
        ),
      ),
    );

    final filterChip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'Menunggu'),
    );
    expect(filterChip.selected, isTrue);
  });

  testWidgets('search field updates on input', (tester) async {
    String? search;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FilterChips(
            selectedFilter: null,
            onFilterChanged: null,
            searchQuery: '',
            onSearchChanged: (v) => search = v,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Budi');
    await tester.pump();

    expect(search, equals('Budi'));
  });
}