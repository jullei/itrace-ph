import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/safety_tip.dart';

/// White row showing one safety tip.
class SafetyTipRow extends StatelessWidget {
  const SafetyTipRow({super.key, required this.tip});

  final SafetyTip tip;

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
              tip.iconPath,
              width: tip.iconSize,
              height: tip.iconSize,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(width: 12.66),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tip.title,
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2.11),
                Text(
                  tip.description,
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
