import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';

/// Small white button that is only as wide as its label.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.style,
    required this.radius,
    required this.onTap,
    this.borderWidth = 0,
  });

  final String label;
  final TextStyle style;
  final double radius;
  final double borderWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.pureWhite,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: borderWidth == 0
              ? BorderSide.none
              : BorderSide(color: AppColors.burgundy, width: borderWidth),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 14.77 + borderWidth,
              vertical: 8.44 + borderWidth,
            ),
            child: Text(
              label,
              style: style.copyWith(color: AppColors.burgundy),
            ),
          ),
        ),
      ),
    );
  }
}
