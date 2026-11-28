import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../models/incident_report.dart';
import '../../models/report_details.dart';
import 'shadow_card.dart';

/// What was reported, and when and where it happened.
class ReportSummaryCard extends StatelessWidget {
  const ReportSummaryCard({
    super.key,
    required this.report,
    required this.details,
  });

  final IncidentReport report;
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
          Row(
            children: [
              Expanded(
                child: Text(
                  report.title,
                  style: AppTextStyles.itemTitle.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(status: report.status),
            ],
          ),
          // Figma: 6 px above and below the category line.
          const SizedBox(height: 6),
          Text(
            '${report.category} · Submitted ${report.dateLabel}',
            style: metaStyle,
          ),
          const SizedBox(height: 6),
          Text(
            report.description,
            style: AppTextStyles.description.copyWith(
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: PersonnelSizes.space8),
          // Figma: one line for when and where it happened.
          Text(
            'Incident: ${details.incidentTime} · ${details.incidentPlace}',
            style: metaStyle,
          ),
        ],
      ),
    );
  }
}
