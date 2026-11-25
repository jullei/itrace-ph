import '../../shared/models/report_status.dart';
import 'incident_report.dart';

/// The filter chips on the Incident Reports screen.
enum ReportFilter {
  all(null),
  newReport(ReportStatus.newReport),
  needsInformation(ReportStatus.needsInformation),
  underReview(ReportStatus.underReview),
  verified(ReportStatus.verified),
  resolved(ReportStatus.resolved),
  rejected(ReportStatus.rejected),
  closed(ReportStatus.closed);

  const ReportFilter(this.status);

  /// The status to show, or null to show every report.
  final ReportStatus? status;

  String get label => status?.label ?? 'All';

  bool matches(IncidentReport report) =>
      status == null || report.status == status;
}
