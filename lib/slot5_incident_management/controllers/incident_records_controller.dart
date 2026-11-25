import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/incident_record.dart';
import '../models/sample_incident_records.dart';

/// Keeps the search text and handles the screen's navigation.
///
/// It searches static sample data until the backend exists.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class IncidentRecordsController extends ChangeNotifier {
  IncidentRecordsController(NavigatorState navigator)
    : _pages = PageOpener(navigator),
      _tabs = PersonnelTabs(navigator);

  final PageOpener _pages;
  final PersonnelTabs _tabs;

  String _query = '';

  /// The records that match the search text.
  List<IncidentRecord> get visibleRecords => sampleIncidentRecords
      .where((record) => record.matchesSearch(_query))
      .toList();

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  Future<void> openRecord(IncidentRecord record) => _pages.open(
    AppRoutes.incidentManagement,
    arguments: record.incidentNumber,
  );
}
