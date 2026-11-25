import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../models/incident_report.dart';
import 'shadow_card.dart';

/// Card in the Reports and Records lists. Only its action link is tappable.
class ReportListCard extends StatelessWidget {
  const ReportListCard({
    super.key,
    required this.report,
    required this.onAction,
    this.actionLabel = 'Review Report',
    this.incidentNumber,
  });

  static const SizedBox _gap = SizedBox(height: 4.22);

  final IncidentReport report;
  final VoidCallback onAction;
  final String actionLabel;

  /// Shown after the reference, for reports that became incidents.
  final String? incidentNumber;

  @override
  Widget build(BuildContext context) {
    final TextStyle captionStyle = AppTextStyles.caption.copyWith(
      color: AppColors.textMuted,
    );

    return ShadowCard(
      // Figma padding 12.66 + border 1.055.
      padding: 13.715,
      radius: 16.88,
      border: const BorderSide(color: AppColors.softGrey, width: 1.055),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Wrap moves the status to a new line if it does not fit.
          Wrap(
            spacing: 6.33,
            runSpacing: 4.22,
            children: [
              _CategoryPill(label: report.category),
              StatusPill(status: report.status),
            ],
          ),
          _gap,
          Text(
            report.title,
            style: AppTextStyles.bodyStrong.copyWith(color: AppColors.textDark),
          ),
          _gap,
          Text(
            report.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.small.copyWith(color: AppColors.textMuted),
          ),
          _gap,
          Text(
            [
              report.reference,
              ?incidentNumber,
              report.dateLabel,
              report.reporterName,
            ].join(' · '),
            style: captionStyle,
          ),
          const SizedBox(height: 8.44),
          Row(
            children: [
              Image.asset(
                'assets/icons/files.png',
                width: 12,
                height: 12,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 4),
              Expanded(child: Text(report.filesLabel, style: captionStyle)),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                child: InkWell(
                  onTap: onAction,
                  child: Text(
                    actionLabel,
                    style: AppTextStyles.tag.copyWith(
                      color: AppColors.burgundy,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.495, vertical: 4.22),
      decoration: const ShapeDecoration(
        color: AppColors.paleBlush,
        shape: StadiumBorder(),
      ),
      child: Text(
        label,
        style: AppTextStyles.tag.copyWith(color: AppColors.deepBurgundy),
      ),
    );
  }
}
