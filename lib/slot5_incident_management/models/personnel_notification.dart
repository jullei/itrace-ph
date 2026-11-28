/// What a notification is about. It decides which screen it opens.
enum NotificationKind {
  /// A report is waiting for review. Opens its Report Detail (5.3).
  newReport,

  /// Possible related incidents were found. Opens Related (6.1).
  relatedIncidents,

  /// Someone opened a report's evidence. Opens the report (6.7).
  evidenceOpened,
}

/// One notification on Figma 5.11 Personnel Notifications.
///
/// The app only shows these: nothing is delivered, and nothing about them
/// is saved.
class PersonnelNotification {
  const PersonnelNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.message,
    required this.receivedAt,
    required this.reportReference,
    this.isUnread = false,
  });

  /// For example "notif-0124-new".
  final String id;
  final NotificationKind kind;

  /// For example "New report submitted".
  final String title;
  final String message;

  /// When it arrived. Shown as "12m ago".
  final DateTime receivedAt;

  /// The report it is about, for example "ITP-2026-0124".
  final String reportReference;

  /// Unread when it arrived. Marking as read happens on screen only.
  final bool isUnread;
}
