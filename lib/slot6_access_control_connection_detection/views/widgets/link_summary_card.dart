import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../models/link_check.dart';

/// Cream card at the top of Figma 6.1: how many links were found, and for
/// which report.
class LinkSummaryCard extends StatelessWidget {
  const LinkSummaryCard({
    super.key,
    required this.headline,
    required this.check,
  });

  final String headline;
  final LinkCheck check;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      radius: PersonnelSizes.cardRadius,
      color: AppColors.cream,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            headline,
            style: PersonnelTextStyles.barTitle.copyWith(
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: PersonnelSizes.space4),
          Text(
            'For ${check.reference} · ${check.title}',
            style: PersonnelTextStyles.meta.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: PersonnelSizes.space8),
          Wrap(
            spacing: PersonnelSizes.space8,
            runSpacing: PersonnelSizes.space6,
            children: [for (final signal in check.signals) _Chip(signal)],
          ),
        ],
      ),
    );
  }
}

/// White label, for example "Same account".
class _Chip extends StatelessWidget {
  const _Chip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: const ShapeDecoration(
        color: AppColors.pureWhite,
        shape: StadiumBorder(),
      ),
      child: Text(
        label,
        style: PersonnelTextStyles.pill.copyWith(color: AppColors.warningText),
      ),
    );
  }
}
