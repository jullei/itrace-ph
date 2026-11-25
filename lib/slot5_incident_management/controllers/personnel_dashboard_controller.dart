import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/dashboard_summary.dart';
import '../models/incident_report.dart';
import '../models/sample_personnel_data.dart';

/// Provides the dashboard's content and handles its actions.
///
/// All content is static sample data until the backend exists.
///
/// NOT PROTECTED: nothing here checks who is logged in. Real authentication
/// must guard the personnel pages before release.
class PersonnelDashboardController {
  PersonnelDashboardController(NavigatorState navigator)
    : _pages = PageOpener(navigator);

  final PageOpener _pages;

  Officer get officer => sampleOfficer;

  List<StatusCount> get statusCounts => sampleStatusCounts;

  static const int _latestReportCount = 4;

  List<IncidentReport> get latestReports =>
      sampleReports.take(_latestReportCount).toList();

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
        openAccess();
    }
  }

  Future<void> openReports() => _pages.open(AppRoutes.incidentReports);

  Future<void> openRecords() => _pages.open(AppRoutes.incidentRecords);

  Future<void> openRelated() => _pages.open(AppRoutes.relatedIncidents);

  Future<void> openAccess() => _pages.open(AppRoutes.evidenceAccess);

  Future<void> openNotifications() =>
      _pages.open(AppRoutes.personnelNotifications);

  Future<void> reviewReport(IncidentReport report) =>
      _pages.open(AppRoutes.reportDetail, arguments: report.reference);
}
