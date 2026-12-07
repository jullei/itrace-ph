class EvidenceItem {
  const EvidenceItem({
    required this.id,
    required this.fileName,
    required this.fileType,
    required this.uploadedAt,
    this.addedAfterRequest = false,
  });
  final String id, fileName, fileType;
  final DateTime uploadedAt;
  final bool addedAfterRequest;
  factory EvidenceItem.fromJson(Map<String, dynamic> j) => EvidenceItem(
    id: '${j['evidence_id'] ?? j['id'] ?? ''}',
    fileName: '${j['file_name'] ?? ''}',
    fileType: '${j['file_type'] ?? ''}',
    uploadedAt:
        DateTime.tryParse('${j['uploaded_at'] ?? ''}') ?? DateTime.now(),
    addedAfterRequest:
        j['added_after_request'] == true || j['request_id'] != null,
  );
}
