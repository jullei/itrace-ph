import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/evidence_item.dart';
import '../models/report_access.dart';
import '../services/report_access_source.dart';

/// Handles Figma 6.7 Report, Evidence & Status and 6.8 Anonymous Reporter.
///
/// The officer's view of this screen is noted only on screen: nothing is
/// logged or saved, and nothing is encrypted or decrypted.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class ReportAccessController extends ChangeNotifier {
  ReportAccessController(
    NavigatorState navigator,
    this.report, {
    DateTime Function()? clock,
    ReportAccessSource? source,
  }) : _viewingOfficer = (source ?? reportAccessSource).viewingOfficer,
       _navigator = navigator,
       _pages = PageOpener(navigator),
       _tabs = PersonnelTabs(navigator),
       openedAt = (clock ?? DateTime.now)();

  final String _viewingOfficer;
  final NavigatorState _navigator;
  final PageOpener _pages;
  final PersonnelTabs _tabs;
  final ReportAccess report;

  /// When this screen was opened. Not stored anywhere.
  final DateTime openedAt;

  int _selected = 0;
  bool _isPreviewing = false;

  List<EvidenceItem> get evidence => report.evidence;

  int get selectedIndex => _selected;

  EvidenceItem? get selectedEvidence =>
      evidence.isEmpty ? null : evidence[_selected];

  /// For example "J. Reyes viewed this report · Today 10:42".
  String get accessNote {
    final String time =
        '${openedAt.hour.toString().padLeft(2, '0')}:'
        '${openedAt.minute.toString().padLeft(2, '0')}';
    return '$_viewingOfficer viewed this report · Today $time';
  }

  /// Shows another file in the preview. Nothing else changes.
  void select(int index) {
    if (index < 0 || index >= evidence.length || index == _selected) return;
    _selected = index;
    notifyListeners();
  }

  /// Opens the selected file full size. A double tap opens it once.
  Future<void> openPreview({
    required Future<void> Function(EvidenceItem item) show,
  }) async {
    final EvidenceItem? item = selectedEvidence;
    if (item == null || _isPreviewing) return;
    _isPreviewing = true;
    try {
      await show(item);
    } finally {
      _isPreviewing = false;
    }
  }

  /// Figma 6.8: opens Manage Evidence & Access (6.10).
  Future<void> viewEvidence() =>
      _pages.open(AppRoutes.evidenceAccess, arguments: report.reference);

  void goBack() => _navigator.maybePop();

  /// Same as the Home tab: leaves exactly one dashboard.
  void goHome() => _tabs.open(PersonnelTab.home);

  void openTab(PersonnelTab tab) => _tabs.open(tab);
}
