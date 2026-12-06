/// Every status a submitted incident report can have, in the order of the
/// Final Paper (2.3.3.2), and as stored in the database (`reports.status`).
///
/// Drafts and withdrawn reports are not shown to personnel, so they are not
/// listed here. Closed is no longer used: Resolved is the final status.
enum ReportStatus {
  submitted('Submitted', 'submitted'),
  underReview('Under Review', 'under_review'),
  needsMoreInformation('Needs More Information', 'needs_more_information'),
  verified('Verified', 'verified'),
  resolved('Resolved', 'resolved'),
  rejected('Rejected', 'rejected');

  const ReportStatus(this.label, this.apiValue);

  final String label;

  /// The value the backend and database use, for example "under_review".
  final String apiValue;

  /// The status for a backend value, or null for one personnel do not see
  /// (draft, withdrawn) or an unknown one.
  static ReportStatus? fromApi(String? value) {
    for (final ReportStatus status in values) {
      if (status.apiValue == value) return status;
    }
    return null;
  }
}
