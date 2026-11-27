import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';

/// Figma 6.8's Cream notice that the reporter stays anonymous.
class AnonymousNotice extends StatelessWidget {
  const AnonymousNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(PersonnelSizes.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(PersonnelSizes.cardRadius),
        border: Border.all(color: AppColors.softGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reporter chose to stay anonymous',
            style: PersonnelTextStyles.action.copyWith(
              color: AppColors.textDark,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: PersonnelSizes.space4),
          Text(
            'Identity and contact details are hidden from your role.',
            style: PersonnelTextStyles.meta.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
