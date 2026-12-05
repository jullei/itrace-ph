/// Every status a submitted incident report can have, as agreed in the Final
/// Paper (2.3.3.2) and stored in the database (`reports.status`).
///
/// Drafts and withdrawn reports are not shown to personnel, so they are not
/// listed here. Closed is no longer used: Resolved is the final status.
enum ReportStatus {
  submitted('Submitted'),
  needsMoreInformation('Needs More Information'),
  underReview('Under Review'),
  verified('Verified'),
  resolved('Resolved'),
  rejected('Rejected');

  const ReportStatus(this.label);

  final String label;
}
