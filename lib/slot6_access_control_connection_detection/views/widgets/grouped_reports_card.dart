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
/// Each row opens its report with [onOpen].
class GroupedReportsCard extends StatelessWidget {
  const GroupedReportsCard({
    super.key,
    required this.reports,
    required this.newlyLinked,
    required this.onOpen,
  });

  final List<CaseReport> reports;

  /// References linked in this session.
  final Set<String> newlyLinked;

  /// Opens a report, by reference.
  final ValueChanged<String> onOpen;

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
              onTap: () => onOpen(reports[i].reference),
            ),
          ],
        ],
      ),
    );
  }
}

/// One report in the case. The whole row is one button.
class GroupedReportRow extends StatelessWidget {
  const GroupedReportRow({
    super.key,
    required this.report,
    required this.isNewlyLinked,
    required this.onTap,
  });

  final CaseReport report;
  final bool isNewlyLinked;
  final VoidCallback onTap;

  String get _tag =>
      report.isOriginal ? 'Original' : report.confidence?.label ?? '';

  @override
  Widget build(BuildContext context) {
    final TextStyle strong = PersonnelTextStyles.pill.copyWith(
      color: AppColors.textDark,
      fontWeight: FontWeight.w700,
    );

    final BorderRadius radius = BorderRadius.circular(
      PersonnelSizes.controlRadius,
    );

    return Semantics(
      container: true,
      button: true,
      label:
          '${report.reference}, $_tag. ${report.title}, ${report.dateLabel}. '
          'Reporter: ${report.reporterName}.'
          '${isNewlyLinked ? ' Newly linked in this session.' : ''}',
      onTapHint: 'open report details',
      // Kept here: excludeSemantics drops the InkWell's own tap action.
      onTap: onTap,
      excludeSemantics: true,
      // Material keeps the highlight's rounded corners and its ripple.
      child: Material(
        color: isNewlyLinked ? AppColors.paleBlush : Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(PersonnelSizes.cardPadding),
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
                  '${report.dateLabel.replaceAll(' ', '\u00A0')}',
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
        ),
      ),
    );
  }
}
