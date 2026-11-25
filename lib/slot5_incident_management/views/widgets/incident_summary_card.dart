import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../models/incident_record.dart';
import 'shadow_card.dart';

/// Title, status and numbers of one incident.
class IncidentSummaryCard extends StatelessWidget {
  const IncidentSummaryCard({super.key, required this.record});

  final IncidentRecord record;

  @override
  Widget build(BuildContext context) {
    final TextStyle metaStyle = AppTextStyles.meta.copyWith(
      color: AppColors.textMuted,
    );

    return ShadowCard(
      padding: 12,
      verticalPadding: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.report.title,
                  style: AppTextStyles.itemTitle.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(status: record.report.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${record.incidentNumber} · ${record.report.reference}',
            style: metaStyle,
          ),
          Text(
            'Reported ${record.report.dateLabel} · '
            '${record.report.reporterName}',
            style: metaStyle,
          ),
        ],
      ),
    );
  }
}
