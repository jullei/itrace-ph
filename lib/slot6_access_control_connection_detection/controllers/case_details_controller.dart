import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/case_activity.dart';
import '../models/case_link.dart';
import '../models/case_report.dart';
import '../models/incident_case.dart';
import '../services/incident_case_source.dart';
import 'related_links_session.dart';

/// Handles Figma 6.6 Case Details.
///
/// Shows a sample case plus any reports linked into it in this session.
/// Nothing is saved and no one is notified.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class CaseDetailsController extends ChangeNotifier {
  CaseDetailsController(
    NavigatorState navigator,
    this._session,
    this._case, {
    DateTime Function()? clock,
    IncidentCaseSource? cases,
  }) : _navigator = navigator,
       _cases = cases ?? incidentCaseSource,
       _pages = PageOpener(navigator),
       _tabs = PersonnelTabs(navigator),
       _clock = clock ?? DateTime.now {
    _session.addListener(notifyListeners);
  }

  final IncidentCaseSource _cases;
  final NavigatorState _navigator;
  final PageOpener _pages;
  final PersonnelTabs _tabs;
  final DateTime Function() _clock;

  /// Shared with other screens. This controller does not own it.
  final RelatedLinksSession _session;

  /// The case before anything was linked. Replaced after Add Report.
  IncidentCase _case;

  /// A report added with Add Report in this visit, for the green banner.
  String? _addedReference;

  List<CaseLink> get _links => _session.linksInto(_case.caseNumber);

  /// The case with this session's linked reports at the top, newest first.
  IncidentCase get incidentCase {
    IncidentCase current = _case;
    for (final link in _links) {
      final CaseReport? report = _cases.findLinkableReport(link.addedReference);
      if (report != null) current = current.withReportAdded(report);
    }
    return current;
  }

  /// References linked in this session, shown highlighted.
  Set<String> get newlyLinked => {
    for (final link in _links) link.addedReference,
  };

  /// Figma 6.6's green banner, after a link in this session.
  bool get hasUpdate => _links.isNotEmpty || _addedReference != null;

  /// For example "Case updated · ITP-2026-0131 linked".
  String get updateTitle => _links.isEmpty
      ? 'Case updated · $_addedReference added'
      : 'Case updated · ${[for (final link in _links) link.addedReference].join(', ')} linked';

  /// What happened in this session. Nothing else is shown: there is no
  /// saved audit trail, and no one was notified.
  List<CaseActivity> get activity => [
    for (final link in _links.reversed)
      CaseActivity(
        title: 'Link confirmed · ${link.confirmedBy}',
        detail:
            '${link.addedReference} added · ${_timeLabel(link.confirmedAt)}',
      ),
  ];

  /// "Today 10:42", or "Nov 27, 10:42" on another day.
  String _timeLabel(DateTime at) {
    final DateTime now = _clock();
    final String time =
        '${at.hour.toString().padLeft(2, '0')}:'
        '${at.minute.toString().padLeft(2, '0')}';
    final bool isToday =
        at.year == now.year && at.month == now.month && at.day == now.day;
    return isToday
        ? 'Today $time'
        : '${CaseReport.months[at.month - 1]} ${at.day}, $time';
  }

  /// Only the dashboard is below, so Back returns to it.
  void goBack() => _navigator.maybePop();

  /// Same as the Home tab: leaves exactly one dashboard.
  void goHome() => _tabs.open(PersonnelTab.home);

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  /// Opens Add Report. It closes with the added reference, and the case is
  /// then the one the server returned.
  Future<void> addReport() async {
    final Object? added = await _pages.openForResult(
      AppRoutes.addReport,
      arguments: _case.caseNumber,
    );
    if (added is! String) return;
    _addedReference = added;
    _case = _cases.find(_case.caseNumber) ?? _case;
    notifyListeners();
  }

  /// Figma 6.7 or 6.8 for reports with details; the router shows a
  /// placeholder for the others. A double tap opens one page.
  Future<void> openReport(String reference) =>
      _pages.open(AppRoutes.reportAccess, arguments: reference);

  @override
  void dispose() {
    _session.removeListener(notifyListeners);
    super.dispose();
  }
}
