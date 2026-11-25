/// The checks an officer completes before verifying a report.
enum VerificationCheck {
  informationReviewed('Submitted information reviewed'),
  evidenceExamined('Evidence examined'),
  detailsComplete('Details are complete'),
  incidentLegitimate('Incident is legitimate'),
  reportValid('Report is relevant and valid');

  const VerificationCheck(this.label);

  final String label;
}
