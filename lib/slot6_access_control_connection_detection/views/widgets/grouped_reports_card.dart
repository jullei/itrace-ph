import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../models/case_report.dart';
import 'confidence_pill.dart';
import 'tag_pill.dart';

/// The case's reports, as in Figma 6.6. Reports linked in this session are
/// highlighted in Pale Blush.
///
/// The rows cannot be tapped yet: report details come in a later batch.
class GroupedReportsCard extends StatelessWidget {
  const GroupedReportsCard({
    super.key,
    required this.reports,
    required this.newlyLinked,
  });

  final List<CaseReport> reports;

  /// References linked in this session.
  final Set<String> newlyLinked;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: PersonnelSizes.space6,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < reports.length; i++) ...[
            // Figma: a line between plain rows, none next to a highlight.
            if (i > 0 &&
                !newlyLinked.contains(reports[i].reference) &&
                !newlyLinked.contains(reports[i - 1].reference))
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: PersonnelSizes.space6,
                ),
                child: Divider(height: 1, color: AppColors.softGrey),
              ),
            GroupedReportRow(
              report: reports[i],
              isNewlyLinked: newlyLinked.contains(reports[i].reference),
            ),
          ],
        ],
      ),
    );
  }
}

/// One report in the case.
class GroupedReportRow extends StatelessWidget {
  const GroupedReportRow({
    super.key,
    required this.report,
    required this.isNewlyLinked,
  });

  final CaseReport report;
  final bool isNewlyLinked;

  String get _tag =>
      report.isOriginal ? 'Original' : report.confidence?.label ?? '';

  @override
  Widget build(BuildContext context) {
    final TextStyle strong = PersonnelTextStyles.pill.copyWith(
      color: AppColors.textDark,
      fontWeight: FontWeight.w700,
    );

    return Semantics(
      container: true,
      label:
          '${report.reference}, $_tag. ${report.title}, ${report.dateLabel}. '
          'Reporter: ${report.reporterName}.'
          '${isNewlyLinked ? ' Newly linked in this session.' : ''}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(PersonnelSizes.cardPadding),
        decoration: BoxDecoration(
          color: isNewlyLinked ? AppColors.paleBlush : null,
          borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: PersonnelSizes.space8,
              runSpacing: PersonnelSizes.space4,
              children: [
                // A reference cannot wrap at its hyphens, so with very
                // large text it shrinks to fit instead.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    report.reference,
                    style: PersonnelTextStyles.action.copyWith(
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (report.isOriginal)
                  const TagPill(label: 'Original')
                else if (report.confidence != null)
                  ConfidencePill(confidence: report.confidence!),
              ],
            ),
            const SizedBox(height: PersonnelSizes.space2),
            Text(
              '${report.title} · '
              '${report.dateLabel.replaceAll(' ', ' ')}',
              style: PersonnelTextStyles.meta.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: PersonnelSizes.space2),
            Row(
              children: [
                if (report.isAnonymous) ...[
                  Image.asset(
                    'assets/icons/lock.png',
                    width: 10,
                    height: 10,
                    color: AppColors.textDark,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(width: PersonnelSizes.space4),
                ],
                Flexible(child: Text(report.reporterName, style: strong)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
