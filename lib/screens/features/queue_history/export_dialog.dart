import 'package:flutter/material.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

/// Shows a date range picker and returns the selected range, or null when
/// the user cancels.
Future<DateTimeRange?> showExportDateRangeDialog(
  BuildContext context, {
  DateTimeRange? initialRange,
}) {
  final today = AppDateUtils.today();
  return showDateRangePicker(
    context: context,
    firstDate: today.subtract(const Duration(days: 365)),
    lastDate: today,
    initialDateRange:
        initialRange ??
        DateTimeRange(
          start: today.subtract(const Duration(days: 6)),
          end: today,
        ),
    helpText: 'Pilih rentang tanggal',
    saveText: 'Export',
  );
}
