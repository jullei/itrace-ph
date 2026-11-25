import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// White row with an icon, a title and a description.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.title,
    required this.description,
    required this.iconPath,
    this.iconSize = 21.1,
  });

  final String title;
  final String description;
  final String iconPath;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12.66),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        border: Border.all(color: AppColors.softGrey, width: 1.055),
        borderRadius: BorderRadius.circular(16.88),
      ),
      child: Row(
        children: [
          Container(
            width: 37.98,
            height: 37.98,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.paleBlush,
              borderRadius: BorderRadius.circular(11.605),
            ),
            child: Image.asset(
              iconPath,
              width: iconSize,
              height: iconSize,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(width: 12.66),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2.11),
                Text(
                  description,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
