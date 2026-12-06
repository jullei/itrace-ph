import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/base_controller.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/incident_report.dart';
import '../models/report_details.dart';
import '../models/verification_check.dart';
import '../services/incident_report_source.dart';
import '../services/refreshable.dart';
import '../services/report_action_source.dart';

/// Keeps the checklist and runs the verification steps (the first screening).
///
/// With the Sample action source this is a DEMONSTRATION ONLY. Confirming
/// saves no findings, changes no status or count, creates no incident
/// number, sends no notification and logs nothing. The success sheet says so.
///
/// With the backend action source, Confirm saves the first screening. The
/// report stays Under Review until the Admin's second screening, and the
/// success sheet appears only after the server confirmed. Loading and the
/// API's error message come from BaseController.runAction.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class VerifyReportController extends BaseController {
  VerifyReportController(
    this._navigator,
    ReportDetails details, {
    IncidentReportSource source = incidentReportSource,
    this._actions = reportActionSource,
  }) : _tabs = PersonnelTabs(_navigator),
       _source = source,
       report = source.find(details.reference)!;

  final NavigatorState _navigator;
  final PersonnelTabs _tabs;
  final IncidentReport report;
  final IncidentReportSource _source;
  final ReportActionSource _actions;

  /// True when Confirm really saves the first screening.
  bool get isLive => _actions.isLive;

  // Starts empty each time the screen opens.
  final Set<VerificationCheck> _completed = {};
  bool _isVerifying = false;

  bool isChecked(VerificationCheck check) => _completed.contains(check);

  int get checkedCount => _completed.length;

  bool get isComplete => _completed.length == VerificationCheck.values.length;

  void toggle(VerificationCheck check) {
    if (!_completed.remove(check)) _completed.add(check);
    notifyListeners();
  }

  void goBack() => _navigator.maybePop();

  /// Same as the Home tab: leaves exactly one dashboard. A second tap finds
  /// the dashboard already on top and does nothing.
  void goHome() => _tabs.open(PersonnelTab.home);

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  /// Asks for confirmation, then (live) saves the first screening, then shows
  /// the result. The result appears only after the server answered success.
  ///
  /// Each step returns true to continue. Closing either one stays here, with
  /// the checks kept. If saving fails, the error shows on screen and the
  /// checks are kept, so the officer can try again.
  Future<void> verify({
    required Future<bool> Function() confirm,
    required Future<bool> Function() showSuccess,
  }) async {
    if (!isComplete || _isVerifying || isLoading) return;

    _isVerifying = true;
    try {
      if (!await confirm()) return;
      if (isLive) {
        final bool saved = await runAction(() async {
          await _actions.firstScreening(report.reference, _completed);
        });
        if (!saved) return;
        // Best effort: the screening is saved even if this reload fails.
        try {
          await refreshSource(_source);
        } catch (_) {}
        if (await showSuccess()) _tabs.open(PersonnelTab.reports);
      } else if (await showSuccess()) {
        _tabs.openAboveDashboard(AppRoutes.incidentManagement);
      }
    } finally {
      _isVerifying = false;
    }
  }
}
