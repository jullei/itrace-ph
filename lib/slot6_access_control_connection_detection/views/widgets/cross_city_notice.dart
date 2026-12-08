import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';

/// Cream notice that another city's report hides the reporter (hi-fi 5.11).
class CrossCityNotice extends StatelessWidget {
  const CrossCityNotice({super.key});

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
            'Restricted cross-city view',
            style: PersonnelTextStyles.action.copyWith(
              color: AppColors.textDark,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: PersonnelSizes.space4),
          Text(
            'The Reporting User\u2019s registered personal information '
            'is hidden.',
            style: PersonnelTextStyles.meta.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
