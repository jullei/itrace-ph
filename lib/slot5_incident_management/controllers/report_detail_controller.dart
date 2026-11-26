import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/incident_report.dart';
import '../models/report_details.dart';
import '../models/sample_personnel_data.dart';

/// Provides one report's information and handles the screen's actions.
///
/// It shows static sample data, and no action changes the report yet.
///
/// NOT PROTECTED: real authentication must guard this page before release,
/// because it shows a person's contact details.
class ReportDetailController {
  ReportDetailController(this._navigator, this.details)
    : _pages = PageOpener(_navigator),
      _tabs = PersonnelTabs(_navigator);

  final NavigatorState _navigator;
  final PageOpener _pages;
  final PersonnelTabs _tabs;

  final ReportDetails details;

  late final IncidentReport report = sampleReports.firstWhere(
    (report) => report.reference == details.reference,
  );

  /// Files without their own tile, shown as "+1 more".
  int get moreEvidenceCount =>
      details.evidenceFiles.length - details.evidenceLabels.length;

  void goBack() => _navigator.maybePop();

  /// Same as the Home tab: leaves exactly one dashboard. A second tap finds
  /// the dashboard already on top and does nothing.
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
