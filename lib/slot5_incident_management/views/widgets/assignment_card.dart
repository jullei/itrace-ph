import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/incident_details.dart';
import 'shadow_card.dart';
import 'small_button.dart';

/// Who handles the incident.
class AssignmentCard extends StatelessWidget {
  const AssignmentCard({
    super.key,
    required this.details,
    required this.onReassign,
  });

  final IncidentDetails details;
  final VoidCallback onReassign;

  @override
  Widget build(BuildContext context) {
    final TextStyle metaStyle = AppTextStyles.meta.copyWith(
      color: AppColors.textMuted,
    );

    return ShadowCard(
      padding: 12,
      verticalPadding: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            details.assigneeName,
            style: AppTextStyles.itemTitle.copyWith(color: AppColors.textDark),
          ),
          // A live incident may have no assignee yet.
          if (details.assigneeUnit.isNotEmpty) ...[
            Text(details.assigneeUnit, style: metaStyle),
            Text(
              'Assigned ${details.assignedLabel} · '
              'Status: ${details.assignmentStatus}',
              style: metaStyle,
            ),
          ],
          const SizedBox(height: 10),
          SmallButton.outlined(label: 'Reassign Incident', onTap: onReassign),
        ],
      ),
    );
  }
}
