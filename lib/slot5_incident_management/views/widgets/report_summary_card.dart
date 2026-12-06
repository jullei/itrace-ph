import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/widgets/info_pill.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../models/incident_report.dart';
import '../../models/report_details.dart';
import 'shadow_card.dart';

/// Figma 5.3 details card: category and status chips, the title, the
/// description, then one key/value row for each value the report has.
class ReportSummaryCard extends StatelessWidget {
  const ReportSummaryCard({
    super.key,
    required this.report,
    required this.details,
  });

  final IncidentReport report;
  final ReportDetails details;

  /// The rows to show, in order. A row appears only when it has a value.
  List<(String, String)> get rows {
    final bool hasPlaceParts = details.city != null || details.platform != null;
    final List<(String, String?)> all = [
      ('Date submitted', report.dateLabel),
      ('Date and time', details.incidentTime),
      ('City (within NCR)', details.city),
      ('Platform', details.platform),
      // Without separate city and platform, the combined place is shown.
      if (!hasPlaceParts) ('Place', details.incidentPlace),
      ('Scammer contact no.', details.scammerContact),
      ('E-wallet', details.ewallet),
      ('Suspect name', details.suspectName),
      ('Suspect link', details.suspectLink),
      ('Amount lost (₱)', details.amountLost),
    ];
    return [
      for (final (String key, String? value) in all)
        if (value != null && value.trim().isNotEmpty) (key, value),
    ];
  }

  @override
  Widget build(BuildContext context) {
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
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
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
          const SizedBox(height: 8),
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
