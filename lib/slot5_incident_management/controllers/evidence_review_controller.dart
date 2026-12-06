import 'package:flutter/widgets.dart';

import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/evidence_file.dart';
import '../models/incident_report.dart';
import '../models/report_details.dart';
import '../services/incident_report_source.dart';

/// Provides one report's evidence list and handles the screen's actions.
///
/// It lists static sample data. There are no real files behind it.
///
/// NOT PROTECTED: real authentication must guard this page before release.
///
/// NOT LOGGED: evidence access logging is not implemented. Opening this page
/// or a preview records nothing. Figma 5.11 and 6.10 expect views to be logged,
/// so logging must be added together with the backend.
class EvidenceReviewController {
  EvidenceReviewController(
    this._navigator,
    this._details, {
    IncidentReportSource source = incidentReportSource,
  }) : _tabs = PersonnelTabs(_navigator),
       report = source.find(_details.reference);

  final NavigatorState _navigator;
  final ReportDetails _details;
  final PersonnelTabs _tabs;

  /// The report, for the subtitle. Null if it is not in the source.
  final IncidentReport? report;

  bool _isPreviewOpen = false;

  List<EvidenceFile> get files => _details.evidenceFiles;

  /// For example "ITP-2026-0124 · Paid ₱4,800 via e-wallet for a pre-loved camera.… · 4 files".
  String get subtitle {
    final IncidentReport? report = this.report;
    return [
      _details.reference,
      ?report?.title,
      '${files.length} ${files.length == 1 ? 'file' : 'files'}',
    ].join(' · ');
  }

  void goBack() => _navigator.maybePop();

  /// Same as the Home tab: leaves exactly one dashboard. A second tap finds
  /// the dashboard already on top and does nothing.
  void goHome() => _tabs.open(PersonnelTab.home);

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  /// Runs [showPreview], so a quick double tap opens only one preview.
  Future<void> openPreview(Future<void> Function() showPreview) async {
    if (_isPreviewOpen) return;

    _isPreviewOpen = true;
    try {
      await showPreview();
    } finally {
      _isPreviewOpen = false;
    }
  }
}
