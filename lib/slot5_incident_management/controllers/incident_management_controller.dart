import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/incident_details.dart';
import '../models/incident_record.dart';
import '../services/incident_record_source.dart';

/// Provides one incident's information and handles the screen's actions.
///
/// READ-ONLY DEMONSTRATION with static sample data. Nothing can be edited,
/// saved, assigned, resolved or closed.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class IncidentManagementController {
  IncidentManagementController(
    this._navigator,
    this.details, {
    IncidentRecordSource source = incidentRecordSource,
  }) : _pages = PageOpener(_navigator),
       _tabs = PersonnelTabs(_navigator),
       record = source.find(details.incidentNumber)!;

  final NavigatorState _navigator;
  final PageOpener _pages;
  final PersonnelTabs _tabs;

  final IncidentDetails details;

  final IncidentRecord record;

  void goBack() => _navigator.maybePop();

  /// Same as the Home tab: leaves exactly one dashboard. A second tap finds
  /// the dashboard already on top and does nothing.
  void goHome() => _tabs.open(PersonnelTab.home);

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  Future<void> reassign() => _pages.open(AppRoutes.assignIncident);

  Future<void> openNotes() =>
      _pages.open(AppRoutes.internalNotes, arguments: details.incidentNumber);

  Future<void> monitorProgress() => _pages.open(
    AppRoutes.progressMonitoring,
    arguments: details.incidentNumber,
  );

  Future<void> resolve() => _pages.open(AppRoutes.resolveIncident);

  Future<void> viewHistory() =>
      _pages.open(AppRoutes.incidentHistory, arguments: details.incidentNumber);
}
