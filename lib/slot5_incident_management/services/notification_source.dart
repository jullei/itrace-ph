import '../models/personnel_notification.dart';
import '../models/sample_notifications.dart';
import 'api_client.dart';
import 'refreshable.dart';
import 'slot5_json.dart';

/// Where the signed-in person's notifications come from (Figma 5.11).
///
/// Controllers only see this interface; a backend version can replace
/// [notificationSource] later. Read marks are not part of it: this app
/// keeps them on screen only.
abstract interface class NotificationSource {
  /// Recent notifications, newest first.
  List<PersonnelNotification> get notifications;
}

/// Reads the static sample notifications. No network, no storage.
class SampleNotificationSource implements NotificationSource {
  const SampleNotificationSource({this.clock});

  /// Tells the time the sample notifications are relative to.
  final DateTime Function()? clock;

  @override
  List<PersonnelNotification> get notifications =>
      sampleNotifications((clock ?? DateTime.now)());
}

/// A source that can tell the backend every notification was read.
///
/// Separate from [NotificationSource] so read-only sources need nothing.
abstract interface class NotificationReadMarker {
  /// Completes only after the server marked them read.
  Future<void> markAllRead();
}

/// Reads the officer's notifications from the backend (GET /notifications).
/// Call [refresh] before reading. [markAllRead] calls POST
/// /notifications/read-all.
class HttpNotificationSource
    implements NotificationSource, NotificationReadMarker, Refreshable {
  const HttpNotificationSource();

  static List<PersonnelNotification> _notifications = const [];

  @override
  List<PersonnelNotification> get notifications => _notifications;

  @override
  Future<void> markAllRead() async {
    await Slot5Api.post('/notifications/read-all');
  }

  @override
  Future<void> refresh() async {
    final Map<String, dynamic> json = await Slot5Api.get('/notifications');
    _notifications = [
      for (final Object? row in (json['notifications'] as List? ?? const []))
        if (row is Map<String, dynamic>) Slot5Json.notification(row),
    ];
  }
}

/// The source the app uses: the backend when the app is run with
/// SLOT5_API_URL (env/supabase.json), the sample otherwise (tests).
const NotificationSource notificationSource =
    bool.hasEnvironment('SLOT5_API_URL')
    ? HttpNotificationSource()
    : SampleNotificationSource();
