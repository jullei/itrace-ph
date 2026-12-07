import '../models/notification_detail.dart';
import '../models/reporter_notification.dart';
import 'tracking_api.dart';

abstract interface class ReporterNotificationSource {
  Future<List<ReporterNotification>> load();
  Future<void> markAllRead();
  Future<void> markRead(String id);
  Future<NotificationDetail> loadDetail(String id);
}

class SampleReporterNotificationSource implements ReporterNotificationSource {
  final List<ReporterNotification> _items;
  SampleReporterNotificationSource({List<ReporterNotification>? items})
    : _items = items ?? _sampleItems;
  @override
  Future<List<ReporterNotification>> load() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return List.of(_items);
  }

  @override
  Future<void> markAllRead() async {
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(isRead: true);
    }
  }

  @override
  Future<void> markRead(String id) async {
    final i = _items.indexWhere((n) => n.id == id);
    if (i >= 0) _items[i] = _items[i].copyWith(isRead: true);
  }

  @override
  Future<NotificationDetail> loadDetail(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final n = _items.firstWhere((n) => n.id == id, orElse: () => _items.first);
    return NotificationDetail(
      kind: n.kind,
      title: n.title,
      body: n.body,
      postedAt: n.createdAt,
      steps: n.kind == NotificationKind.scamAlert
          ? const [
              'Do not open suspicious links.',
              'Never share your password or OTP.',
              'Save screenshots and transaction details.',
            ]
          : const [],
    );
  }
}

class HttpReporterNotificationSource implements ReporterNotificationSource {
  @override
  Future<List<ReporterNotification>> load() async {
    final j = await TrackingApi.get('/notifications');
    return [
      for (final x in (j['notifications'] as List? ?? const []))
        if (x is Map<String, dynamic>) ReporterNotification.fromJson(x),
    ];
  }

  @override
  Future<void> markAllRead() async {
    await TrackingApi.post('/notifications/read-all');
  }

  @override
  Future<void> markRead(String id) async {
    await TrackingApi.post('/notifications/$id/read');
  }

  @override
  Future<NotificationDetail> loadDetail(String id) async {
    final j = await TrackingApi.get('/notifications/$id');
    final n = (j['notification'] as Map).cast<String, dynamic>();
    final kind = NotificationKind.fromApi(n['type'] as String?);
    return NotificationDetail(
      kind: kind,
      title: '${n['detail_title'] ?? n['title'] ?? ''}',
      body: '${n['detail_body'] ?? n['body'] ?? ''}',
      postedAt: DateTime.tryParse('${n['created_at']}') ?? DateTime.now(),
      steps: [
        for (final x in (n['steps'] as List? ?? const []))
          if (x is String) x,
      ],
    );
  }
}

final ReporterNotificationSource reporterNotificationSource =
    TrackingApi.isLive
    ? HttpReporterNotificationSource()
    : SampleReporterNotificationSource();
final List<ReporterNotification> _sampleItems = [
  ReporterNotification(
    id: 'sample-n1',
    kind: NotificationKind.statusNeedsMoreInformation,
    title: 'More information needed',
    body:
        'An Authorized Officer requested additional information for ITP-2026-0118.',
    createdAt: DateTime(2026, 12, 7, 5),
    isRead: false,
    reportId: 'sample-r1',
  ),
  ReporterNotification(
    id: 'sample-n2',
    kind: NotificationKind.scamAlert,
    title: 'New scam alert: Fake delivery messages',
    body:
        'Scammers are sending fake delivery links to collect personal and payment information.',
    createdAt: DateTime(2026, 12, 6, 10),
    isRead: false,
  ),
  ReporterNotification(
    id: 'sample-n3',
    kind: NotificationKind.safetyAdvisory,
    title: 'Stay alert online',
    body: 'Never share your one-time password with anyone.',
    createdAt: DateTime(2026, 12, 5),
    isRead: true,
  ),
];
