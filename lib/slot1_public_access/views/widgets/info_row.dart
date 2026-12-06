import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import 'app_card.dart';
import 'form_parts.dart';

/// A card with an icon tile, a title and a description. With [onTap] the
/// whole card is a button and shows a chevron, as "Track a report".
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      child: Row(
        children: [
          IconTile(icon),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: AppType.caption.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: AppSpacing.xs),
            const Icon(
              Icons.chevron_right_rounded,
              size: AppSizes.icon,
              color: AppColors.warmGrey,
            ),
          ],
        ],
      ),
    );
  }
}
