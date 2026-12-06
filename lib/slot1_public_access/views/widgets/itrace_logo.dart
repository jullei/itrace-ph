import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// The round "iT" logo, drawn with shapes as in Figma: a pink circle with a
/// red one inside. The letters scale with [size].
class ITraceLogo extends StatelessWidget {
  const ITraceLogo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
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
              fontSize: size * 0.25,
              fontWeight: FontWeight.w700,
              color: AppColors.pureWhite,
              height: 1,
              letterSpacing: 0,
            ),
          ),
        ),
      ),
    );
  }
}
