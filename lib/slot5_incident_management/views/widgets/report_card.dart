import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../models/incident_report.dart';
import 'shadow_card.dart';

/// Card showing one submitted report. Only "Review Report" is tappable.
class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.report, required this.onReview});

  final IncidentReport report;
  final VoidCallback onReview;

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
          // Wrap moves the reference to a new line if it does not fit.
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusPill(status: report.status),
              Text(report.reference, style: metaStyle),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            report.title,
            style: AppTextStyles.itemTitle.copyWith(color: AppColors.textDark),
          ),
          const SizedBox(height: 2),
          Text(
            '${report.category} · ${report.dateLabel} · '
            '${report.reporterName}',
            style: metaStyle,
          ),
          const SizedBox(height: 6),
          Text(
            report.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: metaStyle,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Image.asset(
                'assets/icons/files.png',
                width: 12,
                height: 12,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 4),
              Expanded(child: Text(_filesLabel, style: metaStyle)),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                child: InkWell(
                  onTap: onReview,
                  child: Text(
                    'Review Report',
                    style: AppTextStyles.actionLink.copyWith(
                      color: AppColors.burgundy,
                      fontWeight: FontWeight.w700,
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

  String get _filesLabel {
    final String files = '${report.fileCount} files';
    return report.priority == null
        ? files
        : '$files · Priority: ${report.priority}';
  }
}
