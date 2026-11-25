import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// Small button that is only as wide as its label.
class SmallButton extends StatelessWidget {
  /// Filled style. It is grey when [onTap] is null.
  const SmallButton({super.key, required this.label, required this.onTap})
    : _isOutlined = false;

  /// White style with Figma's Coral Red border.
  const SmallButton.outlined({
    super.key,
    required this.label,
    required this.onTap,
  }) : _isOutlined = true;

  final String label;

  /// Disabled when null.
  final VoidCallback? onTap;
  final bool _isOutlined;

  @override
  Widget build(BuildContext context) {
    final bool isGrey = !_isOutlined && onTap == null;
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
          borderRadius: BorderRadius.circular(14),
          side: _isOutlined
              ? BorderSide(color: AppColors.coralRed, width: borderWidth)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 14 + borderWidth,
              vertical: 8 + borderWidth,
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTextStyles.actionLink.copyWith(
                color: isGrey
                    ? AppColors.textMuted
                    : _isOutlined
                    ? AppColors.burgundy
                    : AppColors.pureWhite,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
