import '../models/personnel_notification.dart';
import '../models/sample_notifications.dart';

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

/// The source the app uses. Replace this one line to use a backend.
const NotificationSource notificationSource = SampleNotificationSource();
