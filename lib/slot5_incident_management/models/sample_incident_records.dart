import '../../shared/models/report_status.dart';
import 'incident_record.dart';
import 'incident_report.dart';
import 'sample_personnel_data.dart';

// STATIC SAMPLE DATA copied from Figma 5.10, for frontend demonstration only.
// The records below are not real or live.
//
// Figma's order is kept. Its list includes Resolved records (Figma's Closed
// record is shown as Resolved, the final status in the Final Paper), and
// three reports that are not in the Reports list (5.2). Those three stay here
// only, so the dashboard and Reports list do not change.

/// SAMPLE records, in Figma's order.
final List<IncidentRecord> sampleIncidentRecords = [
  const IncidentRecord(
    incidentNumber: 'INC-00131',
    report: IncidentReport(
      reference: 'ITP-2026-0131',
      status: ReportStatus.verified,
      title: 'Fake loan app: upfront fee',
      category: 'Loan scam',
      dateLabel: 'Nov 12, 2026',
      reporterName: 'Anonymous reporter',
      description:
          'Offered an instant loan, then asked for a ₱1,500 processing fee '
          'before release.',
      fileCount: 3,
      priority: 'High',
    ),
  ),
  IncidentRecord(
    incidentNumber: 'INC-00122',
    report: _existingReport('ITP-2026-0122'),
  ),
  IncidentRecord(
    incidentNumber: 'INC-00121',
    report: _existingReport('ITP-2026-0121'),
  ),
  IncidentRecord(
    incidentNumber: 'INC-00115',
    report: _existingReport('ITP-2026-0115'),
  ),
  const IncidentRecord(
    incidentNumber: 'INC-00112',
    report: IncidentReport(
      reference: 'ITP-2026-0112',
      status: ReportStatus.verified,
      title: 'Fake investment',
      category: 'Investment scam',
      dateLabel: 'Nov 3, 2026',
      reporterName: 'Gabrielle Lim',
      description:
          'Invited to a Telegram group promising 30% weekly returns. Sent '
          '₱12,000 and could not withdraw.',
      fileCount: 3,
    ),
  ),
  const IncidentRecord(
    incidentNumber: 'INC-00097',
    report: IncidentReport(
      reference: 'ITP-2026-0097',
      status: ReportStatus.resolved,
      title: 'Unreceived online order',
      category: 'Online shopping scam',
      dateLabel: 'Oct 21, 2026',
      reporterName: 'Gabrielle Lim',
      description:
          'Paid for a pre-loved laptop that never arrived. The seller blocked '
          'me.',
      fileCount: 2,
    ),
  ),
];

/// Reuses a report from the Reports list.
IncidentReport _existingReport(String reference) =>
    sampleReports.firstWhere((report) => report.reference == reference);
