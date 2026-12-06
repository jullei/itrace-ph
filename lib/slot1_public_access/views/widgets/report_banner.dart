import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import 'form_parts.dart';
import 'pill_button.dart';

/// The red card that invites guests to report, with "Report now".
class ReportBanner extends StatelessWidget {
  const ReportBanner({super.key, required this.onReport});

  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.burgundy,
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Report now moves below the icon if very large text needs room.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: AppSpacing.xs,
            children: [
              const IconTile(
                Icons.file_upload_outlined,
                background: AppColors.paleBlush,
                color: AppColors.deepBurgundy,
              ),
              PillButton(label: 'Report now', onTap: onReport),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Been scammed or saw a crime?\nReport it safely.',
            style: AppType.title.copyWith(color: AppColors.pureWhite),
          ),
          const SizedBox(height: AppSpacing.xs - 2),
          Text(
            'Log in or create an account to file a report.',
            style: AppType.small.copyWith(color: AppColors.paleBlush),
          ),
        ],
      ),
    );
  }
}
