import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// Label standing in for an evidence thumbnail, as drawn in Figma.
class EvidenceTile extends StatelessWidget {
  const EvidenceTile({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      // Grows if the label needs more room.
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.all(4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.blushPink,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTextStyles.navLabel.copyWith(
          color: AppColors.burgundy,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
