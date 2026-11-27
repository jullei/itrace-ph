import 'case_report.dart';

/// A case that groups related reports.
class IncidentCase {
  const IncidentCase({
    required this.caseNumber,
    required this.title,
    required this.statusLabel,
    required this.assignedOfficers,
    required this.reports,
    required this.sharedIdentifiers,
  });

  /// For example "CASE-021".
  final String caseNumber;
  final String title;

  /// For example "Open".
  final String statusLabel;

  /// Officers working on the case. Not the reporters.
  final List<String> assignedOfficers;
  final List<CaseReport> reports;

  /// Accounts and links found in every report.
  final List<String> sharedIdentifiers;

  /// The same case with [report] added at the top.
  IncidentCase withReportAdded(CaseReport report) => IncidentCase(
    caseNumber: caseNumber,
    title: title,
    statusLabel: statusLabel,
    assignedOfficers: assignedOfficers,
    reports: [report, ...reports],
    sharedIdentifiers: sharedIdentifiers,
  );

  int get reportCount => reports.length;

  int get anonymousCount =>
      reports.where((report) => report.isAnonymous).length;

  /// Days between the earliest and latest report.
  int get dateSpanDays {
    if (reports.isEmpty) return 0;
    final List<DateTime> dates = [for (final report in reports) report.date]
      ..sort();
    return dates.last.difference(dates.first).inDays;
  }

  /// For example "9 days".
  String get dateSpanLabel =>
      dateSpanDays == 1 ? '1 day' : '$dateSpanDays days';

  /// For example "J. Reyes and L. Cruz".
  String get officersInWords => switch (assignedOfficers) {
    [] => '',
    [final only] => only,
    [...final rest, final last] => '${rest.join(', ')} and $last',
  };
}
