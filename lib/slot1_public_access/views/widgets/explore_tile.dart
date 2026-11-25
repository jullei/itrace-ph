import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// White tile with an icon and a label.
class ExploreTile extends StatelessWidget {
  const ExploreTile({
    super.key,
    required this.label,
    required this.iconPath,
    required this.iconSize,
    required this.onTap,
  });

  final String label;
  final String iconPath;
  final double iconSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.pureWhite,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.88),
          side: const BorderSide(color: AppColors.softGrey, width: 1.055),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            // Figma padding 10.55 + border 1.055.
            padding: const EdgeInsets.all(11.605),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 35.87,
                  height: 35.87,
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
                const SizedBox(height: 6.33),
                Text(
                  label,
                  style: AppTextStyles.smallStrong.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
