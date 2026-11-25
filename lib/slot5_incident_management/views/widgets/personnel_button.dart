import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// Full-width button used across Slot 5.
///
/// In Figma the outlined style is 3 taller, because of its border.
class PersonnelButton extends StatelessWidget {
  const PersonnelButton({super.key, required this.label, required this.onTap})
    : _isOutlined = false;

  const PersonnelButton.outlined({
    super.key,
    required this.label,
    required this.onTap,
  }) : _isOutlined = true;

  final String label;

  /// Disabled when null. It looks the same, but does nothing.
  final VoidCallback? onTap;
  final bool _isOutlined;

  @override
  Widget build(BuildContext context) {
    final double borderWidth = _isOutlined ? 1.5 : 0;

    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Material(
        color: _isOutlined ? AppColors.pureWhite : AppColors.burgundy,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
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
              style: AppTextStyles.personnelButton.copyWith(
                color: _isOutlined ? AppColors.burgundy : AppColors.pureWhite,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
