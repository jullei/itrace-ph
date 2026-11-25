import 'package:flutter/material.dart';

import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../models/dashboard_summary.dart';

/// Colored tile showing how many reports have one status.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.statusCount});

  final StatusCount statusCount;

  @override
  Widget build(BuildContext context) {
    final Color color = statusCount.status.textColor;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: statusCount.status.backgroundColor,
        borderRadius: BorderRadius.circular(16.88),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${statusCount.count}',
            style: AppTextStyles.heading.copyWith(color: color),
          ),
          Text(
            statusCount.label,
            style: AppTextStyles.label.copyWith(
              color: color,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
