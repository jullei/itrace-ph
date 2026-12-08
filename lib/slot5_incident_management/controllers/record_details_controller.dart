import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/incident_record.dart';
import '../models/progress_event.dart';
import '../models/report_details.dart';
import '../services/incident_record_source.dart';
import '../services/incident_report_source.dart';

/// Provides one incident record for Record Details (Figma 5.20).
///
/// Read-only: nothing here changes the record or its report. A Verified
/// report is resolved from its Report Details, under the Reports tab.
///
/// NOT PROTECTED: real authentication must guard this page before release,
/// because it shows a person's contact details.
class RecordDetailsController {
  RecordDetailsController(
    this._navigator,
    this.record, {
    IncidentRecordSource records = incidentRecordSource,
    IncidentReportSource reports = incidentReportSource,
  }) : _pages = PageOpener(_navigator),
       _tabs = PersonnelTabs(_navigator),
       details = reports.findDetails(record.report.reference),
       _events =
           records.findEvents(record.incidentNumber) ??
           const <ProgressEvent>[];

  final NavigatorState _navigator;
  final PageOpener _pages;
  final PersonnelTabs _tabs;

  /// The record's history, newest first.
  final List<ProgressEvent> _events;
  bool _isOpening = false;

  final IncidentRecord record;

  /// The Reporting User's contact details and the evidence files. Null when
  /// they are not loaded: the page then shows the record without them.
  final ReportDetails? details;

  /// The day the record reached its status, for example "Nov 28, 2026", as
  /// its history says (a history entry is titled with the status it led
  /// to). Null when the history does not say.
  String? get statusDate {
    final String status = record.report.status.label;
    for (final ProgressEvent event in _events) {
      if (event.title == status && event.dateLabel.isNotEmpty) {
        return event.dateLabel;
      }
    }
    return null;
  }

  void goBack() => _navigator.maybePop();

  /// Same as the Home tab: leaves exactly one dashboard. A second tap finds
  /// the dashboard already on top and does nothing.
  void goHome() => _tabs.open(PersonnelTab.home);

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  /// "Review All" on the evidence card (5.4).
  Future<void> reviewEvidence() => _pages.open(
    AppRoutes.evidenceReview,
    arguments: record.report.reference,
  );

  /// Opens a page on top of the record, for example its history. A quick
  /// double tap opens only one.
  Future<void> openPage(Route<void> page) async {
    if (_isOpening) return;

    _isOpening = true;
    try {
      await _navigator.push<void>(page);
    } finally {
      _isOpening = false;
    }
  }
}
