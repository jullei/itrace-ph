import 'package:flutter/widgets.dart';

import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/incident_record.dart';
import '../models/progress_event.dart';
import '../services/incident_record_source.dart';

/// Provides one incident's event log and handles the navigation.
///
/// READ-ONLY, with static sample data. Uses the same events as 5.8, because
/// Figma draws the same four for both screens.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class IncidentHistoryController {
  IncidentHistoryController(
    this._navigator,
    this.events,
    String number, {
    IncidentRecordSource source = incidentRecordSource,
  }) : _tabs = PersonnelTabs(_navigator),
       record = source.find(number)!;

  final NavigatorState _navigator;
  final PersonnelTabs _tabs;

  final IncidentRecord record;

  /// Newest first.
  final List<ProgressEvent> events;

  void goBack() => _navigator.maybePop();

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  /// Same as the Home tab: leaves exactly one dashboard. A second tap finds
  /// the dashboard already on top and does nothing.
  void returnToDashboard() => _tabs.open(PersonnelTab.home);
}
