import 'reporter_notification.dart';

class NotificationDetail {
  const NotificationDetail({
    required this.kind,
    required this.title,
    required this.body,
    required this.postedAt,
    this.steps = const [],
  });
  final NotificationKind kind;
  final String title, body;
  final DateTime postedAt;
  final List<String> steps;
}
