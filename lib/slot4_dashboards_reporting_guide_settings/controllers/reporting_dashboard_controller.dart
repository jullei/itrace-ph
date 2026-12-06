import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/models/report_form_request.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/reporting_tabs.dart';
import '../../shared/widgets/reporting_bottom_nav.dart';
import '../../slot1_public_access/models/account.dart';
import '../models/reporting_dashboard.dart';
import '../services/reporting_dashboard_source.dart';
import '../services/signed_in_reporting_user.dart';

/// Where the dashboard's data is.
enum DashboardLoad { loading, loaded, failed }

/// The Reporting User Dashboard (Final Paper 2.3.4.1): loads the user's own
/// counts, banner, draft and recent report, and opens every reporting
/// function.
///
/// The data is read again every time the dashboard is shown, so the counts
/// are never older than the last visit.
class ReportingDashboardController extends ChangeNotifier {
  ReportingDashboardController(
    NavigatorState navigator, {
    this.profile,
    ReportingDashboardSource? source,
    DateTime Function()? clock,
  }) : _pages = PageOpener(navigator),
       _tabs = ReportingTabs(navigator),
       _source = source ?? reportingDashboardSource,
       _clock = clock ?? DateTime.now {
    // The other tabs open without arguments; they find the account here.
    if (profile != null) SignedInReportingUser.current = profile;
  }

  /// The account from the log in, when the app has it.
  final AccountProfile? profile;

  final PageOpener _pages;
  final ReportingTabs _tabs;
  final ReportingDashboardSource _source;
  final DateTime Function() _clock;

  DashboardLoad _state = DashboardLoad.loading;
  ReportingDashboard? _data;
  int _loads = 0;
  bool _isDisposed = false;

  DashboardLoad get state => _state;

  /// The loaded dashboard, or null until the first load succeeds.
  ReportingDashboard? get data => _state == DashboardLoad.failed ? null : _data;

  /// "Gabrielle": the user's first name, for the greeting.
  String get firstName {
    final ReportingDashboard? loaded = _data;
    if (loaded != null && loaded.firstName.trim().isNotEmpty) {
      return loaded.firstName.trim();
    }
    final String name = profile?.name.trim() ?? '';
    return name.isEmpty ? '' : name.split(RegExp(r'\s+')).first;
  }

  /// "GL" for Gabrielle Lim.
  String get initials {
    final ReportingDashboard? loaded = _data;
    if (loaded != null && loaded.firstName.trim().isNotEmpty) {
      return AccountProfile.initialsOf(
        '${loaded.firstName} ${loaded.surname}',
      );
    }
    return AccountProfile.initialsOf(profile?.name ?? '');
  }

  /// The number on the bell: "99+" above 99, nothing when there are none.
  String? get unreadBadge {
    final int unread = _data?.unreadNotifications ?? 0;
    if (unread <= 0) return null;
    return unread > 99 ? '99+' : '$unread';
  }

  /// The second line of the Action Needed banner, or null for no banner.
  String? get actionNeededText {
    final List<ActionNeededReport> reports = data?.actionNeeded ?? const [];
    if (reports.isEmpty) return null;
    if (reports.length > 1) {
      return '${reports.length} reports need more information';
    }
    final ActionNeededReport report = reports.single;
    final DateTime? deadline = report.responseDeadline;
    return deadline == null
        ? report.referenceNo
        : '${report.referenceNo} · '
              '${DashboardDates.respondWithin(deadline, _clock())}';
  }

  /// "Online shopping scam · saved Nov 21", or null for no draft card.
  String? get draftText {
    final DraftSummary? draft = data?.draft;
    if (draft == null) return null;
    final String category = draft.category ?? 'No category yet';
    return '$category · saved ${DashboardDates.short(draft.lastSaved)}';
  }

  /// "ITP-2026-0118 · Updated Nov 26" for the Recent Activity card.
  String? get recentMeta {
    final RecentReport? recent = data?.recent;
    if (recent == null) return null;
    return '${recent.referenceNo} · '
        'Updated ${DashboardDates.short(recent.updatedAt)}';
  }

  /// Reads the dashboard. Shows the loading state only the first time; a
  /// refresh keeps the current numbers until the new ones arrive.
  Future<void> load() async {
    final int ticket = ++_loads;
    if (_data == null || _state == DashboardLoad.failed) {
      _state = DashboardLoad.loading;
      _notify();
    }
    try {
      final ReportingDashboard loaded = await _source.load(profile);
      if (_isDisposed || ticket != _loads) return;
      _data = loaded;
      _state = DashboardLoad.loaded;
    } catch (_) {
      if (_isDisposed || ticket != _loads) return;
      _state = DashboardLoad.failed;
    }
    _notify();
  }

  Future<void> retry() => load();

  // Report Now and Submit Incident Report open the report form (Slot 2).
  Future<void> reportNow() => _openThenRefresh(AppRoutes.reportForm);

  Future<void> openNotifications() =>
      _openThenRefresh(AppRoutes.reportingNotifications);

  /// One report: its Status Timeline. More than one: My Reports.
  Future<void> openActionNeeded() async {
    final List<ActionNeededReport> reports = data?.actionNeeded ?? const [];
    if (reports.isEmpty) return;
    if (reports.length > 1) {
      _tabs.open(ReportingTab.myReports);
      return;
    }
    await _openThenRefresh(
      AppRoutes.statusTimeline,
      arguments: reports.single.reportId,
    );
  }

  /// Opens the draft in the report form (Slot 2).
  Future<void> openDraft() async {
    final DraftSummary? draft = data?.draft;
    if (draft == null) return;
    await _openThenRefresh(
      AppRoutes.reportForm,
      arguments: ReportFormRequest(draftId: draft.reportId),
    );
  }

  /// Opens the Status Timeline of the most recent report (Slot 3).
  Future<void> openRecent() async {
    final RecentReport? recent = data?.recent;
    if (recent == null) return;
    await _openThenRefresh(AppRoutes.statusTimeline, arguments: recent.reportId);
  }

  void openMyReports() => _tabs.open(ReportingTab.myReports);
  void openGuide() => _tabs.open(ReportingTab.guide);
  void openProfile() => _tabs.open(ReportingTab.profile);
  void selectTab(ReportingTab tab) => _tabs.open(tab);

  /// The public Explore content, while the user stays logged in.
  Future<void> openExplore() => _pages.open(AppRoutes.signedInExplore);

  Future<void> _openThenRefresh(String route, {Object? arguments}) async {
    await _pages.open(route, arguments: arguments);
    if (!_isDisposed) await load();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
