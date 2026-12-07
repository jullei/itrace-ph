import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/models/reporter_tab.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/reporter_tabs.dart';
import '../models/draft_report.dart';
import '../models/report_list_filter.dart';
import '../models/tracked_report.dart';
import '../models/tracking_result.dart';
import '../services/report_list_source.dart';
import '../utils/tracking_dates.dart';
import 'tracking_controller.dart';

/// What My Reports shows (Final Paper 2.3.3.1, Figma "My Reports").
enum MyReportsViewState {
  /// Skeleton cards while the list loads.
  loading,

  /// "Unable to load your reports. ..." with Retry. The list is hidden.
  error,

  /// "Session expired" with Log in again.
  sessionExpired,

  /// No reports and no drafts: "No Reports Yet" with Start a Report.
  empty,

  /// A filter with no reports: "No reports with this status." with Show All.
  filterEmpty,

  /// Only drafts: the Drafts section and "You have not submitted any
  /// reports yet."
  draftsOnly,

  /// Drafts (under All) and report cards.
  content,
}

/// The My Reports list: filters, drafts, paging and opening a report.
///
/// Loads the 20 most recent reports first, then more as the user reaches
/// the end ([loadMore]). The list belongs to the signed-in user; the
/// backend never returns another user's reports.
class MyReportsController extends TrackingController {
  MyReportsController(
    NavigatorState navigator, {
    ReportListSource? source,
    DateTime Function()? clock,
  }) : _source = source ?? reportListSource,
       _pages = PageOpener(navigator),
       _tabs = ReporterTabs(navigator),
       super(navigator, clock: clock);

  final ReportListSource _source;
  final PageOpener _pages;
  final ReporterTabs _tabs;

  static const int pageSize = 20;

  static const String unableToLoadMessage =
      'Unable to load your reports. Check your connection and try again.';
  static const String unableToLoadMoreMessage =
      'Unable to load more reports. Check your connection and try again.';
  static const String reportRemovedMessage =
      'Report removed from your reports.';

  ReportListFilter _filter = ReportListFilter.all;
  List<TrackedReport> _reports = const [];
  List<DraftReport> _drafts = const [];
  int _total = 0;
  int _actionNeeded = 0;
  bool _hasMore = false;

  bool _hasLoaded = false;
  bool _isLoadingList = false;
  bool _isLoadingMore = false;
  bool _loadMoreFailed = false;
  String? _listError;

  /// Changes with every first-page load, so an answer that arrives after
  /// the filter changed is ignored.
  int _generation = 0;

  String? _toast;

  ReportListFilter get filter => _filter;
  List<TrackedReport> get reports => _reports;
  List<DraftReport> get drafts => _drafts;

  /// A delete is running. (Loading the list is [isLoadingList].)
  bool get isBusy => isLoading;
  bool get isLoadingList => _isLoadingList;
  bool get isLoadingMore => _isLoadingMore;

  /// The text for the error state, or null.
  String? get listErrorMessage => _listError;

  /// Loading the next page failed: show [unableToLoadMoreMessage] and Retry
  /// at the end of the list. The loaded reports stay.
  bool get loadMoreFailed => _loadMoreFailed;

  bool get hasMore => _hasMore;

  MyReportsViewState get viewState {
    if (isSessionExpired) return MyReportsViewState.sessionExpired;
    if (!_hasLoaded) {
      return _listError != null
          ? MyReportsViewState.error
          : MyReportsViewState.loading;
    }
    if (_reports.isEmpty) {
      if (_filter != ReportListFilter.all) {
        return MyReportsViewState.filterEmpty;
      }
      return _drafts.isEmpty
          ? MyReportsViewState.empty
          : MyReportsViewState.draftsOnly;
    }
    return MyReportsViewState.content;
  }

  /// The filter row is hidden when the user has nothing at all.
  bool get showFilters =>
      viewState != MyReportsViewState.empty &&
      viewState != MyReportsViewState.sessionExpired;

  /// Drafts appear only under All, in their own section at the top.
  bool get showDrafts =>
      _filter == ReportListFilter.all &&
      _drafts.isNotEmpty &&
      (viewState == MyReportsViewState.content ||
          viewState == MyReportsViewState.draftsOnly);

  /// Under the title: "5 reports · 1 needs your action" under All,
  /// "1 Report" or "0 Reports" otherwise. Null until loaded.
  String? get subtitle {
    if (!_hasLoaded) return null;
    final String noun = _total == 1 ? 'Report' : 'Reports';
    if (_filter != ReportListFilter.all || _total == 0) {
      return '$_total $noun';
    }
    final String count = '$_total ${noun.toLowerCase()}';
    return _actionNeeded > 0
        ? '$count · $_actionNeeded needs your action'
        : count;
  }

  // ---- Loading ----------------------------------------------------------

  /// First load, and Retry after an error.
  Future<void> load() => _loadFirstPage(showSkeleton: true);

  /// Pull down to refresh. Keeps the list on screen while it loads.
  Future<void> refresh() => _loadFirstPage(showSkeleton: false);

  Future<void> retry() => load();

  Future<void> _loadFirstPage({required bool showSkeleton}) async {
    final int generation = ++_generation;
    if (showSkeleton) _hasLoaded = false;
    _isLoadingList = true;
    _isLoadingMore = false;
    _loadMoreFailed = false;
    _listError = null;
    clearFailure();
    notifyIfAlive();

    try {
      final page = await _source.loadReports(
        status: _filter.status,
        offset: 0,
        limit: pageSize,
      );
      if (generation != _generation) return;
      _reports = page.reports;
      _drafts = page.drafts;
      _total = page.totalCount;
      _actionNeeded = page.actionNeededCount;
      _hasMore = page.hasMore;
      _hasLoaded = true;
    } catch (error) {
      if (generation != _generation) return;
      _logUnexpected(error);
      noteFailure(error);
      // Hidden, not stale: no wrong list and no empty state (Paper 2.3.3.1).
      _reports = const [];
      _drafts = const [];
      _hasLoaded = false;
      _listError = unableToLoadMessage;
    } finally {
      if (generation == _generation) {
        _isLoadingList = false;
        notifyIfAlive();
      }
    }
  }

  /// Called when the user scrolls to the end of the list, and by Retry at
  /// the end of the list.
  Future<void> loadMore() async {
    if (!_hasLoaded || !_hasMore || _isLoadingMore || _isLoadingList) return;

    final int generation = _generation;
    _isLoadingMore = true;
    _loadMoreFailed = false;
    notifyIfAlive();

    try {
      final page = await _source.loadReports(
        status: _filter.status,
        offset: _reports.length,
        limit: pageSize,
      );
      if (generation != _generation) return;
      final Set<String> known = {for (final r in _reports) r.id};
      _reports = [
        ..._reports,
        ...page.reports.where((r) => !known.contains(r.id)),
      ];
      _total = page.totalCount;
      _hasMore = page.hasMore;
    } catch (error) {
      if (generation != _generation) return;
      _logUnexpected(error);
      noteFailure(error);
      _loadMoreFailed = true;
    } finally {
      if (generation == _generation) {
        _isLoadingMore = false;
        notifyIfAlive();
      }
    }
  }

  // ---- Filters ----------------------------------------------------------

  /// A filter only limits the list. It resets to All when the user leaves
  /// My Reports, because the controller is new each time.
  Future<void> selectFilter(ReportListFilter filter) async {
    if (filter == _filter) return;
    _filter = filter;
    await load();
  }

  /// "Show All" on the filter empty state.
  Future<void> showAll() => selectFilter(ReportListFilter.all);

  // ---- Card text --------------------------------------------------------

  /// "ITP-2026-0118 · Nov 12, 2026"
  String metaLine(TrackedReport report) =>
      '${report.reference} · ${TrackingDates.mediumDate(report.submittedAt)}';

  /// "2 files", or null when nothing is attached.
  String? filesLabel(TrackedReport report) => switch (report.evidenceCount) {
    0 => null,
    1 => '1 file',
    final int n => '$n files',
  };

  /// "Deadline: Nov 18, 2026 · 3 days left", or null.
  String? deadlineLabel(TrackedReport report) {
    final DateTime? deadline = report.deadline;
    return deadline == null ? null : TrackingDates.deadlineLabel(deadline, now);
  }

  /// "Last saved on Nov 21, 2026"
  String savedLabel(DraftReport draft) =>
      'Last saved on ${TrackingDates.mediumDate(draft.lastSavedAt)}';

  // ---- Actions ----------------------------------------------------------

  /// Opens the Status Timeline. When it closes the list reloads, because
  /// the status may have changed or the report was withdrawn.
  Future<void> openReport(TrackedReport report) async {
    final Object? result = await _pages.openForResult(
      AppRoutes.reportTimeline,
      arguments: report.id,
    );
    if (isDisposed) return;
    if (result == TrackingResult.withdrawn) {
      _toast = reportRemovedMessage;
      notifyIfAlive();
    }
    await refresh();
  }

  /// A draft opens in the report form (Slot 2), where it can be edited and
  /// submitted.
  Future<void> openDraft(DraftReport draft) async {
    await _pages.open(AppRoutes.reportForm, arguments: draft.id);
    if (!isDisposed) await refresh();
  }

  /// "Start a Report" (empty state) and "+ New Report".
  Future<void> startReport() async {
    await _pages.open(AppRoutes.reportForm);
    if (!isDisposed) await refresh();
  }

  /// "Read the Reporting Guide" (empty state).
  Future<void> readGuide() => _pages.open(AppRoutes.reportingGuide);

  /// Deletes a draft after the view's "Delete this draft?" confirmation.
  /// Returns true when it was deleted. A failure shows in [errorMessage].
  Future<bool> deleteDraft(DraftReport draft) {
    return runTracked(() async {
      await _source.deleteDraft(draft.id);
      _drafts = _drafts.where((d) => d.id != draft.id).toList();
    });
  }

  /// A message to show once, for example "Report removed from your
  /// reports." Call [clearToast] after showing it.
  String? get toast => _toast;

  void clearToast() => _toast = null;

  void openTab(ReporterTab tab) => _tabs.open(tab);

  /// Back returns to the dashboard.
  void goBack() => navigator.maybePop();

  void _logUnexpected(Object error) {
    if (error is! Exception) debugPrint('My Reports error: $error');
  }
}
