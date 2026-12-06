import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import 'app_card.dart';
import 'form_parts.dart';

/// A card with an icon tile and a label, such as "Scam Alerts".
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
