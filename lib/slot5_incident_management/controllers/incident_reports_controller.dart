import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/incident_report.dart';
import '../models/report_filter.dart';
import '../services/incident_report_source.dart';

/// Keeps the filter and search text, and handles the screen's navigation.
///
/// It filters static sample data until the backend exists.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class IncidentReportsController extends ChangeNotifier {
  IncidentReportsController(
    NavigatorState navigator, {
    this._source = incidentReportSource,
  }) : _pages = PageOpener(navigator),
       _tabs = PersonnelTabs(navigator);

  final IncidentReportSource _source;
  final PageOpener _pages;
  final PersonnelTabs _tabs;

  ReportFilter _selectedFilter = ReportFilter.all;
  String _query = '';

  ReportFilter get selectedFilter => _selectedFilter;

  /// The reports that match both the filter and the search text.
  List<IncidentReport> get visibleReports => _source.reports
      .where(_selectedFilter.matches)
      .where((report) => report.matchesSearch(_query))
      .toList();

  void selectFilter(ReportFilter filter) {
    if (filter == _selectedFilter) return;

    _selectedFilter = filter;
    notifyListeners();
  }

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  /// Figma's Back to Home: same as the Home tab, so it leaves exactly one
  /// dashboard. A second tap finds the dashboard on top and does nothing.
  void goHome() => _tabs.open(PersonnelTab.home);

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  Future<void> reviewReport(IncidentReport report) =>
      _pages.open(AppRoutes.reportDetail, arguments: report.reference);
}
