import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';

/// White rounded card with the soft shadow used across Slot 5.
class ShadowCard extends StatelessWidget {
  const ShadowCard({
    super.key,
    required this.padding,
    required this.child,
    this.onTap,
  });

  static final BorderRadius _radius = BorderRadius.circular(16);

  final double padding;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Widget content = Padding(
      padding: EdgeInsets.all(padding),
      child: child,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _radius,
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
        color: AppColors.pureWhite,
        borderRadius: _radius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}
