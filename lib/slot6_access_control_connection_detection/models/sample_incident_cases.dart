import 'case_report.dart';
import 'incident_case.dart';
import 'match_confidence.dart';

// STATIC SAMPLE DATA copied from Figma 6.3 and 6.6, for frontend
// demonstration only. These cases and reports are not real or live.
//
// Assigned officers (J. Reyes, L. Cruz) are different people from the
// reporters (an anonymous reporter, Ana R. and J. Cruz).

/// The officer confirming links in this demo, as in Figma 6.6.
const String sampleConfirmingOfficer = 'J. Reyes';

/// SAMPLE cases, by case number, before anything is linked.
final Map<String, IncidentCase> sampleIncidentCases = {
  'CASE-021': IncidentCase(
    caseNumber: 'CASE-021',
    title: 'Fake loan app campaign',
    statusLabel: 'Open',
    assignedOfficers: const ['J. Reyes', 'L. Cruz'],
    reports: [
      CaseReport(
        reference: 'ITP-2026-0098',
        title: 'Instant loan fee scam',
        date: DateTime.utc(2026, 11, 10),
        reporterName: 'Ana R.',
        isOriginal: true,
      ),
      CaseReport(
        reference: 'ITP-2026-0071',
        title: 'Loan app “release fee”',
        date: DateTime.utc(2026, 11, 3),
        reporterName: 'J. Cruz',
        confidence: MatchConfidence.medium,
      ),
    ],
    sharedIdentifiers: const ['@fastloan.ph', 'fastloan-ph.example'],
  ),
};

/// SAMPLE reports that can be linked into a case, by reference.
///
/// ITP-2026-0131 is the same sample report as Incident Records' INC-00131.
final Map<String, CaseReport> sampleLinkableReports = {
  'ITP-2026-0131': CaseReport(
    reference: 'ITP-2026-0131',
    title: 'Fake loan app: upfront fee',
    date: DateTime.utc(2026, 11, 12),
    reporterName: 'Anonymous reporter',
    isAnonymous: true,
    confidence: MatchConfidence.high,
  ),
};
