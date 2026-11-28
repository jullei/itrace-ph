import '../models/case_report.dart';
import '../models/incident_case.dart';
import '../models/sample_incident_cases.dart';

/// Where incident cases and the reports that can join them come from
/// (Figma 6.3 and 6.6).
///
/// Controllers only see this interface; a backend version can replace
/// [incidentCaseSource] later.
abstract interface class IncidentCaseSource {
  /// The case [caseNumber], or null if there is none.
  IncidentCase? find(String caseNumber);

  /// The report [reference] as it appears in a case, or null.
  CaseReport? findLinkableReport(String reference);

  /// Who is shown as confirming a link. A backend would use the signed-in
  /// officer.
  String get confirmingOfficer;
}

/// Reads the static sample cases. No network, no storage.
class SampleIncidentCaseSource implements IncidentCaseSource {
  const SampleIncidentCaseSource();

  @override
  IncidentCase? find(String caseNumber) => sampleIncidentCases[caseNumber];

  @override
  CaseReport? findLinkableReport(String reference) =>
      sampleLinkableReports[reference];

  @override
  String get confirmingOfficer => sampleConfirmingOfficer;
}

/// The source the app uses. Replace this one line to use a backend.
const IncidentCaseSource incidentCaseSource = SampleIncidentCaseSource();
