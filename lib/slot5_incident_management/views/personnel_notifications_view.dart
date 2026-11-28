import 'package:flutter/material.dart';

import '../../shared/constants/app_constants.dart';
import '../../shared/widgets/demo_note.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../controllers/personnel_notifications_controller.dart';
import 'widgets/back_to_home_title.dart';
import 'widgets/notification_card.dart';

/// Figma 5.11 Personnel Notifications, opened by the dashboard's bell.
///
/// Shows sample notifications. None were sent, and read marks are kept on
/// this screen only.
class PersonnelNotificationsView extends StatefulWidget {
  const PersonnelNotificationsView({super.key, this.clock});

  /// Tells the time for "12m ago". The real clock when null.
  final DateTime Function()? clock;

  static const String demoNote =
      'Demo only. These are sample notifications: none were sent, and read '
      'marks are not saved.';

  @override
  State<PersonnelNotificationsView> createState() =>
      _PersonnelNotificationsViewState();
}

class _PersonnelNotificationsViewState
    extends State<PersonnelNotificationsView> {
  late final PersonnelNotificationsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PersonnelNotificationsController(
      Navigator.of(context),
      clock: widget.clock,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Figma: Home stays highlighted, and tapping it returns there.
      bottomNavigationBar: PersonnelBottomNav(
        selectedTab: PersonnelTab.home,
        isSelectedTappable: true,
        onSelect: _controller.openTab,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          // Figma: the arrow is 4 px from the top.
          padding: const EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            4,
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BackToHomeTitle(
                    title: 'Notifications',
                    subtitle: _controller.unreadLabel,
                    backLabel: 'Back',
                    onBackToHome: _controller.goBack,
                    actionLabel: 'Mark all read',
                    onAction: _controller.unreadCount == 0
                        ? null
                        : _controller.markAllRead,
                  ),
                  const SizedBox(height: 14),
                  for (final notification in _controller.notifications) ...[
                    NotificationCard(
                      key: ValueKey(notification.id),
                      notification: notification,
                      timeLabel: _controller.timeLabel(notification),
                      isUnread: _controller.isUnread(notification),
                      onTap: _controller.canOpen(notification)
                          ? () => _controller.open(notification)
                          : null,
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 4),
                  const DemoNote(message: PersonnelNotificationsView.demoNote),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
