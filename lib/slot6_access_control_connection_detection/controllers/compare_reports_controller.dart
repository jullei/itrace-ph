import 'package:flutter/widgets.dart';

import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/report_comparison.dart';
import 'related_links_session.dart';

/// Handles Figma 6.2 Compare Reports and the 6.4 Dismiss sheet.
///
/// Dismissing changes only [session], which is never saved. Confirm link
/// (Figma 6.3) comes in a later batch.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class CompareReportsController extends ChangeNotifier {
  CompareReportsController(
    NavigatorState navigator,
    this._session,
    this.comparison,
  ) : _navigator = navigator,
      _tabs = PersonnelTabs(navigator);

  final NavigatorState _navigator;
  final PersonnelTabs _tabs;

  /// Shared with other screens. This controller does not own it.
  final RelatedLinksSession _session;
  final ReportComparison comparison;

  bool _isDismissing = false;
  bool _isDisposed = false;

  /// A reason is required: anything other than spaces.
  static bool isValidReason(String text) => text.trim().isNotEmpty;

  void goBack() => _navigator.maybePop();

  /// Same as the Home tab: leaves exactly one dashboard.
  void goHome() => _tabs.open(PersonnelTab.home);

  /// Asks for a reason, then hides the suggestion and closes this page with
  /// its reference, so 6.1 can offer Undo.
  ///
  /// [askReason] completes with null when the sheet is cancelled or closed:
  /// then nothing changes and this page stays open.
  Future<void> dismiss({required Future<String?> Function() askReason}) async {
    if (_isDismissing) return;

    _isDismissing = true;
    try {
      final String? reason = (await askReason())?.trim();
      if (_isDisposed || reason == null || !isValidReason(reason)) return;

      _session.dismiss(comparison.matchReference, reason: reason);
      _navigator.pop(comparison.matchReference);
    } finally {
      _isDismissing = false;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
