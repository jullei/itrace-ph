import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';

/// Rounded card, white by default, with the soft shadow used across Slot 5.
class ShadowCard extends StatelessWidget {
  const ShadowCard({
    super.key,
    required this.padding,
    required this.child,
    this.verticalPadding,
    this.onTap,
    this.color = AppColors.pureWhite,
    this.radius = 16,
    this.border = BorderSide.none,
  });

  final double padding;

  /// Same as [padding] when null.
  final double? verticalPadding;
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final double radius;

  /// Include its width in [padding].
  final BorderSide border;

  @override
  Widget build(BuildContext context) {
    final BorderRadius borderRadius = BorderRadius.circular(radius);
    final Widget content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: padding,
        vertical: verticalPadding ?? padding,
      ),
      child: child,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x12992623), // Deep Burgundy at 7%.
            offset: Offset(0, 1),
            // Looks the same as a blur of 6 in Figma.
            blurRadius: 4.33,
          ),
        ],
      ),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(borderRadius: borderRadius, side: border),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}
