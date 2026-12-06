import 'personnel_notification.dart';

// STATIC SAMPLE DATA copied from Figma 5.11, for frontend demonstration only.
// These notifications were never sent, and nothing is logged.

/// SAMPLE notifications, newest first, with times relative to [now] as in
/// Figma ("12m ago", "1h ago", "2h ago").
List<PersonnelNotification> sampleNotifications(DateTime now) => [
  PersonnelNotification(
    id: 'notif-0124-new',
    kind: NotificationKind.newReport,
    title: 'New report submitted',
    message:
        'ITP-2026-0124 · Online shopping scam from Gabrielle Lim is waiting '
        'for review.',
    receivedAt: now.subtract(const Duration(minutes: 12)),
    reportReference: 'ITP-2026-0124',
    isUnread: true,
  ),
  PersonnelNotification(
    id: 'notif-0131-related',
    kind: NotificationKind.relatedIncidents,
    title: 'Related incidents found',
    message: 'ITP-2026-0131 has 3 possible links to review in Related.',
    receivedAt: now.subtract(const Duration(hours: 1)),
    reportReference: 'ITP-2026-0131',
  ),
  // Figma adds "The view was logged." Nothing is logged, so it is left out.
  PersonnelNotification(
    id: 'notif-0098-evidence',
    kind: NotificationKind.evidenceOpened,
    title: 'Evidence opened',
    message: 'J. Reyes opened screenshot-1.png on ITP-2026-0098.',
    receivedAt: now.subtract(const Duration(hours: 2)),
    reportReference: 'ITP-2026-0098',
  ),
];
