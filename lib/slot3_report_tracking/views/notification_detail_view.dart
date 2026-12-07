import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_type.dart';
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
    builder: (context, _) => TrackingPage(
      title: c.detail == null ? 'Notification' : c.pageTitle,
      onBack: c.goBack,
      footer: c.detail == null ? null : _footer(),
      child: _body(),
    ),
  );

  Widget _body() {
    if (c.detail == null) {
      if (c.hasLoadError) {
        return TrackingStatePanel.loadError(
          message: NotificationDetailController.unableToLoadMessage,
          onRetry: c.retry,
        );
      }
      if (c.isSessionExpired) {
        return TrackingStatePanel.sessionExpired(onLogIn: c.logInAgain);
      }
      return const Center(child: CircularProgressIndicator());
    }
    return TrackingBody(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: c.isScamAlert
              ? TrackingTag.warning(c.chipLabel)
              : TrackingTag.neutral(c.chipLabel),
        ),
        const SizedBox(height: 12),
        Text(
          c.title,
          style: AppType.headline.copyWith(
            fontSize: 22,
            height: 28 / 22,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          c.postedLabel,
          style: AppType.caption.copyWith(color: AppColors.textMuted),
        ),
        for (final String p in c.paragraphs)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              p,
              style: AppType.small.copyWith(
                color: AppColors.textDark,
                height: 1.55,
              ),
            ),
          ),
        if (c.steps.isNotEmpty) ...[
          const SizedBox(height: 18),
          TrackingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'What to do',
                  style: AppType.bodyStrong.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                for (final String step in c.steps)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '•',
                          style: AppType.small.copyWith(
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            step,
                            style: AppType.small.copyWith(
                              color: AppColors.textDark,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _footer() => c.showsReportActions
      ? TrackingFooter(
          children: [
            TrackingButton(label: 'Start a Report', onPressed: c.startReport),
            TrackingButton(
              label: 'Reporting Guide',
              outlined: true,
              onPressed: c.openReportingGuide,
            ),
          ],
        )
      : TrackingFooter(
          children: [
            TrackingButton(
              label: 'Back to Notifications',
              outlined: true,
              onPressed: c.backToNotifications,
            ),
          ],
        );
}
