import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/reporter_tabs.dart';
import '../../shared/models/reporter_tab.dart';
import '../models/outcome_data.dart';
import '../services/report_timeline_source.dart';
import '../utils/tracking_dates.dart';
import 'tracking_controller.dart';

/// The Outcome screen of a Resolved report (Final Paper 2.3.3.5).
///
/// Read-only: the report cannot be reopened, edited, or given more evidence,
/// and the screen never shows related reports, case details or officer
/// names. It is reached from the Status Timeline's View Outcome button.
class ReportOutcomeController extends TrackingController {
  ReportOutcomeController(
    NavigatorState navigator,
    this.reportId, {
    ReportTimelineSource? source,
    DateTime Function()? clock,
  }) : _source = source ?? reportTimelineSource,
       _pages = PageOpener(navigator),
       _tabs = ReporterTabs(navigator),
       super(navigator, clock: clock);

  final String reportId;
  final ReportTimelineSource _source;
  final PageOpener _pages;
  final ReporterTabs _tabs;

  static const String unableToLoadMessage =
      'Unable to load this report. Check your connection and try again.';

  /// Shown when the officer wrote no outcome message.
  static const String standardOutcomeMessage =
      'Your report was reviewed and handled by iTracePH.';

  static const String reminder =
      'iTracePH does not contact banks, e-wallets or agencies for you. '
      'See the Reporting Guide for where else to report.';

  OutcomeData? _outcome;

  OutcomeData? get outcome => _outcome;

  bool get hasLoadError =>
      _outcome == null &&
      errorMessage != null &&
      !isSessionExpired &&
      !isAccessBlocked;

  String get title => _outcome?.title ?? '';

  /// "ITP-2026-0097 · Online shopping scam"
  String get subtitle =>
      _outcome == null ? '' : '${_outcome!.reference} · ${_outcome!.category}';

  String get categoryLabel => _outcome?.category ?? '';

  /// "October 21, 2026"
  String get submittedLabel =>
      _outcome == null ? '' : TrackingDates.longDate(_outcome!.submittedAt);

  /// "November 18, 2026"
  String get resolvedLabel =>
      _outcome == null ? '' : TrackingDates.longDate(_outcome!.resolvedAt);

  /// "Nov 18, 2026", for the Resolved chip.
  String get resolvedChipDate =>
      _outcome == null ? '' : TrackingDates.mediumDate(_outcome!.resolvedAt);

  /// The officer's message, or the standard one.
  String get message {
    final String? written = _outcome?.message?.trim();
    return written == null || written.isEmpty
        ? standardOutcomeMessage
        : written;
  }

  Future<void> load() => runTracked(() async {
    _outcome = await _source.loadOutcome(reportId);
  });

  Future<void> retry() => load();

  /// "View Timeline": the Outcome opens from the timeline, so this returns
  /// to it.
  void viewTimeline() => navigator.maybePop();

  /// "Reporting Guide".
  Future<void> openReportingGuide() => _pages.open(AppRoutes.reportingGuide);

  void openTab(ReporterTab tab) => _tabs.open(tab);

  void goBack() => navigator.maybePop();

  void backToMyReports() => _tabs.open(ReporterTab.myReports);
}
