import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/widgets/info_pill.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../models/incident_record.dart';
import '../../models/incident_report.dart';
import 'shadow_card.dart';

/// Figma 5.20 record card: the category and status chips, the title and the
/// description, a line, then the report reference, the record number and
/// the day the record reached its status.
class RecordSummaryCard extends StatelessWidget {
  const RecordSummaryCard({super.key, required this.record, this.statusDate});

  final IncidentRecord record;

  /// For example "Nov 28, 2026" beside "Resolved". No such row when null.
  final String? statusDate;

  /// The rows under the line, in Figma's order.
  List<(String, String)> get rows {
    final String? date = statusDate;
    return [
      ('Report reference', record.report.reference),
      ('Record number', record.incidentNumber),
      if (date != null) (record.report.status.label, date),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final IncidentReport report = record.report;
    final TextStyle rowStyle = AppTextStyles.meta.copyWith(
      fontSize: 13,
      height: 18 / 13,
    );

    return ShadowCard(
      padding: 12,
      radius: 16,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Figma: the category on the left and the status on the right.
          // With very large text they go on two lines.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              InfoPill(label: report.category),
              StatusPill(status: report.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            report.title,
            style: AppTextStyles.itemTitle.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 20 / 16,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            report.description,
            style: AppTextStyles.description.copyWith(
              fontSize: 12,
              color: AppColors.textDark,
            ),
          ),
          const Divider(height: 20, thickness: 1, color: AppColors.softGrey),
          for (final (String key, String value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      key,
                      style: rowStyle.copyWith(color: AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 6,
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: rowStyle.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
