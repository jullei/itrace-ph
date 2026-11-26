import 'evidence_file.dart';

/// Extra information shown on the Report Detail and Evidence Review screens.
class ReportDetails {
  const ReportDetails({
    required this.reference,
    required this.incidentTime,
    required this.incidentPlace,
    required this.reporterEmail,
    required this.reporterPhone,
    required this.reporterNote,
    required this.evidenceLabels,
    required this.evidenceFiles,
  });

  /// Matches the reference of an IncidentReport.
  final String reference;

  /// When the incident happened, for example "Nov 21, 2026, 8:15 PM".
  final String incidentTime;

  /// Where the incident happened.
  final String incidentPlace;

  final String reporterEmail;
  final String reporterPhone;

  /// For example "Reporting User · Verified email".
  final String reporterNote;

  /// Labels of the evidence tiles. There may be more files than tiles.
  final List<String> evidenceLabels;
  final List<EvidenceFile> evidenceFiles;
}
