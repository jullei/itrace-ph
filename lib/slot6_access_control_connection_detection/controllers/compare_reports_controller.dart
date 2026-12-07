import 'package:flutter/widgets.dart';

import '../../shared/utils/app_exception.dart';
import '../../app/app_routes.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/case_link.dart';
import '../models/incident_case.dart';
import '../models/report_comparison.dart';
import '../services/incident_case_source.dart';
import '../services/related_incidents_source.dart';
import 'related_links_session.dart';

/// Handles Figma 6.2 Compare Reports, the 6.3 Confirm sheet and the 6.4
/// Dismiss sheet.
///
/// Dismissing and linking change only [session], which is never saved, and
/// no one is notified.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class CompareReportsController extends ChangeNotifier {
  CompareReportsController(
    NavigatorState navigator,
    this._session,
    this.comparison, {
    DateTime Function()? clock,
    IncidentCaseSource? cases,
    RelatedIncidentsSource? related,
  }) : _navigator = navigator,
       _tabs = PersonnelTabs(navigator),
       _clock = clock ?? DateTime.now,
       _cases = cases ?? incidentCaseSource,
       _related = related ?? relatedIncidentsSource;

  final IncidentCaseSource _cases;
  final RelatedIncidentsSource _related;
  final NavigatorState _navigator;
  final PersonnelTabs _tabs;
  final DateTime Function() _clock;

  /// Shared with other screens. This controller does not own it.
  final RelatedLinksSession _session;
  final ReportComparison comparison;

  /// Set while a sheet is open, so Dismiss and Confirm link never overlap.
  bool _isBusy = false;
  bool _isDisposed = false;

  /// A reason is required: anything other than spaces.
  static bool isValidReason(String text) => text.trim().isNotEmpty;

  /// The case the suggested match is already in.
  IncidentCase? get existingCase {
    final String? caseNumber = comparison.caseNumber;
    return caseNumber == null ? null : _cases.find(caseNumber);
  }

  /// Linking needs an existing case (Figma shows no other path), or, with
  /// live data, the backend's go-ahead (it can also start a new case).
  bool get canConfirmLink =>
      (existingCase != null || comparison.isLinkable) &&
      !_session.isLinked(comparison.matchReference);

  void goBack() => _navigator.maybePop();

  /// Same as the Home tab: leaves exactly one dashboard.
  void goHome() => _tabs.open(PersonnelTab.home);

  /// Asks for a reason, then hides the suggestion and closes this page with
  /// its reference, so 6.1 can offer Undo.
  ///
  /// [askReason] completes with null when the sheet is cancelled or closed:
  /// then nothing changes and this page stays open.
  Future<void> dismiss({
    required Future<String?> Function() askReason,
    void Function(String message)? onError,
  }) async {
    if (_isBusy) return;

    _isBusy = true;
    try {
      final String? reason = (await askReason())?.trim();
      if (_isDisposed || reason == null || !isValidReason(reason)) return;

      try {
        await _related.dismiss(comparison.matchReference, reason);
      } on AppException catch (e) {
        if (!_isDisposed) onError?.call(e.message);
        return;
      }
      if (_isDisposed) return;
      _session.dismiss(comparison.matchReference, reason: reason);
      _navigator.pop(comparison.matchReference);
    } finally {
      _isBusy = false;
    }
  }

  /// Asks for confirmation, then links this report into the existing case
  /// and opens Case Details (Figma 6.6) with only the dashboard below.
  ///
  /// [confirm] completes with false when the sheet is cancelled or closed:
  /// then nothing changes and this page stays open.
  Future<void> confirmLink({
    required Future<bool> Function() confirm,
    void Function(String message)? onError,
  }) async {
    final IncidentCase? incidentCase = existingCase;
    if (_isBusy || !canConfirmLink) return;

    _isBusy = true;
    try {
      if (!await confirm() || _isDisposed) return;

      // Saved on the server with live data. The sample returns null and the
      // case stays the sample's own.
      String? caseNumber;
      try {
        caseNumber = await _related.link(comparison.matchReference);
      } on AppException catch (e) {
        if (!_isDisposed) onError?.call(e.message);
        return;
      }
      caseNumber ??= incidentCase?.caseNumber;
      if (_isDisposed || caseNumber == null) return;

      final bool isNew = _session.link(
        comparison.matchReference,
        CaseLink(
          caseNumber: caseNumber,
          addedReference: comparison.thisReference,
          confirmedBy: _cases.confirmingOfficer,
          confirmedAt: _clock(),
        ),
      );
      if (isNew) {
        _tabs.openAboveDashboard(AppRoutes.caseDetails, arguments: caseNumber);
      }
    } finally {
      _isBusy = false;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
