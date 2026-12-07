import '../../shared/models/report_status.dart';

/// The filter row above My Reports (Final Paper 2.3.3.1).
enum ReportListFilter {
  all('All', null),
  submitted('Submitted', ReportStatus.submitted),
  underReview('Under Review', ReportStatus.underReview),
  needsMoreInformation(
    'Needs More Information',
    ReportStatus.needsMoreInformation,
  ),
  verified('Verified', ReportStatus.verified),
  resolved('Resolved', ReportStatus.resolved),
  rejected('Rejected', ReportStatus.rejected);

  const ReportListFilter(this.label, this.status);

  final String label;

  /// The status the filter limits the list to, or null for All.
  final ReportStatus? status;
}
