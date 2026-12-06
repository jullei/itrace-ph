import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';

/// A small white button as wide as its label, such as "Log in" in the
/// header or "Report now" on the banner.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.outlined = false,
  });

  final String label;
  final VoidCallback onTap;

  /// Adds a thin red border, for use on a light background.
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(AppRadii.md);
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.pureWhite,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: outlined
              ? const BorderSide(color: AppColors.burgundy)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 36),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: AppType.label.copyWith(color: AppColors.burgundy),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
