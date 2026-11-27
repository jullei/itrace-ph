import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/dashed_border.dart';
import 'card_label.dart';

/// Figma 6.7's dashed access box, for this session only.
///
/// Figma says the view is logged to the audit trail. It is not: the note
/// is shown on screen only.
class AccessNoteCard extends StatelessWidget {
  const AccessNoteCard({super.key, required this.note});

  /// For example "J. Reyes viewed this report · Today 10:42".
  final String note;

  @override
  Widget build(BuildContext context) {
    return DashedBorder(
      color: AppColors.textMuted,
      radius: PersonnelSizes.cardRadius,
      child: Padding(
        padding: const EdgeInsets.all(PersonnelSizes.cardPadding + 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CardLabel('Access · This session'),
            const SizedBox(height: PersonnelSizes.space4),
            Text(
              note,
              style: PersonnelTextStyles.pill.copyWith(
                color: AppColors.textDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
