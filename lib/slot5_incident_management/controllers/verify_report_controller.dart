import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/incident_report.dart';
import '../models/report_details.dart';
import '../models/verification_check.dart';
import '../services/incident_report_source.dart';

/// Keeps the checklist and runs the verification steps.
///
/// DEMONSTRATION ONLY. Confirming saves no findings, changes no status or
/// count, creates no incident number, sends no notification and logs nothing.
/// The success sheet says so to the user. All of it needs the backend.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class VerifyReportController extends ChangeNotifier {
  VerifyReportController(
    this._navigator,
    ReportDetails details, {
    IncidentReportSource source = incidentReportSource,
  }) : _tabs = PersonnelTabs(_navigator),
       report = source.find(details.reference)!;

  final NavigatorState _navigator;
  final PersonnelTabs _tabs;
  final IncidentReport report;

  // Starts empty each time the screen opens.
  final Set<VerificationCheck> _completed = {};
  bool _isVerifying = false;

  bool isChecked(VerificationCheck check) => _completed.contains(check);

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

  /// Asks for confirmation, then shows the demonstration result.
  ///
  /// Each step returns true to continue. Closing either one stays here, with
  /// the checks kept.
  Future<void> verify({
    required Future<bool> Function() confirm,
    required Future<bool> Function() showSuccess,
  }) async {
    if (!isComplete || _isVerifying) return;

    _isVerifying = true;
    try {
      if (await confirm() && await showSuccess()) {
        _tabs.openAboveDashboard(AppRoutes.incidentManagement);
      }
    } finally {
      _isVerifying = false;
    }
  }
}
