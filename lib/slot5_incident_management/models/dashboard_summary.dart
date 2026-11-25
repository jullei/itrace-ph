import '../../shared/models/report_status.dart';

/// The officer who is using the app.
class Officer {
  const Officer({required this.name, required this.initials});

  final String name;
  final String initials;
}

/// Number of reports that have one status.
class StatusCount {
  const StatusCount({
    required this.status,
    required this.label,
    required this.count,
  });

  final ReportStatus status;
  final String label;
  final int count;
}
