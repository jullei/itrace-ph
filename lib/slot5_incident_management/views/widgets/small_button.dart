import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/constants/personnel_sizes.dart';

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

  /// Invisible space above and below, so the tap area is 44 tall while the
  /// button looks 40 tall, as in Figma.
  static const double _tapMargin = 2;

  @override
  Widget build(BuildContext context) {
    final bool isGrey = !_isOutlined && onTap == null;
    final double borderWidth = _isOutlined ? 1.5 : 0;

    return Semantics(
      button: true,
      enabled: onTap != null,
      // Only one tap fires: the InkWell wins inside the button.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: _tapMargin),
          child: Material(
            color: isGrey
                ? AppColors.softGrey
                : _isOutlined
                ? AppColors.pureWhite
                : AppColors.burgundy,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
              side: _isOutlined
                  ? BorderSide(color: AppColors.coralRed, width: borderWidth)
                  : BorderSide.none,
            ),
            child: InkWell(
              onTap: onTap,
              child: Padding(
                // Figma: 40 tall with 13 px text. The border is drawn
                // inside, so it takes no extra room.
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.fileName.copyWith(
                    color: isGrey
                        ? AppColors.textMuted
                        : _isOutlined
                        ? AppColors.burgundy
                        : AppColors.pureWhite,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
