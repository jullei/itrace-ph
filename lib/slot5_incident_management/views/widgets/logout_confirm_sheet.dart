import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import 'action_button.dart';
import 'personnel_sheet.dart';

/// Figma "Modal · Logout confirmation" (326:357).
class LogoutConfirmSheet extends StatelessWidget {
  const LogoutConfirmSheet({super.key});

  /// Returns true only if the person confirmed.
  static Future<bool> show(BuildContext context) async {
    final bool? isConfirmed = await PersonnelSheet.show<bool>(
      context,
      const LogoutConfirmSheet(),
    );
    return isConfirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PersonnelSheet(
      children: [
        Semantics(
          header: true,
          child: Text(
            'Log out of iTrace PH?',
            style: AppTextStyles.detailTitle.copyWith(
              color: AppColors.textDark,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'You’ll be signed out and taken to the personnel login screen.',
          style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 10),
        ActionButton(
          label: 'Confirm Logout',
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
