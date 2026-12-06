import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';

/// A cream note with a warning icon, such as "Log in to report an incident
/// and track its status."
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: AppColors.warningText,
          ),
          const SizedBox(width: AppSpacing.sm - 2),
          Expanded(
            child: Text(
              message,
              style: AppType.label.copyWith(color: AppColors.warningText),
            ),
          ),
        ],
      ),
    );
  }
}
