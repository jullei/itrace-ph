import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../shared/widgets/info_pill.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../models/report_access.dart';
import 'tag_pill.dart';
import 'whole_words_text.dart';

/// Title, reference, date and pills of Figma 6.7 and 6.8.
///
/// 6.7 shows Verified and "Viewing as Officer"; 6.8 shows Anonymous and
/// Verified.
class ReportHeaderCard extends StatelessWidget {
  const ReportHeaderCard({super.key, required this.report});

  final ReportAccess report;

  @override
  Widget build(BuildContext context) {
    final List<Widget> pills = report.isAnonymous
        ? [
            const InfoPill(label: 'Anonymous'),
            StatusPill(status: report.status),
          ]
        : [
            StatusPill(status: report.status),
            const TagPill(label: 'Viewing as Officer'),
          ];

    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: LayoutBuilder(
        builder: (context, box) {
          final Widget title = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                report.title,
                style: PersonnelTextStyles.cardTitle.copyWith(
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: PersonnelSizes.space4),
              // References cannot wrap: the line shrinks a little instead.
              WholeWordsText(
                '${report.reference} \u00b7 ${report.shortDate}',
                style: PersonnelTextStyles.meta.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          );
          // A Column, not a vertical Wrap: it is limited to the card's
          // width, so with very large text a pill's label wraps inside it
          // instead of running past the card.
          final Widget pillColumn = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: PersonnelSizes.space6,
            children: pills,
          );
          // Pills stay on the right, as in Figma 6.7 and 6.8, and a long
          // title wraps beside them. With very large text there is no room
          // for both, so the pills go under the title, on the left.
          final bool roomForBoth =
              MediaQuery.textScalerOf(context).scale(1) <= 1.3 &&
              box.maxWidth >= 300;
          if (!roomForBoth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: PersonnelSizes.space8,
              children: [
                title,
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: PersonnelSizes.space6,
                  children: pills,
                ),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: PersonnelSizes.space8,
            children: [Expanded(child: title), pillColumn],
          );
        },
      ),
    );
  }
}
