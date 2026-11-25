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
}
