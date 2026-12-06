import 'package:flutter/material.dart';
import '../controllers/notification_detail_controller.dart';
import 'tracking_view_widgets.dart';

class NotificationDetailView extends StatefulWidget {
  const NotificationDetailView({
    super.key,
    required this.notificationId,
    this.clock,
  });
  final String notificationId;
  final DateTime Function()? clock;
  @override
  State<NotificationDetailView> createState() => _NotificationDetailViewState();
}

class _NotificationDetailViewState extends State<NotificationDetailView> {
  late final NotificationDetailController c;
  @override
  void initState() {
    super.initState();
    c = NotificationDetailController(
      Navigator.of(context),
      widget.notificationId,
      clock: widget.clock,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => c.load());
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) =>
        TrackingPage(title: c.pageTitle, onBack: c.goBack, child: _body()),
  );
  Widget _body() {
    if (c.detail == null)
      return c.hasLoadError
          ? TrackingStatePanel(
              title: 'Unable to load this notification',
              message: NotificationDetailController.unableToLoadMessage,
              buttonLabel: 'Retry',
              onPressed: c.retry,
            )
          : c.isSessionExpired
          ? TrackingStatePanel(
              title: 'Session expired',
              message: 'Please log in again.',
              buttonLabel: 'Log in again',
              onPressed: c.logInAgain,
            )
          : const Center(child: CircularProgressIndicator());
    return TrackingBody(
      children: [
        TrackingTag(c.chipLabel),
        Text(
          c.title,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        Text(c.postedLabel, style: const TextStyle(color: Colors.grey)),
        for (final p in c.paragraphs)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(p, style: const TextStyle(height: 1.55)),
          ),
        if (c.steps.isNotEmpty)
          TrackingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'What to do',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                for (int i = 0; i < c.steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('${i + 1}. ${c.steps[i]}'),
                  ),
              ],
            ),
          ),
        if (c.showsReportActions) ...[
          TrackingButton(label: 'Start a Report', onPressed: c.startReport),
          TextButton(
            onPressed: c.openReportingGuide,
            child: const Text('Reporting Guide'),
          ),
        ] else
          TrackingButton(
            label: 'Back to Notifications',
            outlined: true,
            onPressed: c.backToNotifications,
          ),
      ],
    );
  }
}
