import '../../shared/models/report_status.dart';

class TrackedReport {
  const TrackedReport({
    required this.id,
    required this.reference,
    required this.title,
    required this.category,
    required this.status,
    required this.submittedAt,
    this.evidenceCount = 0,
    this.responseDeadline,
  });
  final String id, reference, title, category;
  final ReportStatus status;
  final DateTime submittedAt;
  final int evidenceCount;
  final DateTime? responseDeadline;
  DateTime? get deadline => responseDeadline;
  factory TrackedReport.fromJson(Map<String, dynamic> j) => TrackedReport(
    id: '${j['report_id'] ?? j['id'] ?? ''}',
    reference: '${j['reference_no'] ?? j['reference'] ?? ''}',
    title: '${j['title'] ?? ''}',
    category: '${j['category'] ?? ''}',
    status:
        ReportStatus.fromApi(j['status'] as String?) ?? ReportStatus.submitted,
    submittedAt:
        DateTime.tryParse('${j['submitted_at'] ?? j['last_saved_at'] ?? ''}') ??
        DateTime.now(),
    evidenceCount: (j['evidence_count'] as num?)?.toInt() ?? 0,
    responseDeadline: DateTime.tryParse('${j['response_deadline'] ?? ''}'),
  );
}
