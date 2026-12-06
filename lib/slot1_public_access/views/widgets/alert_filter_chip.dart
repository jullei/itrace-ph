import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_motion.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';

/// One filter chip on Scam Alerts. Its colors fade when it is selected.
class AlertFilterChip extends StatelessWidget {
  const AlertFilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const ShapeBorder shape = StadiumBorder();
    return Semantics(
      button: true,
      selected: isSelected,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.curve,
        decoration: ShapeDecoration(
          color: isSelected ? AppColors.paleBlush : AppColors.pureWhite,
          shape: StadiumBorder(
            side: BorderSide(
              color: isSelected ? AppColors.burgundy : AppColors.softGrey,
              width: AppStroke.thick,
            ),
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: shape,
            onTap: () {
              if (!isSelected) HapticFeedback.selectionClick();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md - 2,
                vertical: AppSpacing.xs,
              ),
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.fast,
                style: AppType.label.copyWith(
                  color: isSelected
                      ? AppColors.deepBurgundy
                      : AppColors.textDark,
                ),
                child: Text(label),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
