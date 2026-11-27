import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../models/report_comparison.dart';
import 'confidence_pill.dart';

/// Top card of Figma 6.2: confidence, how many fields match, and the key.
class CompareHeaderCard extends StatelessWidget {
  const CompareHeaderCard({super.key, required this.comparison});

  final ReportComparison comparison;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      // Wrap moves the key to a new line if it does not fit.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: PersonnelSizes.space8,
        runSpacing: PersonnelSizes.space6,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: PersonnelSizes.space12,
            runSpacing: PersonnelSizes.space4,
            children: [
              ConfidencePill(confidence: comparison.confidence),
              Text(
                comparison.matchSummary,
                style: PersonnelTextStyles.action.copyWith(
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          Text(
            'Highlighted = match',
            style: PersonnelTextStyles.meta.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
