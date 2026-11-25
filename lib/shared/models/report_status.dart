/// Every status an incident report can have.
enum ReportStatus {
  newReport('New'),
  needsInformation('Needs information'),
  underReview('Under review'),
  verified('Verified'),
  ongoing('Ongoing'),
  resolved('Resolved'),
  rejected('Rejected'),
  closed('Closed');

  const ReportStatus(this.label);

  final String label;
}
