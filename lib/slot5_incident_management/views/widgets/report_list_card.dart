import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../models/incident_report.dart';
import 'shadow_card.dart';

/// Report card for the Incident Reports and Incident Records lists.
///
/// The whole card is one button. Its action label is only text.
class ReportListCard extends StatelessWidget {
  const ReportListCard({
    super.key,
    required this.report,
    required this.onTap,
    this.actionLabel = 'Review Report',
    this.incidentNumber,
    this.categoryLabel,
  });

  final IncidentReport report;
  final VoidCallback onTap;
  final String actionLabel;

  /// Shown before the reference, for reports that became incidents.
  final String? incidentNumber;

  /// Replaces the report's category, for example a shorter name.
  final String? categoryLabel;

  /// Numbers and date. Non-breaking spaces keep the date on one line.
  String get _identifiers => [
    ?incidentNumber,
    report.reference,
    report.dateLabel.replaceAll(' ', '\u00A0'),
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final TextStyle metaStyle = PersonnelTextStyles.meta.copyWith(
      color: AppColors.textMuted,
    );

    return Semantics(
      container: true,
      button: true,
      child: ShadowCard(
        padding: PersonnelSizes.cardPadding,
        radius: PersonnelSizes.cardRadius,
        border: const BorderSide(color: AppColors.softGrey),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Wrap moves the status to a new line if it does not fit.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: PersonnelSizes.space8,
              runSpacing: PersonnelSizes.space4,
              children: [
                Text(
                  report.title,
                  style: PersonnelTextStyles.cardTitle.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
                StatusPill(status: report.status),
              ],
            ),
            const SizedBox(height: PersonnelSizes.space4),
            Text(
              _identifiers,
              style: PersonnelTextStyles.identifier.copyWith(
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: PersonnelSizes.space2),
            Text(
              '${categoryLabel ?? report.category} · ${report.reporterName}',
              style: metaStyle,
            ),
            const SizedBox(height: PersonnelSizes.space6),
            // Wrap moves the action to a new line if it does not fit.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: PersonnelSizes.space8,
              runSpacing: PersonnelSizes.space4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/icons/files.png',
                      width: 12,
                      height: 12,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: PersonnelSizes.space4),
                    Flexible(child: Text(report.filesLabel, style: metaStyle)),
                  ],
                ),
                Text(
                  actionLabel,
                  style: PersonnelTextStyles.action.copyWith(
                    color: AppColors.burgundy,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
