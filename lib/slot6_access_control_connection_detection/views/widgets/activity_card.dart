import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../shared/widgets/demo_note.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../models/case_activity.dart';
import 'card_label.dart';

/// What happened to the case in this app session (Figma 6.6).
///
/// Figma calls it the audit trail and lists a notification. Nothing is
/// saved and no one is notified, so only this session's links are shown,
/// with a note saying so.
class ActivityCard extends StatelessWidget {
  const ActivityCard({super.key, required this.entries});

  final List<CaseActivity> entries;

  static const String demoNote = 'Demo only. This activity is not saved.';

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardLabel('Activity · This session'),
          const SizedBox(height: PersonnelSizes.space8),
          if (entries.isEmpty)
            Text(
              'Nothing has changed in this session.',
              style: PersonnelTextStyles.meta.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          for (final entry in entries) ...[
            _Entry(entry),
            const SizedBox(height: PersonnelSizes.space8),
          ],
          const SizedBox(height: PersonnelSizes.space4),
          const DemoNote(message: demoNote),
        ],
      ),
    );
  }
}

/// One entry, with Figma's Burgundy bar on its left.
class _Entry extends StatelessWidget {
  const _Entry(this.entry);

  final CaseActivity entry;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '${entry.title}. ${entry.detail}.',
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: AppColors.burgundy,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
            const SizedBox(width: PersonnelSizes.space8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    style: PersonnelTextStyles.pill.copyWith(
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    entry.detail,
                    style: PersonnelTextStyles.meta.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
