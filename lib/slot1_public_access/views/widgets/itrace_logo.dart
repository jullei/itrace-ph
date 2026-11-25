import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// The round "iT" logo. Drawn with shapes, as in Figma.
class ITraceLogo extends StatelessWidget {
  const ITraceLogo({super.key, required this.size, required this.fontSize});

  final double size;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.blushPink,
        shape: BoxShape.circle,
      ),
      child: Container(
        width: size / 2,
        height: size / 2,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.burgundy,
          shape: BoxShape.circle,
        ),
        child: Text(
          'iT',
          // The logo must not grow with the phone's text size setting.
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: AppColors.pureWhite,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}
