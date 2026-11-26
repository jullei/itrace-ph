import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/personnel_text_styles.dart';
import '../models/report_status.dart';

/// Colors of each report status.
extension ReportStatusColors on ReportStatus {
  Color get backgroundColor => switch (this) {
    ReportStatus.newReport => AppColors.statusNewBackground,
    ReportStatus.needsInformation => AppColors.statusInfoBackground,
    ReportStatus.underReview => AppColors.cream,
    ReportStatus.verified || ReportStatus.resolved => AppColors.successTint,
    ReportStatus.ongoing || ReportStatus.rejected => AppColors.paleBlush,
    ReportStatus.closed => AppColors.softGrey,
  };

  Color get textColor => switch (this) {
    ReportStatus.newReport => AppColors.statusNewText,
    ReportStatus.needsInformation => AppColors.statusInfoText,
    ReportStatus.underReview => AppColors.warningText,
    ReportStatus.verified || ReportStatus.resolved => AppColors.successGreen,
    ReportStatus.ongoing || ReportStatus.rejected => AppColors.deepBurgundy,
    ReportStatus.closed => AppColors.textMuted,
  };
}

/// Small rounded label showing a report status.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});

  final ReportStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 4.2),
      decoration: ShapeDecoration(
        color: status.backgroundColor,
        shape: const StadiumBorder(),
      ),
      child: Text(
        status.label,
        style: PersonnelTextStyles.pill.copyWith(color: status.textColor),
      ),
    );
  }
}
