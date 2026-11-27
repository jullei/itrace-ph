import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import 'card_label.dart';

/// Accounts and links found in every report of the case (Figma 6.6).
class SharedIdentifiersCard extends StatelessWidget {
  const SharedIdentifiersCard({
    super.key,
    required this.identifiers,
    required this.reportCount,
  });

  final List<String> identifiers;
  final int reportCount;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardLabel('Shared in all $reportCount reports'),
          const SizedBox(height: PersonnelSizes.space8),
          Wrap(
            spacing: PersonnelSizes.space8,
            runSpacing: PersonnelSizes.space6,
            children: [
              for (final identifier in identifiers)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4.5,
                  ),
                  decoration: const ShapeDecoration(
                    color: AppColors.cream,
                    shape: StadiumBorder(),
                  ),
                  child: Text(
                    identifier,
                    style: PersonnelTextStyles.pill.copyWith(
                      color: AppColors.warningText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
