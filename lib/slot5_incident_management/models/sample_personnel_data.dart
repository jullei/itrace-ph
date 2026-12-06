import '../../shared/models/report_status.dart';
import 'dashboard_summary.dart';
import 'incident_report.dart';

// STATIC SAMPLE DATA copied from Figma, for frontend demonstration only.
// The officer, counts and reports below are not real or live.

/// SAMPLE officer. Not a logged-in user.
const Officer sampleOfficer = Officer(
  name: 'Officer J. Reyes',
  initials: 'JR',
  city: 'Quezon City',
);

/// SAMPLE counts in the paper's status order (two tiles per row: Submitted,
/// Under Review / Needs More Information, Verified / Resolved, Rejected).
/// Fixed numbers, not calculated from [sampleReports].
const List<StatusCount> sampleStatusCounts = [
  StatusCount(status: ReportStatus.submitted, label: 'Submitted', count: 2),
  StatusCount(
    status: ReportStatus.underReview,
    label: 'Under Review',
    count: 1,
  ),
  StatusCount(
    status: ReportStatus.needsMoreInformation,
    label: 'Needs More Information',
    count: 2,
  ),
  StatusCount(status: ReportStatus.verified, label: 'Verified', count: 5),
  StatusCount(status: ReportStatus.resolved, label: 'Resolved', count: 1),
  StatusCount(status: ReportStatus.rejected, label: 'Rejected', count: 1),
];

/// SAMPLE reports, newest first.
const List<IncidentReport> sampleReports = [
  IncidentReport(
    reference: 'ITP-2026-0124',
    status: ReportStatus.submitted,
    title: 'Paid ₱4,800 via e-wallet for a pre-loved camera.…',
    category: 'Online shopping scam',
    dateLabel: 'Nov 21, 2026',
    reporterName: 'Gabrielle Lim',
    description:
        'Paid ₱4,800 via e-wallet for a pre-loved camera. Seller blocked me '
        'right after payment and stopped replying.',
    fileCount: 4,
    priority: 'High',
  ),
  IncidentReport(
    reference: 'ITP-2026-0123',
    status: ReportStatus.needsMoreInformation,
    title: 'Received an SMS saying my bank account was locked…',
    category: 'Phishing / smishing',
    shortCategory: 'Phishing',
    dateLabel: 'Nov 20, 2026',
    reporterName: 'Marco Dela Cruz',
    description:
        'Received an SMS saying my bank account was locked and clicked the '
        'link. Entered my login details.',
    fileCount: 2,
  ),
  IncidentReport(
    reference: 'ITP-2026-0122',
    status: ReportStatus.verified,
    title: 'Someone opened a loan app account using my name…',
    category: 'Identity theft',
    dateLabel: 'Nov 19, 2026',
    reporterName: 'Ana Reyes',
    description:
        'Someone opened a loan app account using my name and government ID.',
    fileCount: 3,
    priority: 'High',
  ),
  IncidentReport(
    reference: 'ITP-2026-0121',
    status: ReportStatus.verified,
    title: 'Invited into a crypto group promising 30% weekly…',
    category: 'Investment scam',
    dateLabel: 'Nov 18, 2026',
    reporterName: 'Paolo Santos',
    description:
        'Invited into a crypto group promising 30% weekly returns. Lost '
        '₱25,000.',
    fileCount: 5,
  ),
  IncidentReport(
    reference: 'ITP-2026-0119',
    status: ReportStatus.rejected,
    title: 'Same incident as an earlier report. No new…',
    category: 'Online shopping scam',
    dateLabel: 'Nov 15, 2026',
    reporterName: 'Liza Tan',
    description: 'Same incident as an earlier report. No new details.',
    fileCount: 0,
  ),
  IncidentReport(
    reference: 'ITP-2026-0115',
    status: ReportStatus.resolved,
    title: 'Account taken over after a fake login page.',
    category: 'Identity theft',
    dateLabel: 'Nov 10, 2026',
    reporterName: 'Jon Bautista',
    description: 'Account taken over after a fake login page.',
    fileCount: 2,
  ),
];
