import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import 'personnel_button.dart';
import 'personnel_sheet.dart';

/// Figma "Modal · Verify this incident?".
class VerifyConfirmSheet extends StatelessWidget {
  const VerifyConfirmSheet({super.key, required this.reporterName});

  final String reporterName;

  /// Returns true only if the officer confirmed.
  static Future<bool> show(BuildContext context, String reporterName) async {
    final bool? isConfirmed = await PersonnelSheet.show<bool>(
      context,
      VerifyConfirmSheet(reporterName: reporterName),
    );
    return isConfirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PersonnelSheet(
      children: [
        Text(
          'Verify this incident?',
          style: AppTextStyles.detailTitle.copyWith(color: AppColors.textDark),
        ),
        const SizedBox(height: 4),
        Text(
          'Findings will be recorded and $reporterName will be notified.',
          style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 10),
        PersonnelButton(
          label: 'Confirm Verification',
          onTap: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 8),
        PersonnelButton.outlined(
          label: 'Cancel',
          onTap: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
