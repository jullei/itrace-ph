import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/dashed_border.dart';

/// Figma 6.1's empty state, shown when no suggestions are left.
///
/// Figma's "EMPTY STATE" label is a designer note, so it is not shown.
class NoLinksCard extends StatelessWidget {
  const NoLinksCard({super.key});

  @override
  Widget build(BuildContext context) {
    return DashedBorder(
      color: AppColors.textMuted,
      radius: PersonnelSizes.cardRadius,
      child: Padding(
        padding: const EdgeInsets.all(PersonnelSizes.cardPadding + 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'No related reports found',
              style: PersonnelTextStyles.sectionHeading.copyWith(
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: PersonnelSizes.space4),
            Text(
              'Kept as a standalone report. It is checked again when new '
              'reports arrive.',
              style: PersonnelTextStyles.meta.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
