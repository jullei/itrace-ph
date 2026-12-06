import 'package:flutter/material.dart';
import '../controllers/reporter_notifications_controller.dart';
import '../../shared/models/reporter_tab.dart';
import 'tracking_view_widgets.dart';

class ReporterNotificationsView extends StatefulWidget {
  const ReporterNotificationsView({super.key, this.clock});
  final DateTime Function()? clock;
  @override
  State<ReporterNotificationsView> createState() =>
      _ReporterNotificationsViewState();
}

class _ReporterNotificationsViewState extends State<ReporterNotificationsView> {
  late final ReporterNotificationsController c;
  @override
  void initState() {
    super.initState();
    c = ReporterNotificationsController(
      Navigator.of(context),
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
    builder: (context, _) => TrackingPage(
      title: 'Notifications',
      subtitle: c.unreadLabel,
      onBack: c.goBack,
      action: TextButton(
        onPressed: c.canMarkAllRead ? c.markAllRead : null,
        child: const Text('Mark all read'),
      ),
      bottomNavigationBar: ReporterBottomNav(
        selected: 'home',
        onSelect: c.openTab,
      ),
      child: _body(),
    ),
  );
  Widget _body() {
    if (!c.hasLoaded)
      return c.hasLoadError
          ? TrackingStatePanel(
              title: 'Unable to load notifications',
              message: ReporterNotificationsController.unableToLoadMessage,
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
    if (c.isEmpty)
      return const TrackingStatePanel(
        title: 'No notifications yet',
        message: ReporterNotificationsController.emptyMessage,
        icon: Icons.notifications_none,
      );
    return RefreshIndicator(
      onRefresh: c.load,
      child: TrackingBody(
        children: [
          if (c.markReadFailed)
            Text(
              ReporterNotificationsController.unableToMarkReadMessage,
              style: const TextStyle(color: Colors.red),
            ),
          for (final n in c.notifications)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: n.isRead
                      ? const Color(0xFFF0F2F5)
                      : const Color(0xFFE5F3EF),
                  child: Icon(
                    n.isRead
                        ? Icons.notifications_none
                        : Icons.notifications_active,
                    color: const Color(0xFF176B5B),
                  ),
                ),
                title: Text(
                  n.title,
                  style: TextStyle(
                    fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      c.timeLabel(n),
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
                trailing: !n.isRead
                    ? const Icon(
                        Icons.circle,
                        size: 9,
                        color: Color(0xFF176B5B),
                      )
                    : null,
                onTap: () => c.open(n),
              ),
            ),
        ],
      ),
    );
  }
}
