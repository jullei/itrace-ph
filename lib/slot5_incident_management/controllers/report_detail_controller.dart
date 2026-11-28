import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/incident_report.dart';
import '../models/report_details.dart';
import '../services/incident_report_source.dart';

/// Provides one report's information and handles the screen's actions.
///
/// It shows static sample data, and no action changes the report yet.
///
/// NOT PROTECTED: real authentication must guard this page before release,
/// because it shows a person's contact details.
class ReportDetailController {
  ReportDetailController(
    NavigatorState navigator,
    this.details, {
    IncidentReportSource source = incidentReportSource,
  }) : report = source.find(details.reference)!,
       _pages = PageOpener(navigator),
       _tabs = PersonnelTabs(navigator);

  final PageOpener _pages;
  final PersonnelTabs _tabs;

  final ReportDetails details;

  final IncidentReport report;


  /// Figma 5.3's Back to Home. Same as the Home tab: leaves exactly one
  /// dashboard. A second tap finds the dashboard already on top and does
  /// nothing. The system Back still returns to the previous page.
  void goHome() => _tabs.open(PersonnelTab.home);

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  Future<void> reviewEvidence() =>
      _pages.open(AppRoutes.evidenceReview, arguments: details.reference);

  Future<void> requestInformation() =>
      _pages.open(AppRoutes.requestInformation);

  Future<void> rejectReport() => _pages.open(AppRoutes.rejectReport);

  Future<void> verifyReport() =>
      _pages.open(AppRoutes.verifyReport, arguments: details.reference);

  Future<void> viewHistory() => _pages.open(AppRoutes.incidentHistory);
}
