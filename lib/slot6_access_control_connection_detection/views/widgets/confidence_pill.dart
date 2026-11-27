import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../models/match_confidence.dart';

/// Colors of each confidence level, from Figma 6.1.
extension MatchConfidenceColors on MatchConfidence {
  Color get backgroundColor => switch (this) {
    MatchConfidence.high => AppColors.paleBlush,
    MatchConfidence.medium => AppColors.cream,
    MatchConfidence.low => AppColors.softGrey,
  };

  Color get textColor => switch (this) {
    MatchConfidence.high => AppColors.deepBurgundy,
    MatchConfidence.medium => AppColors.warningText,
    MatchConfidence.low => AppColors.textMuted,
  };
}

/// Small rounded label: High, Medium or Low. Same shape as StatusPill.
class ConfidencePill extends StatelessWidget {
  const ConfidencePill({super.key, required this.confidence});

  final MatchConfidence confidence;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 4.2),
      decoration: ShapeDecoration(
        color: confidence.backgroundColor,
        shape: const StadiumBorder(),
      ),
      child: Text(
        confidence.label,
        style: PersonnelTextStyles.pill.copyWith(color: confidence.textColor),
      ),
    );
  }
}
