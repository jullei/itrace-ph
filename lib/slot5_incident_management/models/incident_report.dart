import '../../shared/models/report_status.dart';

/// One submitted incident report.
class IncidentReport {
  const IncidentReport({
    required this.reference,
    required this.status,
    required this.title,
    required this.category,
    required this.dateLabel,
    required this.reporterName,
    required this.description,
    required this.fileCount,
    this.priority,
    this.shortCategory,
  });

  final String reference;
  final ReportStatus status;
  final String title;
  final String category;

  /// Submission date as text, for example "Nov 21, 2026".
  final String dateLabel;
  final String reporterName;
  final String description;
  final int fileCount;

  /// For example "High", or null if no priority is set.
  final String? priority;

  /// Shorter category used on the dashboard, if Figma shows a different one.
  final String? shortCategory;

  /// The same report shown with another [status]. Used by the demonstration
  /// of 5.3b only; nothing is changed or saved.
  IncidentReport withStatus(ReportStatus status) => IncidentReport(
    reference: reference,
    status: status,
    title: title,
    category: category,
    dateLabel: dateLabel,
    reporterName: reporterName,
    description: description,
    fileCount: fileCount,
    priority: priority,
    shortCategory: shortCategory,
  );

  String get dashboardCategory => shortCategory ?? category;

  /// For example "4 files · Priority: High".
  String get filesLabel {
    final String files = '$fileCount files';
    return priority == null ? files : '$files · Priority: $priority';
  }

  /// Searches the ID, title, user and category, ignoring upper and lower case.
  bool matchesSearch(String query) {
    final String text = query.trim().toLowerCase();
    return [
      reference,
      title,
      reporterName,
      category,
    ].any((field) => field.toLowerCase().contains(text));
  }
}
