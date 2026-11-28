import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/widgets/whole_words_text.dart';
import '../../models/personnel_notification.dart';
import 'shadow_card.dart';

/// One notification on Figma 5.11: a Coral Red dot when unread, the title
/// and time, then the message.
class NotificationCard extends StatelessWidget {
  const NotificationCard({
    super.key,
    required this.notification,
    required this.timeLabel,
    required this.isUnread,
    required this.onTap,
  });

  final PersonnelNotification notification;
  final String timeLabel;
  final bool isUnread;

  /// Not tappable when null.
  final VoidCallback? onTap;

  static const double _dot = 8;

  @override
  Widget build(BuildContext context) {
    final TextStyle muted = AppTextStyles.meta.copyWith(
      height: 15 / 12,
      color: AppColors.textMuted,
    );

    return Semantics(
      container: true,
      button: onTap != null,
      label: [
        if (isUnread) 'Unread',
        notification.title,
        notification.message,
        timeLabel,
      ].join('. '),
      excludeSemantics: true,
      onTap: onTap,
      child: ShadowCard(
        padding: 12.66,
        radius: 16.88,
        border: const BorderSide(color: AppColors.softGrey),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4.22,
          children: [
            // The time moves under the title when there is no room.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 2,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isUnread) ...[
                      Container(
                        width: _dot,
                        height: _dot,
                        decoration: const BoxDecoration(
                          color: AppColors.coralRed,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: WholeWordsText(
                        notification.title,
                        style: AppTextStyles.itemTitle.copyWith(
                          fontSize: 13.715,
                          height: 17 / 13.715,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(timeLabel, style: muted),
              ],
            ),
            WholeWordsText(
              notification.message,
              style: AppTextStyles.meta.copyWith(
                fontSize: 12.66,
                height: 15.5 / 12.66,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
