import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/report_details.dart';
import 'shadow_card.dart';

/// Name and contact details of the person who reported.
class ReporterCard extends StatelessWidget {
  const ReporterCard({super.key, required this.name, required this.details});

  final String name;
  final ReportDetails details;

  @override
  Widget build(BuildContext context) {
    final TextStyle metaStyle = AppTextStyles.meta.copyWith(
      color: AppColors.textMuted,
    );

    return ShadowCard(
      padding: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            name,
            style: AppTextStyles.itemTitle.copyWith(color: AppColors.textDark),
          ),
          // Figma: email and phone on one line. When there is no room the
          // phone moves to the next line whole, so neither is split.
          Wrap(
            children: [
              Text('${details.reporterEmail} · ', style: metaStyle),
              Text(details.reporterPhone, style: metaStyle),
            ],
          ),
          Text(details.reporterNote, style: metaStyle),
        ],
      ),
    );
  }
}
