import '../../shared/models/report_status.dart';

/// The officer who is using the app.
class Officer {
  const Officer({required this.name, required this.initials, this.city});

  final String name;
  final String initials;

  /// The officer's city, for example "Quezon City". Null when unknown, and
  /// then no city chip is shown.
  final String? city;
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
