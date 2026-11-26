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
          _DetailRow(label: 'When', value: details.incidentTime),
          const SizedBox(height: PersonnelSizes.space2),
          _DetailRow(label: 'Where', value: details.incidentPlace),
        ],
      ),
    );
  }
}

/// A muted label, such as "When", beside its value.
class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  /// Keeps the values lined up.
  static const double _labelWidth = 48;

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = AppTextStyles.meta;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: _labelWidth),
          child: Text(label, style: style.copyWith(color: AppColors.textMuted)),
        ),
        const SizedBox(width: PersonnelSizes.space8),
        Expanded(
          child: Text(value, style: style.copyWith(color: AppColors.textDark)),
        ),
      ],
    );
  }
}
