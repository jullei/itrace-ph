import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/utils/ph_phone.dart';
import '../../../shared/widgets/info_pill.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../models/incident_report.dart';
import '../../models/report_details.dart';
import 'shadow_card.dart';

/// Figma 5.3 details card: category and status chips, the title, the
/// description, then one key/value row for each value the report has.
///
/// [isWide], for wide pages: more room inside the card, and the details as
/// a grid of label-over-value pairs instead of long rows.
class ReportSummaryCard extends StatelessWidget {
  const ReportSummaryCard({
    super.key,
    required this.report,
    required this.details,
    this.isWide = false,
  });

  final IncidentReport report;
  final ReportDetails details;
  final bool isWide;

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
      ('Scammer contact no.', PhPhone.format(details.scammerContact ?? '')),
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
      padding: isWide ? 20 : 12,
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
          if (isWide)
            ..._wideDetails(rowStyle)
          else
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

  /// Wide pages: a line under the description, then the details in two or
  /// three columns, each label above its value.
  List<Widget> _wideDetails(TextStyle rowStyle) => [
    const Divider(height: 16, thickness: 1, color: AppColors.softGrey),
    const SizedBox(height: 4),
    LayoutBuilder(
      builder: (context, constraints) {
        const double gap = 16;
        final int columns = constraints.maxWidth >= 560 ? 3 : 2;
        final double width =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: 14,
          children: [
            for (final (String key, String value) in rows)
              SizedBox(
                width: width,
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        key,
                        style: rowStyle.copyWith(color: AppColors.textMuted),
                      ),
                      Text(
                        value,
                        style: rowStyle.copyWith(
                          fontSize: 14,
                          height: 20 / 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  ];
}
