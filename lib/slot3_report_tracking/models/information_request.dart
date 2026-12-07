class InformationRequest {
  const InformationRequest({
    required this.id,
    required this.reason,
    required this.infoNeeded,
    required this.dueAt,
    required this.requestedAt,
    this.guidanceMessage,
    this.isOpen = true,
  });
  final String id, reason, infoNeeded;
  final DateTime dueAt, requestedAt;
  final String? guidanceMessage;
  final bool isOpen;
  factory InformationRequest.fromJson(Map<String, dynamic> j) =>
      InformationRequest(
        id: '${j['request_id'] ?? j['id'] ?? ''}',
        reason: '${j['reason'] ?? ''}',
        infoNeeded: '${j['info_needed'] ?? ''}',
        dueAt: DateTime.tryParse('${j['due_at'] ?? ''}') ?? DateTime.now(),
        requestedAt:
            DateTime.tryParse('${j['requested_at'] ?? ''}') ?? DateTime.now(),
        guidanceMessage: j['guidance_message'] as String?,
        isOpen: j['responded_at'] == null && j['is_open'] != false,
      );
}
