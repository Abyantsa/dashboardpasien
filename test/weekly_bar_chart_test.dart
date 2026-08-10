import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:dashboard_pasien/widgets/common/weekly_bar_chart.dart';
import 'package:dashboard_pasien/models/daily_count.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  final base = DateTime(2024, 1, 15);

  List<DailyCount> makeCounts(List<int> values) {
    return [
      for (var i = 0; i < values.length; i++)
        DailyCount(date: base.subtract(Duration(days: values.length - 1 - i)), count: values[i]),
    ];
  }

  testWidgets('renders one bar per day', (tester) async {
    final counts = makeCounts([0, 1, 2, 3, 4, 5, 6]);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: WeeklyBarChart(counts: counts))),
    );

    for (final c in counts) {
      expect(
        find.byKey(ValueKey('bar-${AppDateUtils.formatForApi(c.date)}')),
        findsOneWidget,
      );
    }
  });

  testWidgets('handles all-zero counts without error', (tester) async {
    final counts = makeCounts([0, 0, 0, 0, 0, 0, 0]);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: WeeklyBarChart(counts: counts))),
    );

    expect(tester.takeException(), isNull);
    for (final c in counts) {
      expect(
        find.byKey(ValueKey('bar-${AppDateUtils.formatForApi(c.date)}')),
        findsOneWidget,
      );
    }
  });
}
