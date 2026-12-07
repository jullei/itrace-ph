import '../../shared/models/report_status.dart';

/// A report with the status Needs More Information (Action Needed banner).
class ActionNeededReport {
  const ActionNeededReport({
    required this.reportId,
    required this.referenceNo,
    this.responseDeadline,
  });

  final String reportId;

  /// For example "ITP-2026-0118".
  final String referenceNo;

  /// The end of the three days the reporter has to respond.
  final DateTime? responseDeadline;
}

/// The user's most recently saved draft (Continue Your Draft card).
class DraftSummary {
  const DraftSummary({
    required this.reportId,
    required this.lastSaved,
    this.category,
  });

  final String reportId;
  final DateTime lastSaved;

  /// The chosen crime category, or null when none was chosen yet.
  final String? category;
}

/// The most recently updated report (Recent Activity card).
class RecentReport {
  const RecentReport({
    required this.reportId,
    required this.title,
    required this.referenceNo,
    required this.updatedAt,
    required this.status,
    this.category,
  });

  final String reportId;
  final String title;
  final String referenceNo;
  final DateTime updatedAt;
  final ReportStatus status;
  final String? category;
}

/// Everything the Reporting User Dashboard shows (Final Paper 2.3.4.1),
/// read from the signed-in user's own reports only.
class ReportingDashboard {
  const ReportingDashboard({
    required this.firstName,
    required this.surname,
    this.total = 0,
    this.needsMoreInformation = 0,
    this.resolved = 0,
    this.unreadNotifications = 0,
    this.actionNeeded = const [],
    this.draft,
    this.recent,
  });

  /// The user's own first name and surname, as saved in their profile.
  final String firstName;
  final String surname;

  /// Every submitted report, including Rejected ones. Drafts and withdrawn
  /// reports are not counted.
  final int total;
  final int needsMoreInformation;
  final int resolved;

  final int unreadNotifications;

  /// Reports waiting for the user's response, oldest deadline first.
  final List<ActionNeededReport> actionNeeded;
  final DraftSummary? draft;

  /// Null when the user has no reports yet.
  final RecentReport? recent;

  /// The same dashboard with the name the user saved in Personal
  /// Information.
  ReportingDashboard withName(String firstName, String surname) =>
      ReportingDashboard(
        firstName: firstName,
        surname: surname,
        total: total,
        needsMoreInformation: needsMoreInformation,
        resolved: resolved,
        unreadNotifications: unreadNotifications,
        actionNeeded: actionNeeded,
        draft: draft,
        recent: recent,
      );
}

/// Short dates as the Figma screens write them: "Nov 21".
abstract final class DashboardDates {
  static const List<String> months = [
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

  static String short(DateTime date) {
    final DateTime local = date.toLocal();
    return '${months[local.month - 1]} ${local.day}';
  }

  /// "respond within 2 days", "respond today" or "respond by Nov 30".
  static String respondWithin(DateTime deadline, DateTime now) {
    final DateTime end = deadline.toLocal();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final int days = DateTime(end.year, end.month, end.day)
        .difference(today)
        .inDays;
    if (days <= 0) return 'respond today';
    if (days == 1) return 'respond within 1 day';
    if (days <= 3) return 'respond within $days days';
    return 'respond by ${short(end)}';
  }
}
