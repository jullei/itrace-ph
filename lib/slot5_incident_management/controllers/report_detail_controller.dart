import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/models/report_status.dart';
import '../../shared/utils/base_controller.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/incident_report.dart';
import '../models/report_details.dart';
import '../services/incident_report_source.dart';
import '../services/refreshable.dart';
import '../services/report_action_source.dart';

/// Which actions the detail screen offers.
enum ReportAction { startReview, verify, requestInformation, reject, resolve }

/// Provides one report's information and handles the screen's actions.
///
/// The actions offered follow the report's status (Figma 5.3 and 5.3b):
/// Submitted -> Start Review; Under Review -> Verify, Request Info, Reject;
/// Needs More Information -> Reject; Verified -> Resolve; Resolved and
/// Rejected -> none.
///
/// With the Sample sources no action changes anything: Start Review opens a
/// demonstration of 5.3b ([demoStatus]). With the backend sources (see
/// [ReportActionSource.isLive]) Start Review runs here, and after any action
/// succeeds the report is reloaded and reopened, so the status is current.
///
/// NOT PROTECTED: real authentication must guard this page before release,
/// because it shows a person's contact details.
class ReportDetailController extends BaseController {
  ReportDetailController(
    NavigatorState navigator,
    this.details, {
    IncidentReportSource source = incidentReportSource,
    this._actions = reportActionSource,
    this.demoStatus,
  }) : report = demoStatus == null
           ? source.find(details.reference)!
           : source.find(details.reference)!.withStatus(demoStatus),
       _navigator = navigator,
       _source = source,
       _pages = PageOpener(navigator),
       _tabs = PersonnelTabs(navigator);

  final NavigatorState _navigator;
  final IncidentReportSource _source;
  final ReportActionSource _actions;
  final PageOpener _pages;
  final PersonnelTabs _tabs;

  final ReportDetails details;

  /// Demonstration only: show the report with this status (5.3b after a
  /// Sample Start Review). Null for the real status.
  final ReportStatus? demoStatus;

  final IncidentReport report;

  /// True when the actions really reach the backend.
  bool get isLive => _actions.isLive;

  /// The actions to offer, most important first. Others are not shown.
  List<ReportAction> get availableActions => switch (report.status) {
    ReportStatus.submitted => const [ReportAction.startReview],
    ReportStatus.underReview => const [
      ReportAction.verify,
      ReportAction.requestInformation,
      ReportAction.reject,
    ],
    // Waiting for the reporter: the officer may still reject.
    ReportStatus.needsMoreInformation => const [ReportAction.reject],
    ReportStatus.verified => const [ReportAction.resolve],
    ReportStatus.resolved || ReportStatus.rejected => const [],
  };

  /// Figma 5.3's Back to Home. Same as the Home tab: leaves exactly one
  /// dashboard. A second tap finds the dashboard already on top and does
  /// nothing. The system Back still returns to the previous page.
  void goHome() => _tabs.open(PersonnelTab.home);

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  Future<void> reviewEvidence() =>
      _pages.open(AppRoutes.evidenceReview, arguments: details.reference);

  /// "Manage Access" on the evidence card (6.10, Slot 6).
  Future<void> manageAccess() =>
      _pages.open(AppRoutes.evidenceAccess, arguments: details.reference);

  /// "Related Incidents" in the bottom row (6.1, Slot 6).
  Future<void> openRelated() =>
      _pages.open(AppRoutes.relatedIncidents, arguments: details.reference);

  Future<void> requestInformation() =>
      _pages.open(AppRoutes.requestInformation);

  Future<void> rejectReport() => _pages.open(AppRoutes.rejectReport);

  Future<void> resolveReport() => _pages.open(AppRoutes.resolveIncident);

  Future<void> verifyReport() =>
      _pages.open(AppRoutes.verifyReport, arguments: details.reference);

  /// Submitted -> Under Review. Loading and errors show on screen.
  ///
  /// Returns true when the call succeeded. With the backend the report is
  /// then reloaded and reopened here (so the chip says Under Review, 5.3b).
  /// With the Sample source nothing changed, and the caller opens the
  /// demonstration of 5.3b.
  Future<bool> startReview() async {
    final bool done = await runAction(() async {
      await _actions.startReview(details.reference);
    });
    if (done && isLive) await _reloadAndReopen();
    return done;
  }

  /// Sample mode only: replaces this page with the 5.3b demonstration.
  Future<void> replaceWith(Route<void> page) =>
      _navigator.pushReplacement<void, void>(page);

  /// Opens one of the action forms. When it closes with true (the action
  /// succeeded), the report is reloaded and reopened.
  Future<void> openActionForm(Route<bool> form) async {
    final bool? done = await _navigator.push<bool>(form);
    if (done == true) await _reloadAndReopen();
  }

  /// Opens a page on top of the report, for example the history.
  Future<void> openPage(Route<void> page) => _navigator.push<void>(page);

  /// Reloads the reports from the backend, then replaces this page with a
  /// fresh one, so the status chip and details are current.
  Future<void> _reloadAndReopen() async {
    final bool loaded = await runAction(() => refreshSource(_source));
    if (loaded && _navigator.mounted) {
      await _navigator.pushReplacementNamed(
        AppRoutes.reportDetail,
        arguments: details.reference,
      );
    }
  }
}
