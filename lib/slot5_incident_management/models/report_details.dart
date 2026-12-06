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
    this.city,
    this.platform,
    this.scammerContact,
    this.ewallet,
    this.suspectName,
    this.suspectLink,
    this.amountLost,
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

  /// Optional report values. The details card shows a row only for the ones
  /// the report has.
  final String? city;
  final String? platform;
  final String? scammerContact;
  final String? ewallet;
  final String? suspectName;
  final String? suspectLink;

  /// The amount only, for example "4,800" (the row's label has the peso sign).
  final String? amountLost;
}
