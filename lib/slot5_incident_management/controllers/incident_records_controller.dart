import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/incident_record.dart';
import '../services/incident_record_source.dart';

/// Keeps the search text and handles the screen's navigation.
///
/// It searches static sample data until the backend exists.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class IncidentRecordsController extends ChangeNotifier {
  IncidentRecordsController(
    NavigatorState navigator, {
    this._source = incidentRecordSource,
  }) : _pages = PageOpener(navigator),
       _tabs = PersonnelTabs(navigator);

  final IncidentRecordSource _source;
  final PageOpener _pages;
  final PersonnelTabs _tabs;

  String _query = '';

  /// The records that match the search text.
  List<IncidentRecord> get visibleRecords =>
      _source.records.where((record) => record.matchesSearch(_query)).toList();

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  /// Figma's Back to Home: same as the Home tab, so it leaves exactly one
  /// dashboard. A second tap finds the dashboard on top and does nothing.
  void goHome() => _tabs.open(PersonnelTab.home);

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  /// Search Verified reports in every city (live only).
  Future<void> openSearchAllCities() => _pages.open(AppRoutes.searchReports);

  /// "Open record": the read-only Record Details (Figma 5.20).
  Future<void> openRecord(IncidentRecord record) =>
      _pages.open(AppRoutes.recordDetails, arguments: record.incidentNumber);
}
