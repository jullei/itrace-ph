import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/scam_alert.dart';

/// Card showing one scam alert.
class ScamAlertCard extends StatelessWidget {
  const ScamAlertCard({super.key, required this.alert});

  final ScamAlert alert;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12.66),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        border: Border.all(color: AppColors.softGrey, width: 1.055),
        borderRadius: BorderRadius.circular(16.88),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Wrap moves the status to a new line on narrow phones.
          Wrap(
            spacing: 6.33,
            runSpacing: 4.22,
            children: [
              _Tag(
                label: alert.category.label,
                background: AppColors.paleBlush,
                textColor: AppColors.deepBurgundy,
              ),
              _statusTag(alert.status),
            ],
          ),
          const SizedBox(height: 4.22),
          Text(
            alert.title,
            style: AppTextStyles.bodyStrong.copyWith(color: AppColors.textDark),
          ),
          const SizedBox(height: 4.22),
          Text(
            alert.summary,
            style: AppTextStyles.small.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 4.22),
          Text(
            '${alert.reference} · ${alert.postedLabel} · '
            '${alert.reportCount} reports',
            style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _statusTag(ScamAlertStatus status) {
    return switch (status) {
      ScamAlertStatus.newReport => _Tag(
        label: status.label,
        background: AppColors.statusNewBackground,
        textColor: AppColors.statusNewText,
      ),
      ScamAlertStatus.underReview => _Tag(
        label: status.label,
        background: AppColors.cream,
        textColor: AppColors.warningText,
      ),
      ScamAlertStatus.resolved => _Tag(
        label: status.label,
        background: AppColors.successTint,
        textColor: AppColors.successGreen,
      ),
    };
  }
}

/// Small rounded label.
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
      padding: const EdgeInsets.symmetric(horizontal: 9.495, vertical: 4.22),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Text(label, style: AppTextStyles.tag.copyWith(color: textColor)),
    );
  }
}
