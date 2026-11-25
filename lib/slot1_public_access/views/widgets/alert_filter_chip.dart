import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// One filter chip on the Scam Alerts screen.
class AlertFilterChip extends StatelessWidget {
  const AlertFilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  static const double _borderWidth = 1.582;

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? AppColors.paleBlush : AppColors.pureWhite,
        clipBehavior: Clip.antiAlias,
        shape: StadiumBorder(
          side: BorderSide(
            color: isSelected ? AppColors.burgundy : AppColors.softGrey,
            width: _borderWidth,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12.66 + _borderWidth,
              vertical: 6.33 + _borderWidth,
            ),
            child: Text(
              label,
              style: AppTextStyles.label.copyWith(
                color: isSelected ? AppColors.deepBurgundy : AppColors.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
