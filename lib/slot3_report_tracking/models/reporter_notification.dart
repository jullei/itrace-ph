enum NotificationKind {
  reportSubmitted,
  statusUnderReview,
  statusNeedsMoreInformation,
  statusVerified,
  statusRejected,
  statusResolved,
  infoReceivedByOfficer,
  scamAlert,
  safetyAdvisory,
  systemAnnouncement,
  unknown;

  bool get isAboutReport => {
    NotificationKind.reportSubmitted,
    NotificationKind.statusUnderReview,
    NotificationKind.statusNeedsMoreInformation,
    NotificationKind.statusVerified,
    NotificationKind.statusRejected,
    NotificationKind.statusResolved,
    NotificationKind.infoReceivedByOfficer,
  }.contains(this);

  bool get hasDetailPage =>
      this == NotificationKind.scamAlert ||
      this == NotificationKind.systemAnnouncement;

  static NotificationKind fromApi(String? s) => switch (s) {
    'report_submitted' => NotificationKind.reportSubmitted,
    'status_under_review' => NotificationKind.statusUnderReview,
    'status_needs_more_information' =>
      NotificationKind.statusNeedsMoreInformation,
    'status_verified' => NotificationKind.statusVerified,
    'status_rejected' => NotificationKind.statusRejected,
    'status_resolved' => NotificationKind.statusResolved,
    'info_received_by_officer' => NotificationKind.infoReceivedByOfficer,
    'scam_alert' => NotificationKind.scamAlert,
    'safety_advisory' => NotificationKind.safetyAdvisory,
    'system_announcement' => NotificationKind.systemAnnouncement,
    _ => NotificationKind.unknown,
  };
}

class ReporterNotification {
  const ReporterNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
    this.reportId,
    this.alertId,
  });

  final String id;
  final String title;
  final String body;
  final NotificationKind kind;
  final DateTime createdAt;
  final bool isRead;
  final String? reportId;
  final String? alertId;

  ReporterNotification copyWith({bool? isRead}) => ReporterNotification(
    id: id,
    kind: kind,
    title: title,
    body: body,
    createdAt: createdAt,
    isRead: isRead ?? this.isRead,
    reportId: reportId,
    alertId: alertId,
  );

  factory ReporterNotification.fromJson(Map<String, dynamic> j) =>
      ReporterNotification(
        id: '${j['notification_id'] ?? j['id'] ?? ''}',
        kind: NotificationKind.fromApi(j['type'] as String?),
        title: '${j['title'] ?? ''}',
        body: '${j['body'] ?? ''}',
        createdAt:
            DateTime.tryParse('${j['created_at'] ?? ''}') ?? DateTime.now(),
        isRead: j['read_at'] != null || j['is_read'] == true,
        reportId: j['report_id'] as String?,
        alertId: j['alert_id'] as String?,
      );
}
