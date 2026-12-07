import '../../shared/models/report_status.dart';
import '../models/draft_report.dart';
import '../models/report_list_page.dart';
import '../models/tracked_report.dart';
import 'tracking_api.dart';

abstract interface class ReportListSource {
  Future<ReportListPage> loadReports({
    ReportStatus? status,
    required int offset,
    required int limit,
  });
  Future<void> deleteDraft(String id);
}

class SampleReportListSource implements ReportListSource {
  final List<TrackedReport> _reports;
  final List<DraftReport> _drafts;
  SampleReportListSource({
    List<TrackedReport>? reports,
    List<DraftReport>? drafts,
  }) : _reports = reports ?? _sampleReports,
       _drafts = drafts ?? _sampleDrafts;
  @override
  Future<ReportListPage> loadReports({
    ReportStatus? status,
    required int offset,
    required int limit,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final filtered = status == null
        ? _reports
        : _reports.where((r) => r.status == status).toList();
    final page = filtered.skip(offset).take(limit).toList();
    final drafts = status == null ? _drafts : <DraftReport>[];
    return ReportListPage(
      reports: page,
      drafts: drafts,
      totalCount: filtered.length,
      actionNeededCount: _reports
          .where((r) => r.status == ReportStatus.needsMoreInformation)
          .length,
      hasMore: offset + page.length < filtered.length,
    );
  }

  @override
  Future<void> deleteDraft(String id) async {
    _drafts.removeWhere((d) => d.id == id);
  }
}

class HttpReportListSource implements ReportListSource {
  @override
  Future<ReportListPage> loadReports({
    ReportStatus? status,
    required int offset,
    required int limit,
  }) async {
    final j = await TrackingApi.get(
      '/reports',
      query: {
        'offset': '$offset',
        'limit': '$limit',
        if (status != null) 'status': status.apiValue,
      },
    );
    return ReportListPage(
      reports: [
        for (final x in (j['reports'] as List? ?? const []))
          if (x is Map<String, dynamic> && x['status'] != 'draft')
            TrackedReport.fromJson(x),
      ],
      drafts: [
        for (final x in (j['drafts'] as List? ?? const []))
          if (x is Map<String, dynamic>) DraftReport.fromJson(x),
      ],
      totalCount: (j['total_count'] as num?)?.toInt() ?? 0,
      actionNeededCount: (j['action_needed_count'] as num?)?.toInt() ?? 0,
      hasMore: j['has_more'] == true,
    );
  }

  @override
  Future<void> deleteDraft(String id) async {
    await TrackingApi.delete('/reports/$id/draft');
  }
}

final ReportListSource reportListSource = TrackingApi.isLive
    ? HttpReportListSource()
    : SampleReportListSource();
final List<TrackedReport> _sampleReports = [
  TrackedReport(
    id: 'sample-r1',
    reference: 'ITP-2026-0118',
    title: 'Suspicious GCash transaction',
    category: 'Online transaction',
    status: ReportStatus.needsMoreInformation,
    submittedAt: DateTime(2026, 11, 18),
    evidenceCount: 2,
    responseDeadline: DateTime(2026, 12, 10),
  ),
  TrackedReport(
    id: 'sample-r2',
    reference: 'ITP-2026-0097',
    title: 'Phishing link received through SMS',
    category: 'Phishing',
    status: ReportStatus.resolved,
    submittedAt: DateTime(2026, 10, 21),
    evidenceCount: 1,
  ),
];
final List<DraftReport> _sampleDrafts = [
  DraftReport(
    id: 'sample-d1',
    title: 'Online purchase concern',
    category: 'Online shopping',
    lastSavedAt: DateTime(2026, 12, 4),
  ),
];
