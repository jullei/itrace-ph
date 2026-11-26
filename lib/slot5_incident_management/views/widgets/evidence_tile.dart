import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// Label standing in for an evidence picture, as drawn in Figma.
class EvidenceTile extends StatelessWidget {
  const EvidenceTile({
    super.key,
    required this.label,
    this.minHeight = 64,
    this.textColor = AppColors.burgundy,
  });

  /// Report Detail uses Deep Burgundy, which is easier to read on pink.
  final Color textColor;

  final String label;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      // Grows if the label needs more room.
      constraints: BoxConstraints(minHeight: minHeight),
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
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
