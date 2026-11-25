import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// Full-width button used across Slot 5.
///
/// In Figma the outlined style is 3 taller, because of its border.
class PersonnelButton extends StatelessWidget {
  const PersonnelButton({
    super.key,
    required this.label,
    required this.onTap,
    this.isGreyWhenDisabled = false,
  }) : _isOutlined = false;

  const PersonnelButton.outlined({
    super.key,
    required this.label,
    required this.onTap,
  }) : _isOutlined = true,
       isGreyWhenDisabled = false;

  final String label;

  /// Disabled when null. It looks the same unless [isGreyWhenDisabled].
  final VoidCallback? onTap;

  /// Uses Figma's grey disabled style.
  final bool isGreyWhenDisabled;
  final bool _isOutlined;

  @override
  Widget build(BuildContext context) {
    final bool isGrey = isGreyWhenDisabled && onTap == null;
    final double borderWidth = _isOutlined ? 1.5 : 0;

    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Material(
        color: isGrey
            ? AppColors.softGrey
            : _isOutlined
            ? AppColors.pureWhite
            : AppColors.burgundy,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isGrey ? 14 : 12),
          side: _isOutlined
              ? BorderSide(color: AppColors.burgundy, width: borderWidth)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(13 + borderWidth),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: isGrey
                  // Figma's Warm Grey text is too pale to read on this grey.
                  ? AppTextStyles.itemTitle.copyWith(color: AppColors.textMuted)
                  : AppTextStyles.personnelButton.copyWith(
                      color: _isOutlined
                          ? AppColors.burgundy
                          : AppColors.pureWhite,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
