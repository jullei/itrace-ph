import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../../shared/widgets/app_rail.dart';
import 'app_card.dart';
import 'form_parts.dart';

/// A card with an icon tile and a label, such as "Scam Alerts".
///
/// Phones follow Figma 1.1.3: the icon at the top left with the label under
/// it. On wider windows the tiles are much wider, so the icon and label sit
/// in the middle, at the icon size and title style of the "Track a report"
/// card under the tiles.
class ExploreTile extends StatelessWidget {
  const ExploreTile({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (AppBreakpoints.isWide(context)) {
      return AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.md,
        ),
        child: Column(
          // Centered, also when a longer label makes the row taller.
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconTile(icon),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
            ),
          ],
        ),
      );
    }
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon, size: 36),
          const SizedBox(height: AppSpacing.xs),
          Text(label, style: AppType.label.copyWith(color: AppColors.textDark)),
        ],
      ),
    );
  }
}
