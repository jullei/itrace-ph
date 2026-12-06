import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/models/report_status.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/dashboard_summary.dart';
import '../models/incident_report.dart';
import '../services/dashboard_source.dart';
import '../services/incident_report_source.dart';
import '../services/notification_source.dart';

/// Provides the dashboard's content and handles its actions.
///
/// All content is static sample data until the backend exists.
///
/// NOT PROTECTED: nothing here checks who is logged in. Real authentication
/// must guard the personnel pages before release.
class PersonnelDashboardController {
  PersonnelDashboardController(
    NavigatorState navigator, {
    this._dashboard = dashboardSource,
    this._reports = incidentReportSource,
  }) : _pages = PageOpener(navigator);

  final PageOpener _pages;
  final DashboardSource _dashboard;
  final IncidentReportSource _reports;

  Officer get officer => _dashboard.officer;

  List<StatusCount> get statusCounts => _dashboard.statusCounts;

  /// The red badge on the bell: notifications not read yet.
  int get unreadNotificationCount =>
      notificationSource.notifications.where((n) => n.isUnread).length;

  /// "Latest Submitted" (Figma 5.1): the most recent Submitted report, or
  /// none if there is no Submitted report.
  List<IncidentReport> get latestReports => _reports.reports
      .where((report) => report.status == ReportStatus.submitted)
      .take(1)
      .toList();

  /// Opens a tab's page on top of the dashboard.
  void openTab(PersonnelTab tab) {
    switch (tab) {
      case PersonnelTab.home:
        break; // Already here.
      case PersonnelTab.reports:
        openReports();
      case PersonnelTab.records:
        openRecords();
      case PersonnelTab.related:
        openRelated();
      case PersonnelTab.access:
        // The bottom Access tab routes to the Personnel Access screen (5.12),
        // not to the report-specific Manage Evidence & Access screen (6.10).
        openPersonnelAccess();
    }
  }

  Future<void> openReports() => _pages.open(AppRoutes.incidentReports);

  Future<void> openRecords() => _pages.open(AppRoutes.incidentRecords);

  Future<void> openRelated() => _pages.open(AppRoutes.relatedIncidents);

  /// Dashboard's Administrative functions row: Manage Evidence & Access (6.10).
  ///
  /// This is the report-specific evidence/access flow, distinct from the
  /// Personnel Access screen (5.12) opened by the bottom nav Access tab.
  Future<void> openAccess() => _pages.open(AppRoutes.evidenceAccess);

  /// Bottom nav Access tab → Personnel Access screen (5.12).
  Future<void> openPersonnelAccess() => _pages.open(AppRoutes.personnelAccess);

  Future<void> openNotifications() =>
      _pages.open(AppRoutes.personnelNotifications);

  Future<void> reviewReport(IncidentReport report) =>
      _pages.open(AppRoutes.reportDetail, arguments: report.reference);
}
