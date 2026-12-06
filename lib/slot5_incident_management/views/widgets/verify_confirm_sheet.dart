import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import 'action_button.dart';
import 'personnel_sheet.dart';

/// Figma "Modal · Verify this incident?".
///
/// The message differs from Figma. In the demonstration it says nothing is
/// saved or sent; with the backend it says what saving does.
class VerifyConfirmSheet extends StatelessWidget {
  const VerifyConfirmSheet({super.key, this.isLive = false});

  /// True when confirming really saves the first screening.
  final bool isLive;

  /// Returns true only if the officer confirmed.
  static Future<bool> show(BuildContext context, {bool isLive = false}) async {
    final bool? isConfirmed = await PersonnelSheet.show<bool>(
      context,
      VerifyConfirmSheet(isLive: isLive),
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
          isLive
              ? 'This saves your first screening of all 5 checks. The report '
                    'stays Under Review until the Admin completes the second '
                    'screening.'
              : 'This is a demonstration. No findings will be saved and no '
                    'notification will be sent.',
          style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 10),
        ActionButton(
          label: isLive ? 'Save first screening' : 'Confirm Verification',
          kind: ActionKind.primary,
          onTap: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 8),
        ActionButton(
          label: 'Cancel',
          onTap: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
