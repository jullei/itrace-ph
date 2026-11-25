/// Extra information shown only on the Report Detail screen.
class ReportDetails {
  const ReportDetails({
    required this.reference,
    required this.incidentLabel,
    required this.reporterEmail,
    required this.reporterPhone,
    required this.reporterNote,
    required this.evidenceLabels,
  });

  /// Matches the reference of an IncidentReport.
  final String reference;

  /// When and where the incident happened.
  final String incidentLabel;
  final String reporterEmail;
  final String reporterPhone;

  /// For example "Reporting User · Verified email".
  final String reporterNote;

  /// Labels of the evidence tiles. There may be more files than tiles.
  final List<String> evidenceLabels;
}
