import 'package:intl/intl.dart';
import 'package:dashboard_pasien/core/constants/app_constants.dart';

/// Date utility functions for the app
class AppDateUtils {
  static final DateFormat _apiFormat = DateFormat(dateFormatApi);
  static final DateFormat _displayFormat = DateFormat(
    dateFormatDisplay,
    'id_ID',
  );
  static final DateFormat _displayShortFormat = DateFormat(
    dateFormatDisplayShort,
    'id_ID',
  );
  static final DateFormat _timeFormat = DateFormat(timeFormatDisplay);

  /// Format date for API (yyyy-MM-dd)
  static String formatForApi(DateTime date) {
    return _apiFormat.format(date);
  }

  /// Parse date from API format
  static DateTime parseFromApi(String dateStr) {
    return _apiFormat.parse(dateStr);
  }

  /// Format date for display (dd MMMM yyyy)
  static String formatForDisplay(DateTime date) {
    return _displayFormat.format(date);
  }

  /// Format date for short display (dd MMM)
  static String formatForDisplayShort(DateTime date) {
    return _displayShortFormat.format(date);
  }

  /// Format time for display (HH:mm)
  static String formatTime(DateTime date) {
    return _timeFormat.format(date);
  }

  /// Get today's date at midnight
  static DateTime today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Check if two dates are the same day
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Get date from days ago
  static DateTime daysAgo(int days) {
    final today = AppDateUtils.today();
    return today.subtract(Duration(days: days));
  }

  /// Get start of day
  static DateTime startOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Get end of day
  static DateTime endOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
  }

  /// Get date range for last N days
  static List<DateTime> getLastNDates(int n) {
    final dates = <DateTime>[];
    final today = AppDateUtils.today();
    for (int i = 0; i < n; i++) {
      dates.add(today.subtract(Duration(days: i)));
    }
    return dates;
  }
}
