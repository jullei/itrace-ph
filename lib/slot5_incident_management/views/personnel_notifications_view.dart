import 'package:flutter/material.dart';

import '../../shared/constants/app_constants.dart';
import '../../shared/widgets/demo_note.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/responsive_grid.dart';
import '../controllers/personnel_notifications_controller.dart';
import '../services/incident_report_source.dart';
import '../services/notification_source.dart';
import 'widgets/action_error_banner.dart';
import 'widgets/back_to_home_title.dart';
import 'widgets/notification_card.dart';
import 'widgets/refresh_gate.dart';

/// Figma 5.11 Personnel Notifications, opened by the dashboard's bell.
///
/// Shows sample notifications. None were sent, and read marks are kept on
/// this screen only.
class PersonnelNotificationsView extends StatelessWidget {
  const PersonnelNotificationsView({super.key, this.clock});

  /// Tells the time for "12m ago". The real clock when null.
  final DateTime Function()? clock;

  static const String demoNote =
      'Demo only. These are sample notifications: none were sent, and read '
      'marks are not saved.';

  @override
  Widget build(BuildContext context) => RefreshGate(
    sources: const [notificationSource, incidentReportSource],
    builder: (_) => _PersonnelNotificationsBody(clock: clock),
  );
}

class _PersonnelNotificationsBody extends StatefulWidget {
  const _PersonnelNotificationsBody({this.clock});

  final DateTime Function()? clock;

  @override
  State<_PersonnelNotificationsBody> createState() =>
      _PersonnelNotificationsBodyState();
}

class _PersonnelNotificationsBodyState
    extends State<_PersonnelNotificationsBody> {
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
    return PersonnelScaffold(
      // Figma: Home stays highlighted, and tapping it returns there.
      selectedTab: PersonnelTab.home,
      isSelectedTappable: true,
      onSelect: _controller.openTab,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          // Figma: the arrow is 4 px from the top.
          padding: EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            PersonnelContentWidth.topPaddingOf(context, phone: 4),
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            wide: true,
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
                    onAction:
                        _controller.unreadCount == 0 || _controller.isLoading
                        ? null
                        : _controller.markAllRead,
                  ),
                  const SizedBox(height: 14),
                  if (_controller.errorMessage != null)
                    ActionErrorBanner(message: _controller.errorMessage!),
                  // One column on phones, two side by side on wider
                  // windows, as on the Reporting User's notifications.
                  ResponsiveGrid(
                    spacing: 10,
                    minItemWidth: 360,
                    maxColumns: 2,
                    children: [
                      for (final notification in _controller.notifications)
                        NotificationCard(
                          key: ValueKey(notification.id),
                          notification: notification,
                          timeLabel: _controller.timeLabel(notification),
                          isUnread: _controller.isUnread(notification),
                          onTap: _controller.canOpen(notification)
                              ? () => _controller.open(notification)
                              : null,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // The demonstration note is true only for the Sample source.
                  if (!_controller.savesReadMarks)
                    const DemoNote(
                      message: PersonnelNotificationsView.demoNote,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
