import '../../shared/models/report_status.dart';
import 'reporting_dashboard.dart';

/// SAMPLE DATA for builds without a backend: the dashboard of the demo
/// Reporting User in Figma 4.1. Not a real person or real reports.
///
/// The response deadline is counted from [now], so the banner always reads
/// as in Figma ("respond within 2 days").
ReportingDashboard sampleReportingDashboard(DateTime now) => ReportingDashboard(
  firstName: 'Gabrielle',
  surname: 'Lim',
  total: 5,
  needsMoreInformation: 1,
  resolved: 1,
  unreadNotifications: 1,
  actionNeeded: [
    ActionNeededReport(
      reportId: 'sample-report-0118',
      referenceNo: 'ITP-2026-0118',
      responseDeadline: now.add(const Duration(days: 2)),
    ),
  ],
  draft: DraftSummary(
    reportId: 'sample-draft-1',
    category: 'Online shopping scam',
    lastSaved: DateTime(2026, 11, 21, 18, 40),
  ),
  recent: RecentReport(
    reportId: 'sample-report-0118',
    title: 'GCash phishing link',
    referenceNo: 'ITP-2026-0118',
    updatedAt: DateTime(2026, 11, 26, 9, 15),
    status: ReportStatus.needsMoreInformation,
    category: 'Phishing / smishing',
  ),
);

/// The demo Reporting User whose dashboard is [sampleReportingDashboard].
/// Other demo accounts (for example one just registered) have no reports.
const String sampleReportingUserEmail = 'gabrielle.lim@gmail.com';
