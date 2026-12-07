import 'package:flutter/widgets.dart';

import '../../shared/models/reporter_tab.dart';
import '../../shared/utils/reporter_tabs.dart';
import '../models/evidence_item.dart';
import '../models/evidence_list_data.dart';
import '../services/report_timeline_source.dart';
import '../utils/tracking_dates.dart';
import 'tracking_controller.dart';

/// The Evidence List of one report (Figma "Evidence List", opened with View
/// Evidence on the Status Timeline).
///
/// Lists the files with file type, file name and upload date. Files added
/// after an officer's request are marked "Added After Request". The user can
/// open only the evidence of their own report, and viewing changes nothing.
class EvidenceListController extends TrackingController {
  EvidenceListController(
    NavigatorState navigator,
    this.reportId, {
    ReportTimelineSource? source,
    DateTime Function()? clock,
  }) : _source = source ?? reportTimelineSource,
       _tabs = ReporterTabs(navigator),
       super(navigator, clock: clock);

  final String reportId;
  final ReportTimelineSource _source;
  final ReporterTabs _tabs;

  static const String unableToLoadMessage =
      'Unable to load this report. Check your connection and try again.';
  static const String addedAfterRequestLabel = 'Added After Request';

  EvidenceListData? _data;

  EvidenceListData? get data => _data;

  /// The report title and reference in the header, once loaded.
  String get title => _data?.title ?? '';
  String get reference => _data?.reference ?? '';

  List<EvidenceItem> get items => _data?.items ?? const [];

  bool get hasLoadError => _data == null && errorMessage != null && !_blocked;

  bool get _blocked => isSessionExpired || isAccessBlocked;

  Future<void> load() => runTracked(() async {
    _data = await _source.loadEvidence(reportId);
  });

  Future<void> retry() => load();

  /// "PNG · Uploaded Nov 12"
  String subtitle(EvidenceItem item) =>
      '${item.fileType} · Uploaded ${TrackingDates.shortDate(item.uploadedAt)}';

  void openTab(ReporterTab tab) => _tabs.open(tab);

  void goBack() => navigator.maybePop();

  /// "Back to My Reports" on Access Blocked.
  void backToMyReports() => _tabs.open(ReporterTab.myReports);
}
