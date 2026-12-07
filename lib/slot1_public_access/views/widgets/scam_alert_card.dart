import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../models/scam_alert.dart';
import 'app_card.dart';

/// Card showing one scam alert.
class ScamAlertCard extends StatelessWidget {
  const ScamAlertCard({super.key, required this.alert});

  final ScamAlert alert;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // On narrow phones the status moves to a new line.
          Wrap(
            spacing: AppSpacing.xs - 2,
            runSpacing: AppSpacing.xxs,
            children: [
              _Tag(
                label: alert.category.label,
                background: AppColors.paleBlush,
                textColor: AppColors.deepBurgundy,
              ),
              _Tag(
                label: alert.status.label,
                background: AppColors.successTint,
                textColor: AppColors.successGreen,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            alert.title,
            style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
          ),
          const SizedBox(height: 2),
          Text(
            alert.summary,
            style: AppType.small.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xs - 2),
          Text(
            [
              if (alert.reference case final String reference) reference,
              'Updated ${alert.updatedLabel}',
              '${alert.reportCount} reports',
            ].join(' · '),
            style: AppType.caption.copyWith(color: AppColors.stoneGrey),
          ),
        ],
      ),
    );
  }
}

/// A small rounded label.
class _Tag extends StatelessWidget {
  const _Tag({
    required this.label,
    required this.background,
    required this.textColor,
  });

  final String label;
  final Color background;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs + 2,
        vertical: 3,
      ),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Text(
        label,
        style: AppType.captionStrong.copyWith(color: textColor),
      ),
    );
  }
}
