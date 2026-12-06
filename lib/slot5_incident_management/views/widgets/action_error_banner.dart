import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// Shows the API's error message (for example "Only a Submitted report can
/// be started.") in the same red as the Rejected status. Read aloud when it
/// appears.
class ActionErrorBanner extends StatelessWidget {
  const ActionErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.paleBlush,
          border: Border.all(color: AppColors.deepBurgundy),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          message,
          style: AppTextStyles.meta.copyWith(
            color: AppColors.deepBurgundy,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
