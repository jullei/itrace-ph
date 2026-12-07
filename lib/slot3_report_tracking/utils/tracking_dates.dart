/// Date and time text for Report Tracking, as the Figma frames show it.
///
/// Times are shown in Philippine time (UTC+8, no daylight saving).
abstract final class TrackingDates {
  static const List<String> _short = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _long = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static DateTime _manila(DateTime time) =>
      time.toUtc().add(const Duration(hours: 8));

  /// "Nov 12"
  static String shortDate(DateTime time) {
    final DateTime t = _manila(time);
    return '${_short[t.month - 1]} ${t.day}';
  }

  /// "Nov 18, 2026"
  static String mediumDate(DateTime time) =>
      '${shortDate(time)}, ${_manila(time).year}';

  /// "November 18, 2026"
  static String longDate(DateTime time) {
    final DateTime t = _manila(time);
    return '${_long[t.month - 1]} ${t.day}, ${t.year}';
  }

  /// "9:14 AM"
  static String time(DateTime time) {
    final DateTime t = _manila(time);
    final int hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final String minute = t.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  /// "Nov 12 · 9:14 AM"
  static String shortDateTime(DateTime value) =>
      '${shortDate(value)} · ${time(value)}';

  /// "Nov 12, 2026 · 7:30 AM"
  static String mediumDateTime(DateTime value) =>
      '${mediumDate(value)} · ${time(value)}';

  /// True once [due] has been reached.
  static bool isPast(DateTime due, DateTime now) => !now.isBefore(due);

  /// Whole days left, rounded up, never below 0.
  static int daysLeft(DateTime due, DateTime now) {
    final Duration left = due.difference(now);
    if (left.isNegative) return 0;
    return (left.inMinutes / Duration.minutesPerDay).ceil();
  }

  /// "Deadline: Nov 18, 2026 · 3 days left" or
  /// "Deadline: Nov 18, 2026 · Deadline Passed".
  static String deadlineLabel(DateTime due, DateTime now) {
    final String when = mediumDate(due);
    if (isPast(due, now)) return 'Deadline: $when · Deadline Passed';
    final int days = daysLeft(due, now);
    return 'Deadline: $when · $days ${days == 1 ? 'day' : 'days'} left';
  }
}
