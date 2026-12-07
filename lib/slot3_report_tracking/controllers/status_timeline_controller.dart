import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/models/reporter_tab.dart';
import '../../shared/models/report_status.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/reporter_tabs.dart';
import '../models/information_request.dart';
import '../models/report_timeline.dart';
import '../models/timeline_row.dart';
import '../models/tracking_result.dart';
import '../services/report_timeline_source.dart';
import '../services/tracking_exception.dart';
import '../utils/tracking_dates.dart';
import 'tracking_controller.dart';

/// What the Status Timeline shows.
enum TimelineViewState {
  loading,

  /// "Unable to load this report. ..." with Retry. The status is hidden so
  /// no wrong status is shown.
  error,

  /// "Session expired" with Log in again.
  sessionExpired,

  /// The report is not the user's: Access Blocked, nothing else shown.
  accessBlocked,

  ready,
}

/// The sheet over the timeline while withdrawing (Figma "Withdraw this
/// report?").
enum WithdrawSheet {
  closed,

  /// "Withdraw this report?" with Withdraw and Cancel.
  confirm,

  /// The Withdraw button says "Withdrawing…" and is disabled.
  withdrawing,

  /// "Unable to withdraw. Check your connection and try again." with Retry.
  failed,

  /// "Can't Withdraw": the report is now Under Review.
  cannotWithdraw,
}

/// One report's Status Timeline (Final Paper 2.3.3.2).
///
/// Read-only apart from two actions: Withdraw or Delete Report while the
/// report is Submitted, and Add More Evidence while it is Needs More
/// Information. The user only ever sees "an Authorized Officer"; the
/// timeline never carries officer names, the checklist, the second
/// verification layer, related reports or case details.
class StatusTimelineController extends TrackingController {
  StatusTimelineController(
    NavigatorState navigator,
    this.reportId, {
    ReportTimelineSource? source,
    DateTime Function()? clock,
  }) : _source = source ?? reportTimelineSource,
       _pages = PageOpener(navigator),
       _tabs = ReporterTabs(navigator),
       super(navigator, clock: clock);

  /// The report's database ID.
  final String reportId;

  final ReportTimelineSource _source;
  final PageOpener _pages;
  final ReporterTabs _tabs;

  /// The progress bar has five steps: Submitted, Under Review, Needs More
  /// Information, Verified, Resolved.
  static const int totalSteps = 5;

  static const String unableToLoadMessage =
      'Unable to load this report. Check your connection and try again.';
  static const String waitingForReviewMessage =
      'Your report was received and is waiting for review.';
  static const String reviewingMessage =
      'An Authorized Officer is reviewing your report.';
  static const String verifiedMessage =
      'Your report was verified and is ready for monitoring.';
  static const String rejectionFinalNote =
      'This decision is final and the report cannot be reopened.';

  ReportTimeline? _timeline;
  WithdrawSheet _sheet = WithdrawSheet.closed;

  ReportTimeline? get timeline => _timeline;
  WithdrawSheet get withdrawSheet => _sheet;

  TimelineViewState get viewState {
    if (isSessionExpired) return TimelineViewState.sessionExpired;
    if (isAccessBlocked) return TimelineViewState.accessBlocked;
    if (_timeline != null) return TimelineViewState.ready;
    return errorMessage != null
        ? TimelineViewState.error
        : TimelineViewState.loading;
  }

  // ---- Loading ----------------------------------------------------------

  /// First load, and Retry.
  Future<void> load() => runTracked(() async {
    _timeline = await _source.loadTimeline(reportId);
  });

  Future<void> retry() => load();

  /// Reloads without showing the loading state, so the latest status shows
  /// each time the page opens, returns or is pulled down. A failure keeps
  /// what is on screen, unless the session ended or access was lost.
  Future<void> refresh() async {
    if (isLoading) return;
    try {
      _timeline = await _source.loadTimeline(reportId);
      clearFailure();
    } catch (error) {
      noteFailure(error);
    }
    notifyIfAlive();
  }

  // ---- Header -----------------------------------------------------------

  String get reference => _timeline?.reference ?? '';
  String get title => _timeline?.title ?? '';
  ReportStatus? get status => _timeline?.status;

  /// "Step 3 of 5 · Needs More Information", or "Rejected".
  String get stepLabel {
    final ReportStatus? current = status;
    if (current == null) return '';
    if (current == ReportStatus.rejected) return ReportStatus.rejected.label;
    return 'Step ${_step(current)} of $totalSteps · ${current.label}';
  }

  /// How many of the five progress segments are filled. A rejected report
  /// fills all five.
  int get filledSegments {
    final ReportStatus? current = status;
    if (current == null) return 0;
    return current == ReportStatus.rejected ? totalSteps : _step(current);
  }

  static int _step(ReportStatus status) => switch (status) {
    ReportStatus.submitted => 1,
    ReportStatus.underReview => 2,
    ReportStatus.needsMoreInformation => 3,
    ReportStatus.verified => 4,
    ReportStatus.resolved || ReportStatus.rejected => 5,
  };

  /// The green line at the bottom of a Submitted report.
  String? get bannerMessage =>
      status == ReportStatus.submitted ? waitingForReviewMessage : null;

  // ---- Timeline rows ----------------------------------------------------

  /// The steps that happened, in order, then the steps still to come
  /// (dimmed, "Upcoming").
  ///
  /// If a report returns to Needs More Information more than once, each
  /// request is its own row, numbered "(request 1)", "(request 2)".
  List<TimelineRow> get rows {
    final ReportTimeline? t = _timeline;
    if (t == null) return const [];

    final int requestCount = t.entries
        .where((e) => e.kind == TimelineKind.needsMoreInformation)
        .length;
    int requestNumber = 0;

    final List<TimelineRow> result = [];
    for (int i = 0; i < t.entries.length; i++) {
      final TimelineEntry entry = t.entries[i];
      final bool isLast = i == t.entries.length - 1;
      final bool isRequest = entry.kind == TimelineKind.needsMoreInformation;

      String title = entry.kind.label;
      if (isRequest) {
        requestNumber++;
        if (requestCount > 1) title = '$title (request $requestNumber)';
      }

      final String when = TrackingDates.shortDateTime(entry.at);
      final String? message = entry.message;

      result.add(
        TimelineRow(
          title: title,
          detail: message == null || message.isEmpty
              ? when
              : '$when · $message',
          note: isLast ? _currentNote(t.status) : null,
          state: isLast ? _lastState(t.status) : TimelineRowState.done,
          isCurrent: isLast,
          // Only a request still waiting for an answer shows its card.
          request: isRequest && (entry.request?.isOpen ?? false)
              ? entry.request
              : null,
        ),
      );
    }

    for (final String label in _upcoming(t)) {
      result.add(
        TimelineRow(
          title: label,
          detail: 'Upcoming',
          state: TimelineRowState.pending,
        ),
      );
    }
    return result;
  }

  static TimelineRowState _lastState(ReportStatus status) => switch (status) {
    ReportStatus.needsMoreInformation ||
    ReportStatus.verified => TimelineRowState.awaiting,
    ReportStatus.rejected => TimelineRowState.rejected,
    _ => TimelineRowState.done,
  };

  static String? _currentNote(ReportStatus status) => switch (status) {
    ReportStatus.underReview => reviewingMessage,
    ReportStatus.verified => verifiedMessage,
    _ => null,
  };

  static List<String> _upcoming(ReportTimeline t) {
    final bool hadRequest = t.entries.any(
      (e) => e.kind == TimelineKind.needsMoreInformation,
    );
    const String review = 'Under Review';
    const String request = 'Needs More Information';
    const String verified = 'Verified';
    const String resolved = 'Resolved';
    return switch (t.status) {
      ReportStatus.submitted => const [review, request, verified, resolved],
      ReportStatus.underReview =>
        hadRequest
            ? const [verified, resolved]
            : const [request, verified, resolved],
      ReportStatus.needsMoreInformation => const [review, verified, resolved],
      ReportStatus.verified => const [resolved],
      ReportStatus.resolved || ReportStatus.rejected => const [],
    };
  }

  /// "Deadline: Nov 16, 2026 · 3 days left" or "... · Deadline Passed".
  String deadlineLabel(InformationRequest request) =>
      TrackingDates.deadlineLabel(request.dueAt, now);

  // ---- Report details and rejection ------------------------------------

  /// The Report details card: Type, Occurred, Where, Evidence. Rows with no
  /// value are left out.
  List<({String label, String value})> get detailRows {
    final ReportTimeline? t = _timeline;
    if (t == null) return const [];
    final d = t.details;
    return [
      (label: 'Type', value: d.type),
      (label: 'Occurred', value: TrackingDates.mediumDateTime(d.occurredAt)),
      if (d.where != null && d.where!.isNotEmpty)
        (label: 'Where', value: d.where!),
      if (d.evidenceSummary != null && d.evidenceSummary!.isNotEmpty)
        (label: 'Evidence', value: d.evidenceSummary!),
    ];
  }

  /// The reason and explanation of a Rejected report, or null.
  ReportRejection? get rejection =>
      status == ReportStatus.rejected ? _timeline?.rejection : null;

  // ---- Which buttons to offer ------------------------------------------

  /// Withdraw or Delete Report: only while Submitted. From Under Review the
  /// option is gone.
  bool get canWithdraw => status == ReportStatus.submitted;

  /// Add More Evidence: while Needs More Information. The button stays
  /// after the deadline so the user sees why they cannot answer
  /// ("The response deadline has passed."); the backend decides.
  bool get canAddEvidence =>
      status == ReportStatus.needsMoreInformation &&
      _timeline?.openRequest != null;

  /// View Evidence: when files are attached.
  bool get canViewEvidence => (_timeline?.evidenceCount ?? 0) > 0;

  /// View Outcome: only for Resolved.
  bool get canViewOutcome => status == ReportStatus.resolved;

  /// Start a New Report: only for Rejected.
  bool get canStartNewReport => status == ReportStatus.rejected;

  // ---- Withdraw ---------------------------------------------------------

  /// "Withdraw or Delete Report" opens the confirmation sheet.
  void askWithdraw() {
    if (!canWithdraw || _sheet != WithdrawSheet.closed) return;
    _sheet = WithdrawSheet.confirm;
    notifyIfAlive();
  }

  /// Cancel, or the sheet's "Back to Status Timeline". Ignored while the
  /// withdrawal is running.
  void closeWithdrawSheet() {
    if (_sheet == WithdrawSheet.withdrawing) return;
    _sheet = WithdrawSheet.closed;
    notifyIfAlive();
  }

  /// "Withdraw", and Retry after an error. On success the page closes and
  /// My Reports shows "Report removed from your reports."
  Future<void> confirmWithdraw() async {
    if (_sheet == WithdrawSheet.withdrawing) return;
    _sheet = WithdrawSheet.withdrawing;
    notifyIfAlive();

    try {
      await _source.withdraw(reportId);
      _sheet = WithdrawSheet.closed;
      if (navigator.mounted) navigator.pop(TrackingResult.withdrawn);
    } on TrackingException catch (error) {
      noteFailure(error);
      switch (error.failure) {
        case TrackingFailure.cannotWithdraw:
          // The report moved on while the sheet was open: say so, and show
          // the real status behind the sheet.
          _sheet = WithdrawSheet.cannotWithdraw;
          unawaited(refresh());
        case TrackingFailure.sessionExpired ||
            TrackingFailure.accessBlocked ||
            TrackingFailure.accountSuspended:
          _sheet = WithdrawSheet.closed;
        default:
          _sheet = WithdrawSheet.failed;
      }
      notifyIfAlive();
    } catch (error) {
      debugPrint('Withdraw error: $error');
      _sheet = WithdrawSheet.failed;
      notifyIfAlive();
    }
  }

  // ---- Navigation -------------------------------------------------------

  /// Opens Add More Evidence. When it closes the timeline reloads, so it
  /// shows Under Review after the user answered.
  Future<void> addMoreEvidence() async {
    if (!canAddEvidence) return;
    await _pages.open(AppRoutes.addMoreEvidence, arguments: reportId);
    if (!isDisposed) await refresh();
  }

  /// "View Evidence": the files with type, name and upload date.
  Future<void> viewEvidence() =>
      _pages.open(AppRoutes.evidenceList, arguments: reportId);

  /// "View Outcome" of a Resolved report.
  Future<void> viewOutcome() =>
      _pages.open(AppRoutes.reportOutcome, arguments: reportId);

  /// "Start a New Report" after a rejection. A new report with its own
  /// reference number; the rejected one stays in the account.
  Future<void> startNewReport() => _pages.open(AppRoutes.reportForm);

  /// "Back to My Reports" (also on Access Blocked, where My Reports may
  /// not be in the stack).
  void backToMyReports() => _tabs.open(ReporterTab.myReports);

  void openTab(ReporterTab tab) => _tabs.open(tab);

  /// Back returns to My Reports.
  void goBack() => navigator.maybePop();
}
