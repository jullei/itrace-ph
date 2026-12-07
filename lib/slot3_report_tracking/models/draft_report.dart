class DraftReport {
  const DraftReport({
    required this.id,
    required this.title,
    required this.category,
    required this.lastSavedAt,
    this.evidenceCount = 0,
  });
  final String id, title, category;
  final DateTime lastSavedAt;
  final int evidenceCount;
  factory DraftReport.fromJson(Map<String, dynamic> j) => DraftReport(
    id: '${j['report_id'] ?? j['id'] ?? ''}',
    title: '${j['title'] ?? 'Untitled report'}',
    category: '${j['category'] ?? ''}',
    lastSavedAt:
        DateTime.tryParse('${j['last_saved_at'] ?? j['updated_at'] ?? ''}') ??
        DateTime.now(),
    evidenceCount: (j['evidence_count'] as num?)?.toInt() ?? 0,
  );
}
