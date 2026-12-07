import '../../shared/models/report_status.dart';
import '../models/evidence_item.dart';
import '../models/evidence_list_data.dart';
import '../models/information_request.dart';
import '../models/outcome_data.dart';
import '../models/report_timeline.dart';
import 'tracking_api.dart';

abstract interface class ReportTimelineSource {
  Future<ReportTimeline> loadTimeline(String id);
  Future<EvidenceListData> loadEvidence(String id);
  Future<OutcomeData> loadOutcome(String id);
  Future<void> withdraw(String id);
}

class SampleReportTimelineSource implements ReportTimelineSource {
  @override
  Future<ReportTimeline> loadTimeline(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final req = InformationRequest(
      id: 'sample-request-1',
      reason: 'Missing payment proof',
      infoNeeded: 'Please provide a screenshot of the transaction receipt.',
      dueAt: DateTime(2026, 12, 10),
      requestedAt: DateTime(2026, 12, 7),
      guidanceMessage: 'Make sure the reference number is visible.',
    );
    return ReportTimeline(
      id: id,
      reference: id == 'sample-r2' ? 'ITP-2026-0097' : 'ITP-2026-0118',
      title: id == 'sample-r2'
          ? 'Phishing link received through SMS'
          : 'Suspicious GCash transaction',
      status: id == 'sample-r2'
          ? ReportStatus.resolved
          : ReportStatus.needsMoreInformation,
      entries: [
        TimelineEntry(
          kind: TimelineKind.submitted,
          at: DateTime(2026, 11, 18),
          message: 'Your report was received.',
        ),
        TimelineEntry(
          kind: TimelineKind.underReview,
          at: DateTime(2026, 11, 19),
          message: 'Review started.',
        ),
        if (id != 'sample-r2')
          TimelineEntry(
            kind: TimelineKind.needsMoreInformation,
            at: DateTime(2026, 12, 7),
            message: 'Additional information requested.',
            request: req,
          ),
      ],
      details: TimelineDetails(
        type: 'Online transaction',
        occurredAt: DateTime(2026, 11, 17),
        where: 'GCash',
      ),
      evidenceCount: 2,
      openRequest: id == 'sample-r2' ? null : req,
      rejection: null,
    );
  }

  @override
  Future<EvidenceListData> loadEvidence(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    return EvidenceListData(
      title: 'Suspicious GCash transaction',
      reference: 'ITP-2026-0118',
      items: [
        EvidenceItem(
          id: 'e1',
          fileName: 'transaction_receipt.png',
          fileType: 'PNG',
          uploadedAt: DateTime(2026, 11, 18),
        ),
        EvidenceItem(
          id: 'e2',
          fileName: 'account_screenshot.jpg',
          fileType: 'JPG',
          uploadedAt: DateTime(2026, 12, 7),
          addedAfterRequest: true,
        ),
      ],
    );
  }

  @override
  Future<OutcomeData> loadOutcome(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    return OutcomeData(
      title: 'Phishing link received through SMS',
      reference: 'ITP-2026-0097',
      category: 'Phishing',
      submittedAt: DateTime(2026, 10, 21),
      resolvedAt: DateTime(2026, 11, 18),
      message: null,
    );
  }

  @override
  Future<void> withdraw(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
  }
}

class HttpReportTimelineSource implements ReportTimelineSource {
  @override
  Future<ReportTimeline> loadTimeline(String id) async {
    final j = await TrackingApi.get('/reports/$id/timeline');
    final r = (j['report'] as Map).cast<String, dynamic>();
    final status =
        ReportStatus.fromApi(r['status'] as String?) ?? ReportStatus.submitted;
    final requests = <String, InformationRequest>{};
    for (final x in (j['requests'] as List? ?? const [])) {
      if (x is Map<String, dynamic>) {
        final q = InformationRequest.fromJson(x);
        requests[q.id] = q;
      }
    }
    final entries = <TimelineEntry>[];
    for (final x in (j['events'] as List? ?? const [])) {
      if (x is Map<String, dynamic>) {
        final kind = TimelineKind.fromApi(x['event_type'] as String?);
        final requestId = x['request_id']?.toString();
        entries.add(
          TimelineEntry(
            kind: kind,
            at: DateTime.tryParse('${x['created_at']}') ?? DateTime.now(),
            message: x['message'] as String?,
            request: requestId == null ? null : requests[requestId],
          ),
        );
      }
    }
    final details = (j['details'] as Map?)?.cast<String, dynamic>() ?? {};
    final rej = (j['rejection'] as Map?)?.cast<String, dynamic>();
    final open = requests.values.where((q) => q.isOpen).toList();
    return ReportTimeline(
      id: id,
      reference: '${r['reference_no'] ?? ''}',
      title: '${r['title'] ?? ''}',
      status: status,
      entries: entries,
      details: TimelineDetails(
        type: '${details['category'] ?? ''}',
        occurredAt:
            DateTime.tryParse('${details['incident_at']}') ?? DateTime.now(),
        where: details['where'] as String?,
        evidenceSummary: details['evidence_summary'] as String?,
      ),
      evidenceCount: (j['evidence_count'] as num?)?.toInt() ?? 0,
      openRequest: open.isEmpty ? null : open.last,
      rejection: rej == null
          ? null
          : ReportRejection(
              reason: '${rej['reason'] ?? ''}',
              explanation: '${rej['explanation'] ?? ''}',
            ),
    );
  }

  @override
  Future<EvidenceListData> loadEvidence(String id) async {
    final j = await TrackingApi.get('/reports/$id/evidence');
    final r = (j['report'] as Map).cast<String, dynamic>();
    return EvidenceListData(
      title: '${r['title'] ?? ''}',
      reference: '${r['reference_no'] ?? ''}',
      items: [
        for (final x in (j['files'] as List? ?? const []))
          if (x is Map<String, dynamic>) EvidenceItem.fromJson(x),
      ],
    );
  }

  @override
  Future<OutcomeData> loadOutcome(String id) async {
    final j = await TrackingApi.get('/reports/$id/outcome');
    final r = (j['report'] as Map).cast<String, dynamic>();
    final o = (j['outcome'] as Map?)?.cast<String, dynamic>() ?? {};
    return OutcomeData(
      title: '${r['title'] ?? ''}',
      reference: '${r['reference_no'] ?? ''}',
      category: '${r['category'] ?? ''}',
      submittedAt: DateTime.tryParse('${r['submitted_at']}') ?? DateTime.now(),
      resolvedAt: DateTime.tryParse('${o['resolved_at']}') ?? DateTime.now(),
      message: o['outcome_message'] as String?,
    );
  }

  @override
  Future<void> withdraw(String id) async {
    await TrackingApi.post('/reports/$id/withdraw');
  }
}

final ReportTimelineSource reportTimelineSource = TrackingApi.isLive
    ? HttpReportTimelineSource()
    : SampleReportTimelineSource();
