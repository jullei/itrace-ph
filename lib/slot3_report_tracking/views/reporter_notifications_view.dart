import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_type.dart';
import '../../shared/models/reporter_tab.dart';
import '../controllers/reporter_notifications_controller.dart';
import '../models/reporter_notification.dart';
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
      header: TrackingHeader.leading,
      onBack: c.goBack,
      action: c.hasLoaded && !c.isEmpty
          ? TextButton(
              onPressed: c.canMarkAllRead ? c.markAllRead : null,
              child: Text(
                'Mark all read',
                style: AppType.small.copyWith(
                  fontWeight: FontWeight.w600,
                  color: c.canMarkAllRead
                      ? AppColors.burgundy
                      : AppColors.stoneGrey,
                ),
              ),
            )
          : null,
      bottomNavigationBar: ReporterBottomNav(
        selected: ReporterTab.home,
        onSelect: c.openTab,
      ),
      child: _body(),
    ),
  );

  Widget _body() {
    if (!c.hasLoaded) {
      if (c.hasLoadError) {
        return TrackingStatePanel.loadError(
          message: ReporterNotificationsController.unableToLoadMessage,
          onRetry: c.retry,
        );
      }
      if (c.isSessionExpired) {
        return TrackingStatePanel.sessionExpired(onLogIn: c.logInAgain);
      }
      return const Center(child: CircularProgressIndicator());
    }
    if (c.isEmpty) {
      return const TrackingStatePanel(
        message: ReporterNotificationsController.emptyMessage,
      );
    }
    return RefreshIndicator(
      onRefresh: c.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          if (c.markReadFailed)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: TrackingBanner(
                message: ReporterNotificationsController.unableToMarkReadMessage,
              ),
            ),
          for (final ReporterNotification n in c.notifications)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _card(n),
            ),
        ],
      ),
    );
  }

  Widget _card(ReporterNotification n) {
    final (IconData icon, Color bg, Color fg) = _look(n.kind);
    return TrackingTapCard(
      onTap: () => c.open(n),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, size: 20, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        n.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.bodyStrong.copyWith(
                          color: AppColors.textDark,
                          fontWeight: n.isRead
                              ? FontWeight.w500
                              : FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      c.timeLabel(n),
                      style: AppType.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (!n.isRead) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.deepBurgundy,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  n.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.small.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// One icon and tint per kind of notification.
  static (IconData, Color, Color) _look(NotificationKind kind) =>
      switch (kind) {
        NotificationKind.scamAlert => (
          Icons.warning_amber_rounded,
          AppColors.cream,
          AppColors.statusNewText,
        ),
        NotificationKind.systemAnnouncement => (
          Icons.campaign_outlined,
          AppColors.softGrey,
          AppColors.textMuted,
        ),
        NotificationKind.safetyAdvisory => (
          Icons.shield_outlined,
          AppColors.statusInfoBackground,
          AppColors.statusInfoText,
        ),
        NotificationKind.unknown => (
          Icons.lightbulb_outline_rounded,
          AppColors.successTint,
          AppColors.successGreen,
        ),
        _ => (
          Icons.folder_open_outlined,
          AppColors.paleBlush,
          AppColors.burgundy,
        ),
      };
}
