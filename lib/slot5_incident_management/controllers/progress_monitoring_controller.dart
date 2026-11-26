import 'package:flutter/widgets.dart';

import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/incident_record.dart';
import '../models/progress_event.dart';
import '../models/sample_incident_records.dart';

/// Provides one incident's progress timeline and handles the navigation.
///
/// READ-ONLY DEMONSTRATION with static sample data. Progress cannot be
/// updated or saved.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class ProgressMonitoringController {
  ProgressMonitoringController(this._navigator, this.events, String number)
    : _tabs = PersonnelTabs(_navigator),
      record = sampleIncidentRecords.firstWhere(
        (record) => record.incidentNumber == number,
      );

  final NavigatorState _navigator;
  final PersonnelTabs _tabs;

  final IncidentRecord record;

  /// Newest first.
  final List<ProgressEvent> events;

  void goBack() => _navigator.maybePop();

  /// Same as the Home tab: leaves exactly one dashboard. A second tap finds
  /// the dashboard already on top and does nothing.
  void goHome() => _tabs.open(PersonnelTab.home);

  void openTab(PersonnelTab tab) => _tabs.open(tab);
}
